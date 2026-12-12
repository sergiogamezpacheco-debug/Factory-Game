# SORT FACTORY · Propuesta v0.3

Estado: **propuesta para aprobar**. No hay nada implementado de este documento. Sustituye en parte a FACTORY_PROPOSAL.md (tipos de fábrica y desbloqueos).

---

## 1. Tres fábricas en el nivel 1

El jugador puede construir las tres desde el principio. Cada una juega distinto, así que la primera decisión ya es estratégica.

### 1.1 Atributos

| Atributo | Qué significa en el juego |
|---|---|
| **Rotación** | Frecuencia y tamaño de los pedidos. Alta = muchos pedidos pequeños; baja = pocos y grandes |
| **Velocidad de proceso** | Segundos por unidad en cada puesto (lo juegues tú o un trabajador) |
| **Demanda base** | Cuántos clientes NPC piden ese tipo de producto |
| **Estacionalidad** | Cuánto sube o baja la demanda según la época del año |
| **Margen** | Diferencia entre coste de materia prima y precio de venta |
| **Caducidad** | Tiempo que el producto aguanta en almacén antes de perder valor |
| **Volumen** | Espacio que ocupa cada unidad en el almacén |

### 1.2 Comparativa

| | Alimentación | Golosinas | Juguetería |
|---|---|---|---|
| Coste de construcción | 500 | 700 | 900 |
| Rotación | **Alta**: pedidos cada pocos minutos, 6-12 ud | Media: pedidos frecuentes, 10-20 ud | **Baja**: pocos pedidos, 15-40 ud |
| Velocidad de proceso | **Rápida** (1 ud / 6 s) | Media (1 ud / 9 s: cocción y enfriado) | **Lenta** (1 ud / 14 s: montaje) |
| Demanda base | Alta y estable | Media | Baja fuera de temporada |
| Estacionalidad | Suave (±20 %) | Fuerte en fechas concretas | **Muy fuerte** (Navidad ×3) |
| Margen por unidad | Bajo (~30 %) | Medio (~55 %) | Alto (~90 %) |
| Caducidad | Corta (pierde valor tras 2 h de juego) | Larga (8 h) | No caduca |
| Volumen en almacén | Normal | Pequeño | **Grande** (ocupa doble) |
| Perfil de jugador | Constante, juega a menudo | Equilibrado | Paciente, planifica para las temporadas |

**Productos básicos (infraestructura nivel 1)**

- **Alimentación:** fruta, leche, galletas y aceite.
- **Golosinas:** caramelos, gominolas, piruletas y chicles.
- **Juguetería:** pelotas, peluches, bloques de construcción y coches de juguete.

### 1.3 Temporadas

**Propuesta:** usar el **calendario real**. Así las fechas coinciden con lo que vive el jugador y facilitan eventos y notificaciones. Además hay un mini ciclo semanal: los fines de semana suben golosinas y juguetería.

| Época | Alimentación | Golosinas | Juguetería |
|---|---|---|---|
| Enero (Reyes, hasta el 6) | ×1,0 | ×1,6 | **×3,0** |
| Enero-febrero (cuesta de enero) | ×1,1 | ×0,8 | ×0,5 |
| Carnaval | ×1,0 | ×1,5 | ×1,2 |
| Semana Santa | ×1,1 | ×1,8 (huevos de chocolate) | ×1,0 |
| Abril-mayo (Día del Niño, comuniones) | ×1,0 | ×1,3 | ×1,6 |
| Verano | ×1,2 (fruta y bebidas) | ×1,3 | ×0,8 |
| Vuelta al cole (septiembre) | ×1,2 | ×1,1 | ×0,9 |
| Halloween | ×1,0 | **×2,5** | ×1,2 |
| Black Friday | ×1,0 | ×1,0 | ×1,8 |
| Navidad (desde el 1 de diciembre) | ×1,2 | ×1,6 | **×3,0** |

En pantalla aparecerá un **indicador de temporada**: un icono con el multiplicador actual y una previsión de las dos próximas semanas para planificar.

**Fórmula de demanda (protección contra abusos)**

> Pedidos NPC = demanda base × temporada × (1 − saturación)

