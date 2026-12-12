# Presentación escrita de TaskFlow

## 1. Proyecto

- Repositorio: https://github.com/alex167j/TaskFlow
- APK: https://github.com/alex167j/TaskFlow/raw/main/docs/apk/taskflow-1.0.0.apk
- Problema que resuelve: los estudiantes de quinto nivel pierden sus pendientes
  entre notas sueltas, capturas y chats. TaskFlow reúne las tareas en un solo
  lugar, con prioridad, estado y fecha límite, y las conserva en un servicio
  HTTP de práctica.
- Usuario objetivo: estudiante universitario de quinto nivel que organiza
  trabajos, talleres y exámenes de varias materias desde un teléfono Android.
- Historial: el repositorio muestra **más de 16 commits** del curso, incluido
  el commit final de esta entrega.

## 2. Resultado de la aplicación

![Listado remoto de tareas](capturas/01-lista.png)

**Listado:** la app consulta la API al abrirse y muestra las tareas con su
prioridad, estado y controles de búsqueda y filtro.

![Detalle de una tarea](capturas/02-detalle.png)

**Detalle:** al tocar una tarjeta se abre la tarea completa, con su
descripción, prioridad, estado y las acciones para editarla o eliminarla.

![Formulario y validación](capturas/03-formulario.png)

**Formulario:** la pantalla «Nueva tarea» valida el título y la prioridad antes
de enviar el `POST`, y permite elegir una fecha límite opcional.

![Error recuperable y Reintentar](capturas/04-error.png)

**Error:** si la API no responde, el listado explica el problema y ofrece
**Reintentar** sin exponer URLs ni códigos HTTP.

## 3. Cómo funciona

- **Arquitectura:** View → ViewModel → Repository → TaskApiService → API.
  La vista no hace HTTP; el ViewModel publica los estados de carga, éxito,
  vacío y error; el Repository traduce los fallos a `TaskFailure`; el Service
  concentra las solicitudes con `dio`.
- **API y endpoints:** MantleDB, `https://mantledb.sh/v2`, espacio de nombres
  `taskflow-alexgc-2026-7a3c`. Se usan `GET /list/{ns}` y
  `GET /{ns}/tasks/{id}` para leer, `POST /{ns}/tasks/{id}` para crear,
  `PATCH /{ns}/tasks/{id}` para actualizar y `DELETE /{ns}/tasks/{id}` para
  eliminar.
- **Flujo comprobado:** con el APK release instalado se listaron las seis tareas
  de ejemplo, se abrió el detalle, se creó una tarea nueva, se editó su título,
  se marcó como completada, se eliminó con confirmación y se recuperó el
  listado con **Reintentar** después de activar el modo avión.
- **Pruebas:** `dart format lib test tool` sin cambios, `flutter analyze` sin
  problemas y `flutter test` con **59 pruebas aprobadas**. Las pruebas usan
  repositorios falsos y no dependen de internet.
- **Limitación conocida:** el espacio de nombres de MantleDB es público, sin
  autenticación ni garantía de producción; los ids los calcula la app y no hay
  caché local de tareas. La preferencia `user_name` es local y no constituye
  una cuenta de usuario.

## 4. APK

- Archivo: `docs/apk/taskflow-1.0.0.apk`
- Compilación: `flutter build apk --release`
- Firma: configuración de depuración del proyecto, conservada para la entrega
  del curso.
- Verificación: instalado con `flutter install --release` en un emulador Pixel 6
  con Android 15 (API 35); se comprobaron listado, detalle, alta, edición,
  cambio de estado, eliminación, error de red y recuperación.
