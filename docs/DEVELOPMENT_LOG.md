# DEVELOPMENT_LOG

## 2026-12-08 — Fase 1 (borrador, NO verificada)

Estado: en pausa. El diseño se va a decidir sobre capturas y bocetos antes de fijarlo.

### Hecho
- Godot 4.7.2, renderizador Compatibility, 720x1280.
- Lógica (`scripts/logic`) separada de la vista (`scripts/view`, `ui`); datos en `data/`.
- 38 modelos GLB generados con `tools/generate_models.py`.
- Nivel 1 por colores, selección táctil, aciertos y errores, movimientos, victoria, derrota y reinicio.
- GitHub Actions: pruebas, capturas (rama `ci-resultados`) y exportación de APK.

### Pruebas
- Lógica: 13 correctas, 0 fallos.
- Táctil (eventos simulados): 9 correctas, 1 fallo.
- Sin probar en un móvil real.

### Pendiente
- [ ] La estantería tapa la cinta (objetivos a 55 px; el mínimo exigido es 80).
- [ ] APK: no se generó porque la exportación espera a que pasen las pruebas.
- [ ] Revisar trabajador (se ve desde arriba), tamaño de cajas y colores demasiado saturados.
- [ ] ART_STYLE_GUIDE, TECHNICAL_ARCHITECTURE, ROADMAP, ECONOMY_BALANCE, BACKEND_SCHEMA (tras aprobar el diseño).

## 2026-12-11 — Capturas de diseño (rama diseno-capturas)
- 59 modelos low-poly v2 (`tools/models_v2.py`) y escenas estáticas en `mockups/` renderizadas en Godot 4.7.2.
- Pantallas: clasificación, reciclaje, empaquetado, fábrica y puestos de una zona.
- Son maquetas para decidir el diseño; todavía no son jugables.

## 2026-12-12 — v0.2 jugable: mapa, fábrica de alimentación y puzle de clasificación
- Mapa vacío con parcelas; construir Alimentación; elegir proveedor y logística con atributos.
- Fábrica con recepción, 3 puestos (jugar o contratar trabajador), almacén y expedición.
- Puzle de clasificación tipo tres en raya: deslizar o tocar, cascadas, bomba al juntar 4, pista y mezclar, 20 movimientos, 2 minutos.
- Pedidos de clientes NPC con envío, eficacia de logística y pago al llegar.
- Guardado local (`user://sortfactory_save.json`) con versión y producción sin conexión (máx. 2 h).
- Lógica en `scripts/logic` (Catalog, Company, MatchBoard, PuzzleSession); vista en `scripts/game`.
- Pruebas: economía (24 correctas) y recorrido completo con toques simulados (11 correctas).
- Pendiente: sonido, tutorial, mejoras de fábrica, otras secciones y probar en móvil real.

## 2026-12-12 — v0.3: minijuegos de las secciones de Alimentación (validación)
- Decisiones: calendario real para temporadas; el puzle tipo Candy Crush queda en el código pero fuera del juego; mapa con zona mediana libre y zonas grandes bloqueadas; validar primero los minijuegos de Alimentación.
- Productos de Alimentación ahora envasados: zumo, leche, agua y aceite.
- Minijuegos nuevos (lógica en `scripts/logic`, vista en `scripts/game`):
  - Recepción · Control de entrada (`ReceptionCheck`, `ReceptionScreen`).
  - Producción · Línea de envasado (`FillingLine`, `FillingScreen`): es el puesto real de la fábrica.
  - Empaquetado · Preparar pedido (`PackingBox`, `PackingScreen`).
  - Expedición · Cargar el camión (`TruckLoad`, `LoadingScreen`).
- Pantalla «Minijuegos» (pestaña inferior) para practicarlos sin afectar a la economía.
- Fábrica a nivel 1: un puesto por sección.
- Pruebas: `test_minigames` (16), `test_lab` (juega los 4 con toques simulados), `test_game` (11).
- Pendiente: integrar Recepción, Empaquetado y Expedición en la cadena económica; sonido; probar en móvil real.

## 2026-12-12 — v0.4: mapa abierto, 3 fábricas, temporadas y cadena de secciones
- Mapa de 48×48 casillas: zona mediana libre (20×20), cuatro zonas grandes bloqueadas (niveles 8, 12, 15 y 20) y carretera principal.
- Cámara: arrastrar para moverse y pellizcar para acercar o alejar.
- Catálogo con pestañas (Fábricas, Infraestructura, Decoración). Silueta verde (se puede), amarilla (sin carretera) o roja (no se puede); girar, confirmar y cancelar. Carreteras con conexión a la principal.
- Nivel 1: Alimentación, Golosinas y Juguetería con atributos propios (rotación, velocidad, demanda y margen) y proveedores distintos. Segunda tanda en el nivel 5. Infraestructuras escalonadas.
- Temporadas por calendario real (`Seasons`) y saturación de mercado.
- Varias fábricas por empresa (`Company` v2, partida guardada v2: las partidas antiguas empiezan de cero).
- Interior: 4 secciones encadenadas (Recepción → Producción → Empaquetado → Expedición), 1 puesto por sección en nivel 1, sin trabajadores al empezar, agencia con 3 candidatos (velocidad, precisión y sueldo) y mejora de fábrica.
- Los minijuegos de Recepción, Empaquetado y Expedición funcionan con cualquier tipo de fábrica; Producción jugable solo en Alimentación (en Golosinas y Juguetería, de momento con trabajador).
- El puzle tres en raya se ha movido a `legacy/` (fuera del juego).
- Pruebas: economía (27), minijuegos (16), recorrido completo (17) y los 4 minijuegos jugados.

## 2026-12-12 — v0.4.1: edificios propios e interior nuevo
- Cada fábrica tiene un edificio reconocible: Alimentación (nave blanca y roja con silos y botella gigante), Golosinas (nave rosa con techo redondo, torres de caramelo y piruletas), Juguetería (nave azul con franjas arcoíris, almenas de bloques, torre de bloques y peluche gigante).
- El catálogo y la ficha del mapa muestran el dibujo del edificio (`Kit.thumb_build`).
- Cámara reutilizable `OrthoRig` (mapa e interior): arrastrar y pellizcar.
- Interior nuevo: nave con muelles de carga y camiones, red de cintas en U (recepción → producción → empaquetado → expedición) con productos circulando solo en las secciones con trabajador, máquinas propias de cada tipo de fábrica, oficina acristalada, estanterías, rótulos colgantes, carretilla en ruta y fichas compactas.

