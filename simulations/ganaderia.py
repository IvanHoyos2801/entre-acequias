"""Modelo aislado de dos estaciones, sin otras demandas de agua ni ventas automáticas."""
import csv

def ensayo(nombre, trigo, tandas, moliendas, limite=40, minutos=2880, pedido=False):
    assert 2*tandas+4*moliendas <= trigo <= limite
    # Reservar espacio extra para cada tanda antes de comprometer el trigo.
    if trigo+tandas > limite:
        raise ValueError('Falta espacio para huevos')
    huevos = harina = 0
    for i in range(tandas):
        if i*30 < minutos:
            trigo -= 2
        if (i+1)*30 <= minutos:
            huevos += 3
    for i in range(moliendas):
        if i*10 < minutos:
            trigo -= 4
        if (i+1)*10 <= minutos:
            harina += 2
    valor = trigo*2 + huevos*3 + harina*10 + (5 if pedido and huevos>=6 else 0)
    return [nombre,minutos,trigo,huevos,harina,valor,max(0,minutos-30*tandas)]

if __name__ == '__main__':
    filas=[ensayo('Venta directa',4,0,0, minutos=60),
           ensayo('Molino',4,0,1,minutos=60),
           ensayo('Gallinero',4,2,0,minutos=60),
           ensayo('Pedido del club',4,2,0,minutos=60,pedido=True),
           ensayo('Dos tandas y dos moliendas',12,2,2),
           ensayo('Seis tandas',12,6,0),
           ensayo('Tres moliendas',12,0,3)]
    assert [f[5] for f in filas]==[8,20,18,23,58,54,60]
    assert filas[4][2:5]==[0,6,4] and filas[4][-1]==2820
    assert ensayo('Antes',4,2,0,minutos=29)[3]==0
    assert ensayo('Fin',4,2,0,minutos=30)[3]==3
    try:
        ensayo('Lleno',40,1,0)
    except ValueError:
        pass
    else:
        raise AssertionError
    with open('balance-ganaderia.csv','w',encoding='utf-8-sig',newline='') as archivo:
        salida=csv.writer(archivo)
        salida.writerow(['Plan','Minutos','Trigo restante','Huevos','Harinas','Valor potencial','Minutos sin producción avícola'])
        salida.writerows(filas)
    for f in filas: print(f)
