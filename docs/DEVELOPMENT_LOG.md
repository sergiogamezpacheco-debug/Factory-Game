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
