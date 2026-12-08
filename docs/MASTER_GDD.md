# MASTER_GDD — SORT FACTORY (GDD 3.0)

> Texto extraído del PDF original del proyecto. Este es el documento maestro.

SORT FACTORY

DOCUMENTO MAESTRO DE DISEÑO Y DESARROLLO

GDD 3.0 — Especificación principal para Claude



Repertorio:

https://github.com/sergiogamezpacheco-debug/Factory-Game.git

---

1. OBJETIVO DEL PROYECTO

Desarrollar un videojuego para Android llamado SORT FACTORY.

El juego combinará:

Puzzle de clasificación.

Organización de productos.

Producción industrial.

Empaquetado de mercancías.

Gestión y expansión de fábricas.

Comercio con clientes controlados por IA (NPC).

Comercio entre jugadores.

Pedidos personalizados.

Subcontratación de producción.

Gestión de residuos.

Reciclaje industrial.

Contratos de trabajo entre jugadores.

Progresión, especialización y economía social.

El objetivo es crear un juego Hybrid Casual + Factory Tycoon + Social Economy.

El jugador empieza con una pequeña instalación de clasificación y termina
gestionando una industria compleja, con diferentes líneas de producción,
trabajadores, almacenes, máquinas, clientes, contratos y relaciones comerciales.

El juego debe tener suficiente profundidad para que cada jugador pueda
desarrollar su propia estrategia empresarial.
Prioridades

Que el juego sea divertido desde los primeros minutos.

Que la fábrica sea visualmente atractiva y evolucione físicamente.

Que ordenar, clasificar y empaquetar sea satisfactorio.

Que exista una economía funcional.

Que los jugadores tengan motivos para relacionarse y comerciar.

Que el juego pueda monetizarse sin perjudicar el equilibrio.

Que funcione correctamente en Android de gama media y baja.

---

2. TECNOLOGÍA Y PLATAFORMA

Motor: Godot 4.x estable.

Lenguaje: GDScript tipado.

Plataforma inicial: Android.

Orientación: vertical 9:16.

Resolución de referencia: 720 × 1280.

Renderizador: Compatibility.

Objetivo: 60 FPS, con adaptación a dispositivos modestos.

Cámara: isométrica para la fábrica.

Interfaz: táctil y adaptada a móviles.

Backend: Supabase con PostgreSQL como primera opción a evaluar.

Alternativa de backend: Firebase.

El proyecto debe ser modular, documentado y preparado para incorporar nuevas
funciones.

No utilizar Unity.

---

3. IDENTIDAD VISUAL

Dirección artística obligatoria

El estilo visual será LOW POLY SUPER COLORIDO.
Debe recordar a los juegos móviles casuales de gestión y clasificación con
estética 3D de juguete.

Características:

Colores vivos y saturados.

Formas geométricas sencillas.

Objetos redondeados.

Máquinas industriales estilizadas.

Edificios pequeños y atractivos.

Personajes de proporciones simpáticas.

Trabajadores con cascos y uniformes.

Cintas transportadoras animadas.

Iluminación suave.

Sombras sencillas.

Materiales limpios y coloridos.

Escenarios isométricos tridimensionales.

No queremos:

Realismo industrial.

Ambientes oscuros.

Texturas sucias o excesivamente detalladas.

Modelos genéricos sin personalidad.

Interfaz plana que parezca una aplicación empresarial.

Consistencia artística

Todos los elementos deben pertenecer al mismo universo visual:

Personajes.

Productos.

Cajas.

Máquinas.

Vehículos.
Edificios.

Almacenes.

Plantas de reciclaje.

Tiendas.

Interfaz.

Los modelos 3D deberán compartir proporciones, escala, materiales y estilo.

Modelos 3D

Crear assets reutilizables en formato GLB cuando corresponda.

Priorizar:

Modelos low-poly.

Geometría sencilla.

Materiales compartidos.

Texturas ligeras.

Animaciones sencillas.

Piezas modulares.

Variantes de color.

Si Claude genera modelos mediante código, debe comprobar visualmente que las
proporciones y el aspecto coinciden con la dirección artística.

No sustituir modelos 3D necesarios por simples cubos de colores en la versión
visual definitiva.

---

4. CONCEPTO GENERAL DEL JUEGO

El jugador gestiona una empresa industrial.