## 2026-12-13 — v0.5: cadena de montaje completa, carretera automática, interior orientado
### Hecho
- **Iconos nítidos:** la interfaz ya no renderiza miniaturas 3D en el móvil (salían como ruido en GLES3 con fondo transparente). `tools/render_icons.tscn` genera `assets/icons/m_*.png` (modelos) y `b_*.png` (edificios) con mipmaps; `Kit.thumb` y `MapScreen.picture` los cargan.
- **Carretera automática:** `Company.placement_info` calcula el tramo más corto (BFS) hasta la red y lo construye con la fábrica (`ok_camino`, vista previa en el mapa con el coste). Botón **CONECTAR CARRETERA** en edificios sin acceso (`connect_road`).
- **Interior orientado:** `Company.road_side` detecta por qué lado llega la carretera; la nave (`root`) se gira para que los muelles miren a ella, con la carretera y los camiones fuera. Las paredes que miran a la cámara se dibujan bajas.
- **Interior vivo:** cajas por revisar junto al muelle (rotas/empapadas), mercancía revisada apilada en palés, productos terminados en palés, cajas abiertas en empaquetado, palés precintados en expedición. Trabajadores que van y vienen cargando cajas cuando su sección tiene material; si no, esperan.
- **Producción de Golosinas y Juguetería:** `CraftScreen` (cocer y verter, amasar y cortar, inflar y sellar, rellenar y coser, inyectar y desmoldar, atornillar y encajar).
- **Cadena de montaje:** `Company.play_block` / `work_block` explican por qué una sección no puede jugar o trabajar; se muestra en la ventana de la sección.
- **Recepción:** cámara algo más cerca, cajas rotas y empapadas muy visibles (`box_broken`, `box_soaked`), ficha fija bajo la escena (ya no tapa los palés), multa por aceptar cajas dañadas o caducadas, tasas de daño y caducidad por proveedor (`damage_rate`, `expired_rate`), los juguetes no caducan.
- **MINIJUEGOS:** pestañas por fábrica (Alimentación, Golosinas, Juguetería).
- Propuesta de río, mar y puerto en `docs/PROPUESTA_PUERTO.md`.

### Pruebas
- Lógica, economía y minijuegos (headless): 0 fallos.
- Juego completo (xvfb): 0 fallos. Laboratorio: ver CI.

## 2026-12-13 — v0.6: río, mar y puerto
Decisiones del usuario: mapa C (río con desembocadura), puerto en nivel 10 alcanzable relativamente rápido, exportación al contratar el barco, barcos desbloqueados al mejorar el puerto, primeros minijuegos Atraque y Grúa.
### Hecho
- **Mapa:** río por el norte (x 30–31), desembocadura en la esquina noreste del terreno (x 30–37, y 16–19) y mar al este. Agua animada, playa, boyas, faro y velero. El agua no se edifica; la carretera sobre el agua es un **puente** (60). Las partidas antiguas con edificios sobre el agua los mueven a tierra (`relocate_off_water`).
- **Curva de experiencia:** nivel 10 con 5.850 exp (antes 11.500).
- **Puerto** (nivel 10, 8.000, 5×3, uno solo): un lado largo debe tocar el agua y será el muelle; el modelo se orienta solo. `Harbor` (lógica pura): contrato de barco, ciclo viaje → esperando atraque → amarrado → zarpa, tasa por escala, penalización del ferry grande por escala larga, importación por barco (más barata, llega con el siguiente barco, a la Recepción de cada fábrica), pedidos de exportación (pagan ×1,4–1,6 y salen en barco, sin saturar el mercado), trabajadores amarrador y gruista.
- **Barcos:** pequeño (nivel 1, 20 cajas), ferry (nivel 2, 60) y ferry grande (nivel 3, 150).
- **Minijuegos:** `DockingScreen` (Atraque: corriente lateral, babor/estribor, frenar, velocidad de contacto, atraque marcado y dos amarras) y `CraneScreen` (Grúa: carro y balanceo, enganchar alineado y soltar en la fila del color de cada fábrica o en el barco). Lógica en `DockingSim` y `CraneJob`.
- **Pantalla del puerto** (`PortScreen`): muelle girado como en el mapa, grúa animada, barco esperando o amarrado, patio de exportación, puestos, barcos y mejoras.
- **Fábricas:** botón IMPORTAR (BARCO) en Recepción, pedidos de exportación marcados y botón PUERTO en Pedidos. MINIJUEGOS con pestaña Puerto.
- Modelos nuevos: barco pequeño, ferry, ferry grande, contenedores de 6 colores, bolardo, boya, faro y velero.
### Pruebas
- Economía (incluye puerto completo, guardado y migración): 0 fallos. Minijuegos (DockingSim y CraneJob): 0 fallos.
- `tests/test_port.tscn` (xvfb, nuevo en CI): construir en la orilla, contratar, importar, exportar, atracar, amarrar y descargar con toques simulados: 0 fallos.

## 2026-12-13 — v0.6.1: vertido en molde rediseñado y Ajustes
- **Golosinas · vertido** (`DepositTray`, `CraftScreen`): el molde de 6 huecos avanza bajo una boquilla fija; se mantiene VERTER mientras un hueco pasa debajo y se suelta al llegar al verde. Chorro visible, hueco bajo la boquilla resaltado en amarillo, barras «MOLDE» con la franja verde de cada hueco, ✔/✖ al salir cada hueco, derrame visible si se vierte entre huecos y desmoldado con las golosinas en sus huecos. Aplica a caramelos, gominolas y piruletas (con palo); el chicle sigue con amasar y cortar. Cámara más cerca.
- **Ajustes** (botón de engranaje en la barra superior): «Desbloquear todo» (sin límite de nivel, de fábricas ni de zonas del mapa; barcos sin mejorar el puerto; se guarda en la partida) y «+50.000 monedas» para pruebas.
- Fábricas aún no jugables (limpieza, textil…) aparecen como «próximamente» en el catálogo.

## 2026-12-13 — v0.6.2: río como canal industrial (propuesta B elegida)
- El agua del mapa va 0,42 por debajo del suelo (terreno en una sola malla con colores por vértice, sin losas que la tapen) y continúa más allá del borde del mapa.
- Canal y dársena: muros de hormigón, bordillo con línea amarilla, bolardos cada dos tramos y farolas cada cinco. Esclusa decorativa con dos pares de compuertas y caseta en el canal norte, y barcaza amarrada.
- Mar: escollera de rocas en la orilla (MultiMesh, una sola llamada de dibujo) y escollera en la boca de la dársena con el faro y boyas de entrada.
- Puentes con pilares hasta el agua, muro de muelle en el puerto, barco del puerto a la altura del agua.
- Atraque, Grúa y puerto con agua de canal y orillas de hormigón (Atraque).
- Maqueta de las tres propuestas en `mockups/rivers.tscn`.

