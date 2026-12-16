# SORT FACTORY — Propuestas v0.8 (16-12-2026)

Decisiones del usuario: música C (Marimba) por defecto · todas las mejoras de mapa (humo solo con la cadena activa) · vibración solo con el móvil en silencio, desactivable · tutorial · reciclaje = propuesta 3 · nuevas fábricas · fase 5 + feria semanal de proveedores.

---

## 1. Sonidos del juego

Estilo: suave, redondeado, «de juguete» (marimba, madera, campanitas). Nada estridente; los efectos repetidos varían de tono ±3 % para no cansar.

| Grupo | Sonido | Cuándo |
|---|---|---|
| Interfaz | toque de madera corto | cualquier botón |
| | «swoosh» suave | abrir/cerrar ventanas y pestañas |
| | clic metálico | girar edificio al colocar |
| Mapa | martillazos + «ding» | obra terminada (ya está el confeti) |
| | claxon corto y lejano | camión que llega a la fábrica |
| | sirena de barco grave | el barco del puerto llega o zarpa |
| | gaviotas y olas (ambiente bajo) | cuando la cámara está cerca del mar |
| | grillos de noche, pájaros de día | según la hora real |
| Fábrica | zumbido de cinta en bucle | hay trabajadores trabajando |
| | «pop» de caja al apilar | entra mercancía en el almacén |
| | cinta de embalar | pedido empaquetado |
| | puerta del camión + motor | expedición |
| | campanita de caja registradora | cobro de un pedido |
| Minijuegos | «tic» de báscula | recepción: caja revisada |
| | «plop» viscoso al verter | golosinas |
| | carraca de atornillar | juguetería |
| | burbujeo al llenar | alimentación |
| | 3 notas ascendentes | combo de aciertos (sube de tono con el combo) |
| Progreso | fanfarria corta (2 s) | subir de nivel |
| | arpa | logro conseguido |
| | «tin-tin» | misión completada |
| Averías | chispazo + máquina que se para | avería |
| | llave inglesa + «ding» | reparada |

Vibración (solo en silencio): acierto 25 ms, fallo 70 ms, construir 40 ms, avería doble pulso 60+60 ms.

---

## 2. Logros y misiones

### Misiones diarias (3 al día, se renuevan a medianoche)
Recompensa: monedas + XP; completar las 3 da 5 💎.
- Revisa 30 cajas en Recepción.
- Fabrica 40 productos.
- Envía 5 pedidos.
- Consigue 3 «¡Perfecto!» seguidos en cualquier minijuego.
- Gana 2.000 monedas con ventas.
- Contrata o forma a un trabajador.
- Exporta 1 pedido por barco (si tienes puerto).
- Recicla 20 kg de residuos (con la planta).

### Misiones semanales (cadena de 5 pasos, una temática por semana)
- **Semana dulce:** 200 golosinas → 10 pedidos de golosinas → 1 pedido de exportación → mejora el obrador → cliente fiel de golosinas. Premio: cofre con 25 💎 + decoración exclusiva.
- **Semana logística:** 15 expediciones sin daños → camión lleno 5 veces → …
- **Semana verde:** reciclaje y residuos.

### Logros permanentes (con niveles bronce/plata/oro)
| Logro | Bronce / Plata / Oro |
|---|---|
| Ojo de halcón | 100 / 1.000 / 10.000 cajas revisadas |
| Maestro chocolatero | 500 / 5.000 / 50.000 golosinas |
| Rey del empaquetado | 50 / 500 / 5.000 pedidos |
| Lobo de mar | 10 / 100 / 1.000 contenedores exportados |
| Polígono propio | 3 / 6 / 10 fábricas |
| Gran jefe | 5 / 20 / 50 trabajadores |
| Perfeccionista | 10 / 100 / 1.000 «¡Perfecto!» |
| Sin averías | 7 / 30 / 90 días sin averías graves |
| Verde de verdad | 1 / 10 / 100 t recicladas |
| Comercial estrella | reputación 50 / 75 / 100 |
| Noctámbulo (secreto) | jugar a las 3 de la madrugada |
| Marinero (secreto) | ver el barco zarpar 50 veces |