Su actividad principal consiste en recibir productos, ordenarlos, clasificarlos,
organizarlos, procesarlos y empaquetarlos.

Después puede venderlos:

A clientes NPC que representan a la sociedad.

A otros jugadores mediante el mercado.

A jugadores que realizan pedidos personalizados.
Mediante contratos de suministro.

Además, podrá producir sus propios materiales, ampliar la fábrica, contratar
trabajos, subcontratar producción y gestionar los residuos.

El jugador puede especializarse en distintas actividades.

No debe existir una única manera correcta de jugar.

---

5. BUCLE PRINCIPAL DE JUEGO

El ciclo económico principal será:

Conseguir materias primas y productos.

Recibir mercancías.

Clasificar y ordenar productos.

Transformar o procesar materiales.

Organizar productos por categorías.

Empaquetar mercancías.

Almacenar productos terminados.

Recibir pedidos.

Vender mercancías.

Obtener monedas y experiencia.

Reinvertir en máquinas y edificios.

Ampliar la capacidad de producción.

Generar nuevos residuos.

Reciclarlos o vender los materiales recuperados.

Repetir el ciclo con mayor capacidad y variedad.

Las distintas actividades deben estar conectadas económicamente.

Por ejemplo, una máquina puede producir cajas, otra empaquetar productos y
otra preparar pedidos para su envío.

---

6. SISTEMA DE PUZZLES Y CLASIFICACIÓN

El puzzle será una de las actividades principales.
El jugador recibirá productos mezclados y tendrá que clasificarlos correctamente.

Mecánicas

Clasificación por colores.

Clasificación por formas.

Clasificación por tamaños.

Clasificación por categorías.

Clasificación por materiales.

Clasificación por pedidos.

Clasificación de productos mezclados.

Clasificación con obstáculos.

Cintas transportadoras móviles.

Dificultad progresiva

Nivel 1: colores.

Nivel 10: formas.

Nivel 15: tamaños.

Nivel 20: pedidos.

Nivel 30: mezclas.

Nivel 40: cintas móviles.

Nivel 50: bloqueos.

Nivel 60: cadenas y combinaciones avanzadas.

Recompensas

Monedas.

Experiencia.

Materiales.

Productos.

Recompensas especiales.

Desbloqueo de maquinaria.

Partidas de 1–3 minutos.
Cada nivel tendrá puntuación de una a tres estrellas.

Incluir:

Deshacer.

Pistas.

Movimientos adicionales.

Reorganizar objetos.

Victoria.

Derrota.

Reinicio.

---

7. SISTEMA DE ORGANIZACIÓN DE PRODUCTOS

Una vez clasificados, los productos podrán pasar a diferentes líneas de
organización.

Ejemplos:

Agrupar por categoría.

Agrupar por tamaño.

Agrupar por color.

Separar productos defectuosos.

Preparar lotes.

Completar cantidades solicitadas.

Organizar productos en cajas.

Preparar mercancías para expedición.

La organización deberá ser una actividad jugable y no limitarse a pulsar un botón.

Se podrán introducir nuevos puzzles y máquinas para automatizar parte de este
trabajo.

---

8. SISTEMA DE EMPAQUETADO

El empaquetado será una parte fundamental de la cadena industrial.

Una vez organizados los productos, el jugador podrá empaquetarlos.
Tipos de embalaje

Cajas de cartón.

Cajas reforzadas.

Paquetes pequeños.

Paquetes grandes.

Embalajes de plástico.

Envases de vidrio.

Contenedores industriales.

Embalajes especiales.

Funcionamiento

El jugador podrá:

Seleccionar los productos.

Elegir el embalaje adecuado.

Colocar los productos.

Completar la cantidad.

Cerrar el paquete.

Etiquetarlo.

Enviarlo al almacén de productos terminados.

Se podrán desbloquear máquinas de empaquetado automático.

Las máquinas tendrán niveles de mejora y capacidades diferentes.

Calidad

Los productos podrán tener diferentes calidades:

Normal.

Buena.

Excelente.

Premium.

La calidad dependerá de los materiales utilizados y de determinados procesos de
producción.
La calidad podrá influir en el precio de venta, sin crear ventajas injustas en los
puzzles.

---

9. SISTEMA DE FÁBRICA

La fábrica será el centro del juego.

Tendrá una vista isométrica 3D y evolucionará físicamente.

Edificios iniciales

