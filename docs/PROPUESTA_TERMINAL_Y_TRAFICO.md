# SORT FACTORY — Terminal de tren, tráfico, residuos y ficha de fábrica (21-12-2026)

Imágenes entregadas en el chat: `Terminal por niveles.jpg`, `Mapa parcelas grandes.jpg` y `Ficha de fabrica.jpg`.

## 0. Decisiones del usuario (21-12-2026)
1. Lo que añade cada nivel depende del tipo de fábrica, de su actividad y de su temática (ver `PROPUESTA_NIVELES_10.md`).
2. Parcelas más grandes y, por tanto, menos parcelas.
3. El tráfico depende de la producción. Si una fábrica está parada, no van camiones hacia ella. Comprar o transportar mercancía saca un camión.
4. El tren pasa de largo. Para que pare hay que montar una terminal en un descampado y mejorarla.
5. La planta de reciclaje absorbe la basura de las demás fábricas. A nivel 5 también compra residuos de fábricas externas y de jugadores online.
6. Sin planta, se paga por la retirada. El tipo de residuo depende de la fábrica de la que sale.
7. Al tocar una fábrica sale una ficha estilo Clash of Clans con Entrar, Mejorar, los datos y un icono de información arriba a la derecha.

Aprobado e implementado en la v0.15 (salvo el comercio online). Las cifras son valores iniciales para probar.

## 1. Terminal de tren y puerto seco

Hoy el tren entra, para y se vuelve aunque no tengas terminal. Pasará de este a oeste sin detenerse, con un paso a nivel en la avenida. Al lado hay un descampado de 18×4 casillas con el cartel «En venta».

| Nv | Nombre | Qué se ve | Qué desbloquea | Cajas por tren | Descuento al importar | Coste | Empresa | Obra |
|---|---|---|---|---|---|---|---|---|
| 0 | Descampado | Maleza, valla rota y cartel | El tren pasa de largo | — | — | — | Visible desde el principio | — |
| 1 | Apeadero de carga | Explanada de tierra, una vía, andén y carretilla | El tren para: compras a granel | 40 | −15 % | 15.000 | Nv 12 | 1 h |
| 2 | Terminal de mercancías | Hormigón, nave y máquina apiladora | Vender por tren: pedidos nacionales grandes | 80 | −20 % | 30.000 | Nv 15 | 2 h |
| 3 | Terminal intermodal | Grúa pórtico, 2.ª vía y oficinas | Conexión con el puerto: contenedores de barco a tren | 120 | −25 % | 60.000 | Nv 18 | 4 h |
| 4 | Puerto seco | Aduana, control de entrada, contenedores frigoríficos y 2 grúas | Clientes internacionales sin pasar por el puerto; productos fríos | 200 | −30 % | 110.000 | Nv 21 | 6 h |
| 5 | Puerto seco automatizado | 3 grúas eléctricas, torre de control y tren propio con el logo | Trenes a la carta; mercancía y residuos de otros jugadores | 300 | −35 % | 180.000 | Nv 25 | 8 h |

- **Horario:** un tren cada 6 minutos (cada 5 desde el nivel 4). El reloj se ve sobre la terminal.
- **Diferencia con el barco:** el tren mueve más volumen dentro del país; el barco paga más por caja (+40 a +60 % al exportar).

### Mejoras sueltas de la terminal
Funcionan como las secciones de una fábrica: ninguna puede superar el nivel de la terminal.

| Mejora | Efecto por nivel |
|---|---|
| Vías | +10 % de cajas por tren |
| Grúas | Descarga un 15 % más rápida |
| Patio de contenedores | +60 cajas guardadas |
| Accesos de camiones | +1 camión a la vez |
| Aduana (desde el nivel 4) | −10 % de tiempo de trámite |

### Puestos y minijuegos
| Puesto | Desde | Minijuego |
|---|---|---|
| Guardagujas | Nv 1 | Cambiar las agujas para mandar cada vagón a su vía |
| Jefe de carga | Nv 2 | Repartir el peso entre vagones (aprovecha el de cargar el camión) |
| Gruista | Nv 3 | Grúa pórtico (aprovecha el del puerto) |
| Aduanero | Nv 4 | Comparar documentos, precintos y escáner |

Todos se pueden cubrir con trabajadores.

