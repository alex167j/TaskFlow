# Presentación escrita de TaskFlow

## 1. Proyecto

- Repositorio: https://github.com/alex167j/TaskFlow
- APK: https://github.com/alex167j/TaskFlow/raw/main/docs/apk/taskflow-1.0.0.apk
  (también está en `docs/apk/taskflow-1.0.0.apk` dentro del repositorio)
- Problema que resuelve: los estudiantes de quinto nivel pierden sus pendientes
  entre notas sueltas, capturas y chats. TaskFlow reúne las tareas en un solo
  lugar, con prioridad, estado y fecha límite, y las conserva en un servicio
  HTTP de práctica.
- Usuario objetivo: estudiante universitario de quinto nivel que organiza
  trabajos, talleres y exámenes de varias materias desde un teléfono Android.
- Historial: el repositorio muestra más de 16 commits del curso, incluido el
  commit final de esta entrega.

## 2. Resultado de la aplicación

![Listado remoto de tareas](capturas/01-lista.png)

**Listado:** consulta la API y muestra las tareas con su prioridad, estado y
los controles de búsqueda y filtro.

![Detalle de una tarea](capturas/02-detalle.png)

**Detalle:** abre la tarea seleccionada con su descripción, prioridad, estado y
las acciones para editarla, completarla o eliminarla.

![Formulario y validación](capturas/03-formulario.png)

**Formulario:** la pantalla «Nueva tarea» valida el título y la prioridad antes
de enviar el `POST` y permite elegir una fecha límite opcional.

![Error recuperable y Reintentar](capturas/04-error.png)

**Error:** si la API no responde, el listado explica el problema y ofrece
**Reintentar** sin mostrar URLs ni códigos HTTP.

## 3. Cómo funciona

- **Arquitectura:** View → ViewModel → Repository → TaskApiService → API. La
  vista no hace HTTP; el ViewModel publica los estados de carga, éxito, vacío y
  error; el Repository traduce los fallos a `TaskFailure`; el Service concentra
  las solicitudes con `dio`.
- **API y endpoint utilizado:** MantleDB en `https://mantledb.sh/v2`, espacio de
  nombres `taskflow-alexgc-2026-7a3c`. Se usa `GET /list/{ns}` y
  `GET /{ns}/tasks/{id}` para leer, `POST /{ns}/tasks/{id}` para crear,
  `PATCH /{ns}/tasks/{id}` para actualizar y `DELETE /{ns}/tasks/{id}` para
  eliminar.
- **Flujo comprobado:** listar las seis tareas de ejemplo, abrir el detalle,
  crear una tarea, editarla, marcarla como completada, eliminarla con
  confirmación y recuperar el listado con **Reintentar** tras un error de red.
- **Pruebas:** `flutter analyze` sin problemas y `flutter test` con **59 pruebas
  aprobadas**; `dart format lib test tool` no produjo cambios. Las pruebas usan
  repositorios falsos y no dependen de internet.
- **Limitación conocida:** MantleDB es un espacio de práctica público, sin
  autenticación ni garantía de producción; los ids los calcula la app y no hay
  caché local de tareas. La preferencia `user_name` es local y no constituye una
  cuenta de usuario.

## 4. APK

- Archivo: `docs/apk/taskflow-1.0.0.apk`
- Compilación: `flutter build apk --release`
- Instalación: `flutter install --release` o
  `adb install -r docs/apk/taskflow-1.0.0.apk`
- Firma: configuración de depuración del proyecto, conservada para la entrega
  del curso.
- Verificación: instalado en un emulador Pixel 6 con Android 15 (API 35) y en
  un teléfono Motorola Z2352N con Android 13. En el emulador se comprobaron
  alta, edición, cambio de estado y eliminación; en ambos, listado, detalle,
  formulario, error de red y recuperación.