Zona de recepción.

Clasificadora.

Almacén.

Zona de organización.

Línea de empaquetado.

Oficina.

Centro logístico.

Fundición.

Laboratorio.

Central eléctrica.

Planta de reciclaje.

Características

Cada edificio podrá:

Construirse.

Ampliarse.

Mejorarse.

Cambiar de aspecto.

Aumentar su capacidad.

Desbloquear maquinaria.

Incorporar trabajadores.

Las mejoras deberán ser visibles en el escenario.
Producción

Cada producto tendrá:

Materiales necesarios.

Tiempo de fabricación.

Coste.

Cantidad.

Capacidad de almacenamiento.

Precio de venta.

Residuos generados.

La producción podrá continuar mientras el jugador esté desconectado, dentro de
unos límites definidos.

El sistema de producción offline debe calcular el tiempo transcurrido de forma
segura, sin permitir modificar artificialmente el reloj del dispositivo para obtener
recursos ilimitados.

---

10. CLIENTES NPC: VENDER A LA SOCIEDAD

El juego tendrá clientes controlados por la IA.

Representarán tiendas, comercios, industrias, particulares y empresas.

Estos clientes permitirán mantener una economía activa incluso cuando el
jugador no tenga amigos conectados.

Tipos de clientes

Tiendas pequeñas.

Supermercados.

Comercios especializados.

Restaurantes.

Talleres.

Industrias.

Empresas logísticas.

Clientes particulares.
Sistema de pedidos NPC

Cada cliente tendrá necesidades diferentes.

Ejemplo:

Una tienda solicita:

20 cajas de plástico.

10 paquetes de cartón.

15 productos metálicos.

El jugador deberá preparar el pedido y enviarlo.

Al completarlo recibirá:

Coins.

Experiencia.

Reputación.

Posibles recompensas adicionales.

Clientes recurrentes

Algunos clientes podrán realizar pedidos periódicos.

La reputación comercial podrá desbloquear clientes mejores y pedidos de mayor
volumen.

Oferta y demanda

El precio de compra de los NPC deberá variar dentro de unos márgenes
controlados.

El sistema tendrá en cuenta:

Tipo de producto.

Calidad.

Cantidad.

Nivel del cliente.

Disponibilidad.

Demanda.

No debe existir una fuente infinita y explotable de dinero.

---
11. PEDIDOS PERSONALIZADOS ENTRE JUGADORES

Los jugadores podrán solicitar mercancías concretas a otros jugadores.

Ejemplo:

Un jugador necesita:

100 cajas reforzadas.

50 componentes electrónicos.

200 unidades de plástico reciclado.

Publica una solicitud y establece:

Producto.

Cantidad.

Precio por unidad.

Recompensa total.

Fecha límite.

Condiciones de calidad.

Otros jugadores podrán aceptar el pedido o realizar ofertas.

El comprador deberá reservar el dinero al publicar o confirmar el contrato.

El vendedor entregará las mercancías y recibirá el pago validado por el servidor.

Modalidades

Compra inmediata.

Pedido personalizado.

Contrato de suministro.

Pedido recurrente.

---

12. MERCADO GLOBAL ENTRE JUGADORES

Existirá un mercado global.

Los jugadores podrán comprar y vender:

Materias primas.

Materiales industriales.
Productos clasificados.

Productos empaquetados.

Materiales reciclados.

Componentes especiales.

Mercancías terminadas.

Pantallas del mercado

Comprar.

Vender.

Mis anuncios.

Mis compras.

Mis ventas.

Pedidos.

Historial.

Anuncios

Cada publicación incluirá:

Producto.

Cantidad.

Precio unitario.

Precio total.

Duración.

Calidad.

Estado.

Comisión

Comisión inicial orientativa del 5 % en Coins sobre las ventas completadas.

Los precios deberán estar sujetos a límites razonables y controles contra
manipulación.

---

13. AMIGOS E INTERCAMBIOS
El juego tendrá un apartado social.

Funciones:

Añadir amigos mediante código.

Consultar amigos conectados.

Visitar fábricas.

Enviar regalos limitados.

Solicitar materiales.

Proponer intercambios.

Aceptar ofertas.

Contraofertar.

Consultar contratos.

Seguir jugadores.

Los intercambios directos requerirán confirmación de ambas partes.

En la primera versión no habrá chat libre. Se utilizarán mensajes predefinidos y
comunicaciones comerciales.

