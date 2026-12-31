"""Verifica la entrega en un perfil temporal y no altera los archivos del proyecto."""
import sys,os,shutil,subprocess,json,tempfile,re,csv
from pathlib import Path
root=Path(__file__).resolve().parents[1]
if not __debug__: raise RuntimeError("Ejecutar sin -O")
def run(args,cwd,marker='',env=None):
    p=subprocess.run(args,cwd=cwd,env=env,capture_output=True,text=True,errors='replace',timeout=90)
    out=p.stdout+p.stderr
    if '--import' in args and p.returncode==0:
        # Algunos contenedores bloquean los servidores del editor durante la importación.
        out,n=re.subn(r'ERROR: Condition "_sock == -1" is true. Returning: FAILED\s+at: _inet_open \(drivers/unix/net_socket_unix.cpp:\d+\)\s+ERROR: Condition "err != OK" is true. Returning: ERR_CANT_CREATE\s+at: listen \(core/io/tcp_server.cpp:\d+\)', '', out)
        if n: print('Aviso: los puertos del editor están bloqueados. Se comprueba el arranque local.')
    if p.returncode or marker not in out or 'ERROR:' in out:
        raise RuntimeError(str(args)+'\n'+out[-4000:])
def data():
    files='rules crops products buildings recipes animals workers missions regions events machinery research'.split()
    db={}
    for name in files:
        doc=json.loads((root/'godot_project/data'/f'{name}.json').read_text(encoding='utf8'))
        assert doc['version']==1 and doc['items']
        db[name]={item['id']:item for item in doc['items']}
        assert len(db[name])==len(doc['items'])
        for key,item in db[name].items():
            assert re.fullmatch('[a-z][a-z0-9_]*',key) and item['name']
            for field in ('inputs','outputs'):
                for k,n in item.get(field,{}).items():
                    assert k in db['products'] and type(n)==int and n>0
    for r in db['recipes'].values():
        assert r['station'] in db['buildings'] and r['seconds']>0 and r['water']>=0 and r['outputs']
    for k,c in db['crops'].items():
        assert c['seed'] in db['products'] and k in db['recipes'][k]['outputs']
    for a in db['animals'].values():
        assert a['recipe'] is None or a['recipe'] in db['recipes']
    for md in root.rglob('*.md'):
        for link in re.findall(r'\]\(([^)]+)\)',md.read_text(encoding='utf8')):
            if not link.startswith(('https:', 'http:', '#')): assert (md.parent/link).is_file(),link
    print('Catálogo y enlaces OK',sum(map(len,db.values())),'registros')
def csvrows(path):
    with path.open(encoding='utf-8-sig',newline='') as f: return list(csv.reader(f))
