# ECONOMY_BALANCE (v0.6, provisional)

Valores en `data/economy.json`.

## Inicio y niveles
- 1.500 monedas y 20 gemas.
- Experiencia por nivel: 100, 250, 450, 700 (nivel 5 con 1.500), después 600, 700, 850, 1.000, 1.200 (nivel 10 con 5.850, para llegar al puerto relativamente rápido) y 3.000, 4.000, 5.000…
- Fábricas permitidas: 1 en nivel 1, 2 en nivel 2, 3 en nivel 4, 5 en nivel 5, 6 en nivel 10.

## Fábricas de nivel 1
| | Alimentación | Golosinas | Juguetería |
|---|---|---|---|
| Coste | 500 | 700 | 900 |
| Segundos por unidad (trabajador) | 6 | 9 | 14 |
| Pedido nuevo cada | 35 s | 55 s | 120 s |
| Tamaño del pedido | 4-8 | 8-14 | 10-20 |
| Precio base por unidad | 5,6 | 7,2 | 18 |
| Coste por unidad (proveedor normal) | 4,0 | 4,0 | 9,0 |
| Mejora (factor) | ×1,0 | ×1,3 | ×1,6 |

- Temporadas: calendario real; los pedidos llegan antes (×multiplicador) y el precio sube un 30 % del multiplicador. Fin de semana ×1,15 en golosinas y juguetes.
- Saturación: cada envío suma unidades/150 (máx. 0,6) y baja un 3 % por minuto; reduce el precio hasta un 24 %.

## Cadena de una fábrica
- Lote: 10 cajas × 3 unidades. Las cajas defectuosas dependen de la fiabilidad del proveedor.
- Recepción: caja buena aceptada = +3 de mercancía; caja defectuosa rechazada = devolución.
- Producción: 1 de mercancía = 1 producto.
- Empaquetado: el pedido pasa a «preparado».
- Expedición: envía los preparados; cada estrella de la carga suma un 3 % de eficacia.
- Recompensa por minijuego: 10 + 10 por estrella de experiencia y 5 monedas por estrella.

## Trabajadores
- Contratación: 120 + hasta 120 según calidad. Sueldo: 1,5 + hasta 2 monedas/min.
- Velocidad ×0,7-1,35. Precisión 70-98 %.
- Ritmos base: Recepción 4 s por caja, Empaquetado 20 s por pedido, Expedición 12 s por envío.


## Puerto (v0.6)
- Puerto: nivel 10, 8.000 monedas, 5×3, uno solo, un lado largo tocando el agua. Mejoras: 6.000 (nivel 2) y 12.000 (nivel 3).
- Puentes: carretera sobre el agua, 60 por casilla.

| Barco | Puerto | Capacidad | Ciclo | Contrato | Escala | Importación | Exportación |
|---|---|---|---|---|---|---|---|
| Barco pequeño | 1 | 20 cajas | 2:30 | 1.500 | 30 | -20 % | ×1,4 |
| Ferry | 2 | 60 cajas | 5:00 | 5.000 | 80 | -30 % | ×1,5 |
| Ferry grande | 3 | 150 cajas | 8:00 | 12.000 | 150 | -40 % | ×1,6 (penalización de 250 si la escala dura más de 4 min) |

- Importación: lote de 10 cajas al precio del proveedor con descuento; +3 % de cajas dañadas; llega con el próximo barco a la Recepción de la fábrica.
- Exportación: cada 80 s por fábrica (máx. 2 abiertos), pedidos ×1,5 de tamaño y ×1,5 de experiencia; no saturan el mercado nacional.
- Atraque con golpe: +25 % de cajas dañadas en la importación de esa escala.
