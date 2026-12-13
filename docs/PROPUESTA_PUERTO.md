# SORT FACTORY · Propuesta: río, mar y puerto

Copia del documento del proyecto (claude/PROPUESTA_PUERTO.md).

**Decidido el 13/12/2026 e implementado en la v0.6:** mapa C (río con desembocadura); puerto en nivel 10, alcanzable relativamente rápido; la exportación empieza al construir el puerto y contratar el barco; al mejorar el puerto se desbloquean los barcos (pequeño → ferry → ferry grande); primeros minijuegos: Atraque y Grúa.

## 1. Opciones de mapa
- **A · Río interior:** cruza el polígono de norte a sur por la zona oeste. Obliga a hacer puentes; solo barcos pequeños.
- **B · Costa:** el borde sur del mapa es playa y mar. Puerto grande con los tres barcos desde el principio.
- **C · Río con desembocadura (recomendada):** el río baja por el norte y desemboca en el mar por el este. Primero un puerto fluvial pequeño; al comprar la zona este (nivel 12), el puerto marítimo grande.

Reglas: el agua no se edifica (rojo); el puerto solo es verde si un lado toca el agua (ese lado es el muelle); los puentes son carretera sobre el agua.

## 2. El puerto
- Infraestructura nueva (≈5×3), desbloqueo propuesto en nivel 6, mejoras 1→3.
- Funciona como una fábrica: secciones, puestos y trabajadores.
- Proveedores internacionales (más baratos, más variación y retraso) y materias de fábricas de alto nivel; más adelante, exportación.

| Barco | Nivel puerto | Capacidad | Llegadas | Coste/caja |
|---|---|---|---|---|
| Barco pequeño | 1 | 20 cajas | A demanda | Medio |
| Ferry | 2 | 60 cajas (contenedores) | Periódicas | Bajo |
| Ferry grande | 3 | 150 cajas, contenedores y camiones | Horario fijo | Muy bajo (penaliza si no se descarga a tiempo) |

Temporales que cierran el puerto unas horas; ferry especial de juguetes en Navidad.

## 3. Minijuegos (1–2 min)
1. **Atraque** (amarrador, barco pequeño): timón y máquina contra corriente y viento; tocar el muelle despacio y lanzar amarras a tiempo.
2. **Grúa de contenedores** (gruista, ferry): bajar el spreader cuando esté alineado pese al balanceo y dejar cada contenedor en su fila del patio.
3. **Patio de contenedores** (operario, ferry grande): ordenar pilas según orden de recogida; perecederos cerca de la salida.
4. **Aduana** (inspector): manifiesto contra contenedor, precintos rotos, peso, escáner; multa si pasa algo ilegal.

## 4. Decisiones pendientes
Mapa A/B/C · nivel del puerto · exportación desde el inicio o después · orden de los minijuegos (propuesta: Atraque y Grúa).