def main():
    data()
    with tempfile.TemporaryDirectory() as temp:
        d=Path(temp)
        sim=d/'sim'
        shutil.copytree(root/'simulations',sim,ignore=shutil.ignore_patterns('*.csv','__pycache__'))
        for name in ['simular','ganaderia','mercado','cooperativa']:
            run([sys.executable,name+'.py'],sim)
        for ref in (root/'simulations').glob('*.csv'):
            assert csvrows(ref)==csvrows(sim/ref.name),ref
        print('Cuatro simulaciones OK')
        # Verificar servidor D2 Python con persistencia SQLite real, idempotencia y HTTP /comando.
        sys.path.insert(0, str(root / 'server'))
        import threading, urllib.request
        from http.server import ThreadingHTTPServer
        from servidor_d2 import EstadoServidorD2, crear_handler
        db_file = str(d / 'd2_test.sqlite')
        s1 = EstadoServidorD2(db_file)
        p1 = s1.procesar({'token':'tok_vuelta','request_id':'sql_pub_1','expected_revision':1,'action':'publicar_venta','args':{'plaza':'valle','producto':'harina','cantidad':1,'precio':12}})
        assert p1['ok']
        s2 = EstadoServidorD2(db_file)
        assert s2.procesar({'token':'tok_vuelta','request_id':'sql_pub_1','expected_revision':1,'action':'publicar_venta','args':{'plaza':'valle','producto':'harina','cantidad':1,'precio':12}}) == p1
        c1 = s2.procesar({'token':'tok_sauzal','request_id':'sql_buy_1','expected_revision':1,'action':'comprar_bolsa','args':{'pub_id':p1['pub_id'],'cantidad':1}})
        c2 = s2.procesar({'token':'tok_espiga','request_id':'sql_buy_2','expected_revision':1,'action':'comprar_bolsa','args':{'pub_id':p1['pub_id'],'cantidad':1}})
        assert c1['ok'] and not c2['ok']
        srv = ThreadingHTTPServer(('127.0.0.1', 0), crear_handler(s2))
        puerto = srv.server_address[1]
        hilo = threading.Thread(target=srv.serve_forever, daemon=True)
        hilo.start()
        try:
            def post_d2(payload):
                req = urllib.request.Request(f'http://127.0.0.1:{puerto}/comando', data=json.dumps(payload).encode('utf-8'), headers={'Content-Type':'application/json'}, method='POST')
                with urllib.request.urlopen(req, timeout=5) as resp:
                    return json.loads(resp.read().decode('utf-8'))
            r_pub = post_d2({'token':'tok_vuelta','request_id':'http_pub_1','expected_revision':-1,'action':'publicar_venta','args':{'plaza':'valle','producto':'harina','cantidad':2,'precio':12}})
            assert r_pub['ok']
            r_buy = post_d2({'token':'tok_sauzal','request_id':'http_buy_1','expected_revision':-1,'action':'comprar_bolsa','args':{'plaza':'valle','producto':'harina','cantidad':2,'precio_max':12}})
            assert r_buy['ok'] and r_buy['comprado'] == 2 and r_buy['bruto'] == 24
            r_est = post_d2({'token':'tok_vuelta','request_id':'http_est_1','expected_revision':-1,'action':'estado','args':{}})
            assert r_est['ok'] and r_est['cuenta']['pesos'] > 120
            # Verificar GET /salud, GET / y CORS preflight OPTIONS /comando (Web HTML5 ready)
            with urllib.request.urlopen(f'http://127.0.0.1:{puerto}/salud', timeout=5) as resp_s:
                salud = json.loads(resp_s.read().decode('utf-8'))
                assert resp_s.headers.get('Access-Control-Allow-Origin') == '*'
            assert salud['ok'] and salud['version'] == '1.2.0' and salud.get('cors') is True and salud.get('wal') is True and salud.get('rate_limit') is True
            with urllib.request.urlopen(f'http://127.0.0.1:{puerto}/', timeout=5) as resp_r:
                raiz_d2 = json.loads(resp_r.read().decode('utf-8'))
            assert raiz_d2['ok'] and raiz_d2['endpoints']['comando'] == '/comando'
            req_opt = urllib.request.Request(f'http://127.0.0.1:{puerto}/comando', method='OPTIONS')
            with urllib.request.urlopen(req_opt, timeout=5) as resp_opt:
                assert resp_opt.status == 204
                assert 'POST' in (resp_opt.headers.get('Access-Control-Allow-Methods') or '')
            r_reg = post_d2({'token':'','request_id':'http_reg_1','expected_revision':-1,'action':'registrar_usuario','args':{'usuario':'chacra_sur','clave':'mate2026','alias':'Chacra Sur'}})
            assert r_reg['ok'] and r_reg['token'].startswith('tok_') and r_reg['cuenta']['pesos'] == 120
            r_bad = post_d2({'token':'','request_id':'http_log_bad','expected_revision':-1,'action':'iniciar_sesion','args':{'usuario':'chacra_sur','clave':'mal'}})
            assert not r_bad['ok']
            r_log = post_d2({'token':'','request_id':'http_log_ok','expected_revision':-1,'action':'iniciar_sesion','args':{'usuario':'chacra_sur','clave':'mate2026'}})
            assert r_log['ok'] and r_log['token'].startswith('tok_')
            # Verificar Remate y Contratista por HTTP+SQLite (v2.0.0) usando cuenta nueva chacra_sur (resto comisión = 0)
            r_rem = post_d2({'token':r_log['token'],'request_id':'http_rem_1','expected_revision':-1,'action':'publicar_remate','args':{'animal_id':'cabra_http','base':40,'flete':4}})
            assert r_rem['ok']
            r_of = post_d2({'token':'tok_espiga','request_id':'http_of_1','expected_revision':-1,'action':'ofertar_remate','args':{'remate_id':r_rem['remate_id'],'monto':52}})
            assert r_of['ok']
            r_cer = post_d2({'token':r_log['token'],'request_id':'http_cer_1','expected_revision':-1,'action':'cerrar_remate','args':{'remate_id':r_rem['remate_id']}})
            assert r_cer['ok'] and r_cer['pago_ganador'] == 56 and r_cer['neto_vendedor'] == 50
            r_co = post_d2({'token':'tok_espiga','request_id':'http_co_1','expected_revision':-1,'action':'ofrecer_contratista','args':{'precio':12}})
            assert r_co['ok']
            r_cr1 = post_d2({'token':'tok_vuelta','request_id':'http_cr_1','expected_revision':-1,'action':'reservar_contratista','args':{'servicio_id':r_co['servicio_id']}})
            r_cr2 = post_d2({'token':'tok_sauzal','request_id':'http_cr_2','expected_revision':-1,'action':'reservar_contratista','args':{'servicio_id':r_co['servicio_id']}})
            assert r_cr1['ok'] and not r_cr2['ok']
            r_ce = post_d2({'token':'tok_espiga','request_id':'http_ce_1','expected_revision':-1,'action':'entregar_contratista','args':{'servicio_id':r_co['servicio_id']}})
            assert r_ce['ok'] and r_ce['pagado'] == 12
            # Blindaje D2 (Bloque A v4.9.0): permisos, escrow anti-negativos, eliminar_cuenta sin KeyError y demo_tokens=False
            r_rem2 = post_d2({'token':r_log['token'],'request_id':'http_rem_sec','expected_revision':-1,'action':'publicar_remate','args':{'animal_id':'cabra_sec','base':30,'flete':5}})
            assert r_rem2['ok']
            r_of2 = post_d2({'token':'tok_sauzal','request_id':'http_of_sec','expected_revision':-1,'action':'ofertar_remate','args':{'remate_id':r_rem2['remate_id'],'monto':35}})
            assert r_of2['ok']
            # Un tercero (tok_espiga) NO puede cerrar el remate ajeno
            r_noauth = post_d2({'token':'tok_espiga','request_id':'http_cer_noauth','expected_revision':-1,'action':'cerrar_remate','args':{'remate_id':r_rem2['remate_id']}})
            assert not r_noauth['ok'] and r_noauth['codigo'] == 'NO_AUTORIZADO'
            # Eliminar cuenta con remate abierto devuelve el escrow al postor sin KeyError
            pesos_sauzal_pre = s2.cuentas['el_sauzal']['pesos']
            r_del = post_d2({'token':r_log['token'],'request_id':'http_del_sec','expected_revision':-1,'action':'eliminar_cuenta','args':{}})
            assert r_del['ok'] and s2.cuentas['el_sauzal']['pesos'] == pesos_sauzal_pre + 40
            # Modo producción sin tokens demo bloquea tok_vuelta
            s_prod = EstadoServidorD2(None, habilitar_demo=False)
            assert not s_prod.procesar({'token':'tok_vuelta','request_id':'prod_no_demo','expected_revision':-1,'action':'estado','args':{}})['ok']
        finally:
            srv.shutdown()
            srv.server_close()
            hilo.join(timeout=2)
        print('Servidor D2 SQLite+HTTP+Auth OK')
        if '--data-only' in sys.argv:
            print('Verificación parcial sin Godot')
            return
        engine=os.getenv('GODOT') or shutil.which('godot') or shutil.which('godot4')
        if not engine: raise RuntimeError('Definí GODOT o agregá godot al PATH')
        game=d/'juego'
        shutil.copytree(root/'godot_project',game,ignore=shutil.ignore_patterns('.godot'))
        shutil.copy(root/'tests/regresion.gd',game)
        shutil.copy(root/'tests/prueba_grilla.gd',game)
        shutil.copy(root/'tests/prueba_camara.gd',game)
        shutil.copy(root/'tests/prueba_catalogo.gd',game)
        shutil.copy(root/'tests/prueba_guardado.gd',game)
        shutil.copy(root/'tests/prueba_produccion.gd',game)
        shutil.copy(root/'tests/prueba_mvp.gd',game)
        shutil.copy(root/'tests/prueba_ampliacion.gd',game)
        shutil.copy(root/'tests/prueba_conectado.gd',game)
        shutil.copy(root/'tests/prueba_menu_y_sprites.gd',game)
        shutil.copy(root/'tests/prueba_v04.gd',game)
        shutil.copy(root/'tests/prueba_v05.gd',game)
        shutil.copy(root/'tests/prueba_v10.gd',game)
        assert (root / '.github/workflows/ci-release.yml').is_file()
        assert 'pattern: EntreAcequias-*' in (root / '.github/workflows/ci-release.yml').read_text(encoding='utf8')
        assert (root / 'server/Dockerfile').is_file()
        shutil.copy(root/'tests/prueba_v11.gd',game)
        shutil.copy(root/'tests/prueba_v12.gd',game)
        shutil.copy(root/'tests/prueba_v13.gd',game)
        assert (root / 'README.md').is_file()
        assert (root / 'tools/empaquetar_release.py').is_file()
        shutil.copy(root/'tests/prueba_v14.gd',game)
        shutil.copy(root/'tests/prueba_v15.gd',game)
        shutil.copy(root/'tests/prueba_v16.gd',game)
        shutil.copy(root/'tests/prueba_v17.gd',game)
        shutil.copy(root/'tests/prueba_v18.gd',game)
        shutil.copy(root/'tests/prueba_v19.gd',game)
        shutil.copy(root/'tests/prueba_v20_equipo.gd',game)
        shutil.copy(root/'tests/prueba_v20_agro.gd',game)
        shutil.copy(root/'tests/prueba_v20_d2_avanzado.gd',game)
        shutil.copy(root/'tests/prueba_v21_pedidos_perfil.gd',game)
        shutil.copy(root/'tests/prueba_v21_camara_mover.gd',game)
        shutil.copy(root/'tests/prueba_v21_export_grafico.gd',game)
        shutil.copy(root/'tests/prueba_v22_arte.gd',game)
        shutil.copy(root/'tests/prueba_v23_visual2.gd',game)
        shutil.copy(root/'tests/prueba_v24_visual3.gd',game)
        shutil.copy(root/'tests/prueba_v25_visual4.gd',game)
        shutil.copy(root/'tests/prueba_v26_visual5.gd',game)
        shutil.copy(root/'tests/prueba_v27_lanzamiento.gd',game)
        shutil.copy(root/'tests/prueba_v28_pulido_ux.gd',game)
        shutil.copy(root/'tests/prueba_v29_sprites_hd.gd',game)
        shutil.copy(root/'tests/prueba_v30_anim_ux.gd',game)
        shutil.copy(root/'tests/prueba_v301_auditoria.gd',game)
        shutil.copy(root/'tests/prueba_v31_relatos_dulceria.gd',game)
        shutil.copy(root/'tests/prueba_v32_bodega_visitas.gd',game)
        shutil.copy(root/'tests/prueba_v33_plaza_feria.gd',game)
        shutil.copy(root/'tests/prueba_v34_pampa_contable.gd',game)
        shutil.copy(root/'tests/prueba_v35_audio_pro.gd',game)
        shutil.copy(root/'tests/prueba_v36_ambient_estereo.gd',game)
        shutil.copy(root/'tests/prueba_v37_p0_comercial.gd',game)
        shutil.copy(root/'tests/prueba_v40_p1_comercial.gd',game)
        shutil.copy(root/'tests/prueba_v41_p2_postal_vida.gd',game)
        shutil.copy(root/'tests/prueba_v42_arte_hd_anim.gd',game)
        shutil.copy(root/'tests/prueba_v43_arte_hd_completo.gd',game)
        shutil.copy(root/'tests/prueba_v44_jugabilidad_e2e.gd',game)
        shutil.copy(root/'tests/prueba_v45_animaciones_rig.gd',game)
        shutil.copy(root/'tests/prueba_v451_auditoria_anim.gd',game)
        shutil.copy(root/'tests/prueba_v46_mundo_vivo_ux.gd',game)
        shutil.copy(root/'tests/prueba_v47_identidad_fauna_clima.gd',game)
        shutil.copy(root/'tests/prueba_v48_expresiones_acequia_transicion.gd',game)
        shutil.copy(root/'tests/prueba_v49_bloque_a_blindaje.gd',game)
        shutil.copy(root/'tests/prueba_v50_bloque_b_25d_pbr.gd',game)
        shutil.copy(root/'tests/prueba_v51_bloque_c_lanzamiento.gd',game)
        assert 'config/name="Entre Acequias"' in (root/'godot_project/project.godot').read_text(encoding='utf8')
        assert 'window/stretch/aspect="expand"' in (root/'godot_project/project.godot').read_text(encoding='utf8')
        for art_lanz in [
            'render.yaml', 'server/fly.toml', 'docs/index.html', 'docs/LANZAMIENTO_ITCHIO.md', 'docs/KIT_TESTERS_HITO6.md',
            'tools/empaquetar_itchio.py', 'docs/media/01-menu-showcase.png', 'docs/media/06-diario-logros-fauna.png',
            'docs/media/23-pipeline-25d-pbr-v50.png', 'docs/media/24-atardecer-volumetric-bloom-v50.png',
            'docs/media/25-noche-bloom-faroles-v50.png', 'docs/media/26-menu-ajustes-remapeo-v50.png',
        ]:
            assert (root / art_lanz).is_file(), f'Falta artefacto de lanzamiento: {art_lanz}'
        # Bloque C (REPO-02): consistencia documental v5.1.0 y existencia real de capturas enlazadas
        for doc_rel in ['README.md', 'docs/index.html', 'docs/LANZAMIENTO_ITCHIO.md', 'docs/KIT_TESTERS_HITO6.md', 'PROJECT_STATUS.md']:
            txt_doc = (root / doc_rel).read_text(encoding='utf8')
            assert '5.1.0' in txt_doc, f'{doc_rel} debe declarar versión 5.1.0'
            for obsoleto in ['v2.7.0', 'v3.4.0', 'v3.6.0', '--version 2.2.0', '124 sprites', '46 suites']:
                assert obsoleto not in txt_doc, f'Referencia obsoleta {obsoleto!r} en {doc_rel}'
        html_doc = (root / 'docs/index.html').read_text(encoding='utf8')
        assert 'image-rendering: pixelated' not in html_doc, 'docs/index.html no debe pixelar las capturas HD'
        for img_m in re.findall(r'src="(media/[^"]+)"', html_doc):
            assert (root / 'docs' / img_m).is_file(), f'Falta imagen enlazada en docs/index.html: {img_m}'
        readme_doc = (root / 'README.md').read_text(encoding='utf8')
        for img_r in re.findall(r'\((docs/media/[^)]+)\)', readme_doc):
            assert (root / img_r).is_file(), f'Falta imagen enlazada en README.md: {img_r}'
        print('Vidriera pública Bloque C v5.1.0 OK')
        config=game/'project.godot'
        config.write_text(re.sub('config/name="[^"]+"','config/name="EA-test-'+d.name+'"',config.read_text(encoding='utf8')),encoding='utf8')
        env=dict(os.environ,EA_PRUEBA='1',HOME=temp,XDG_DATA_HOME=temp,XDG_CONFIG_HOME=temp,XDG_CACHE_HOME=temp,APPDATA=temp,LOCALAPPDATA=temp)
        for args,marker in [(['--import'],''),(['--quit-after','3'],''),(['--quit-after','20','-s','prueba.gd'],'PRUEBA OK'),(['--quit-after','20','-s','prueba_disco.gd'],'DISCO OK'),(['--quit-after','20','-s','regresion.gd'],'REGRESION OK'),(['--quit-after','20','-s','prueba_grilla.gd'],'GRILLA OK'),(['--quit-after','20','-s','prueba_camara.gd'],'CAMARA OK'),(['--quit-after','20','-s','prueba_catalogo.gd'],'CATALOGO OK'),(['--quit-after','20','-s','prueba_guardado.gd'],'GUARDADO OK'),(['--quit-after','20','-s','prueba_produccion.gd'],'PRODUCCION OK'),(['--quit-after','20','-s','prueba_mvp.gd'],'MVP OK'),(['--quit-after','20','-s','prueba_ampliacion.gd'],'AMPLIACION OK'),(['--quit-after','20','-s','prueba_conectado.gd'],'CONECTADO OK'),(['--quit-after','20','-s','prueba_menu_y_sprites.gd'],'VISUAL_MENU OK'),(['--quit-after','20','-s','prueba_v04.gd'],'EXPANSION OK'),(['--quit-after','20','-s','prueba_v05.gd'],'REGIONAL_V05 OK'),(['--quit-after','20','-s','prueba_v10.gd'],'RELEASE_V10 OK'),(['--quit-after','20','-s','prueba_v11.gd'],'EVENTOS_V11 OK'),(['--quit-after','20','-s','prueba_v12.gd'],'PULIDO_V12 OK'),(['--quit-after','20','-s','prueba_v13.gd'],'ARTE_HITO6_V13 OK'),(['--quit-after','20','-s','prueba_v14.gd'],'GUIA_RESPALDO_V14 OK'),(['--quit-after','20','-s','prueba_v15.gd'],'LOGROS_RELEASE_V15 OK'),(['--quit-after','20','-s','prueba_v16.gd'],'AMBIENTE_TOAST_V16 OK'),(['--quit-after','20','-s','prueba_v17.gd'],'JUICE_WEB_V17 OK'),(['--quit-after','20','-s','prueba_v18.gd'],'MAPA_VISUAL_MACOS_V18 OK'),(['--quit-after','20','-s','prueba_v19.gd'],'PLANIFICADOR_FAUNA_V19 OK'),(['--quit-after','20','-s','prueba_v20_equipo.gd'],'EQUIPO_V20 OK'),(['--quit-after','20','-s','prueba_v20_agro.gd'],'AGRO_V20 OK'),(['--quit-after','20','-s','prueba_v20_d2_avanzado.gd'],'D2_AVANZADO_V20 OK'),(['--quit-after','20','-s','prueba_v21_pedidos_perfil.gd'],'PEDIDOS_PERFIL_V21 OK'),(['--quit-after','20','-s','prueba_v21_camara_mover.gd'],'CAMARA_MOVER_V21 OK'),(['--quit-after','20','-s','prueba_v21_export_grafico.gd'],'EXPORT_GRAFICO_V21 OK'),(['--quit-after','20','-s','prueba_v22_arte.gd'],'ARTE_V22 OK'),(['--quit-after','20','-s','prueba_v23_visual2.gd'],'ARTE_NIVEL2_V23 OK'),(['--quit-after','20','-s','prueba_v24_visual3.gd'],'ARTE_NIVEL3_V24 OK'),(['--quit-after','20','-s','prueba_v25_visual4.gd'],'ARTE_NIVEL4_V25 OK'),(['--quit-after','20','-s','prueba_v26_visual5.gd'],'ARTE_NIVEL5_V26 OK'),(['--quit-after','20','-s','prueba_v27_lanzamiento.gd'],'LANZAMIENTO_V27 OK'),(['--quit-after','20','-s','prueba_v28_pulido_ux.gd'],'PULIDO_VISUAL_UX_V28 OK'),(['--quit-after','20','-s','prueba_v29_sprites_hd.gd'],'SPRITES_HD_V29 OK'),(['--quit-after','20','-s','prueba_v30_anim_ux.gd'],'ANIM_UX_V30 OK'),(['--quit-after','20','-s','prueba_v301_auditoria.gd'],'AUDITORIA_V301 OK'),(['--quit-after','20','-s','prueba_v31_relatos_dulceria.gd'],'RELATOS_DULCERIA_V31 OK'),(['--quit-after','20','-s','prueba_v32_bodega_visitas.gd'],'BODEGA_VISITAS_V32 OK'),(['--quit-after','20','-s','prueba_v33_plaza_feria.gd'],'PLAZA_FERIA_V33 OK'),(['--quit-after','20','-s','prueba_v34_pampa_contable.gd'],'PAMPA_CONTABLE_V34 OK'),(['--quit-after','20','-s','prueba_v35_audio_pro.gd'],'AUDIO_PRO_V35 OK'),(['--quit-after','20','-s','prueba_v36_ambient_estereo.gd'],'AMBIENT_ESTEREO_V36 OK'),(['--quit-after','20','-s','prueba_v37_p0_comercial.gd'],'P0_COMERCIAL_V37 OK'),(['--quit-after','20','-s','prueba_v40_p1_comercial.gd'],'P1_COMERCIAL_V40 OK'),(['--quit-after','20','-s','prueba_v41_p2_postal_vida.gd'],'P2_POSTAL_VIDA_V41 OK'),(['--quit-after','20','-s','prueba_v42_arte_hd_anim.gd'],'ARTE_HD_ANIM_V42 OK'),(['--quit-after','20','-s','prueba_v43_arte_hd_completo.gd'],'ARTE_HD_COMPLETO_V43 OK'),(['--quit-after','25','-s','prueba_v44_jugabilidad_e2e.gd'],'JUGABILIDAD_E2E_V44 OK'),(['--quit-after','20','-s','prueba_v45_animaciones_rig.gd'],'ANIMACIONES_RIG_V45 OK'),(['--quit-after','20','-s','prueba_v451_auditoria_anim.gd'],'AUDITORIA_ANIM_V451 OK'),(['--quit-after','20','-s','prueba_v46_mundo_vivo_ux.gd'],'MUNDO_VIVO_UX_V46 OK'),(['--quit-after','20','-s','prueba_v47_identidad_fauna_clima.gd'],'IDENTIDAD_FAUNA_CLIMA_V47 OK'),(['--quit-after','20','-s','prueba_v48_expresiones_acequia_transicion.gd'],'EXPRESIONES_ACEQUIA_TRANSICION_V48 OK'),(['--quit-after','20','-s','prueba_v49_bloque_a_blindaje.gd'],'BLOQUE_A_BLINDAJE_V49 OK'),(['--quit-after','20','-s','prueba_v50_bloque_b_25d_pbr.gd'],'BLOQUE_B_25D_PBR_V50 OK'),(['--quit-after','20','-s','prueba_v51_bloque_c_lanzamiento.gd'],'BLOQUE_C_LANZAMIENTO_V51 OK')]:
            run([engine,'--headless',*args],game,marker,env)
            print(marker or args[0]+' OK')
if __name__=='__main__':main()
