# TaskFlow

Aplicación Android de gestión de tareas desarrollada con Flutter en el curso
**De interfaces Flutter a una app que conversa con una API**. Permite consultar,
crear, editar y eliminar tareas usando una API REST, con arquitectura
**MVVM + Repository**.

Esta es la documentación de entrega de la **Semana 8, sesión 16**: cualquier
persona debe poder instalar, ejecutar y comprender TaskFlow leyendo este
repositorio.

La presentación escrita de la entrega final, con las cuatro capturas y el APK,
está en [`docs/entrega-final.md`](docs/entrega-final.md). También se incluye
[`docs/entrega-final.pdf`](docs/entrega-final.pdf) para subir el documento a la
plataforma del curso.

---

## TaskFlow

TaskFlow reúne en un solo lugar las tareas académicas de una persona, con su
prioridad, estado y fecha límite. La aplicación consulta y escribe en un
servicio HTTP de práctica; no usa datos locales como fuente principal.

### Problema

Los estudiantes de quinto nivel organizan sus pendientes académicos en notas
sueltas, capturas de pantalla y mensajes de chat. Esa información se pierde
fácilmente, no se puede priorizar y no está disponible cuando cambian de
dispositivo.

TaskFlow resuelve el problema con un lugar único para registrar tareas,
marcar su prioridad y estado, y consultarlas desde cualquier momento mediante
un servicio REST.

### Usuario objetivo

| Aspecto | Descripción |
|---|---|
| Perfil | Estudiante universitario de quinto nivel |
| Edad | 18 a 25 años |
| Dispositivo | Smartphone Android de gama media |
| Contexto | Organiza trabajos, talleres y exámenes de varias materias |
| Necesidad | Saber qué debe hacer, con qué prioridad y qué ya completó |

### Alcance

**Incluye**

- Listado de tareas con estados de carga, vacío y error.
- Detalle de una tarea.
- Creación, edición y eliminación con validaciones y confirmación.
- Búsqueda y filtros por texto, prioridad y estado.
- Preferencias locales (nombre visible).
- Manejo de errores de red, servidor y validación con opción de reintentar.

**No incluye (en esta versión del curso)**

- Autenticación con cuentas reales y tokens de sesión.
- Notificaciones push y sincronización en tiempo real.
- Versión para iOS o escritorio como entrega final.
- Almacenamiento local sin conexión.

### Historias de usuario

1. **Consultar el listado**
   Como estudiante quiero ver todas mis tareas para saber qué tengo pendiente.
   - Criterios de aceptación: al abrir la app se muestra un indicador de carga;
     luego la lista o un mensaje de vacío; si falla la red, un mensaje de error
     con acción **Reintentar**. Cada tarjeta muestra título, descripción corta,
     prioridad y estado.

2. **Ver el detalle**
   Como estudiante quiero abrir una tarea para revisar su información completa.
   - Criterios de aceptación: tocar una tarjeta navega a `/task/:id`; el detalle
     muestra todos los campos; al regresar, el listado se conserva tal como
     estaba.

3. **Crear una tarea**
   Como estudiante quiero registrar una tarea con título, descripción y
   prioridad para no olvidarla.
   - Criterios de aceptación: el título y la prioridad son obligatorios y se
     validan antes de enviar; la descripción y la fecha límite son opcionales;
     al guardar se muestra una confirmación y la tarea aparece en el listado.

4. **Editar una tarea**
   Como estudiante quiero modificar una tarea existente para corregir datos o
   actualizar su estado.
   - Criterios de aceptación: el formulario se precarga con los datos actuales;
     si la actualización falla, los datos escritos no se pierden; el listado
     refleja los cambios sin reiniciar la app.

5. **Eliminar una tarea**
   Como estudiante quiero eliminar tareas con confirmación previa para evitar
   borrar información por accidente.
   - Criterios de aceptación: se muestra un diálogo de confirmación; cancelar no
     elimina nada; tras eliminar, la tarea desaparece del listado; un error de
     red muestra un mensaje recuperable.

### Modelo principal: `Task`

Representa una tarea del dominio (no un elemento de interfaz). Implementado en
`lib/features/tasks/domain/task.dart`.