## 2026-12-14 — v0.6.3: salir de los minijuegos y bordes del mapa
- **Minijuegos:** botón ✖ arriba a la izquierda; pausa el reloj y pregunta «¿Salir del minijuego?» (SEGUIR / SALIR). Salir no aplica nada de la partida a medias (en la grúa, los contenedores ya movidos quedan movidos).
- **Botón atrás de Android** (`quit_on_go_back=false`, `App.back()`): en un minijuego pregunta (otra vez atrás = seguir; al terminar, vuelve); con una ventana abierta, la cierra; en fábrica, puerto o MINIJUEGOS, vuelve al mapa; en el mapa cancela la colocación o pregunta «¿Salir de Sort Factory?».
- **Bordes del mapa:** el terreno se dibuja 60 casillas más allá del borde (por tramos, una malla), con bosque alrededor, carretera, canal y mar que continúan; la cámara sigue parando donde antes (zoom máximo 64). Los árboles del mapa van en MultiMesh (una llamada de dibujo por malla).

## 2026-12-14 — v0.6.4: Golosinas solo con vertido en molde
- A petición del usuario se quita la cocción (termómetro) de la producción de Golosinas: el molde entra directo por la cinta y solo hay que mantener VERTER con las barras MOLDE y su franja verde. Vale para los cuatro productos (también el chicle). La olla queda de decoración con vapor.

## 2026-12-14 — v0.6.5: cocción + vertido en todas las golosinas y cadena con producción parcial
- Corrección de la v0.6.4: vuelve la cocción. Lo que el usuario quería quitar era el vertido antiguo (boquilla que se balanceaba), que seguía saliendo con el chicle. Ahora las cuatro golosinas van siempre cocción → vertido en molde con barras MOLDE. Eliminado el código del molde antiguo.
- Cada molde gasta hasta 6 unidades de mercancía y da una golosina por hueco bien lleno; el producto de cada molde es el que más falta en los pedidos (`Company.needed_kind`).
- Salir de un minijuego de producción con ✖ guarda lo ya fabricado (`apply_production`, sin recompensa).
- **Envío parcial** (`partial_take`, `split_partial`): si ningún pedido se puede completar pero hay al menos 4 productos útiles, Empaquetado separa esa parte como pedido propio («ENVÍO PARCIAL») que se empaqueta, se envía y se cobra; el resto queda abierto. Vale para jugador y trabajadores, en todas las fábricas (no en exportación).

## 2026-12-15 — v0.7: mar al sur, descanso de trabajadores, música y sonidos
- **Mapa:** el mar ocupa la parte inferior (filas 34–47 y la esquina sureste) y toca el borde del terreno: el puerto va en primera línea, con muelle de hormigón frente al polígono y escollera de rocas en el resto de la costa. Sin dársena. El canal baja por el este (x 34–35) con esclusa, barcaza y puente en la carretera principal; escollera con faro junto a su desembocadura. Se quita la zona sur bloqueada. `Company.is_sea`, `relocate_port_to_shore` (los puertos de partidas antiguas se mueven a la costa con su carretera).
- **Fábrica:** zona de descanso delante de la oficina (cajas, máquina de bebidas, fuente). Los trabajadores sin trabajo caminan allí: uno se sienta (`worker_sit`) y el resto charla en corrillo (`worker_talk`, bocadillos «· · ·»); con material vuelven andando a su puesto.
- **Audio** (`autoload/sfx.gd`, `tools/make_audio.py`): 3 pistas sintetizadas en bucle (Kalimba lo-fi, Piano suave, Marimba alegre) y 11 efectos; Ajustes con pista o sin música y efectos sí/no (`user://ajustes.cfg`). Sonidos en botones, tarjetas, construir, aciertos/fallos/perfecto, estrellas, nivel, monedas, avisos y vertido continuo.
- Propuestas de mapa, sonido y hoja de ruta: `claude/PROPUESTAS_v0.7.md` (proyecto).

## 2026-12-16 — v0.8: mapa vivo, tutorial, vibración y música C
- **Mapa vivo** (`scripts/game/map_life.gd`, `MapLife`):
  - camiones que entran y salen por la carretera hasta la puerta de cada fábrica (BFS sobre la red de carreteras) y tráfico de paso;
  - chimenea en cada fábrica con **humo solo cuando la cadena está activa** (`chain_active`: alguna sección con trabajador y algo que hacer);
  - obra al construir (andamio, grúa que gira, polvo; el edificio sube con rebote y confeti; `Company.last_built`);
  - zonas bloqueadas con carácter y cartel «SE VENDE · Nivel N»: polígono químico al oeste (depósitos, tuberías, chimenea), zona tecnológica al este (placas solares, antenas con luz roja, oficina de cristal), estación de tren al norte con un tren que va y viene;
  - corros de flores, ciudad al fondo con ventanas encendidas de noche, gaviotas, dos barcas de pesca, barco del puerto entrando y saliendo por el mar durante el viaje;
  - **día y noche con el reloj del móvil** (día, atardecer 19–21 h / 6:30–8 h, noche): cielo, luz y ambiente; de noche se encienden farolas del muelle, faro y ventanas.
- **Colocar:** el fantasma empieza en el sitio libre más cercano al centro de la pantalla.
- **Tutorial** (`autoload/tutor.gd`): 11 pasos con bocadillo y marco amarillo que señala el botón; avanza solo con lo que hace el jugador (catálogo → Alimentación → construir → proveedor y logística → entrar → recepción → producción → empaquetado → expedición → contratar). Botón SALTAR; «Repetir tutorial» en Ajustes. Partidas antiguas con fábricas lo dan por hecho. No aparece en los tests automáticos (salvo `SF_TUTORIAL=1`).
- **Vibración** solo con el móvil en silencio o en vibración (`Sfx.ringer_mode` vía `AndroidRuntime` → `AudioManager.getRingerMode`), en aciertos y fallos; desactivable en Ajustes.
- **Música:** por defecto la pista C (Marimba alegre).
- Corregido un `add_child` duplicado en el vertido de golosinas.

## 2026-12-20 — v0.9: niveles con aspecto, averías, misiones y logros, iconos y sonidos
- **Niveles de fábrica 1-6** (`scripts/logic/plant.gd`, `Plant`), al estilo del ayuntamiento de Clash of Clans:
  - Cada sección tiene su propio nivel, que no puede superar el de la fábrica. Para subir la fábrica hacen falta todas las secciones a su nivel, nivel de empresa y pedidos enviados.
  - Las mejoras llevan obra con tiempo (0 / 10 / 30 / 60 / 120 min). Durante la obra la fábrica trabaja al 50 %, se ve un andamio en el mapa y se puede acelerar con gemas.
  - Cada nivel de sección suma un 12 % de velocidad y más puestos.
  - Aspecto en el mapa (`Build.factory_tiered`): Taller (Nv 1-2), Fábrica (3-4), Industria (5) y Automatizada (6).
  - **Automatización:** una sección a nivel 6 lleva un robot que trabaja solo, gasta electricidad y deja un único puesto de persona (los demás trabajadores se recolocan). Sin equipo de mantenimiento, los robots se desgastan el doble.
