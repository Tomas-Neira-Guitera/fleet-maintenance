# Entrega 4 - Fleet Maintenance

## Resumen Ejecutivo

### Qué se agregó/modificó en esta iteración

La Entrega 4 del proyecto Fleet Maintenance cubre el sprint 10 del tablero de la Entrega 4 (del 14 al 28 de noviembre). La Entrega 3 había dejado el vehículo, sus neumáticos y sus remolques modelados, y una auditoría de UI/UX con 29 hallazgos. En esta entrega el foco estuvo en tres frentes: que el remolque se inspeccione de verdad (hasta ahora solo se veía como un dato del vehículo que lo arrastra), que el admin pueda configurar y deshacer lo que arma (el checklist del post-viaje y las plantillas) y mejorar lo que ve y hace cada persona día a día, a partir de lo medido en la auditoría.

Este documento lista todas las historias terminadas.

En esta etapa se implementaron y validaron:

- **Checklist del remolque**: el remolque se revisa en el mismo envío que el vehículo que lo arrastra, tanto en el pre-viaje como en el post-viaje, con su propio catálogo de controles y sus defectos a nombre del remolque.
- **Neumáticos fijo en todos los checklists**: el control de neumáticos está siempre en el pre y el post-viaje del vehículo y del remolque, y al marcarlo con defecto se despliega el dibujo para elegir la cubierta afectada, también en el remolque.
- **Post-viaje configurable**: el checklist del post-viaje se configura por vehículo y en las plantillas, igual que el del pre-viaje.
- **Quitar una plantilla de checklist**: se puede quitar una plantilla aplicada a un vehículo, y la plantilla muestra a qué vehículos se aplicó.
- **Cubiertas pasa a llamarse Neumáticos**, en toda la aplicación.
- **Paleta v2**: textos de estado con más contraste, un estado informativo azul y un foco de teclado más visible.
- **Mi viaje**: con un viaje abierto, el chofer deja de ver la flota y ve su viaje, con el cierre y las acciones que necesita.
- **Búsquedas**: por patente en la flota del chofer, y por patente, marca o modelo en Vehículos, donde los dados de baja pasan a una pestaña propia.
- **Calidad**: el backend pasó de 861 a más de 880 tests, y el frontend de 128 a más de 150.

### Decisiones tomadas

#### El remolque se inspecciona en el envío del vehículo que lo arrastra
En la Entrega 3 se había decidido que los remolques no se inspeccionan, porque no se pueden revisar solos desde el celular. Se revisó esa decisión: un remolque que sale sin revisar es un riesgo, y el chofer lo tiene al lado. Ahora el remolque se revisa en el mismo envío que el vehículo, y se guarda como una inspección propia dentro del mismo viaje, que apunta a la del vehículo. Así sus defectos son del remolque, no cuenta en las estadísticas del chofer ni como el pre-viaje del viaje, y "Ocurrió en el viaje" compara el post-viaje del remolque con el pre-viaje del remolque.

#### Pre-viaje del remolque: se revisa el que sale
Se revisa el remolque que el chofer elige o el que ya estaba enganchado. Los controles son los de un catálogo propio (`rem-*`), sin kilómetros: el acoplado no tiene "patas de apoyo" y su enganche es "lanza y perno". Se configura por remolque como cualquier vehículo, acepta plantillas y puede llevar una desde el alta. Un defecto bloqueante en el remolque deja el viaje cerrado al abrirlo. Un remolque que ya no podía salir responde `409 TRAILER_BLOCKED`, y el selector lo marca para que el chofer lo cambie.

#### Post-viaje del remolque: parte de OK y se despliega si algo volvió mal
Revisar cuatro controles después de cada viaje es lo que hace que un chofer deje de hacerlo. Por eso el chofer ve "El remolque volvió en OK" tildado, y solo si lo destilda se despliegan los controles (daños nuevos, luces, neumáticos y enganche). Con el tilde puesto se manda todo en OK, para que el post-viaje del remolque quede en su historial. En el servidor es opcional y un remolque bloqueado no frena el cierre, porque un viaje abierto siempre se tiene que poder cerrar.