| Campo | Tipo Dart | Tipo JSON | Descripción |
|---|---|---|---|
| `id` | `int` | número | Identificador único asignado por la app |
| `title` | `String` | texto | Título breve de la tarea |
| `description` | `String` | texto | Detalle de lo que se debe hacer |
| `priority` | `TaskPriority` | texto | `high`, `medium` o `low` |
| `status` | `TaskStatus` | texto | `pending` o `completed` |
| `userId` | `int` | número | Usuario propietario de la tarea |
| `dueDate` | `DateTime?` | texto ISO 8601 o ausente | Fecha límite opcional (sesión 9) |

Ejemplo de respuesta JSON:

```json
{
  "id": 12,
  "title": "Entregar informe del taller",
  "description": "Redactar el informe con los avances de la semana",
  "priority": "high",
  "status": "pending",
  "userId": 1,
  "dueDate": "2026-12-05"
}
```

### Bocetos de las tres pantallas principales

#### Listado (`/`)

```text
┌─────────────────────────────┐
│  TaskFlow            [≡]    │  AppBar
├─────────────────────────────┤
│  ¡Hola, Estudiante!         │
│  Organiza tu día...         │
│  Tienes 3 tareas pendientes │
│                             │
│ ┌─────────────────────────┐ │
│ │ Título de la tarea  ... │ │
│ │ Descripción corta       │ │
│ │ 🔥 Prioridad: Alta   ›  │ │
│ └─────────────────────────┘ │
│ ┌─────────────────────────┐ │
│ │ Título de la tarea  ... │ │
│ │ Descripción corta       │ │
│ │ ↓ Prioridad: Baja    ›  │ │
│ └─────────────────────────┘ │
│              ( + )          │  Botón flotante: nueva tarea
└─────────────────────────────┘
```

Estados previstos: **carga** (indicador centrado), **vacío** (mensaje, acción
para actualizar y botón flotante para crear) y **error** (mensaje y botón
**Reintentar**).

#### Detalle (`/task/:id`)

```text
┌─────────────────────────────┐
│  <  Detalle de tarea        │
├─────────────────────────────┤
│  Título de la tarea         │
│  ✅ Completada              │
│  🔥 Prioridad: Alta         │
│                             │
│  Descripción                │
│  Texto completo de la tarea │
│                             │
│  [ Editar ]   [ Eliminar ]  │
└─────────────────────────────┘
```

#### Formulario (`/new` y `/task/:id/edit`)

```text
┌─────────────────────────────┐
│  <  Nueva tarea             │
├─────────────────────────────┤
│  Título *                   │
│  [________________________] │
│  Descripción (opcional)     │
│  [________________________] │
│  Prioridad *                │
│  (Alta) (Media) (Baja)      │
│  Fecha límite (opcional)    │
│  [ 📅 Sin fecha ]           │
│                             │
│      [ Guardar ]            │
└─────────────────────────────┘
```

La tarea nueva se registra como **pendiente**. En la edición se puede cambiar
entre **Pendiente** y **Completada**.

## Requisitos

| Herramienta | Versión o nota |
|---|---|
| Flutter SDK | 3.47.9 estable (probado con esta versión) |
| Dart SDK | 3.13.7 o superior (`environment.sdk: ^3.13.7`) |
| Android SDK | Instalado y aceptado con `flutter doctor` |
| Dispositivo | Emulador Android o teléfono con depuración USB |
| Red | Conexión a internet para leer y escribir en la API de práctica |
| Git | Para clonar el repositorio |

La app no necesita claves, tokens ni cuentas: el servicio de práctica es
público. Para comprobar la versión instalada:

```bash
flutter --version
flutter doctor
```

## Instalación

Desde la raíz del repositorio:

```bash
git clone https://github.com/alex167j/TaskFlow.git
cd TaskFlow
flutter pub get
flutter devices
flutter run
```

Si hay más de un dispositivo conectado, indica el identificador que muestra
`flutter devices`:

```bash
flutter run -d <id-del-dispositivo>
```

Al abrir la app se consulta la API y se muestra el listado. La primera carga
puede tardar unos segundos; si falla, aparece un mensaje con **Reintentar**.

Opcionalmente, restaura las tareas de ejemplo del archivo `mock/tasks.json`:

```bash
dart run tool/seed_tasks.dart
```

Este comando borra las entradas `tasks/*` del espacio de nombres de práctica y
vuelve a crear las seis tareas iniciales. No es necesario para ejecutar la app.

