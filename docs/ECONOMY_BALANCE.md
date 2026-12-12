# ECONOMY_BALANCE (v0.4, provisional)

Valores en `data/economy.json`.

## Inicio y niveles
- 1.500 monedas y 20 gemas.
- Experiencia por nivel: 100, 250, 450, 700 (nivel 5 ≈ 2 h), después 1.000, 1.400, 1.900…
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
