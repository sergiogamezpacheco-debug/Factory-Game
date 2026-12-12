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