### Instalar el APK de entrega

El APK release está en `docs/apk/taskflow-1.0.0.apk`. Con un dispositivo o
emulador Android conectado:

```bash
flutter devices
flutter install --release
```

También se puede instalar el archivo entregado directamente:

```bash
adb install -r docs/apk/taskflow-1.0.0.apk
```

## Arquitectura

TaskFlow sigue el flujo **View → ViewModel → Repository → TaskApiService → API**:

```text
View (pantallas y widgets)
   ↕
ViewModel (estado de interfaz: carga, datos, error)
   ↕
Repository (fuente de verdad de las tareas)
   ↕
TaskApiService (HTTP, JSON, encabezados y timeouts)
   ↕
API REST de práctica (MantleDB)
```

| Capa | Responsabilidad | Archivos principales |
|---|---|---|
| View | Muestra datos, captura acciones y comunica resultados con `SnackBar`. No hace HTTP. | `lib/features/tasks/presentation/` |
| ViewModel | Expone un único `TaskListStatus`, la lista, el error y las acciones del CRUD. | `tasks_view_model.dart` |
| Repository | Decide cómo obtener o escribir datos, entrega modelos `Task` y traduce errores a `TaskFailure`. | `task_repository.dart`, `remote_task_repository.dart`, `local_task_repository.dart` |
| API Service | Concentra URL base, métodos, encabezados, timeouts y conversión de respuestas. | `task_api_service.dart` |
| API | Guarda una entrada JSON por tarea. | `https://mantledb.sh/v2` |

- **View**: no hace peticiones HTTP; solo muestra datos, captura acciones y
  comunica el resultado con `SnackBar`.
- **ViewModel**: expone un único `TaskListStatus` (`initial`, `loading`,
  `success`, `empty`, `error`), la lista y el mensaje de error. Las acciones
  `createTask`, `updateTask`, `deleteTask` y `toggleCompleted` llaman al
  Repository y devuelven `null` si funcionó o un `TaskFailure` tipado si falló,
  sin modificar la lista. Se escucha con `provider` + `ChangeNotifier`
  (Semana 3, sesión 6).
- **Repository**: decide cómo obtener, transformar o escribir los datos,
  entrega modelos `Task` y traduce los errores de dio a `TaskFailure`; no
  conoce estados de interfaz.
- **API Service**: concentra URL base, métodos, encabezados, timeouts y
  conversión de respuestas (Semana 4). En la sesión 10 añade `POST`, `PATCH` y
  `DELETE`; en la 11 deja que `DioException` llegue al Repository, que la
  convierte en un fallo comprensible.

### Estructura actual del proyecto

```text
lib/
├── main.dart                          # Punto de entrada
├── app/
│   └── taskflow_app.dart              # TaskFlowApp, providers y router
├── core/
│   ├── app_theme.dart                 # Recursos visuales comunes
│   ├── settings_screen.dart           # Configuración del nombre visible
│   ├── task_failure.dart              # Errores tipados de red y API
│   └── user_preferences.dart          # Preferencia local user_name
└── features/
    └── tasks/
        ├── domain/
        │   └── task.dart              # Modelo + fromJson() y toJson()
        ├── data/
        │   ├── api_config.dart        # URL base y espacio de nombres
        │   ├── task_api_service.dart  # dio: GET, POST, PATCH y DELETE
        │   ├── task_repository.dart   # Contrato del repositorio
        │   ├── local_task_repository.dart  # Implementación en memoria
        │   └── remote_task_repository.dart # Implementación con la API
        └── presentation/
            ├── task_list_screen.dart      # Listado y sus estados
            ├── task_search_controls.dart  # Búsqueda y filtro de estado
            ├── task_form_screen.dart      # Formulario de creación y edición
            ├── task_detail_screen.dart    # Detalle + editar/eliminar
            ├── tasks_view_model.dart      # Estado y acciones del CRUD
            └── widgets/
                └── task_card.dart         # Tarjeta reutilizable

test/
├── widget_test.dart                   # Flujos de listado, formulario y CRUD
├── fake_task_repository.dart          # Fake en memoria sin red
├── task_search_test.dart              # Búsqueda, filtro y limpiar
├── task_widgets_test.dart             # Validación y estado vacío
├── settings_screen_test.dart          # Lectura y guardado del nombre
├── user_preferences_test.dart         # Preferencia user_name en memoria
├── tasks_view_model_test.dart         # Estados, reintento y escrituras
├── task_model_test.dart               # JSON de ida y vuelta y fecha
├── task_failure_test.dart             # Clasificación de errores de red/API
├── task_repository_test.dart          # CRUD local y traducción de errores
└── task_api_service_test.dart         # Verbos, rutas y cuerpos HTTP

tool/
├── seed_tasks.dart                    # Siembra la API de práctica
└── smoke_crud.dart                    # Comprueba GET, POST, PATCH y DELETE

mock/
└── tasks.json                         # Datos iniciales de ejemplo

docs/
├── entrega-final.md                   # Presentación escrita de la entrega
├── entrega-final.pdf                  # Versión para la plataforma del curso
├── apk/
│   └── taskflow-1.0.0.apk             # APK release instalable
└── capturas/
    ├── 01-lista.png                   # Listado con búsqueda y filtros
    ├── 02-detalle.png                 # Detalle de una tarea
    ├── 03-formulario.png              # Formulario de creación
    └── 04-error.png                   # Error recuperable
```