---

14. SUBCONTRATACIÓN DE PRODUCCIÓN

Un jugador podrá externalizar parte de su producción a otros jugadores.

Es una mecánica especialmente importante para que los amigos puedan
colaborar aunque el propietario no esté conectado.

Funcionamiento

El propietario tiene una producción pendiente.

Publica una oferta de subcontratación.

Establece el producto y la cantidad.

Define el precio que pagará.

Los amigos pueden aceptar.

El contratista realiza el trabajo.

Se valida la producción.

Se entrega la mercancía.
Se paga al contratista.

Ejemplo

El propietario necesita 100 componentes.

Publica un contrato para producir 40.

Ofrece 8 Coins por componente.

Un amigo completa 25.

El propietario recibe 25 componentes.

El amigo recibe 200 Coins.

Los 15 restantes continúan disponibles.

Reglas

Se podrán externalizar cantidades parciales.

Se podrá contratar a varios jugadores.

El dinero quedará reservado al aceptar el contrato.

Se establecerán límites de tiempo.

Se registrarán las entregas.

No se podrá cobrar dos veces.

No se podrá entregar una cantidad superior a la contratada.

---

15. SISTEMA DE RESIDUOS

La producción, construcción, transformación y ampliación generarán residuos.

Los residuos serán recursos jugables.

Categorías

Plásticos.

Cartón y papel.

Vidrio.

Metales.

Componentes electrónicos.

Residuos industriales mixtos.
Cada proceso generará una cantidad de residuos determinada.

Los residuos podrán:

Almacenarse.

Clasificarse.

Reciclarse.

Transformarse en materiales recuperados.

Venderse.

Ofrecerse a otros jugadores.

Publicarse como contrato de reciclaje.

La cantidad de residuos deberá estar equilibrada para que no se convierta en una
molestia excesiva.

---

16. PLANTA DE RECICLAJE

El jugador podrá construir su propia planta de reciclaje.

Tendrá maquinaria, trabajadores, cintas y almacenes.

Mejoras

Nivel 1:

Clasificación básica de cartón y plástico.

Nivel 2:

Incorporación de vidrio y metales.

Nivel 3:

Clasificación por tamaño y calidad.

Nivel 4:

Residuos industriales y electrónicos.

Nivel 5:

Tratamiento avanzado, mayor capacidad y mejores recompensas.

Maquinaria

Cintas transportadoras.
Separadores.

Trituradoras.

Compactadoras.

Clasificadores por tamaño.

Separadores de metales.

Procesadores de plástico.

Sistemas de almacenamiento.

Las mejoras serán visibles en la planta.

---

17. CONTRATOS DE RECICLAJE ENTRE JUGADORES

Un jugador podrá publicar un contrato para que otros jugadores clasifiquen sus
residuos.

Ejemplo

Un jugador tiene 500 residuos pendientes.

Ofrece 1.000 Coins por completar el trabajo.

Otro jugador acepta.

Clasifica correctamente 250 unidades.

Recibe 500 Coins.

El resto del contrato continúa disponible.

Funcionamiento

El trabajador entrará en una instancia de trabajo asociada a la fábrica del
propietario.

Realizará un minijuego de clasificación.

Podrá clasificar por:

Tipo de material.

Tamaño.

Calidad.

Categoría.

Estado del residuo.
La recompensa dependerá del trabajo validado.

Especialización

El jugador podrá dedicarse principalmente al reciclaje.

Podrá:

Procesar sus propios residuos.

Trabajar para amigos.

Aceptar contratos globales.

Mejorar su planta.

Desbloquear maquinaria.

Aumentar su capacidad.

Recuperar materiales.

El reciclaje deberá poder convertirse en una actividad económica independiente.

---

18. ESPECIALIZACIONES INDUSTRIALES

El jugador podrá desarrollar diferentes ramas.

Industria maderera

Producción y transformación de madera, cartón y embalajes.

Industria del vidrio

Producción y tratamiento de vidrio y envases.

Metalurgia

Producción y transformación de cobre, acero y otros metales.

Electrónica

Componentes, microchips y materiales avanzados.

Reciclaje

Clasificación y recuperación de residuos.

Las especializaciones permitirán obtener ventajas de eficiencia, capacidad y
producción.

No impedirán acceder a los demás materiales mediante comercio.
---