- **Averías** (desde el nivel 4 de empresa):
  - El desgaste sube al trabajar. A partir del 80 % hay riesgo de avería: leve (sección al 50 %), media (sección parada) o grave (parada y se pierde un 10 % de la mercancía).
  - Se reparan con el minijuego de tornillos (`RepairGame`) o con un técnico, que cuesta monedas y tarda un rato.
  - Prevención: revisión de cada sección y mecánico por fábrica, que repara solo y reduce el desgaste a la mitad.
  - Avisos: humo negro en la chimenea, baliza roja dentro de la fábrica, sonido y doble vibración.
- **Misiones y logros** (`scripts/logic/goals.gd`, `Goals`), con botón de trofeo y punto rojo en la barra superior:
  - 3 misiones diarias por fecha, con objetivo según tu nivel; completar las 3 da +5 gemas.
  - Cadena semanal de 5 pasos con temática que rota (dulce, logística, crecimiento).
  - 12 logros con bronce, plata y oro (dos de ellos secretos).
  - Contadores guardados en `Company.stats`.
- **Iconos sobre las fábricas en el mapa:** burbujas que flotan con avería, obra (cuenta atrás), listo para enviar, mercancía esperando, sin trabajador, mejora disponible o fábrica parada. Al tocar una, se abre la ventana que lo resuelve.
- **Sonidos** (`tools/make_sfx2.py`), 22 nuevos:
  - Interfaz: ventanas y giro al colocar.
  - Mapa: claxon de los camiones, sirena del barco, ambiente de día con pájaros y de noche con grillos.
  - Fábrica: zumbido de la cinta.
  - Minijuegos: un sonido propio en cada uno y combo de aciertos.
  - Progreso y averías: caja registradora al cobrar, logro, misión, chispazo de avería y reparación.
  - Los efectos varían de tono ±3 %.
- **Mapa:**
  - Se ve igual con y sin «Desbloquear todo»; desbloquear solo permite construir.
  - Los decorados de las zonas bloquean la construcción (`map.props`).
  - Camiones a una escala común (2,4 u).
- **Estudio del mapa:** `docs/PROPUESTA_MAPA.md` y la maqueta `mockups/map_study.tscn` (3 propuestas, vacías y completas). Lámina de niveles: `mockups/factory_tiers.tscn`.

## 2026-12-20 — v0.10: mapa C «Distritos con plaza central»
- **Mapa nuevo y fijo** (`data/economy.json` → `map`):
  - Autovía al norte, plaza con rotonda (oficina central y feria de proveedores) y cuatro avenidas a cinco zonas:
    - Alimentario (Nv 1).
    - Plaza y avenidas (Nv 1).
    - Verde (Nv 8).
    - Logístico (Nv 10: mercado, centro logístico, terminal de tren y muelle del puerto).
    - Industrial (Nv 15).
  - Mar desde la fila 41, con muelle, bolardos, rompeolas y faro.
- **Construcción por parcelas** (`Company.plot*`, `placement_info`, `place`):
  - 31 parcelas: grandes 5×4 para fábricas, pequeñas 5×3 para almacenes y oficinas, y parcelas propias para el centro logístico, la terminal de tren y el puerto.
  - Se acaban las carreteras a mano, los puentes y el «sin carretera»: toda parcela da a una calle y su lado de entrada orienta el interior de la fábrica.
  - Nuevos estados: `fuera`, `zona`, `no_cabe` y `ocupado`.
- **Mapa pregenerado y guardado en git:**
  - `MapScenery` construye el escenario fijo (`scripts/game/map_scenery.gd`, `SiteArt`).
  - `tools/bake_map.tscn` lo fusiona con `MeshBaker` en `assets/maps/mapa.scn`: de 4.083 nodos a 266 y de unas 2.300 a 38 llamadas de dibujo. El juego solo carga esa escena.
  - Hay que volver a hornear cada vez que cambie el mapa.
- **En el mapa:**
  - Las parcelas libres se iluminan en verde al construir; tocar una parcela libre muestra lo que cabe en ella.
  - Los distritos cerrados llevan un velo gris y un cartel con su nivel.
  - Los camiones van por las calles reales hasta la entrada de cada fábrica, circulando por la derecha.
  - Un tren de mercancías llega a la terminal; el barco entra y sale del muelle.
  - De día y de noche, se encienden las ventanas de la ciudad del fondo.
- **Migración:** las partidas anteriores (`map_v` < 3) llevan sus edificios a parcelas compatibles, primero en los distritos abiertos, y el puerto al muelle. Las carreteras, árboles y setos desaparecen. Al entrar sale un aviso.

## 2026-12-20 — v0.11: residuos y planta de reciclaje
- **Residuos** (`scripts/logic/recycle.gd`, `Recycle`), desde el nivel 3 de empresa:
  - Cada sección deja residuos en el contenedor de su fábrica (40 unidades). Cada fábrica tiene su mezcla: alimentación deja orgánico, vidrio y plástico; juguetería, plástico, metal y algo de electrónico.
  - La cabecera de la fábrica muestra el contenedor.
  - Sin planta, al llenarse pasa la recogida municipal, que cobra 1 moneda por unidad.
- **Planta de reciclaje** (`reciclaje`, una por empresa, en parcela grande; pensada para el Distrito Verde):
  - Cada 10 s los camiones traen los residuos a su almacén (100 a 400 unidades según nivel).
  - Pantalla `RecycleScreen`: nave con cinta, contenedores y balas recuperadas; botones CLASIFICAR, VENDER, MEJORAR y CLASIFICADOR (trabajador que clasifica solo).
  - Niveles 1-5 según el documento maestro:
    1. Cartón, plástico y orgánico.
    2. Se añaden vidrio y metal.
    3. Clasificación por calidad (+20 % de precio).
    4. Residuos electrónicos.
    5. Tratamiento avanzado (+45 % de precio).
- **Minijuego «Triaje en cinta»** (`RecycleSortScreen`):
  - Los residuos avanzan por la cinta y hay que arrastrarlos a su contenedor; lo que la planta aún no trata va a RESTO.
  - Si un residuo llega al final, se escapa. Cada 10 aciertos la prensa hace una bala (+5 s).
  - También está en MINIJUEGOS → Otros.
- **Misiones y logros:** misión diaria «Recicla N residuos», cadena «Semana verde» y logro «Verde de verdad».
- **Propuesta de 10 niveles de fábrica:** `docs/PROPUESTA_NIVELES_10.md`, dibujo en `scripts/game/factory_levels.gd` y lámina en `mockups/factory_levels10.tscn`. Todavía no está activa en el juego.