### Por dónde empezar

| Necesito… | Archivo |
|---|---|
| Cambiar la URL o el espacio de nombres de la API | `lib/features/tasks/data/api_config.dart` |
| Entender o modificar el modelo y el JSON | `lib/features/tasks/domain/task.dart` |
| Revisar las solicitudes HTTP | `lib/features/tasks/data/task_api_service.dart` |
| Cambiar el contrato de datos | `lib/features/tasks/data/task_repository.dart` |
| Ajustar estados, filtros o acciones | `lib/features/tasks/presentation/tasks_view_model.dart` |
| Cambiar el listado o sus estados | `lib/features/tasks/presentation/task_list_screen.dart` |
| Cambiar el formulario | `lib/features/tasks/presentation/task_form_screen.dart` |
| Cambiar el detalle | `lib/features/tasks/presentation/task_detail_screen.dart` |
| Agregar rutas o providers | `lib/app/taskflow_app.dart` |
| Ajustar la paleta o el tema | `lib/core/app_theme.dart` |
| Cambiar la preferencia local | `lib/core/user_preferences.dart` |
| Cambiar la pantalla de configuración | `lib/core/settings_screen.dart` |
| Escribir o revisar pruebas | `test/` |
| Sembrar o probar la API | `tool/seed_tasks.dart`, `tool/smoke_crud.dart` |

### Estados del listado (sesión 8)

| Estado | Cuándo ocurre | Qué ve la persona | Acción disponible |
|---|---|---|---|
| Carga | La consulta está en curso | Indicador circular y «Cargando tareas…» | — |
| Éxito | Llegaron una o más tareas | Saludo, contador y tarjetas | Tocar tarjeta; actualizar |
| Vacío | La consulta funcionó sin datos | Icono, mensaje y «Actualizar» | Botón o deslizar |
| Error | La consulta falló | Icono según el tipo, mensaje y «Reintentar» | Reintentar |

El ViewModel evita solicitudes duplicadas mientras hay una carga en curso y
limpia el error anterior al reintentar. Los mensajes no exponen URL, códigos
HTTP ni trazas: solo explican el problema y la acción posible.

### Formulario de creación y edición (sesiones 9 y 10)

El botón flotante del listado abre `/new`; el botón **Editar** del detalle abre
`/task/:id/edit`. Ambas rutas usan la misma pantalla (`TaskFormScreen`), que
usa `Form`, `TextFormField` y un `FormField<TaskPriority>` para validar sin
hacer HTTP:

| Campo | Obligatorio | Validación |
|---|---|---|
| Título | Sí | No vacío; al menos 3 caracteres; se recorta el texto |
| Descripción | No | Se guarda «Sin descripción» si está vacía |
| Prioridad | Sí | Debe elegirse Alta, Media o Baja |
| Estado | Solo al editar | Pendiente o Completada; al crear inicia pendiente |
| Fecha límite | No | Selector de fecha en español; se puede quitar |

En la edición, el formulario se precarga con los datos actuales. Mientras la
API responde, el botón se deshabilita y muestra «Guardando…» para impedir
envíos duplicados. Si la escritura falla, se muestra un `SnackBar`
recuperable y **los datos escritos se conservan**; si funciona, se confirma
con «Tarea creada.» o «Tarea actualizada.» y se vuelve a la pantalla anterior.

