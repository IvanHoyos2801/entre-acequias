"""Comparación de venta directa. Ejecutar con python3 simular.py."""
import csv

# nombre, horas, semillas en monedas, agua, unidades, precio
CULTIVOS = {
    'G': ('Girasol', 2, 6, 5, 8, 8),
    'C': ('Calabaza', 8, 10, 6, 10, 14),
    'L': ('Calabaza extendida', 24, 20, 6, 16, 14),
}
PLANES = [('Diario base',24,'C'), ('Diario extendido',24,'L'),
          ('Tres visitas',8,'CCC'), ('Nueve visitas',2,'GGGGGGGGC')]

def simular(intervalo, plan):
    saldo, agua, hora, ocupado, riego, lotes = 100, 12, 0, 0, 0, 0
    for dia in range(7):
        for i, clave in enumerate(plan):
            assert hora == dia*24 + i*intervalo
            pausa = intervalo if i+1 < len(plan) else 24-i*intervalo
            _, duracion, costo, consumo, cantidad, precio = CULTIVOS[clave]
            assert duracion <= pausa and 2*cantidad <= 40
            assert agua >= 2*consumo and saldo >= 2*costo
            saldo -= 2*costo
            riego += 2*consumo
            agua = min(12, agua-2*consumo+pausa*12)
            ocupado += 2*duracion
            hora += pausa
            lotes += 2
            saldo += 2*cantidad*precio  # venta al volver
    assert hora == 168
    return [lotes, riego, 336-ocupado, saldo-100]

if __name__ == '__main__':
    with open('balance.csv','w',encoding='utf-8-sig',newline='') as archivo:
        out = csv.writer(archivo)
        out.writerow(['Plan','Inicios de sesión','Lotes','Agua','Horas parcela libres','Margen semanal'])
        for nombre, intervalo, plan in PLANES:
            fila = [nombre, 7*len(plan), *simular(intervalo,plan)]
            print(fila)
            out.writerow(fila)
