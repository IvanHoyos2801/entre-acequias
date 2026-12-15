"""Ensayos independientes del GDD 0.7. Cada vendedor empieza sin resto salvo indicación."""
import csv

def liquidar(importes, resto=0):
    cuotas = []
    for importe in importes:
        cargo, resto = divmod(resto + importe, 20)
        cuotas.append(cargo)
    return cuotas, resto

def repartir(pago, aportes):
    total = sum(aportes)
    partes = [divmod(pago*a, total) for a in aportes]
    pagos = [q for q, r in partes]
    orden = sorted(range(len(partes)), key=lambda i: -partes[i][1])
    for i in orden[:pago-sum(pagos)]:
        pagos[i] += 1
    return pagos

def comparar():
    for cantidad in range(1, 9):
        for precio in range(10, 16):
            bruto = cantidad*precio
            gastos, resto = liquidar([bruto])
            flete = 4
            neto = bruto-gastos[0]-flete
            yield [cantidad, precio, bruto, gastos[0], flete, neto, cantidad*10,
                   neto-cantidad*10, resto]

if __name__ == '__main__':
    for resto in range(20):
        for n in range(1, 101):
            cuotas, fin = liquidar([12]*n, resto)
            assert (sum(cuotas), fin) == divmod(12*n+resto,20)
    assert repartir(101,[5,3,2]) == [51,30,20]
    assert repartir(5,[1,1]) == [3,2]
    filas = list(comparar())
    print([f for f in filas if f[1]==12])
    with open('balance-mercado.csv','w',encoding='utf-8-sig',newline='') as archivo:
        salida = csv.writer(archivo)
        salida.writerow(['Harinas','Precio','Bruto','Comisión','Flete','Neto puerto','Neto pueblo','Ventaja puerto','Resto sobre 20'])
        salida.writerows(filas)
