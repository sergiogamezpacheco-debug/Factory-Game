# SORT FACTORY — Estudio del mapa (20-12-2026)

**Decisión del usuario: propuesta C, implementada en la v0.10.** Se construye por parcelas, el mapa está pregenerado en `assets/maps/mapa.scn` y las partidas antiguas se migran solas.

Imágenes: `Mapa A.jpg`, `Mapa B.jpg` y `Mapa C.jpg`, cada una con plano, mapa vacío y mapa completo, y `Mapas vista de juego.jpg`, que muestra cómo se ve cada propuesta con el zoom del juego. Las maquetas se generan con `mockups/map_study.tscn`.

## 1. Diagnóstico del mapa actual

| Problema | Por qué pasa | Efecto |
|---|---|---|
| Escalas mezcladas | El camión decorativo está a escala 1 (6 u, tan largo como una fábrica) y los del tráfico a 0,3 (1,8 u). Cada pieza usa su propia escala. | Se ve de juguete «roto». |
| El mapa cambia con «Desbloquear todo» | Las zonas bloqueadas se dibujan distinto según el estado: árboles, props y el área abierta dependen de `unlock_all`. | Parece que las mejoras solo salen con el botón. |
| Colocación libre y carreteras automáticas | Cada jugador pone edificios donde quiere y la carretera se traza sola, sin orden. | Calles en zigzag, huecos raros y fábricas desalineadas. |
| Sin lógica de flujo | Los proveedores salen de un borde cualquiera, el puerto queda aislado, no hay tren y el canal no tiene función. | No se entiende de dónde llega ni adónde va la mercancía. |
| Todo se genera al abrir el mapa | Terreno, árboles, muelles, zonas y ciudad se crean pieza a pieza cada vez. | Gasto de CPU y carga lenta en gama baja. |
| Mucho césped vacío | 48×48 casillas con poca densidad. | Mapa «básico». |

## 2. Reglas comunes (valen para cualquier propuesta)

1. **Parcelas fijas.** Las fábricas se construyen en parcelas de 5×4 casillas que ya miran a una calle. Calles, tren y puerto vienen hechos. Se acaba el desorden y siempre queda bonito.
2. **Escala única** (1 casilla = 2 u):

   | Elemento | Tamaño |
   |---|---|
   | Calle | 2 casillas |
   | Autovía | 3 casillas |
   | Parcela de fábrica | 5×4 casillas |
   | Fábrica | 8×6 u |
   | Camión | 2,4 u |
   | Coche | 1,5 u |
   | Contenedor | 1,9 u |
   | Árbol | 1,9 u |
   | Persona | 0,9 u |

3. **El mapa no cambia según lo desbloqueado.** Siempre se ve entero. Las zonas cerradas muestran sus parcelas libres con candado y nivel; desbloquear solo permite construir.
4. **Flujo lógico de mercancía.** Los camiones de proveedores llegan por la autovía; el tren trae y lleva mercancía a granel a la terminal; el barco exporta desde el puerto. Los vehículos usan las calles reales.
5. **Mapa «horneado» y guardado en git, como en los juegos normales.** El escenario fijo se guarda como una escena hecha (`assets/maps/mapa.scn`), con las mallas fusionadas y pocas llamadas de dibujo. En el móvil solo se crea lo que cambia: edificios del jugador, vehículos, humo y barcos.
6. **Feria de proveedores, mercado entre jugadores y oficina central** son edificios del mapa, preparados para las fases online.

## 3. Las tres propuestas

### A · Polígono en cuadrícula
- Manzanas iguales de 10×8 casillas con 4 parcelas cada una (28 parcelas).
- Autovía arriba. Centro de negocios y feria en el cruce central. Terminal de tren al este y puerto con 2 grúas al sur.
- Energía (placas solares y subestación) y reciclaje al oeste.
- **Ventajas:** la más clara, fácil de ampliar y de programar; los camiones circulan en cuadrícula.
- **Contras:** menos personalidad; todo se parece.

### B · Corredor logístico
- Un bulevar con mediana verde une la autovía con el puerto.
- Arriba está la entrada (feria, mercado y negocios), en medio la producción (20 parcelas en peine) y abajo la salida: terminal intermodal tren-barco y centro logístico.
- **Ventajas:** cuenta la historia del juego, porque se ve la mercancía entrar, fabricarse y salir; ideal para animar el tráfico.
- **Contras:** el lado oeste queda partido por la vía; menos simétrico.

### C · Distritos con plaza central
- Una rotonda rodea la plaza, que tiene la oficina central y la feria. Cuatro avenidas llevan a cuatro distritos con color propio:
  - Alimentario (Nv 1).
  - Industrial (Nv 15, para química, metalurgia y electrónica).
  - Verde (Nv 8: reciclaje, solar y parque).
  - Logístico (Nv 10: tren, puerto, mercado y centro logístico).
- **Ventajas:** cada desbloqueo es un objetivo claro y con identidad; la plaza es el punto social (feria y mercado); el más «de juego».
- **Contras:** algo menos de parcelas (unas 22) y más trabajo de diseño.

## 4. Recomendación

**C**, porque encaja con la progresión por niveles, la feria semanal y el comercio entre jugadores. **A** es la opción segura si se quiere sacar antes.

Con cualquiera de las tres:
- Las partidas guardadas se migran colocando cada fábrica en una parcela libre de su zona, con el mismo nivel y los mismos trabajadores.
- El puerto y la terminal de tren pasan a ser instalaciones fijas que se compran y se mejoran, no edificios que se colocan.