La **saturación** sube cuando vendes mucho del mismo producto y baja con el tiempo. Inundar el mercado baja los precios, como pide el GDD, y nunca existe una fuente infinita de dinero.

### 1.4 Cadenas futuras entre estas fábricas

- **Golosinas** compra azúcar y leche a Alimentación (al jugador o a NPC).
- **Juguetería** usará plásticos (Química, nivel 10) y pilas (Electrónica).
- Esto prepara el mercado entre jugadores sin hacerlo obligatorio.

---

## 2. Progresión de niveles

### 2.1 Llegar al nivel 5 rápido

| Nivel | Experiencia necesaria | Tiempo de juego aproximado | Qué se abre |
|---|---|---|---|
| 1 → 2 | 100 | 10-15 min | Muelle de carga y 2ª fábrica permitida |
| 2 → 3 | 250 | 20-30 min | Oficina comercial (contratos con proveedores) |
| 3 → 4 | 450 | 30-40 min | Taller de cartón y envases; 3ª fábrica permitida |
| 4 → 5 | 700 | 40-50 min | **Segunda tanda de fábricas** |

El nivel 5 llega en unas 2 horas de juego. A partir de ahí los niveles se espacian más.

### 2.2 Desbloqueos escalonados

| Nivel | Fábricas | Infraestructuras |
|---|---|---|
| 1 | Alimentación, Golosinas, Juguetería | Carretera, almacén pequeño, decoración básica |
| 2 | — | Muelle de carga (lotes más grandes) |
| 3 | — | Oficina comercial |
| 4 | — | Taller de cartón y envases |
| **5** | **Limpieza e higiene, Papelería, Textil** | Planta de reciclaje básica |
| 8 | — | Centro logístico propio (tu flota de camiones) |
| 10 | Química y plásticos | Laboratorio de I+D (mejoras de calidad) |
| 12 | — | Central de energía solar (reduce costes) |
| 15 | Metalurgia | Terminal de mercancías por tren (envíos grandes y baratos) |
| 20 | Electrónica | Almacén automatizado |
| 25 | Automoción y juguetes electrónicos | Puerto seco |
| 30 | Alta tecnología | Sede central (bonificaciones globales) |

**Número de fábricas permitidas:** 1 en nivel 1, 2 en nivel 2, 3 en nivel 4, 5 en nivel 5, y +1 cada 5 niveles.

---

## 3. Puzles que simulan el trabajo real de cada sección

Cada partida dura 1-2 minutos y termina al completar la tarea del puesto. Da de 1 a 3 estrellas: las estrellas mejoran la **calidad** del lote (más precio de venta), no solo las monedas. Los errores tienen consecuencia (unidades dañadas o devueltas). Un trabajador hace la misma tarea solo, al 60-70 % del rendimiento de una partida de 3 estrellas.

### 3.1 Recepción · «Control de entrada»
**Trabajo real:** descargar el camión y comprobar el albarán.
- El camión llega con cajas mezcladas en una cinta.
- Arrastras cada caja a su zona del suelo (por producto).
- Comparas cada caja con el albarán: si está **abollada, mojada, caducada o no viene en el albarán**, la tocas para rechazarla.
- Rechazar bien = no pagas esa caja al proveedor. Aceptar una caja mala = baja la calidad del lote.
- **Con el nivel de la infraestructura:** más proveedores mezclados, fechas de caducidad que leer y cajas grandes que necesitan transpaleta (mantener pulsado).

### 3.2 Producción · distinta en cada fábrica
**Alimentación · «Línea de envasado»**
- Las botellas y briks pasan por la cinta. Mantienes pulsado para llenar y sueltas justo en la marca: poco = rechazo, mucho = derrame.
- Después tocas para poner el tapón y deslizas para etiquetar.
- Ritmo rápido, muy satisfactorio (se ajusta a la rotación alta).

**Golosinas · «Cocina de caramelo»**
- Sigues la receta: arrastras los ingredientes a la olla en orden (azúcar, glucosa, color, sabor).
- Mantienes la aguja de temperatura en la zona verde girando el mando.
- Viertes la mezcla en los moldes del color pedido sin desbordar.

