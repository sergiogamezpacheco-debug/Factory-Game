# SORT FACTORY — Propuesta: fábricas hasta el nivel 10 (20-12-2026)

Imágenes: `Niveles 1-10 Alimentacion.jpg` y `Nivel 10 tres fabricas.jpg`. Se generan con `mockups/factory_levels10.tscn`; el código del dibujo está en `scripts/game/factory_levels.gd`.

El nivel máximo pasa de 6 a 10, y la automatización con robots se va al último nivel. Cada nivel añade algo que se ve en el mapa, como el ayuntamiento de Clash of Clans. Las reglas de ahora no cambian:
- ninguna sección puede superar el nivel de la fábrica;
- para subir la fábrica hacen falta todas las secciones a su nivel;
- cada mejora lleva una obra con tiempo, que se puede acelerar con gemas.

| Nv | Aspecto | Qué desbloquea | Coste* | Obra | Requisitos |
|---|---|---|---|---|---|
| 1 | Taller de chapa en solar de tierra | 1 puesto por sección | — | — | — |
| 2 | Taller ampliado: cobertizo, solera, carretilla, cartel con luces | 2.º puesto en Producción | 2.000 | al momento | — |
| 3 | Fábrica: nave con su seña (botella, piruleta, bloques) | 2.º puesto en todas las secciones | 6.000 | 10 min | empresa Nv 3 |
| 4 | 2.º muelle, franja pintada, rejillas en el tejado | 3.er puesto en Producción; +1 pedido por camión | 12.000 | 30 min | empresa Nv 5 · 20 pedidos |
| 5 | Planta acristalada, gran cartel, bandera | +1 pedido a la vez; 3.er puesto en todas | 22.000 | 1 h | empresa Nv 7 · 40 pedidos |
| 6 | Silos con cinta elevada | Almacén +50 % | 35.000 | 2 h | empresa Nv 9 · 60 pedidos |
| 7 | Torre de oficinas y aparcamiento | +2 pedidos a la vez; clientes fieles | 55.000 | 3 h | empresa Nv 12 · 100 pedidos |
| 8 | Fábrica verde: placas solares, cubierta vegetal, cargador eléctrico | Luz −30 %, residuos −20 %, bonus verde | 80.000 | 4 h | empresa Nv 15 · 150 pedidos · planta de reciclaje |
| 9 | Buque insignia: escultura gigante del producto y fachada LED | Productos premium (+15 % de precio); contratos con multinacionales en la feria | 120.000 | 6 h | empresa Nv 18 · 220 pedidos |
| 10 | Automatizada: robots, subestación, furgoneta de mantenimiento y sin operarios fuera | Secciones a Nv 10 con robot | 180.000 | 8 h | empresa Nv 21 · 300 pedidos |

\* El coste se multiplica por el factor de cada fábrica (Juguetería cuesta más que Alimentación).

**Secciones:** cada nivel suma un 8 % de velocidad y cada sección sube hasta el 10.

**Robots (Nv 10):**
- Una sección a nivel 10 lleva un robot de velocidad ×1,6 y se queda con un solo puesto de persona; el resto se recoloca.
- Gasta 3 monedas por minuto de luz, o 2 con el nivel 8.
- Sin mecánico, se estropea el doble.

**Partidas actuales:**
- Las fábricas de nivel 1 a 5 se quedan igual.
- Las que ya estén automatizadas (nivel 6 de ahora) pasan al nivel 10, porque ya pagaron la automatización.

Estado: **aprobado e implementado en la v0.15** (21-12-2026). El detalle por fábrica está en `data/economy.json` → `themes`.