## 2026-12-21 — v0.15: parcelas grandes, tráfico real, niveles con temática, patio y puerto seco
Decisiones del usuario: lo que añade cada nivel depende de la fábrica y su temática; parcelas más grandes; tráfico según la producción; el tren pasa de largo hasta montar la terminal en un descampado; la planta absorbe la basura de las fábricas y a nivel 5 compra residuos externos; sin planta se paga la retirada; ficha estilo Clash of Clans con icono de información; la mercancía llega cuando llega el camión; las instalaciones del patio dependen de la actividad de cada fábrica.
- **Mapa** (`data/economy.json` → `map`, versión 4): 19 parcelas; las 11 de fábrica y la de reciclaje miden 8×6. Vía única que cruza el mapa con paso a nivel y barreras. Las partidas antiguas se recolocan; lo que no cabe, y los almacenes, muelles, oficinas y talleres sueltos, se devuelve en monedas.
- **Tráfico** (`Company.trips`, `MapLife`): cada vehículo es una compra, un pedido, una recogida de residuos, una obra o un reparto del puerto o del tren. Furgoneta, camión o tráiler según el nivel. Los coches de ambiente solo van por la autovía. Máximo 12 vehículos.
- **Compras:** la mercancía viaja en `transit` y entra en Recepción a los 20 s (14 s desde el puerto o la terminal). Almacén con capacidad (120 unidades de base): lleno, no deja comprar.
- **Niveles 1-10** (`Perks`, datos en `themes`): nombre, aspecto y efecto propios de Alimentación, Golosinas y Juguetería. Robots en el nivel 10. Lo que estaba automatizado (nivel 6) pasa al 10.
- **Patio** (`annexes`): 4 instalaciones de 3 niveles por fábrica, distintas según su actividad, visibles en la parcela.
- **Residuos** (`Recycle`): un solo tipo por fábrica, con su precio de retirada; en la planta se abre en materiales. A nivel 5, 3 ofertas diarias de fábricas externas.
- **Terminal** (`Railway`, `RailScreen`, `RailArt`): 5 niveles, del apeadero al puerto seco automatizado; compras a granel, pedidos nacionales e internacionales, 5 mejoras sueltas y 4 puestos. Minijuegos: cambio de agujas, grúa pórtico, carga de vagones y aduana.
- **Ficha de edificio** (`MapScreen._open_building`): barras de datos, ENTRAR, MEJORAR e icono «i».
- **CI:** las ramas `dev/**` pasan las pruebas, regeneran mapa e iconos y publican en `ci-dev`; solo `main` publica la APK.
### Pendiente
- Los productos de los niveles 2 y 4 son gamas que pagan más; aún no tienen modelo propio.
- Residuos y mercancía entre jugadores: necesita Cloud Functions.

## 2026-12-22 — v0.16: productos nuevos, ficha por nivel, barco → tren y traslados
- **Productos:** cada fábrica de Alimentación, Golosinas y Juguetería tiene 8 (4 básicos, 2 al nivel 2 y 2 al nivel 4), con modelo propio (`p_*` en `tools/models_v2.py`). Salen en pedidos, almacén, mejora y los minijuegos de Recepción, Producción y Empaquetado. Las partidas de 4 productos se amplían solas.
- **Producción:** el minijuego fabrica primero lo que falta para los pedidos, en las tres fábricas.
- **Ficha:** dibuja el edificio como está en el mapa (nivel y patio); se pinta una vez (`MapScreen.picture_of`).
- **Barco → tren** (`Harbor`, `Railway`): con la terminal a nivel 3, cada barco trae contenedores verdes de otras empresas. La grúa los pasa a la fila «Al tren», un camión los lleva a la terminal y se cobran cuando el tren los entrega. Se puede parar en Puerto → Grúa.
- **Traslados** (`Transfer`): mercancía revisada o productos entre fábricas propias de la misma actividad, en camión y con coste. Desde Expedición → LLEVAR A OTRA FÁBRICA.
### Pendiente
- Comercio, residuos y trabajo entre jugadores: necesita el plan Blaze y Cloud Functions.

## 2026-12-23 — v0.17: empaquetado completo y un minijuego por producto nuevo
- **Pedidos grandes:** nueva caja de 4×4 y `PackingBox.plan`, que reparte el pedido en varias cajas (máximo 16 piezas por caja). A partir de 32 unidades cada pieza vale 2 o más. El tiempo de la partida depende de las piezas y las cajas.
- **Cierre de la caja:** llenar → plegar solapas (primero las cortas) → cinta por la junta → etiqueta. `ParcelLabel` da tres etiquetas y solo una coincide en cliente, destino, trato (normal, frágil o frío: campo `care` del producto) y número de caja.
- **Producción:** `SpecialJob` (lógica) y `SpecialScreen` (pantalla) con seis mecánicas: templar/presión, girar, soltar centrado, dos capas, copiar la ficha y encajar piezas. El campo `game` de cada producto en `data/economy.json` dice cuál usa. Los básicos siguen en su línea.
- En la ventana de Producción se elige qué fabricar tocando el producto; ENTRAR hace lo que más falta para los pedidos.
- **Medidor** (`MinigameScreen.draw_meter`): el nivel, la franja verde y la marca comparten carril.
- «JUGAR» pasa a «ENTRAR» en fábrica, puerto y terminal. En MINIJUEGOS (práctica) sigue JUGAR.
- Prueba nueva `tests/test_make.tscn`. `mockups/look_study.tscn` genera las imágenes del estudio visual.

## 2026-12-23 — v0.18: cara nueva, fichas redondas y prima por rapidez
Decisiones del usuario: hacer la v0.18 como en las imágenes del estudio, prima por rapidez sin castigo y fichas redondas.
- **Luz** (`Kit.world`, `MapLife`): la suma de luces ya no quema los claros; tarde cálida con sombras azuladas y verdes más apagados.
- **Mapa:** parcelas libres con hierba, matas, valla y cartel «SE VENDE · desde N» (N = lo más barato que cabe y está desbloqueado, sin decoración). Setos al fondo de las ocupadas y farolas que se encienden de noche. Todo horneado: `solar_AxB.scn` y `seto_8.scn` salen de `tools/bake_map.tscn`.
- **Rótulos del mapa:** etiquetas de interfaz (`MapScreen.tags`), ocultas con zoom > 46 salvo las de distrito cerrado. «CATÁLOGO» pasa a «CONSTRUIR».
- **Fábrica:** suelo gris azulado, color por sección, sombras de contacto (`Kit.shadow`), explanada con aparcamiento, seto y árboles. Fichas redondas: icono, anillo, número, plantilla y qué se puede hacer (`_chip_data`).
- **Minijuegos:** cámara más cerca, fondo propio por fábrica (`MinigameScreen.backdrop`), rebote de la pieza, sacudida y confeti cada 3 aciertos.
- **Ventanas** (`Kit.modal`): icono en el título, ✖ arriba y cierre tocando fuera; las de fin y salida no se cierran así. Letra mínima 18 (`Kit.MIN_TEXT`). Con una ventana abierta, los avisos salen abajo.
- **Prima por rapidez** (`rush` en `data/economy.json`): +20 % si el pedido por carretera sale antes de su hora (240 s + 10 s por unidad). Llegar tarde no quita nada. No se aplica a barco ni tren.