### CRUD remoto (sesión 10)

| Acción | Solicitud | Efecto en el listado | Confirmación |
|---|---|---|---|
| Crear desde `/new` | `POST` con `toJson()` | Se agrega la tarea devuelta | «Tarea creada.» |
| Editar desde el detalle | `PATCH` con `toJson()` | Se reemplaza la tarea por id | «Tarea actualizada.» |
| Marcar completada/pendiente | `PATCH` con `toJson()` | Se actualiza el estado por id | «Tarea actualizada.» |
| Eliminar desde el detalle | `DELETE` tras diálogo | Se quita la tarea por id | «Tarea eliminada.» |

Antes de eliminar se pide confirmación con el título de la tarea; **Cancelar**
no envía nada. Si una operación falla, el ViewModel devuelve un `TaskFailure`,
la lista no cambia y la pantalla muestra un mensaje que explica el problema.
Tras crear o eliminar se vuelve al listado; tras editar se vuelve al detalle,
que ya muestra los datos actualizados.

### Errores y resiliencia (sesión 11)

`RemoteTaskRepository` captura cada `DioException` y la convierte en un
`TaskFailure` tipado (definido en `lib/core/task_failure.dart`); el
`TaskApiService` solo conoce HTTP. La vista recibe un mensaje en español y, en
el listado, un icono distinto según el tipo de fallo:

| Tipo | Causa | Mensaje para la persona | Acción |
|---|---|---|---|
| `network` | Sin conexión o host inaccesible | «No hay conexión…» | Reintentar |
| `timeout` | Se superaron los 10 s | «La operación tardó demasiado…» | Reintentar |
| `server` | Respuesta 5xx | «El servidor no respondió correctamente…» | Reintentar |
| `validation` | Respuesta 400, 409 o 422 | «La API rechazó los datos…» | Corregir y reintentar |
| `notFound` | Respuesta 404 | «La tarea ya no existe…» | Actualizar listado |
| `unknown` | Cualquier otro error | «Ocurrió un error inesperado…» | Reintentar |

Medidas aplicadas:

- Timeouts de conexión, envío y recepción de 10 segundos.
- La validación local (título y prioridad) ocurre antes de cualquier solicitud.
- El formulario y la eliminación usan `_isSaving` / `_isDeleting` para impedir
  solicitudes duplicadas mientras hay una operación en curso.
- Los `SnackBar` de error incluyen la acción **Reintentar**; en el alta y la
  edición se reutilizan los datos ya escritos.
- El listado conserva su acción **Reintentar** y cambia el icono según el tipo
  de fallo (nube, servidor o alerta).
- Un espacio de nombres vacío (404 al listar) se interpreta como **lista
  vacía**, no como error. Si una tarea desaparece entre el listado y su
  lectura, se omite para no romper el resto de la lista.

### Pruebas sin red (sesión 12)

| Prueba | Archivo | Riesgo que cubre |
|---|---|---|
| Conversión de JSON | `test/task_model_test.dart` | Campos ausentes y `completed` remoto |
| Estado del ViewModel | `test/tasks_view_model_test.dart` | Lista vacía y fallo de carga |
| Validación del formulario | `test/task_widgets_test.dart` | Guardar no acepta un título vacío |
| Lista vacía | `test/task_widgets_test.dart` | Estado vacío sin consultar la API |

`test/fake_task_repository.dart` implementa el mismo contrato que
`TaskRepository` y permite provocar éxito, vacío o error de forma
determinista. Ninguna prueba usa dio ni internet.

### Preferencias locales (sesión 13)

`lib/core/user_preferences.dart` envuelve `SharedPreferencesAsync` y usa la
clave `user_name`. Si no hay valor guardado, `readName()` devuelve
«Estudiante». La pantalla `/settings`, accesible desde el botón
**Configuración** de la barra superior, carga el nombre, lo guarda sin espacios
sobrantes y confirma con «Nombre guardado».

Es una **preferencia local**, no una sesión autenticada: la API de práctica no
exige autenticación y la app no guarda contraseñas, tokens ni credenciales. El
nombre sobrevive al cierre completo de la aplicación; Hot Reload no sirve para
comprobar la persistencia.