#### Neumáticos no se puede quitar, pero no es obligatorio
Neumáticos es un control fijo (`locked`): no se puede quitar de ningún checklist y responde `409 ITEM_LOCKED`. A diferencia de los kilómetros, no es obligatorio: arranca en OK y el servidor no rechaza una inspección que no lo trae. Así un post-viaje guardado sin señal antes de este cambio se sigue pudiendo enviar. En el post-viaje del vehículo se agregó `post-neumaticos`, que se compara con `ext-neumaticos` para marcar "Ocurrió en el viaje".

#### El post-viaje se configura como el pre-viaje
En la Entrega 1 el post-viaje quedó fuera de la configuración por vehículo. Ahora la tarjeta Checklist del vehículo tiene un selector "Pre-viaje | Post-viaje", y cada vista quita controles base, agrega propios y los elimina. Los kilómetros finales siguen obligatorios y al final, y los controles propios van antes de ellos. Las plantillas pueden traer controles del post-viaje, y al aplicarse cada uno va a su checklist. Un control propio del post-viaje no se marca "Ocurrió en el viaje", porque no tiene equivalente en el pre-viaje contra qué compararlo.

#### Cada control copiado recuerda de qué plantilla vino
Para poder quitar una plantilla, cada control copiado guarda su plantilla de origen. Quitar la plantilla borra esos controles igual que "Eliminar" un extra, así que las inspecciones viejas conservan el nombre. Lo que el vehículo ya tenía antes de aplicarla no vino de la plantilla y se queda. Si se borra la plantilla, sus controles quedan en los vehículos como cargados a mano. Las copias hechas antes de este cambio no tienen plantilla de origen, y por eso no se pueden quitar así.

#### En una sola pantalla se aplica y se quita
En el modal de la plantilla, los vehículos que ya la tienen arrancan tildados: tildar aplica y destildar quita, con un aviso antes de confirmar. Desde el checklist de un vehículo, el botón pasa a "Quitar plantilla" si ya la tiene. Así la acción contraria a aplicar está en el mismo lugar donde se aplica.

#### Neumáticos en toda la aplicación
Se cambiaron todos los textos de los dos repos y se ajustó el género ("Ningún neumático", "Montado", "Pinchado", "Dado de baja"). Los códigos del contrato de la API (`pinchada`, `mounted`) no cambian, para no romper a quien ya los consume. La ruta del admin pasa a `/vehiculos/neumaticos` y la anterior redirige.

#### Paleta v2: el color del texto no es el color del relleno
La auditoría midió que los textos de estado no llegaban a 4,5:1 de contraste. Se separó el color del fondo del color del texto, con un tono de texto por estado, se agregó un estado informativo azul y el foco de teclado pasó a `#15616D`. Los estados de las órdenes de trabajo del admin se alinearon con los del técnico: "En proceso" en azul y "En espera" en ámbar. El hover de los botones de mantenimiento mezcla un 15 % del color del estado sobre su fondo, para que el ícono siga contrastando al menos 4,5:1.

#### Mi viaje: con un viaje abierto, la flota no se ve
Con un viaje abierto, propio o guardado sin señal, el chofer ve su viaje, el botón "Cerrar viaje" y las acciones "Cargar combustible" (solo con señal) y "Reportar un problema" (no mientras el pre-viaje siga sin enviarse). Si escanea un QR, o toca un aviso que apunta a otro vehículo, ve "Tenés un viaje abierto con …" y vuelve a su viaje. Que haya un solo viaje por chofer es una regla del frontend: el backend todavía no la impide (CAM-33).

#### Dados de baja, en una pestaña
Los vehículos dados de baja pasaron del tilde "Ver dados de baja" a una pestaña propia: "Vehículos | Remolques | Dados de baja", cada una con su contador. Se evaluó llevarlos a Usuarios, pero quien busca un vehículo dado de baja lo busca en Vehículos. El buscador filtra la pestaña abierta e ignora mayúsculas, tildes, espacios y guiones.

### Desafíos técnicos encontrados