## 2026-12-24 — v0.18.1: dentro y fuera se ve lo mismo, y moldes con forma
Petición del usuario: la fábrica por dentro no coincidía con el mapa (hora, furgonetas) y los moldes no tenían la forma del producto.
- **Un solo polígono** (`scripts/game/map_world.gd`): el mapa y el interior de la fábrica usan el mismo decorado (`MapWorld`). Por dentro se ve a escala ×3 alrededor de la nave: tu patio con sus instalaciones, la calle, los vecinos, los vehículos y las farolas.
- **Hora:** la luz sale de `MapLife.daylight` en las dos pantallas y también en puerto, terminal y reciclaje (`MapLife.follow_clock`). De noche se encienden los focos de la nave.
- **Vehículos:** se quitan los camiones fijos (los dos muelles de dentro y los que traía el dibujo del edificio). Solo hay camión si hay un viaje, y es el mismo en las dos vistas; ahora entra al patio y para un rato (`DWELL`) antes de irse.
- **Coches aparcados:** uno por trabajador contratado, hasta 3 (2 desde el nivel 9), iguales dentro y fuera.
- **Moldes** (`scripts/game/molds.gd`): caramelo envuelto, osito, piruleta con palo y chicle; los bloques se inyectan en un molde con su silueta; pelota, peluche y coche llevan base a medida; la botella que se llena tiene el perfil del modelo final.
- Prueba nueva `tests/test_world.tscn`. Imágenes del estudio del puesto ACABADO en `mockups/finish_study.tscn` (no está en el juego).

## 2026-12-24 — v0.19: puesto ACABADO
El usuario aprueba el estudio del 24-12 («mételo todo»): frotar con el dedo, opcional, +15 % y desde el nivel 3 de la fábrica.
- **Sección nueva** `acabado` entre Producción y Empaquetado. `Company.SECTIONS` tiene cinco; `Company.CHAIN`, las cuatro obligatorias: Acabado no cuenta para subir la fábrica ni avisa en el mapa si está sin trabajador.
- **Datos** (`finish` en `data/economy.json`): nivel, extra, piezas por partida, unidades por pieza, tiempo y coberturas de cada actividad.
- **Unidades con acabado:** `f["finished"]` cuenta, por producto, cuántas de las fabricadas lo llevan. Al empaquetar salen primero; el pedido guarda cuántas (`o["finished"]`) y `order_value` suma el extra (también en barco y tren). En los traslados entre fábricas viajan antes las que no lo tienen.
- **Minijuego** (`scripts/logic/finish_job.gd`, `scripts/game/finish_screen.gd`): rebozar golosinas, pintar juguetes o alisar etiquetas. La pieza sale de `Molds.shape`, ahora con silueta para los 24 productos.
- **Como las demás secciones:** trabajadores, mejoras, desgaste, averías y robot en el nivel 10.
- **Partidas antiguas:** `Plant.ensure` añade la sección (nivel 1) y el contador.
- Pruebas: `tests/test_finish.tscn` y casos nuevos en `test_economy` y `test_minigames`.

## 2026-12-25 — v0.20: pedidos con decisiones y cafetería
Petición del usuario: hacer los pedidos con decisiones, una cafetería con minijuegos típicos y más propuestas para que parezca un juego profesional.
- **PEDIDOS** (`scripts/game/orders_screen.gd`): pantalla con todas las fábricas y filtros Por hacer, Listos y En ruta. Barra «tienes / hace falta» por producto y botón al siguiente paso (`Company.order_step`). Rechazar (`reject_order`) deja el hueco; el siguiente tarda al menos `orders.reject_wait` segundos. Camiones con barra de viaje. La ventana de pedidos de dentro de la fábrica desaparece.
- **Cafetería** (`scripts/logic/cafe.gd`, `scripts/game/cafe_screen.gd`, `cafe_art.gd`, datos `cafe`): una por partida, en parcela pequeña, 5 niveles. Los clientes hacen cola con el tiempo según la valoración; los atienden el jugador o los camareros. Especial del día +30 %. Ingredientes 60 % más baratos con Alimentación o Golosinas.
- **Turno en la barra** (`scripts/logic/cafe_shift.gd`, `cafe_shift_screen.gd`, `cafe_icon.gd`): comandas dibujadas, paciencia y propinas. Rosquillas (glaseado, topping y espolvorear), café por capas, bebidas con hielo y limón, batidos y granizados de dos sabores. También en MINIJUEGOS.
- **Modelos nuevos** (`tools/models_v2.py`): seis clientes (de pie, sentados y celebrando), dos camareros, rosquilla, taza, refresco y granizado. `python3 tools/models_v2.py <prefijo>` genera solo esos.
- **Común a todas las pantallas:** cortinilla al cambiar, contador de monedas animado con monedas que vuelan, números rojos en FÁBRICA (averías) y PEDIDOS (listos para empaquetar o cargar) y resumen «Mientras no estabas» tras 5 minutos fuera.
- Prueba nueva `tests/test_cafe.tscn` y casos en `test_economy`.

## 2026-12-25 — v0.21: flores, temporadas y gente
El usuario elige sobre las 29 propuestas: aplica D5 a D8, K1, K6, L1, L2, L3, L5 y L7, pide una fábrica de flores e imágenes de D1, D2, D3, D4, K7, L4 y L6 (`mockups/pro_study.tscn`, no están en el juego).
- **Fábrica de flores** (`floristeria`, nivel 3): de huerto a invernadero (nivel 3) y vivero (nivel 7), dibujada en `scripts/game/flower_art.gd`. Producción: regar y cuidar (`garden_screen.gd`) o hacer ramos (`bouquet_screen.gd`). Acabado: podar y pulverizar (`arrange_screen.gd`). Encargos de bodas, San Valentín y fiestas (`flower_events`).
- **Temporadas reales** (`season_decor.gd`): suelo, adornos, copos, pétalos u hojas según la fecha; lluvia por tramos de tres horas; gente y perros por las aceras. San Valentín pasa a ser temporada (1-14 de febrero).
- **Eventos cortos** (`scripts/logic/events.gd`, datos `events`): Navidad → Juguetería, Halloween → Golosinas, San Valentín, comuniones y bodas → Flores… Los empieza el jugador, 15-25 minutos, uno cada 8 horas.
- **Trabajadores** (`scripts/logic/staff.gd`): especialidad, experiencia (5 niveles) y sueldo calculado con sus atributos. Jefe de línea = plan de producción; comprador = compra automática; turno de noche = más horas sin jugar. Sin jugar: 2 h + 0,5 h por empleado + 2 h por turno de noche, máximo 8 h.
- **Clientes fieles y reputación** (`scripts/logic/loyalty.gd`): puntos por entregar a tiempo y sin roturas; llegar tarde no resta. Pestaña Reputación en Misiones y logros: sube el precio y abre distritos antes.
- **Récords, medallas y reto del día** (`scripts/logic/records.gd`) en MINIJUEGOS.
- **Opciones** (`autoload/options.gd`): calidad automática, baja, media o alta; texto grande, letras en los colores, modo zurdo y contador de fotogramas. Música según el sitio y murmullo en la cafetería.
- Pruebas nuevas: `tests/test_flowers.tscn` y `tests/test_people.tscn`, y casos en `test_economy`.
- **Toques perdidos:** `Screen` ya no redibuja mientras hay un dedo en la pantalla; antes, un cambio a mitad del toque lo anulaba.

