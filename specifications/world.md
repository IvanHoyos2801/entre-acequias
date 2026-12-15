# Terreno isométrico

GDD · 37. Alcance objetivo según BACKLOG.md. Para funciones ya implementadas consultar PROJECT_STATUS.md.

## Entradas

Celda (x,y) entre 0 y 11, origen de pantalla (ox,oy).

## Transición y resultado

Centro en (ox+32(x−y), oy+16(x+y)). Para invertir, restar origen y redondear dx/64+dy/32 y dy/32−dx/64. Usar floor(valor+0,5) en empates. Aplicar antes la inversa de cámara.

## Límites

Rechazar índices fuera del mapa y eventos capturados por la interfaz.

## Prueba de aceptación

Cada centro vuelve a su celda. (4,5) queda a (−32,144) del origen.