### Búsqueda y filtros (sesión 14)

`TasksViewModel` conserva `tasks` como lista original y calcula
`visibleTasks` combinando dos criterios:

| Control | Efecto |
|---|---|
| «Buscar por título» | Coincidencia sin distinguir mayúsculas; ignora espacios sobrantes |
| «Solo pendientes» | Oculta las tareas completadas |
| «Limpiar filtros» | Borra el texto y desactiva el filtro |

Los controles viven en `TaskSearchControls` (`StatefulWidget` con su propio
`TextEditingController`) para que el cursor no pierda el foco. Un filtro solo
cambia lo que se muestra: no elimina datos del Repository ni sobrescribe la
lista cargada. Si no hay coincidencias se muestra «No hay resultados para
estos filtros.», distinto del estado vacío de la API.

## API y limitaciones

### URL y configuración

La URL base y el espacio de nombres se configuran en
`lib/features/tasks/data/api_config.dart`:

```dart
static const String baseUrl = 'https://mantledb.sh/v2';
static const String namespace = 'taskflow-alexgc-2026-7a3c';
```

TaskFlow usa **MantleDB**, un almacén JSON por HTTP sin registro. No usa
JSONPlaceholder para las escrituras.

### Endpoints

| Operación | Método | Endpoint de práctica | Cuerpo enviado | Respuesta |
|---|---|---|---|---|
| Listar | `GET` | `/list/{ns}` | — | `200` con `entries` |
| Detalle | `GET` | `/{ns}/tasks/{id}` | — | `200` con la tarea |
| Crear | `POST` | `/{ns}/tasks/{id}` | Tarea completa (`toJson()`) | `200` con `{"success": true}` |
| Actualizar | `PATCH` | `/{ns}/tasks/{id}` | Tarea completa (`toJson()`) | `200` con `{"success": true}` |
| Eliminar | `DELETE` | `/{ns}/tasks/{id}` | — | `200` con `{"success": true}` |

`{ns}` es `taskflow-alexgc-2026-7a3c`. El listado usa `/list/{ns}` para conocer
las rutas y luego consulta cada tarea con `/{ns}/tasks/{id}`. El identificador
lo calcula la app a partir del mayor id del listado, porque este servicio de
práctica no genera ids propios.

### Campos JSON

La app envía y recibe los campos del modelo `Task`: `id`, `title`,
`description`, `priority` (`high`, `medium`, `low`), `status` (`pending`,
`completed`), `userId` y, cuando existe, `dueDate` en formato ISO 8601. Si la
fecha no existe, `toJson()` envía `dueDate: null` para poder borrarla.
`Task.fromJson()` tolera campos ausentes y acepta `completed` como respaldo de
`status`.

### Qué es real y qué es simulado

- Los datos iniciales son **simulados**: `mock/tasks.json` contiene seis
  tareas de ejemplo y `dart run tool/seed_tasks.dart` las publica en el
  espacio de nombres.
- Las operaciones de la app **sí se envían por HTTP** a MantleDB (no son solo
  cambios en memoria) y sobreviven al reinicio de la app.
- La asignación de ids es **simulada por la app**, porque MantleDB no la
  ofrece. La app usa el mayor id conocido + 1.
- El espacio de nombres es público y de práctica: no hay autenticación, control
  de versiones ni garantía de disponibilidad. No debe usarse como
  almacenamiento de producción.
- El plan gratuito de MantleDB admite 100 entradas y 10 000 solicitudes por
  día.
- No se guardan claves, tokens ni contraseñas en el repositorio.

### Limitaciones conocidas

- Requiere conexión a internet; no hay caché local de tareas.
- El espacio de nombres puede ser modificado o resembrado por cualquier
  persona con la URL.
- Los ids se calculan en el cliente; dos dispositivos podrían intentar usar el
  mismo id al crear tareas a la vez.
- La interfaz está en español; no hay traducciones adicionales.
- La preferencia `user_name` es local al dispositivo y no identifica una
  cuenta.
- La entrega se centra en Android; las carpetas de iOS y escritorio no forman
  parte del flujo principal del curso.
- El APK de práctica usa la firma de depuración configurada por Flutter.

### Comprobación manual del ciclo CRUD

```bash
dart run tool/smoke_crud.dart
```