- **Un remolque que no mostraba sus neumáticos**: `GET /api/vehicles/{id}/tire-positions` devolvía posiciones vacías para un remolque, por una regla de la Entrega 3, y por eso no aparecía el dibujo. Ahora las devuelve, y el dibujo aparece en el pre y el post-viaje si el remolque tiene al menos un neumático montado.
- **Un envío con dos inspecciones**: el vehículo y el remolque viajan en el mismo pedido y se guardan en la misma transacción, pero son dos inspecciones con sus propios defectos, fotos y reglas. Si falla una, no se guarda ninguna.
- **Sin señal, con remolque**: la cola de envíos pendientes guarda también las respuestas del remolque y sube sus fotos, y mantiene el orden de los envíos.
- **No romper lo que ya estaba guardado**: hacer fijo el control de neumáticos podía dejar sin poder enviarse un post-viaje guardado sin señal antes del cambio. Por eso el control no es obligatorio en el servidor.
- **Datos viejos sin plantilla de origen**: los controles copiados antes de este cambio no tienen `template_id`. El seed de demostración ya los carga, y las bases existentes conservan esos controles como cargados a mano.
- **Contraste sin perder el sistema de colores**: el verde, el ámbar y el rojo siguen reservados para estados. Se resolvió separando el tono de texto del de relleno y sumando el azul solo para lo informativo.
- **Trabajo en dos repos con una sola rama**: el backend y el frontend avanzaron juntos, con los mismos commits por tema, y se integraron en un PR por repo (#29 y #37).

# User Stories

## Historias incluidas

| Clave | Historia | Sprint |
|---|---|---|
| CAM-160 | Cambiarle el nombre a la sección "Cubiertas" a "Neumáticos" | 10 |
| CAM-161 | Sección para remolques en los vehículos | 10 |
| CAM-162 | Poder quitar una plantilla de checklist aplicada a un vehículo | 10 |
| CAM-163 | Cambiar la UI | 10 |

## CAM-160 - Cambiarle el nombre a la sección "Cubiertas" a "Neumáticos"

Sprint: 10.

### Actor/es
- Admin
- Chofer

### Funcionalidad
Como admin, quiero que la sección de cubiertas se llame "Neumáticos", para que se use el mismo nombre en toda la aplicación.

### Valor aportado
El checklist ya decía "Neumáticos" y el inventario decía "Cubiertas": la misma cosa con dos nombres. Con uno solo, el chofer y el admin hablan de lo mismo.

### Criterios de aceptación
- Quiero ver "Neumáticos" en el menú de Vehículos, en el inventario, en el detalle del vehículo, en el pre-viaje y en los avisos.
- Los textos respetan el género: "Ningún neumático", "Montado", "Pinchado", "Dado de baja".
- La dirección del inventario pasa a `/vehiculos/neumaticos`, y la anterior redirige.
- Los códigos que usa la API no cambian.

## CAM-161 - Sección para remolques en los vehículos

Sprint: 10.

### Actor/es
- Chofer
- Admin

### Funcionalidad
Como chofer, quiero revisar el remolque que llevo junto con el vehículo que lo arrastra, para que un remolque con un problema no salga de viaje.

### Valor aportado
Un remolque era un dato del vehículo que lo arrastra, pero nadie lo inspeccionaba. Ahora tiene su checklist, sus defectos y su historial, igual que cualquier vehículo.

### Criterios de aceptación
- En el pre-viaje, al final del checklist del vehículo, reviso el remolque que sale, sea el que elegí o el que ya estaba enganchado.
- El remolque tiene sus propios controles (enganche, mangueras de aire y cable, luces, neumáticos, frenos, patas de apoyo, carga y paragolpes). El acoplado no tiene "patas de apoyo" y su enganche es "lanza y perno".
- El admin configura el checklist de cada remolque como el de cualquier vehículo: quita controles base, agrega propios y aplica plantillas, también al darlo de alta.
- Un defecto bloqueante en el remolque deja el viaje cerrado al abrirlo, y el vehículo no sale.
- Un remolque que ya no podía salir se marca en el selector y el pre-viaje pide cambiarlo.
- En el post-viaje veo "El remolque volvió en OK" tildado. Si lo destildo, se despliegan los controles de daños nuevos, luces, neumáticos y enganche.
- Si el remolque tiene un defecto bloqueante, igual puedo cerrar el viaje.
- Los defectos del remolque quedan a nombre del remolque, y su post-viaje queda en su historial.
- El control "Neumáticos" está siempre en el pre y el post-viaje del vehículo y del remolque, no se puede quitar y arranca en OK.
- Al marcar "Neumáticos" con defecto se despliega el dibujo, también en el remolque, para elegir la cubierta afectada.
- Todo funciona sin conexión: se guardan las respuestas y las fotos del remolque.
- Quiero configurar el checklist del post-viaje de cada vehículo y de cada remolque, con un selector "Pre-viaje | Post-viaje": quito controles base, agrego propios y los elimino. Los kilómetros finales no se pueden quitar.
- Las plantillas pueden traer controles del post-viaje, y al aplicarse cada uno va a su checklist.

## CAM-162 - Poder quitar una plantilla de checklist aplicada a un vehículo

Sprint: 10.

### Actor/es
- Admin

### Funcionalidad
Como admin, quiero quitar una plantilla de checklist de un vehículo al que se la apliqué, para corregir un error sin borrar los controles uno por uno.

### Valor aportado
Aplicar una plantilla a un vehículo equivocado obligaba a eliminar sus controles de a uno. Ahora se deshace en un paso.

### Criterios de aceptación
- Quiero ver a qué vehículos se aplicó cada plantilla.
- En el modal de la plantilla, los vehículos que ya la tienen aparecen tildados: tildar aplica y destildar quita, con un aviso antes de confirmar.
- Desde el checklist de un vehículo, el botón pasa a "Quitar plantilla" si ya la tiene.
- Quitar la plantilla borra solo los controles que vinieron de ella. Lo que el vehículo ya tenía no se toca.
- Las inspecciones viejas conservan el nombre de los controles quitados.
- Se puede quitar también de un vehículo dado de baja.
- Si borro la plantilla, sus controles quedan en los vehículos como cargados a mano.

## CAM-163 - Cambiar la UI

Sprint: 10.

### Actor/es
- Chofer
- Técnico
- Admin

### Funcionalidad
Como usuario, quiero que la aplicación se lea mejor y que las pantallas me muestren lo que necesito en cada momento, para trabajar más rápido, también al sol y desde el celular.

### Valor aportado
Aplica lo medido en la auditoría de UI/UX de la entrega anterior: los textos de estado no llegaban al contraste mínimo, y el chofer con un viaje abierto tenía que pasar por la flota para hacer lo único que le importaba.

### Criterios de aceptación
- Los textos de estado (disponible, en viaje, no disponible, por vencer, vencido) llegan al contraste mínimo de 4,5:1.
- Hay un estado informativo azul, y los estados de las órdenes de trabajo coinciden entre el admin y el técnico: "En proceso" en azul y "En espera" en ámbar.
- El foco del teclado se ve en todas las pantallas.
- Como chofer, con un viaje abierto (propio o guardado sin señal), veo "Mi viaje" y no la flota: el viaje, "Cerrar viaje", "Cargar combustible" y "Reportar un problema".
- Combustible solo se carga durante el viaje y con señal; no puedo reportar un problema mientras el pre-viaje siga sin enviarse.
- Si escaneo el QR de otro vehículo con un viaje abierto, veo "Tenés un viaje abierto con …" y sigo en mi viaje.
- Como chofer, quiero buscar un vehículo por patente en la flota, sin importar mayúsculas, espacios, guiones o puntos.
- Como admin, quiero buscar en Vehículos por patente, marca o modelo, sin importar mayúsculas, tildes, espacios o guiones.
- Los vehículos dados de baja están en la pestaña "Dados de baja", junto a "Vehículos" y "Remolques", cada una con su cantidad.

## Pendiente para la Entrega 5

- **CAM-73 - Proteger la API con el JWT y permisos por rol**, incluido que el técnico solo vea sus propias órdenes de trabajo.
- **CAM-131 - Deploy con HTTPS**: hace falta para imprimir los QR con la dirección definitiva, para las push en celulares y para correr el servidor en hora argentina.
- **CAM-132 - Instalar Fleet Maintenance como app (PWA)**, que también resolvería abrir la app por primera vez sin conexión.
- **CAM-33 - Chofer asignado a cada vehículo**: hoy que haya un solo viaje abierto por chofer es una regla solo del frontend.
- **CAM-129 - Cerrar el ciclo del DVIR**: el técnico certifica la reparación y el chofer la confirma.
- **CAM-128 - Licencia de conducir del chofer y su vencimiento**, y **CAM-55 - Cierre forzado de un viaje por el admin**.
- **CAM-138 - Viajes e inspecciones de toda la flota en una sola pantalla**, **CAM-70 - Agenda del técnico**, **CAM-116 - Km de referencia en la inspección** y **CAM-158 - Talleres externos como proveedores**.
- Los hallazgos de la auditoría de UI/UX que quedan abiertos, como la navegación persistente del admin, una cola de "qué atender hoy" en el Resumen y un pre-viaje más corto con la acción principal siempre a mano.