19. ECONOMÍA

Monedas:

Coins: moneda habitual.

Gems: moneda premium.

Valores iniciales orientativos

Recompensa de nivel: 100 Coins.

Pedido NPC: 150 Coins.

Mejoras de edificios: 250 / 500 / 1.000 / 2.000 / 4.000 Coins.

Recompensa diaria: 100 Coins.

Vídeo recompensado: 100–200 Coins.

Estos valores son provisionales y deberán equilibrarse con pruebas.

Reglas económicas

No crear monedas infinitas.

Controlar la inflación.

Limitar recompensas repetibles.

Equilibrar producción y demanda.

Controlar precios del mercado.

Evitar transferencias abusivas entre cuentas.

Mantener utilidad en las actividades individuales y sociales.

Los materiales raros no serán imprescindibles para completar los puzzles
principales.

---

20. PANTALLAS DEL JUEGO

La interfaz tendrá navegación sencilla.

Menú principal

Factory.

Puzzles.
Orders.

Marketplace.

Friends.

Contracts.

Recycling.

Inventory.

Shop.

Pantalla Factory

Vista 3D isométrica de toda la fábrica.

Acciones:

Construir.

Mejorar.

Consultar producción.

Consultar almacenes.

Contratar trabajadores.

Gestionar pedidos.

Consultar residuos.

Pantalla Puzzles

Zona de clasificación con objetos 3D y contenedores.

Pantalla Orders

Pedidos NPC y pedidos personalizados.

Pantalla Marketplace

Comprar, vender, buscar y gestionar anuncios.

Pantalla Friends

Amigos, visitas, regalos e intercambios.

Pantalla Contracts

Trabajos disponibles, subcontratación y contratos de reciclaje.

Pantalla Recycling
Planta propia, maquinaria, residuos, mejoras y contratos.

Pantalla Inventory

Productos, materiales, embalajes, residuos y mercancías terminadas.

Pantalla Shop

Gems, packs, cosméticos y eliminación de anuncios.

---

21. PROGRESIÓN Y CONTENIDO

El jugador empezará con una fábrica pequeña.

A medida que avance desbloqueará:

Nuevas categorías de productos.

Más máquinas.

Nuevos edificios.

Nuevos embalajes.

Más capacidad de almacén.

Nuevos clientes.

Contratos de mayor valor.

Especializaciones.

Nuevas zonas industriales.

Zonas futuras

Zona 1:

Fábrica inicial.

Clasificación.

Organización.

Empaquetado.

Zona 2:

Industria avanzada.

Metalurgia.

Vidrio.
Mayor producción.

Zona 3:

Industria electrónica.

Reciclaje avanzado.

Logística.

Contratos de gran volumen.

---

22. MONETIZACIÓN

Modelo híbrido.

Anuncios recompensados

Duplicar determinadas recompensas.

Obtener ayudas.

Acelerar producción.

Recompensas diarias.

Desafíos opcionales.

Interstitials

No aparecerán antes de completar cinco niveles.

Después, como máximo uno cada cuatro niveles, evitando interrupciones en
acciones importantes.

Compras integradas

Precios orientativos:

Eliminar anuncios: 3,99 €.

Packs Gems: 0,99 €, 4,99 € y 9,99 €.

Pack inicial: 2,99 €.

También podrán ofrecerse:

Cosméticos.

Decoraciones.

Apariencias de edificios.
Aspectos de maquinaria.

Personalización de trabajadores.

No vender ventajas comerciales injustas.

No permitir convertir Gems directamente en Coins para su posterior reventa.

---

23. BACKEND Y MULTIJUGADOR ASÍNCRONO

El juego no necesita multijugador simultáneo en tiempo real para su primera
versión social.

Se utilizará un sistema asíncrono.

Los jugadores podrán publicar ofertas y contratos, trabajar cuando estén
disponibles y recibir resultados aunque el propietario esté desconectado.

Arquitectura

Godot Android → API segura → Backend → PostgreSQL.

Evaluar Supabase.

El servidor gestionará

Cuentas.

Autenticación.

Inventarios.

Monedas.

Producción.

Mercado.

Pedidos.

Contratos.

Pagos.

Amigos.

Reputación.

Reciclaje.

Historial.

Seguridad obligatoria
El cliente nunca será autoridad económica.

El servidor validará:

Inventario disponible.