El script ejecuta `GET`, `POST`, `PATCH` y `DELETE` sobre una entrada temporal
y muestra el resultado en consola. No modifica las tareas de ejemplo.

## Pruebas

### Comandos

Desde la raíz del proyecto:

```bash
dart format lib test tool
flutter analyze
flutter test
```

`dart format` normaliza espacios y saltos de línea; `flutter analyze` detecta
imports, tipos y usos incorrectos; `flutter test` comprueba las reglas de
forma automática y sin depender de internet.

### Resultado de la última ejecución

| Comprobación | Resultado |
|---|---|
| `dart format lib test tool` | 31 archivos revisados, 0 cambios |
| `flutter analyze` | No issues found |
| `flutter test` | 59 pruebas aprobadas |
| `git diff --check` | Sin errores de espacios en blanco |

### Cobertura de las pruebas

| Archivo | Qué comprueba |
|---|---|
| `test/widget_test.dart` | Saludo, listado, navegación, detalle, error con reintento, vacío, formulario, fecha, edición y eliminación |
| `test/task_search_test.dart` | Búsqueda sin distinguir mayúsculas, filtro de pendientes y «Limpiar filtros» |
| `test/settings_screen_test.dart` | Lectura y guardado del nombre, y acceso desde el listado |
| `test/user_preferences_test.dart` | Valor por defecto, guardado sin espacios y persistencia entre instancias |
| `test/tasks_view_model_test.dart` | Transiciones de estado, reintento, solicitudes únicas, CRUD y filtros |
| `test/task_model_test.dart` | JSON de ida y vuelta, campos ausentes y fecha límite |
| `test/task_failure_test.dart` | Clasificación de errores de red y códigos HTTP |
| `test/task_repository_test.dart` | CRUD local y traducción de errores remotos |
| `test/task_api_service_test.dart` | Verbos, rutas, cuerpos y respuestas HTTP con un adaptador falso |
| `test/task_widgets_test.dart` | Validación del formulario y estado vacío |

Ninguna prueba usa la red real: los repositorios se sustituyen por
`FakeTaskRepository` o por adaptadores HTTP de prueba.

### Lista de verificación de la entrega

- [x] **La app inicia y consulta la API** — ejecución real contra MantleDB;
  el listado muestra las seis tareas sembradas.
- [x] **Lista y detalle muestran la tarea correcta** — captura de lista y
  captura de detalle de la tarea 1; la navegación se cubre en
  `widget_test.dart`.
- [x] **Crear, editar y eliminar muestran éxito o error** — pruebas «El
  formulario valida y agrega la tarea al listado», «El detalle permite editar y
  el listado refleja el cambio», «Eliminar pide confirmación y actualiza el
  listado», «Si falla el alta, el formulario conserva los datos» y «Si falla la
  eliminación, informa y permite reintentar».
- [x] **Reintentar recupera una carga fallida** — prueba «El error muestra
  Reintentar y recupera el listado».
- [x] **Filtros y preferencias funcionan** — pruebas de `task_search_test.dart`
  y `settings_screen_test.dart`.
- [x] **flutter analyze y flutter test terminan bien** — resultados de la tabla
  anterior.

## Capturas

Capturas tomadas de la aplicación real el **14 de diciembre de 2026**, desde el
APK release instalado en un teléfono Motorola Z2352N con Android 13, con las
seis tareas de `mock/tasks.json` cargadas desde la API de práctica. La captura
de error se tomó activando el modo avión para mostrar el estado recuperable.

### Lista

![Listado de tareas con búsqueda y filtros](docs/capturas/01-lista.png)

### Detalle

![Detalle de una tarea con prioridad, estado y acciones](docs/capturas/02-detalle.png)

### Formulario

![Formulario para crear una tarea](docs/capturas/03-formulario.png)

### Manejo de errores

![Estado de error con mensaje y botón Reintentar](docs/capturas/04-error.png)

## Revisión por pares

Para validar que el README basta por sí solo:

1. Clona el repositorio en una carpeta limpia.
2. Sigue únicamente la sección **Instalación**.
3. Abre el listado, una tarea y el formulario; prueba crear, editar, eliminar y
   filtrar.
4. Ejecuta los comandos de **Pruebas**.

Antes de subir cambios, comprueba que no se agregaron archivos privados ni
claves:

```bash
git diff --check
git status
```

El repositorio no incluye archivos `local.properties`, credenciales ni tokens.

