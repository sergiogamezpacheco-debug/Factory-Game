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