## 2026-12-25 — v0.22: gente, portada, tiendas, cuentas y pase
El usuario aprueba las imágenes de D1, D2, D3, D4, K7, L4 y L6 (25-12, 13:14).
- **Personajes** (`scripts/logic/story.gd`, datos `cast` y `story`): Carmen, Paco, Noa, Don Julio, Lola y Nico; 15 misiones encadenadas que se aceptan y se cobran hablando con ellos. Botones, diálogos, obras y estrenos del mapa en `scripts/game/town_desk.gd`; galería en `people_screen.gd`. Los avisos llevan el retrato de quien los da.
- **Portada** (`splash.gd`): polígono vivo, logo, personajes, adornos de la temporada y barra que carga modelos de verdad. Logo de arranque en `assets/boot.png`.
- **Obras a la vista:** andamio con operarios y grúa, ficha con «TERMINAR YA» y estreno con el antes y el después (`Company.premieres`).
- **Un solo estilo** en puerto, terminal, reciclaje y tiendas: `Screen.head_card`, `round_chip` y `foot_card`.
- **Panadería** (nivel 4) y **food truck** (nivel 10): datos `shops`, misma lógica que la cafetería (`cafe.gd` admite varios negocios con `b["cafe"]["shop"]`), parcela pequeña, uno de cada. Minijuegos: `bakery_job.gd` / `bakery_shift_screen.gd` (plegar al ritmo y horno) y `grill_job.gd` / `grill_shift_screen.gd` (plancha y montaje). Dibujos en `street_art.gd`.
- **Mi empresa** (`scripts/logic/books.gd`, `company_screen.gd`): cuentas de las últimas 8 horas por negocio, unidades por minuto de cada puesto y cuál frena. Las obras y los fichajes se apuntan aparte.
- **Pase de temporada gratis** (`scripts/logic/pass.gd`, datos `season_pass`): 20 pasos de 100 puntos por fecha real; monedas, gemas, tres adornos para la plaza y uno para los camiones. Los adornos no dan ventaja.
- En las pruebas no salen solos la portada, los diálogos ni los estrenos (`App.in_test`; `SF_SPLASH=1` y `SF_STORY=1` los activan). Prueba nueva `tests/test_town.tscn`.

## 2026-12-27 — v0.23: gente que anda, a escala, y cartel de obra legible
Lo pide el usuario tras probar la v0.22.
- **Andar de verdad:** `assets/shaders/folk.gdshader` mueve piernas y brazos según la zona de cada vértice (sin esqueleto, una sola llamada de dibujo por persona) y `ui/gait.gd` mide el desplazamiento para ajustar la zancada. Se pone solo en `Kit.m3` a personas, trabajadores, personajes y perro. Los trabajadores paran en cada extremo para coger o dejar la caja.
- **Escala:** `Kit.FOLK` (0,52) para la gente del mapa y sus mesas de terraza; trabajadores del interior a 0,88.
- **Obras:** cartel con tiempo y barra de tamaño fijo en pantalla (`MapLife._work_sign`).

## 2026-12-27 — v0.24: mapa sin barras, una sola mejora, cobrar tocando, nómina semanal y banco central
Decisiones del usuario (27-12, 18:18): mapa opción A, sin mejoras por sección, cobrar tocando el edificio, sueldos y gastos al cerrar la semana, y banco central con préstamos.
- **Mapa**: arriba solo tu empresa (retrato), monedas, gemas y pagos de la semana; a la izquierda MISIONES (historia, pase, reto y misiones en un libro) y EVENTO; abajo PEDIDOS y CONSTRUIR. En las demás pantallas, MAPA abajo a la izquierda. Desaparecen la barra de cinco pestañas, el trofeo y la rueda (AJUSTES está en TU EMPRESA).
- **Tocar un edificio**: siempre INFO · MEJORAR · EQUIPO · ENTRAR (`scripts/game/biz.gd`, ventanas iguales para todos).
- **Avisos**: solo tres (moneda, «!» y obra).
- **Una mejora por edificio**: el nivel de la fábrica sube secciones, puestos y patio (`Plant._sync`); el coste incluye lo que antes costaban las cuatro secciones. Las partidas antiguas se igualan al cargar.
- **Caja del edificio** (`till`): ventas de fábricas, tiendas, puerto y terminal. Se cobra tocando; con la caja llena, los empleados dejan de enviar y servir.
- **Nómina** (`scripts/logic/payroll.gd`): cada empleado acumula sueldo mientras trabaja, con un máximo de 20 h por semana; se paga el domingo a medianoche con la luz de los robots, los residuos y el banco. Fichar cuesta 60 de alta y el 8 % de una semana. Si no llega, quedan atrasos y se trabaja al 50 %.
- **Banco central** (`scripts/logic/bank.gd`, `bank_screen.gd`), en la plaza: solvencia de 0 a 100 (ventas, valor de la empresa, deuda y pagos al día), interés del 1,5 al 6 % semanal, 2, 4 u 8 cuotas iguales, dos préstamos como mucho, recargo del 10 % por cuota sin pagar y devolución anticipada sin comisión.
- Modo pruebas: botón «CERRAR LA SEMANA AHORA» en Ajustes.
- Tutorial: paso nuevo para cobrar tocando la fábrica.