**Juguetería · «Banco de montaje»**
- Aparece el plano del juguete: arrastras las piezas a la plantilla en orden (chasis, ruedas, carrocería, pegatinas).
- Una pieza mal orientada se gira con dos dedos.
- Al final: control de calidad tirando de las piezas para ver si están bien sujetas.
- Proceso lento, pocas unidades por partida y de mucho valor (se ajusta al perfil de la fábrica).

### 3.3 Clasificación · «Desviadores de cinta» (nivel 3 de la infraestructura)
**Trabajo real:** una cinta clasificadora con compuertas.
- Los productos llegan por una cinta continua que se ramifica.
- Tocas las compuertas para desviar cada producto a su línea antes de que pase.
- Los defectuosos van al carril de rechazo. La velocidad sube poco a poco.
- **Sustituye al estilo Candy Crush actual**, que se puede guardar como minijuego de evento o desaparecer.

### 3.4 Almacén · «Ubicar palés»
**Trabajo real:** colocar mercancía en estanterías.
- Llegan palés de distintos tamaños y los colocas en los huecos de la estantería, como un Tetris de lado.
- Reglas reales: lo pesado abajo y **FIFO** (lo que caduca antes, delante).
- Ocupar bien el espacio da más capacidad. Juguetería ocupa el doble, lo que cambia el reto.

### 3.5 Empaquetado · «Encajar en caja»
**Trabajo real:** preparar el paquete del pedido.
- Eliges el tamaño de caja (una caja grande para poco producto penaliza).
- Encajas los productos, con giro, dejando el mínimo hueco (como la captura que te pasé).
- Relleno para los frágiles, cinta deslizando el dedo y etiqueta del cliente.

### 3.6 Expedición · «Cargar el camión»
**Trabajo real:** carga por rutas.
- Colocas las cajas en el remolque visto desde arriba.
- Reglas: **lo de la última parada al fondo**, lo frágil arriba y el peso equilibrado (un indicador se inclina si cargas un lado).
- Cargar bien reduce las unidades dañadas en el envío, así que se combina con la eficacia de la empresa de logística.

### 3.7 Reciclaje · «Triaje en cinta» (nivel 5 del jugador)
**Trabajo real:** separar residuos en la cinta de triaje.
- Los residuos pasan por la cinta y los arrastras al contenedor correcto antes de que caigan al final.
- Remate: prensa compactadora tocando en el momento justo para hacer balas.

### 3.8 Ventajas de este enfoque
- Cada sección se reconoce por su gesto: llenar, cocinar, montar, encajar o desviar.
- Lo aprendido tiene sentido industrial y conecta con la economía: calidad, daños y coste.
- Muchas piezas se reutilizan: la cinta, el arrastre a zonas y el encaje en rejilla sirven para varios puzles.

---

## 4. Mapa abierto con construcción libre

### 4.1 Terreno
- Mapa grande en rejilla (casillas de 2 × 2 m), sin parcelas predefinidas.
- Empiezas con una **zona comprada**; el resto del terreno se compra por bloques con monedas.
- Elementos naturales: árboles y rocas que se pueden **despejar** pagando, un río y desniveles (no construibles).
- La carretera principal cruza el mapa. Las fábricas necesitan **conexión por carretera** para que lleguen los camiones; si no la tienen, se avisa con un icono.

### 4.2 Colocación desde el catálogo
1. Abres el catálogo (pestañas Fábricas, Logística, Servicios y Decoración) con las bloqueadas en gris y su nivel.
2. Al elegir un edificio aparece su **silueta transparente** siguiendo el dedo:
   - **Verde:** se puede colocar.
   - **Roja:** no se puede (choca con otro edificio, fuera de tu terreno, río o desnivel).
   - **Amarilla:** se puede, pero sin acceso por carretera.
3. Botones flotantes: **girar 90°**, **confirmar** y **cancelar**.
4. Al confirmar se cobra y aparece una animación de obra (andamios unos segundos, acelerable con anuncio o gemas).
5. Más adelante: **mover** edificios (gratis) y **guardar** en inventario.

