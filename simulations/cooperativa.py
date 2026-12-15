"""Ensayo de liquidación. Los aportantes están ordenados por primera entrega."""
import csv
from mercado import repartir

def cerrar(aportes, estado, precio=101, tarifa=12, caja=30, meta=10):
    if estado not in ('cancelado','cumplido') or not 0 <= tarifa <= caja:
        raise ValueError('Revisar estado o presupuesto')
    if any(a < 0 for a in aportes) or sum(aportes)>meta or meta<=0:
        raise ValueError('Aporte inválido')
    cobro = tarifa if estado=='cumplido' else 0
    venta = sum(aportes)==meta
    pagos = repartir(precio, aportes) if venta else [0]*len(aportes)
    devolucion = 0 if venta else precio
    assert sum(pagos)+devolucion+cobro+caja-cobro==precio+caja
    return [*pagos, devolucion, cobro, caja-cobro, 0 if venta else sum(aportes)]

if __name__=='__main__':
    planes = [
        ('Entrega completa',[5,3,2],'cumplido'),
        ('Pedido incompleto con viaje realizado',[5,3,0],'cumplido'),
        ('Cancelación antes de salir, sin entrega',[0,0,0],'cancelado'),
        ('Entrega por medios propios',[5,3,2],'cancelado')]
    registros=[[nombre,*cerrar(aportes,estado)] for nombre,aportes,estado in planes]
    assert registros[0][1:]==[51,30,20,0,12,18,0]
    assert registros[1][1:]==[0,0,0,101,12,18,8]
    assert registros[2][1:]==[0,0,0,101,0,30,0]
    for precio in range(1,102):
        for a in range(1,9):
            for b in range(1,10-a):
                aportes = [a,b,10-a-b]
                pagos=cerrar(aportes,'cumplido',precio)[:3]
                assert sum(pagos)==precio
                assert all(abs(p*10-precio*q)<10 for p,q in zip(pagos,aportes))
    with open('balance-cooperativa.csv','w',encoding='utf-8-sig',newline='') as archivo:
        salida=csv.writer(archivo)
        salida.writerow(['Caso','Socio A','Socio B','Socio C','Devuelto al comprador','Flete pagado','Caja final','Cajones devueltos'])
        salida.writerows(registros)