Precio.

Cantidad.

Estado del contrato.

Entregas.

Recompensas.

Pagos.

Las operaciones económicas serán atómicas.

Evitar:

Doble venta.

Duplicación.

Doble pago.

Manipulación del reloj.

Bots abusivos.

Transferencias fraudulentas.

Recompensas repetidas.

Implementar registros de operaciones, límites de actividad y recuperación de
errores.

---

24. ARQUITECTURA DEL PROYECTO GODOT

Autoloads previstos:

GameManager.

SaveManager.

EconomyManager.

AudioManager.

LocalizationManager.
AnalyticsManager.

AdsManager.

PurchaseManager.

PuzzleManager.

FactoryManager.

OrderManager.

TradeManager.

ContractManager.

RecyclingManager.

NetworkManager.

InventoryManager.

ProductionManager.

Carpetas:

autoload/

scenes/

scripts/

assets/

data/

ui/

addons/

docs/

Separar claramente:

Lógica.

Presentación.

Datos.

Persistencia.

Servicios online.

Utilizar señales para comunicar módulos.
Los niveles y productos deberán configurarse mediante datos, evitando programar
cada producto individualmente.

---

25. GUARDADO Y DATOS

Guardado local para la progresión individual.

Guardado remoto para la economía y las operaciones sociales.

El sistema deberá incluir:

Versionado.

Migraciones.

Recuperación de errores.

Validación.

Copias de seguridad cuando corresponda.

Nunca confiar en el inventario o el saldo enviados por el cliente.

---

26. ANALÍTICA

Eventos principales:

first_open.

tutorial_started.

tutorial_completed.

level_started.

level_completed.

level_failed.

rewarded_ad_started.

rewarded_ad_completed.

purchase_completed.

factory_upgrade.

order_completed.

packaging_completed.
trade_completed.

contract_accepted.

contract_completed.

recycling_completed.

friend_added.

Métricas:

DAU.

MAU.

Retención D1, D7 y D30.

ARPDAU.

Conversión.

Uso de anuncios.

Compras.

Actividad del mercado.

Actividad de contratos.

Distribución de especializaciones.

---

27. OPTIMIZACIÓN ANDROID

Reducir polígonos.

Reutilizar materiales.

Evitar físicas innecesarias.

Utilizar pooling.

Optimizar sombras.

Limitar efectos simultáneos.

Reducir llamadas de red.

Utilizar caché cuando corresponda.

Adaptar la calidad gráfica al dispositivo.

Probar en dispositivos de gama media y baja.
---

28. ROADMAP DE DESARROLLO

No desarrollar todos los sistemas simultáneamente.

FASE 1 — Prototipo visual y jugable

Crear escenario 3D.

Crear cámara.

Crear productos.

Crear estanterías.

Crear contenedores.

Programar selección táctil.

Programar clasificación.

Añadir animaciones.

Añadir victoria y derrota.

FASE 2 — Organización y empaquetado

Clasificación avanzada.

Organización de lotes.

Tipos de embalaje.

Cajas.

Máquinas de empaquetado.

Almacén de productos terminados.

FASE 3 — Fábrica

Edificios.

Trabajadores.

Producción.

Mejoras.

Inventario.

Economía.

Guardado.
Producción offline.

FASE 4 — Clientes NPC

Tipos de clientes.

Pedidos.

Preparación.

Entrega.

Recompensas.

Demanda y precios.

FASE 5 — Reciclaje individual

Generación de residuos.

Almacén de residuos.

Planta.

Maquinaria.



Clasificación.



Materiales recuperados.



Mejoras.




FASE 6 — Backend y cuentas




Autenticación.



Perfiles.
Inventario remoto.



Economía segura.



Sincronización.




FASE 7 — Amigos




Añadir amigos.



Visitar fábricas.



Solicitudes.



Regalos.



Intercambios.




FASE 8 — Contratos




Subcontratación.
Contratos de producción.



Contratos de reciclaje.



Trabajos parciales.



Pagos proporcionales.



Historial.




FASE 9 — Mercado global




Comprar.



Vender.



Pedidos personalizados.



Anuncios.



Comisiones.



Filtros.
Protección contra fraude.




FASE 10 — Monetización y publicación




AdMob.



Compras.



Analítica.



Pruebas.



Optimización.



Preparación de Google Play.




29. ALCANCE DE LA PRIMERA PUBLICACIÓN