Interfaz: botón de trofeo en la barra superior con un punto rojo cuando hay premios por recoger; pantalla con pestañas Diarias · Semanales · Logros.

---

## 3. Iconos sobre las fábricas (en el mapa)

Burbujas flotantes encima de cada edificio (sprite 3D con borde blanco y sombra, que botan suavemente). Prioridad: solo se ve la más importante; tocarla lleva directo a la solución.

| Icono | Color | Significado | Al tocar |
|---|---|---|---|
| 💰 moneda | dorado | dinero por cobrar | lo cobra con «clinc» |
| 📦 caja | marrón | almacén lleno o mercancía esperando | abre Recepción |
| ⚠️ triángulo | rojo, parpadea | avería | abre la reparación |
| 🧾 hoja con «!» | naranja | pedido a punto de caducar | abre Pedidos |
| 🚚 camión | azul | expedición lista para salir | abre Expedición |
| 👷 casco | amarillo | sección sin trabajador | abre Contratar |
| ⬆️ flecha | verde | mejora disponible | abre Mejoras |
| 💤 Zzz | gris | fábrica parada (sin mercancía ni pedidos) | abre Proveedor |
| ⏳ reloj | blanco | mejora u obra en curso, con barra de progreso | detalle |

Además: una barrita circular de progreso alrededor del icono cuando algo está en marcha, y la burbuja crece al acercar el zoom.

---

## 4. Mejoras de secciones ligadas al nivel de fábrica (estilo Clash of Clans)

**Idea:** cada fábrica tiene un **Nivel de fábrica** (como el Ayuntamiento). Las secciones (Recepción, Producción, Empaquetado, Expedición, Almacén, Oficina) se mejoran por separado, pero **ninguna puede superar el nivel de la fábrica**. Para subir la fábrica hace falta tener las secciones al nivel actual y algún requisito extra.

| Nivel fábrica | Requisito para subir | Coste | Tiempo de obra | Desbloquea |
|---|---|---|---|---|
| 1 → 2 | todas las secciones a nivel 1 | 2.000 | 2 min | 2º puesto por sección, almacén +50 % |
| 2 → 3 | todas las secciones a nivel 2 | 6.000 | 10 min | carretilla automática, cinta doble |
| 3 → 4 | todas a 3 + 20 pedidos enviados | 15.000 | 30 min | 3er puesto, máquina rápida |
| 4 → 5 | todas a 4 + reputación 40 | 35.000 | 1 h | línea de exportación, robot de empaquetado |
| 5 → 6 | todas a 5 + planta de reciclaje | 80.000 | 2 h | producto premium |

Mientras dura la obra, la fábrica sigue produciendo al 50 % (o se acelera con 💎).

**Cambio de aspecto en el mapa** (un modelo por tramo):
- **Nv 1–2 «Taller»:** nave pequeña de chapa, una chimenea, toldo.
- **Nv 3–4 «Fábrica»:** nave doble con tejado en dientes de sierra, dos chimeneas, letrero luminoso, muelle de carga con 2 puertas.
- **Nv 5–6 «Industria»:** edificio grande con oficinas de cristal, depósitos, cinta transportadora exterior, letrero con logo animado, bandera del jugador.
Detalles por sección visibles desde fuera: Expedición nv 3 añade un segundo muelle con camión; Almacén nv 4 añade un silo; Producción nv 5 una chimenea alta.

Dentro de la fábrica, cada sección cambia sus máquinas (mesa → cinta → robot) y el suelo y paredes mejoran con el nivel.

---

## 5. Averías

**Cuándo:** cada sección tiene «desgaste» que sube al trabajar (más rápido con máquinas viejas o trabajadores poco formados). Al pasar del 80 % hay probabilidad de avería; al 100 % avería segura. Nunca más de una avería a la vez por fábrica, y no al principio (desde nivel 4).

**Tipos:**
- **Leve** (atasco de cinta, etiquetadora): la sección va al 50 %. Se arregla con un minijuego de 15 s.
- **Media** (motor quemado): sección parada. Minijuego o técnico externo (coste y 5 min).
- **Grave** (fuga, cortocircuito): sección parada y riesgo de que se estropee mercancía. Técnico + pieza de repuesto.