## 2026-12-28 — v0.25: las siete fábricas que faltaban, con 14 minijuegos
Decisiones del usuario (27-12, 23:32): terminar todas las fábricas; cambiar el vuelo de prueba del dron por una placa con el hueco transparente de cada pieza; no quiere una ciudad sino un barrio (enfoque sin decidir).
- **Fábricas:** Limpieza, Papelería y Textil (nivel 5), Química (8), Metalurgia (11), Electrónica (14) y Alta tecnología (17). En las láminas eran 10, 15, 20 y 30; con la experiencia actual el nivel 30 no se alcanzaba. Hasta 11 fábricas (nivel 23).
- **Cada una:** 8 productos con modelo propio (56 en total, `tools/models_v2.py`), 3 proveedores, 10 niveles con su temática, 4 instalaciones de patio, residuo, clientes y temporada propios.
- **Minijuegos** (`scripts/game/work/`, base `work_screen.gd`, reglas en `scripts/logic/work_job.gd`, tabla en `trades.gd`): mezcla, troquel, imprenta, guillotina, costura, patrones, reactor, soplado, colada, forja, circuito, soldadura, montaje y placa de piezas.
- **Placa de piezas:** ocho aparatos (dron, móvil, robot de limpieza, placa solar, reloj, gafas, patinete y robot). Las piezas se arrastran a su hueco y se giran con un toque.
- **Cadenas:** tener la fábrica anterior baja la mercancía un 20 % (hasta el 40 % con dos).
- **Edificios** (`trade_art.gd`): seña en el tejado, añadidos por nivel, máquinas del interior y puesto de acabado.
- La caja de los edificios crece con el precio de lo que venden.
- Forja: el margen del golpe pasa de 0,23 a 0,30 s (con pocos fotogramas era demasiado corto).
- Pruebas: `tests/test_trades` juega los 14 minijuegos y la cadena completa con toques reales.

## 2026-12-28 — v0.26: el barrio
Decisión del usuario (28-12): barrio pequeño encima de la autovía, en el mismo mapa.
- **Mapa:** filas negativas (y de -16 a -1) para no mover nada de lo existente. Seis solares de casas (`map.homes`), cinco parcelas `barrio`, solar `AYTO`, plaza y dos calles unidas a la autovía. La cámara llega hasta `map.north`.
- **Reglas** (`scripts/logic/hood.gd`, datos en `economy.json` → `hood`): el ayuntamiento (nivel 5) funda el barrio. Vecinos con comida, ropa, trabajo y luz; con el ánimo por encima del 50 % siguen llegando, y si no, no se va nadie. Cinco niveles de ayuntamiento, de 60 a 1.080 vecinos.
- **Lo que aporta:** hasta un 80 % más de clientes en las tiendas, pedidos hasta un 40 % más rápidos, un cuarto candidato con 150 vecinos y un contrato semanal que paga al cierre del domingo, en proporción a los días.
- **Tiendas nuevas:** supermercado (reponer, tirar lo caducado y dar el cambio: `stock_job.gd`) y tienda de ropa (repetir de memoria el conjunto de la foto: `dress_job.gd`). Usan las mismas reglas que la cafetería.
- **Central solar:** ya funciona. Da luz a 900 vecinos y quita la mitad de la luz de los robots. Va en el barrio.
- **Rendimiento:** casas horneadas en `assets/maps/casa_*.scn` y edificios del barrio fundidos en una malla. Mapa entero: 1.129 llamadas de dibujo en la v0.25 y 1.215 con el barrio al máximo; al abrir, igual que antes.
- Pruebas: `tests/test_hood` construye el barrio y juega los dos turnos con toques reales.

## 2026-12-28 — v0.27: escuela de oficios y parque de bomberos
El usuario da el visto bueno a seguir con las dos propuestas del barrio.
- **Escuela** (`school.gd`, nivel 8, 6.000): todos aprenden un 25-100 % más al trabajar. Cursos: 1, 2 o 3 a la vez; el empleado sigue en su puesto y sube un nivel. El curso se guarda en el empleado (`w["class"]`). Estudian también los de tiendas y reciclaje (sueldo +6 % por nivel); el mecánico no.
- **Práctica** (`machine_job.gd`, `machine_screen.gd`): repetir el orden de los mandos en cuatro series. Cada estrella acorta los cursos un 20 %, una vez por curso.
- **Bomberos** (`fire_house.gd`, nivel 10, 8.000): averías un 50 % más cortas (70 % en el nivel 3). El nivel 2 evita la mercancía estropeada y abarata el técnico.
- **Avisos** (`fire_job.gd`, `fire_screen.gd`): uno cada 45 minutos; paga 200 más una moneda por vecino y repara las averías que haya. Si no se atiende, espera.
- Los botones propios de cada edificio van en el sitio de ENTRAR: CURSOS y SALIR.
- Pruebas: `tests/test_services` lo recorre todo con toques reales.

## 2026-12-29 — v0.28: arreglos pedidos tras jugar en el móvil
- Food truck: el ticket usaba miniaturas 3D en vivo, que en el móvil salen en blanco. Ahora va con dibujos ya hechos y el nombre de cada capa, ▶ en la que toca, ✔ en las puestas, y el botón que toca late en la bandeja. Se han quitado las demás miniaturas en vivo (portada, pase, gente, estreno).
- INFO: dibujo de cada edificio en cada nivel (`n_*.png`, `tools/render_icons.gd`); también se ve dentro de la fábrica.
- Carretilla: recta, siempre de frente, gira parada en las puntas, con conductor; aparcada si no hay nadie en Expedición (`FactoryScreen.fork_pose`).
- Parpadeo: `FaceFix` separa las caras de distinto color que comparten plano (edificios, interior y mapa horneado); cámara con near/far ajustados; contenedores apilados sin solaparse; estantería y vitrina corregidas. Medido moviendo la cámara por su eje: el mapa pasa de unos 1.500-10.000 píxeles inestables por vista a 15-1.100 (buena parte es la gente andando).
- Mapa sin final a la vista: campo de 64 casillas alrededor, suelo y mar 160 m más allá, bosque lejano por trozos; coches y trenes nacen y mueren fuera de la vista. El límite para desplazarse no cambia.  Los árboles van por trozos: en la vista inicial se dibujan un 38 % menos de triángulos que en la v0.27.
- Barcos: se mueven en cada fotograma (antes, una vez por segundo), rectos y de proa, paralelos al muelle; los pesqueros van rectos y dan media vuelta.
- Reparto: se cobra al enviar (3 %, 7 % o 14 % del pedido, con mínimo de 4, 10 o 20). La buena suma +1 de confianza por entrega y la mejor +2. Sin monedas, se descuenta al cobrar el pedido.
- Proveedores: 40, 14 y 2 cajas malas de cada 100 (38 en los que no caducan); devuelven el 50, 75 y 100 % de cada caja mala. Alta única por fábrica: gratis, 10 % y 25 % del precio de la fábrica; reparto, gratis, 60 y 200.
- Botones de arriba: tocar monedas, gemas o nivel saca un bocadillo con la explicación; la ventana de pagos dice qué se paga.
- Vecinos: cada 9-17 s alguien que se ve en pantalla gruñe y enseña encima lo que falta en el barrio (naranja) o un antojo (azul); al tocarlo lo dice con palabras. Gruñidos en `tools/make_grunts.py`.
- Pruebas nuevas: `tests/test_fixes.tscn` y `_partners()` en economía. Sin probar en un móvil real.