La primera versión debe centrarse en un núcleo divertido y estable.



Prioridades:
Puzzle.



Organización.



Empaquetado.



Fábrica.



Producción.



Clientes NPC.



Economía individual.



Reciclaje básico.




El mercado global, los amigos y los contratos se incorporarán una vez probado el
núcleo.



No publicar un sistema social que permita perder monedas o materiales por
errores de sincronización.




30. INSTRUCCIONES OBLIGATORIAS PARA CLAUDE
Claude actuará como programador principal y responsable técnico del proyecto.



Debe seguir estas instrucciones:




Leer este documento antes de cada nueva fase.



Inspeccionar el repositorio y la estructura existente antes de modificar archivos.



No borrar funciones existentes sin autorización.



No sustituir sistemas completos por versiones simplificadas sin avisar.



Utilizar GDScript tipado.



Mantener módulos independientes.



Crear código reutilizable.



Evitar duplicar lógica.



Mantener coherencia visual.



No utilizar assets provisionales como solución definitiva.



Comprobar los modelos 3D en Godot.
Probar cada sistema antes de continuar.



Documentar los cambios.



Actualizar DEVELOPMENT_LOG.md.



Mantener una lista de tareas pendientes.



No simular funcionalidades online como si estuvieran conectadas.



No implementar transacciones económicas confiando en el cliente.



No avanzar a otra fase si la actual tiene errores críticos.



Mantener compatibilidad Android.



No eliminar datos ni partidas de prueba sin autorización.




Protocolo de trabajo de Claude



Antes de cada tarea:




Inspeccionar los archivos afectados.



Identificar dependencias.
Explicar brevemente qué va a modificar.



Implementar la tarea.



Ejecutar pruebas.



Corregir errores.



Documentar el resultado.




Al terminar cada tarea, informar de:




Archivos creados.



Archivos modificados.



Funciones implementadas.



Pruebas realizadas.



Errores encontrados.



Errores pendientes.
Estado de la tarea.




No declarar una función terminada si no se ha probado.




31. DOCUMENTACIÓN PERMANENTE



Mantener estos documentos dentro del repositorio:




MASTER_GDD.md: documento maestro.



TECHNICAL_ARCHITECTURE.md: arquitectura.



DEVELOPMENT_LOG.md: registro de cambios.



ROADMAP.md: fases y progreso.



ART_STYLE_GUIDE.md: dirección artística.



ECONOMY_BALANCE.md: economía y precios.



BACKEND_SCHEMA.md: base de datos y servicios.
Cada documento deberá actualizarse cuando cambie el sistema correspondiente.




32. RESULTADO FINAL ESPERADO



SORT FACTORY debe permitir que un jugador:




Ordene productos.



Clasifique mercancías.



Organice lotes.



Empaquete productos.



Fabrique nuevos materiales.



Gestione una fábrica.



Venda a clientes NPC.



Reciba pedidos de otros jugadores.



Compre y venda en el mercado.
Intercambie materiales con amigos.



Subcontrate producción.



Trabaje en fábricas ajenas.



Construya plantas de reciclaje.



Clasifique residuos.



Acepte contratos de reciclaje.



Se especialice en una actividad industrial.



Expanda su empresa.




El resultado debe ser un juego visualmente atractivo, social, económico y
progresivo.



La fábrica debe ser el centro de la experiencia. El puzzle debe generar la actividad.
La producción y el empaquetado deben generar mercancías. El comercio debe
generar relaciones entre jugadores. El reciclaje debe ofrecer otra vía de negocio. Y
la expansión debe mantener objetivos a largo plazo.

Tres decisiones que quiero destacar

1. El producto final debe tener una cadena económica completa. No queremos un
simple juego de ordenar cajas. Queremos que los objetos clasificados se
conviertan en mercancías, se empaqueten y se vendan.
2. Los NPC deben garantizar actividad incluso sin amigos. Un jugador que empieza
o que juega solo debe poder mantener su negocio, conseguir clientes y progresar.

3. El mercado y los contratos deben estar bien construidos desde el principio.
Aunque se publiquen en una actualización posterior, la estructura de inventario,
productos, producción y economía debe prepararse para ello.

Mi recomendación es empezar por el prototipo visual y jugable, comprobar que el
estilo artístico es el que buscas y después construir la fábrica sobre esa base.