**Minijuegos de reparación:**
- *Desatascar:* tocar las cajas atascadas en la cinta en orden.
- *Cables:* unir cables por colores antes de que salten chispas.
- *Tornillos:* apretar tornillos girando el dedo a la velocidad justa.
- *Presión:* mantener la aguja en verde cerrando válvulas.

**Prevención:**
- Mantenimiento (botón en cada sección: cuesta poco y baja el desgaste a 0).
- Puesto de **Mecánico** (nuevo trabajador): repara solo y hace mantenimiento automático.
- Mejora «Máquinas nuevas» que reduce el desgaste.
- Seguro de averías (cuota diaria; paga el técnico).

En el mapa: icono ⚠️ rojo, humo negro en la chimenea y chispas; dentro, la máquina tiembla con luz roja.

---

## 6. Firebase — guía de configuración (para el modo online)

1. **Crear proyecto:** console.firebase.google.com → Añadir proyecto → «sort-factory». Analytics opcional (sí, sirve para ver retención).
2. **Registrar app web** (Godot usa la API REST): ⚙ Configuración del proyecto → Tus apps → icono `</>` → nombre «Sort Factory Godot». Copia el bloque `firebaseConfig` (apiKey, authDomain, databaseURL, projectId, storageBucket, messagingSenderId, appId, measurementId).
3. **Registrar app Android** (para Google Sign-In y notificaciones): Añadir app → Android → paquete `com.lostanarchygames.sortfactory` → huella **SHA-1** del keystore. Para debug: `keytool -list -v -keystore debug.keystore -alias androiddebugkey -storepass android`. Para el de publicación, la misma orden con tu keystore (y luego la SHA-1 de Play App Signing en Play Console).
4. **Authentication** → Comenzar → activa **Anónimo** (entrar sin registrarse) y **Google**. Más adelante, «vincular cuenta» para no perder la partida.
5. **Firestore Database** → Crear base de datos → modo producción → región `europe-west1` (o `eur3`). Colecciones previstas: `players/{uid}` (perfil, nivel, reputación), `market/{offerId}` (ofertas entre jugadores), `contracts/{id}`, `fair/{weekId}` (feria semanal).
6. **Reglas de seguridad** (Firestore → Reglas), punto de partida:
   ```
   rules_version = '2';
   service cloud.firestore {
     match /databases/{db}/documents {
       match /players/{uid} {
         allow read: if request.auth != null;
         allow write: if request.auth != null && request.auth.uid == uid;
       }
       match /market/{id} {
         allow read: if request.auth != null;
         allow create: if request.auth != null && request.resource.data.seller == request.auth.uid;
         allow update, delete: if false; // solo Cloud Functions
       }
     }
   }
   ```
7. **Plugin en Godot:** el más usado es **GodotFirebase** (GodotNuts, rama de Godot 4) — copia `addons/godot-firebase` al proyecto, actívalo en Proyecto → Ajustes → Plugins y pon las claves en `addons/godot-firebase/.env` (sección `[firebase/environment_variables]`). Alternativa: «Firebase API (4.x)» de la Asset Library, que se inicia con `Firebase.setup_modules(firebaseConfig)`.
8. **Exportación Android:** en `export_presets.cfg` activa el permiso `INTERNET` (y `ACCESS_NETWORK_STATE`).
9. **Cloud Functions (plan Blaze, de pago por uso con capa gratuita):** necesarias para que los intercambios entre jugadores, contratos y la feria no se puedan trucar — la app pide «comprar oferta X» y la función comprueba saldo, mueve monedas y mercancía en una transacción. Sin ellas, cualquiera podría editar su saldo.
10. **App Check** (Play Integrity) para que solo tu APK hable con Firebase.

Cuando esté hecho, pásame el `firebaseConfig` (la apiKey de Firebase no es secreta, pero no la publiques en el repo público: va en un archivo excluido por `.gitignore`) y lo conecto. Sigo sin simular nada online hasta que exista.