## Avance por sesiones

| Semana | Sesiones | Estado |
|---|---|---|
| 1 | 1–2 | ✅ Bienvenida con estado y paleta propia |
| 2 | 3–4 | ✅ Listado estático con `TaskCard` y navegación `go_router` |
| 3 | 5 | ✅ Especificación, modelo con usuario y README |
| 3 | 6 | ✅ MVVM con `provider`: ViewModel, Repository y estructura por funcionalidades; marcar completada actualiza lista y detalle |
| 4 | 7 | ✅ `TaskApiService` con `dio`, `fromJson()` y tareas remotas |
| 4 | 8 | ✅ Estados de carga, éxito, vacío y error + `Reintentar` y actualización manual |
| 5 | 9 | ✅ Formulario «Nueva tarea» con validaciones, prioridad y fecha opcional |
| 5 | 10 | ✅ CRUD remoto: `POST`, `PATCH` y `DELETE`, edición, confirmación y `SnackBar` |
| 6 | 11 | ✅ Errores diferenciados, timeouts, envíos únicos y `Reintentar` |
| 6 | 12 | ✅ Pruebas de modelo, ViewModel y widgets con fake, sin red |
| 7 | 13 | ✅ Preferencia local `user_name` con `shared_preferences` y pantalla de configuración |
| 7 | 14 | ✅ Búsqueda por título, filtro «Solo pendientes», sin resultados y limpiar |
| 8 | 15 | ✅ Documentación de entrega, capturas, requisitos, arquitectura, API y limitaciones |
| 8 | 16 | ✅ APK release, instalación comprobada y presentación escrita |

### Cumplimiento de los codelabs (sesiones 1–16)

| Sesión | Evidencia en el proyecto |
|---|---|
| 1 | Bienvenida con nombre, mensaje motivacional, contador y paleta propia. |
| 2 | `StatefulWidget`, `setState()`, botones para agregar/completar y botón deshabilitado al llegar a cero. |
| 3 | Cinco tareas de ejemplo, `ListView.builder` y `TaskCard` con título, descripción, prioridad, estado y acción. |
| 4 | Rutas `/` y `/task/:id` con `go_router`; al volver, el listado se conserva. |
| 5 | README con problema, usuario, cinco historias, modelo, tres bocetos y endpoints de listar, detalle, crear, actualizar y eliminar. |
| 6 | Carpetas `app`, `core` y `features/tasks`; `domain`, `data`, `presentation`; Provider y acción para marcar completada. |
| 7 | `TaskApiService` con dio, `Task.fromJson()` y listado remoto. |
| 8 | Estados de carga, éxito, vacío y error; `Reintentar` y actualización manual. |
| 9 | `Form`, validación de título (mínimo 3), prioridad, fecha opcional y botón **Guardar**. |
| 10 | `POST`, `PATCH` y `DELETE`; confirmación antes de eliminar y `SnackBar` tras cada acción. |
| 11 | `TaskFailure` en `lib/core`, timeouts, distinción red/servidor/validación, envíos únicos y reintentos. |
| 12 | `FakeTaskRepository`, pruebas de JSON, estado vacío y fallo del ViewModel, validación del formulario y lista vacía sin internet. |
| 13 | `UserPreferences` con `SharedPreferencesAsync`, clave `user_name`, pantalla `/settings` y botón **Configuración**; preferencia local, no autenticación. |
| 14 | Búsqueda sin distinguir mayúsculas, filtro «Solo pendientes», mensaje sin resultados y «Limpiar filtros»; la lista original no se modifica. |
| 15 | README reorganizado con requisitos, instalación, arquitectura, estructura, API y limitaciones reales, pruebas, lista de verificación y capturas de lista, detalle, formulario y error. |
| 16 | `flutter build apk --release`, APK en `docs/apk/`, instalación en emulador, presentación `docs/entrega-final.md`, cuatro capturas y más de 16 commits remotos. |

## Cómo verificar el avance

```bash
dart format lib test tool
flutter analyze
flutter test
git diff --check
git status
```

La evidencia de la entrega es este README, la presentación
`docs/entrega-final.md`, el APK de `docs/apk/`, las capturas de
`docs/capturas/` y la salida de las comprobaciones anteriores.

---

Curso Flutter · Proyecto integrador TaskFlow · 2026