## 2. Mapa con parcelas grandes
- De 31 parcelas a 19: 11 de fábrica de 8×6, 1 de reciclaje de 8×6, 4 pequeñas y las 3 de centro logístico, terminal y puerto.
- Antes la parcela era de 5×4, así que ahora hay 2,4 veces más suelo. El edificio crece con el nivel y queda sitio para patio, silos, aparcamiento y contenedor de residuos.
- Con un máximo de 8 fábricas sobran 3 parcelas grandes.
- Almacén, muelle, oficina y taller de envases ya no gastan parcela: se montan dentro del patio de cada fábrica.
- La planta de reciclaje tiene parcela propia en el Distrito Verde, abierta desde el nivel 5 aunque el resto del distrito abra en el 8.
- Partidas actuales: cada edificio pasa a la parcela libre más parecida con su nivel y su personal. Si alguno no cabe, se devuelve lo que costó.
- El plano está comprobado: sin solapes, todas las parcelas dan a la calle y todas las calles están conectadas.

## 3. Tráfico real
Hoy los camiones salen al azar. Cada vehículo pasará a representar algo que ocurre de verdad.

| Qué pasa | Qué vehículo sale |
|---|---|
| Compras mercancía | Camión del proveedor: autovía → fábrica |
| Pedido listo | Camión de tu empresa de logística: fábrica → autovía |
| Llega tren o barco | Camiones de contenedores: terminal o puerto → fábrica |
| Mueves mercancía entre fábricas | Camión propio de una a otra |
| Contenedor de residuos lleno | Camión de basura: fábrica → tu planta, o fuera del mapa si no la tienes |
| Mejora en marcha | Camión de obra |
| Fábrica parada | Ninguno |

- **Tamaño según el nivel de la fábrica:** furgoneta (1-2), camión (3-5) y tráiler (6-10). A más producción, más viajes.
- **Cambio en el juego:** la mercancía entrará en Recepción cuando llegue el camión (15-30 s) y no al instante como ahora.
- Por la autovía seguirán pasando coches de ambiente, sin entrar al polígono.
- Máximo de 12 vehículos a la vez para móviles modestos. Si hay más viajes, se cuentan sin dibujarse.

## 4. Residuos

Cada fábrica llena su contenedor con **un solo tipo**, el suyo. En la planta, ese residuo se abre en materiales, así que el minijuego de triaje sigue sirviendo.

| Fábrica | Residuo | Retirada por unidad | Materiales al reciclar |
|---|---|---|---|
| Alimentación | Alimentario | 1 | Orgánico, vidrio, plástico, cartón |
| Golosinas | Azucarado | 1 | Orgánico, plástico, cartón |
| Juguetería | Juguetero | 2 | Plástico, metal, cartón, algo electrónico |
| Papelería | Papelero | 1 | Cartón y papel |
| Textil | Retales | 1 | Fibra textil |
| Limpieza | Envases con restos | 3 | Plástico |
| Metalurgia | Chatarra | 3 | Metal |
| Química | Peligroso | 6 | Plástico y disolvente |
| Electrónica | Electrónico | 8 | Metal, plástico, electrónico |
| Alta tecnología | Baterías y placas | 10 | Metal, electrónico |

- **Sin planta:** al llenarse el contenedor viene el camión de la basura y se cobra la retirada.
- **Con planta (niveles 1-4):** tu camión recoge gratis lo de tus fábricas y vendes lo recuperado. Si la planta está llena, vuelves a pagar.
- **Planta a nivel 5:**
  - Fábricas externas: hasta 3 ofertas al día. Los residuos normales se compran baratos; por los peligrosos te pagan a ti.
  - Jugadores online: tablón de ofertas para comprar sus residuos. Necesita Cloud Functions (plan Blaze), así que irá después.

## 5. Ficha al tocar un edificio
- Arriba: nombre, nivel, icono **i** y cerrar.
- En medio: el edificio con su aspecto real y barras de producción, almacén, personal, pedidos y residuos.
- Abajo: **ENTRAR** y **MEJORAR**, con coste y tiempo. Si falta un requisito, el botón sale gris y dice cuál.
- El icono **i** explica para qué sirve, cómo funciona, qué residuo genera y qué gana en el siguiente nivel.
- Vale para fábricas, reciclaje, puerto, terminal e infraestructuras.

## 6. Orden de trabajo propuesto
1. **v0.12:** parcelas grandes, tráfico real, tren que pasa de largo, ficha nueva y residuos por tipo.
2. **v0.13:** niveles 1-10 con temática propia por fábrica.
3. **v0.14:** terminal de tren niveles 1-3 con sus minijuegos.
4. **v0.15:** puerto seco (niveles 4-5) y residuos externos.
5. Con Cloud Functions: residuos y mercancía entre jugadores.
