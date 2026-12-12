# Propuesta: tipos de fábrica, socios y mejoras

Estado: propuesta para aprobar. Solo **Alimentación** está implementada (v0.2).

## 1. Cómo empieza el jugador
1. Mapa vacío con parcelas. Solo la primera está libre; el resto se abre por nivel (4, 7, 10, 14 y 18).
2. Construye la fábrica de **Alimentación** (600 monedas de 1.200 iniciales).
3. Elige **proveedor** y **empresa de logística**. Se pueden cambiar después en «Socios».
4. Recibe un primer lote gratis y juega su primer puesto.

## 2. Proveedores (mercancía sin clasificar)
| Atributo | Qué hace |
|---|---|
| Calidad | Multiplica el precio de venta (Normal x1,0 · Buena x1,2 · Excelente x1,5) |
| Precio | Coste por unidad |
| Estabilidad | Cuánto varía el precio de un lote a otro |
| Fiabilidad | Probabilidad de que el lote llegue completo (solo se paga lo que llega) |

Más adelante: contratos de precio fijo, descuento por volumen, reputación con el proveedor y eventos (mala cosecha, subida de precios).

## 3. Logística (envío de pedidos)
| Atributo | Qué hace |
|---|---|
| Rapidez | Tiempo hasta que el cliente paga |
| Eficacia | Probabilidad de que cada unidad llegue intacta; las dañadas no se cobran |
| Tarifa | Coste fijo por envío |

Más adelante: envíos simultáneos según muelles, seguros de carga y eventos (huelga, retrasos).

## 4. Tipos de fábrica
Cada fábrica tiene 4 productos (los 4 contenedores de su puzle), su propio puzle, sus residuos y una mecánica propia.

| Nivel | Fábrica | Coste | Productos | Puzle de la sección | Mecánica propia |
|---|---|---|---|---|---|
| 1 | Alimentación | 600 | Fruta, leche, galletas, aceite | Clasificar (tres en raya hacia contenedores) | Margen bajo; más adelante, frescura (pierde valor si espera) |
| 4 | Limpieza e higiene | 2.500 | Detergente, jabón, papel, lejía | Llenar envases por colores (verter) | Mucha demanda, margen bajo |
| 7 | Textil | 6.000 | Camisetas, pantalones, toallas, hilo | Ordenar por tallas en perchas | Demanda por temporadas |
| 10 | Química y plásticos | 12.000 | Envases, bolsas, pintura, resina | Mezclar colores hasta el tono del pedido | Fabrica envases para otras fábricas; muchos residuos |
| 14 | Metalurgia | 25.000 | Acero, cobre, tornillería, chapa | Fundición con cintas móviles y bloqueos | Puede comprar chatarra a la planta de reciclaje |
| 18 | Electrónica | 50.000 | Chips, cables, placas, baterías | Conectar circuitos sin cruzar cables | Necesita cobre y plástico (propios o del mercado) |
| 25 | Alta tecnología | 120.000 | Móviles, robots, drones, paneles solares | Ensamblar piezas en orden | Mayor margen y pedidos grandes |

**Cadenas entre fábricas:** Química → envases para Alimentación y Limpieza (bajan coste o suben calidad). Metalurgia + Química → Electrónica → Alta tecnología. El reciclaje alimenta a Metalurgia y Química. Así cada jugador puede especializarse y comerciar.

## 5. Mejoras de cada fábrica
| Mejora | Niveles | Efecto |
|---|---|---|
| Ampliación de nave | 3 → 6 puestos | Más puestos por sección |
| Nivel de puesto | 1-5 | Trabajador más rápido; en el puzle, +movimientos o +tiempo |
| Cinta rápida | 1-3 | +20 % velocidad de trabajadores por nivel |
| Clasificadora óptica | 1 | Los trabajadores mejoran la calidad |
| Etiquetadora | 1-3 | +5 % precio de venta por nivel |
| Envasadora | 1 | Desbloquea la sección de Empaquetado |
| Control de calidad | 1-2 | Menos unidades dañadas al enviar |
| Almacén | 1-5 | Capacidad 100 → 1.000 unidades |
| Muelles de recepción | 1-3 | Lotes mayores con descuento por volumen |
| Muelles de expedición | 1-4 | Envíos simultáneos |
| Oficina de compras | 1-3 | Contratos de precio fijo; menos variación |
| Formación de personal | 1-3 | Trabajadores más rápidos y con menos sueldo relativo |
| Turno de noche | 1-3 | Producción sin conexión de 2 h a 8 h |
| Decoración (gemas) | — | Solo estética: pintura, logotipo y uniformes |

Costes orientativos del GDD: 250 / 500 / 1.000 / 2.000 / 4.000 monedas, multiplicados por el nivel de la fábrica.

## 6. Secciones dentro de una fábrica
Recepción → Clasificación → Almacén → Empaquetado → Expedición, y la Planta de reciclaje aparte. Cada sección tiene puestos que juegas tú (1-2 min) o cubres con trabajadores. En v0.2 solo está jugable Clasificación.