### 4.3 Cámara
- **Arrastrar con un dedo:** desplazarse por el mapa, con límites e inercia.
- **Pellizcar:** acercar y alejar, con tres niveles cómodos: vista general, barrio y detalle.
- **Doble toque** sobre un edificio: centrar y acercar.
- Opcional: botón para girar la vista 90°.
- **Rendimiento en gama baja:** al alejar se ocultan trabajadores y detalles pequeños y se usan modelos simplificados.

---

## 5. Interior de la fábrica

### 5.1 Más rico visualmente
- Nave con muros, columnas, ventanales, iluminación de focos y suelo con marcas amarillas por sección.
- Atrezo por sección: transpaletas, palés, estanterías, carteles colgantes con el nombre de la sección, extintores, taquillas y una pizarra de pedidos.
- Máquinas propias de cada fábrica: envasadora (Alimentación), cazos y moldes (Golosinas) y bancos de montaje (Juguetería).
- Cinta que recorre las secciones con los productos en movimiento cuando hay actividad.
- La nave **crece visualmente** con cada nivel de infraestructura.

### 5.2 Sin trabajadores al principio
- La fábrica nueva está vacía. Los puestos aparecen marcados con una silueta discontinua y el texto **«Contratar»**.
- Mientras no contrates, solo produces jugando tú los puestos.
- **Agencia de empleo:** muestra 3 candidatos que se renuevan cada cierto tiempo, cada uno con:
  - **Velocidad** (unidades por minuto).
  - **Precisión** (menos defectos y más calidad).
  - **Sueldo** por minuto.
  - **Especialidad** (por ejemplo «montador»: +20 % en Juguetería).
- Los trabajadores ganan experiencia y suben de nivel. Se ven trabajando con animaciones sencillas: llevar cajas, accionar máquinas y saludar al terminar.

### 5.3 Niveles de infraestructura de cada fábrica
| Nivel | Puestos | Secciones | Productos | Otros |
|---|---|---|---|---|
| **1** | **1 por sección** | Recepción, Producción, Empaquetado, Expedición | 4 básicos | Capacidad 50 ud |
| 2 | +1 en Producción | + Almacén | +2 intermedios | Capacidad 100 |
| 3 | +1 en todas | + Clasificación y control de calidad | — | Cinta rápida |
| 4 | +1 en Producción | — | +2 premium | Etiquetadora (+precio) |
| 5 | 3 por sección | + Reciclaje interno | — | Máquina automática en una sección |

**Productos que se desbloquean**
- **Alimentación:** nivel 2 conservas y zumos; nivel 4 congelados y lácteos premium.
- **Golosinas:** nivel 2 chocolatinas y regaliz; nivel 4 bombones y huevos de Pascua.
- **Juguetería:** nivel 2 muñecas y puzles; nivel 4 maquetas y juegos de mesa.

**Coste de mejora:** 500 / 1.000 / 2.000 / 4.000 × factor de fábrica (Alimentación ×1, Golosinas ×1,3, Juguetería ×1,6).

---

## 6. Plan de desarrollo propuesto

| Versión | Contenido |
|---|---|
| **v0.3** | Mapa abierto con cámara (arrastrar y pellizcar), catálogo con silueta verde/roja, las 3 fábricas con sus atributos, temporadas y saturación |
| v0.4 | Interior nuevo con secciones, puestos vacíos, agencia de empleo y trabajadores con atributos |
| v0.5 | Puzles de Producción de las 3 fábricas (envasado, cocina y montaje) |
| v0.6 | Recepción, Empaquetado y Expedición |
| v0.7 | Niveles de infraestructura 1-5 y productos desbloqueables |
| v0.8 | Almacén, Clasificación por desviadores y Reciclaje |

Cada versión llega con APK y capturas para probar.

---

## 7. Decisiones tomadas (12/12/2026)
1. Temporadas con el **calendario real**.
2. El puzle tipo Candy Crush **se guarda en el código pero queda fuera** del juego.
3. Mapa: una **zona mediana disponible** y las demás zonas grandes bloqueadas.
4. **Primero se validan los minijuegos** de las secciones de **Alimentación** (Recepción, Envasado, Empaquetado y Expedición). Están en el APK v0.3, en la pestaña «Minijuegos».
5. Alimentación, Golosinas y Juguetería son **fábricas independientes**, cada una con sus propias secciones.
