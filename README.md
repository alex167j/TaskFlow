# TaskFlow

Aplicación Android de gestión de tareas desarrollada con Flutter en el curso
**De interfaces Flutter a una app que conversa con una API**. Permite consultar,
crear, editar y eliminar tareas usando una API REST, con arquitectura
**MVVM + Repository**.

---

## 1. Problema

Los estudiantes de quinto nivel organizan sus pendientes académicos en notas
sueltas, capturas de pantalla y mensajes de chat. Esa información se pierde
fácilmente, no se puede priorizar y no está disponible cuando cambian de
dispositivo.

TaskFlow resuelve el problema con un lugar único para registrar tareas,
marcar su prioridad y estado, y consultarlas desde cualquier momento mediante
un servicio REST.

## 2. Usuario objetivo

| Aspecto | Descripción |
|---|---|
| Perfil | Estudiante universitario de quinto nivel |
| Edad | 18 a 25 años |
| Dispositivo | Smartphone Android de gama media |
| Contexto | Organiza trabajos, talleres y exámenes de varias materias |
| Necesidad | Saber qué debe hacer, con qué prioridad y qué ya completó |

## 3. Alcance

**Incluye**

- Listado de tareas con estados de carga, vacío y error.
- Detalle de una tarea.
- Creación, edición y eliminación con validaciones y confirmación.
- Búsqueda y filtros por texto, prioridad y estado.
- Preferencias locales (tema y último filtro).

**No incluye (en esta versión del curso)**

- Autenticación con cuentas reales y tokens de sesión.
- Notificaciones push y sincronización en tiempo real.
- Versión para iOS o escritorio como entrega final.

## 4. Historias de usuario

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

## 5. Modelo principal: `Task`

Representa una tarea del dominio (no un elemento de interfaz). Implementado en
`lib/features/tasks/data/task.dart`.

| Campo | Tipo Dart | Tipo JSON | Descripción |
|---|---|---|---|
| `id` | `int` | número | Identificador único asignado por la API |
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

## 6. Boceto de las tres pantallas principales

### 6.1 Listado (`/`)

```text
┌─────────────────────────────┐
│  TaskFlow            [≡]    │  AppBar
├─────────────────────────────┤
│  ¡Hola, Alex!               │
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

### 6.2 Detalle (`/task/:id`)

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

### 6.3 Formulario (`/new` y `/task/:id/edit`)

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
│      [ Guardar tarea ]      │
└─────────────────────────────┘
```

La tarea nueva se registra como **pendiente**. En la edición se puede cambiar
entre **Pendiente** y **Completada**.

## 7. Operaciones del CRUD y API de práctica

La app cubre el ciclo CRUD completo. La URL base y el espacio de nombres se
configuran en `lib/features/tasks/data/api_config.dart`.

| Operación | Método | Endpoint de práctica | Cuerpo enviado | Respuesta |
|---|---|---|---|---|
| Listar | `GET` | `/list/{ns}` y luego `/{ns}/tasks/{id}` | — | `200` con `entries` y con cada tarea |
| Crear | `POST` | `/{ns}/tasks/{id}` | Tarea completa (`toJson()`) | `200` con `{"success": true}` |
| Actualizar | `PATCH` | `/{ns}/tasks/{id}` | Tarea completa (`toJson()`) | `200` con `{"success": true}` |
| Eliminar | `DELETE` | `/{ns}/tasks/{id}` | — | `200` con `{"success": true}` |

`{ns}` es el espacio de nombres definido en `api_config.dart`. El identificador
lo calcula la app a partir del mayor id del listado, porque este servicio de
práctica no genera ids propios.

### 7.1 API de práctica escribible (semanas 4 y 5)

El JSON del repositorio sigue siendo la fuente de las tareas de ejemplo, pero
las escrituras necesitan un servicio que acepte `POST`, `PATCH` y `DELETE`. Se
usa **MantleDB**, un almacén JSON por HTTP sin registro:

- URL base: `https://mantledb.sh/v2`
- Espacio de nombres: `taskflow-alexgc-2026-7a3c`
- Configuración: `lib/features/tasks/data/api_config.dart`
- Datos iniciales: [`mock/tasks.json`](mock/tasks.json), seis tareas en español.
- Siembra: `dart run tool/seed_tasks.dart` elimina las entradas `tasks/*` y
  vuelve a crear una por tarea del mock.
- Comprobación del ciclo completo: `dart run tool/smoke_crud.dart` ejecuta
  `GET`, `POST`, `PATCH` y `DELETE` sobre una entrada temporal y muestra el
  resultado en consola.
- Conversión: `Task.fromJson()` lee `priority` y `status` (y acepta `completed`
  como respaldo); `Task.toJson()` devuelve el mismo formato e incluye `dueDate`
  como ISO 8601 o `null` para poder borrar la fecha.
- Persistencia: a diferencia de la sesión 9, los cambios quedan en el servicio
  y sobreviven al reinicio de la app.
- Limitaciones: el espacio de nombres es público y sin autenticación, así que
  sirve solo para práctica; no hay generación de ids ni control de versiones.
  El plan gratuito admite 100 entradas y 10 000 solicitudes por día.

## 8. Arquitectura prevista

```text
View (pantallas y widgets)
   ↕
ViewModel (estado de interfaz: carga, datos, error)
   ↕
Repository (fuente de verdad de las tareas)
   ↕
API Service (HTTP, JSON, encabezados)
```

- **View**: no hace peticiones HTTP; solo muestra datos, captura acciones y
  comunica el resultado con `SnackBar`.
- **ViewModel**: expone un único `TaskListStatus` (`initial`, `loading`,
  `success`, `empty`, `error`), la lista y el mensaje de error. Las acciones
  `createTask`, `updateTask` y `deleteTask` llaman al Repository y devuelven
  `false` si la operación falla, sin modificar la lista. Se escucha con
  `provider` + `ChangeNotifier` (Semana 3, sesión 6).
- **Repository**: decide cómo obtener, transformar o escribir los datos y
  entrega modelos `Task`; no conoce estados de interfaz.
- **API Service**: concentra URL base, métodos, encabezados y conversión de
  respuestas (Semana 4). En la sesión 10 añade `POST`, `PATCH` y `DELETE`.

### 8.1 Estados del listado (sesión 8)

| Estado | Cuándo ocurre | Qué ve la persona | Acción disponible |
|---|---|---|---|
| Carga | La consulta está en curso | Indicador circular y «Cargando tareas…» | — |
| Éxito | Llegaron una o más tareas | Saludo, contador y tarjetas | Tocar tarjeta; actualizar |
| Vacío | La consulta funcionó sin datos | Icono, mensaje y «Actualizar» | Botón o deslizar |
| Error | La consulta falló | Mensaje comprensible y «Reintentar» | Reintentar |

El ViewModel evita solicitudes duplicadas mientras hay una carga en curso y
limpia el error anterior al reintentar. Los mensajes no exponen URL, códigos
HTTP ni trazas: solo explican el problema y la acción posible.

### 8.2 Formulario de creación y edición (sesiones 9 y 10)

El botón flotante del listado abre `/new`; el botón **Editar** del detalle abre
`/task/:id/edit`. Ambas rutas usan la misma pantalla (`TaskFormScreen`), que
usa `Form`, `TextFormField` y un `FormField<TaskPriority>` para validar sin
hacer HTTP:

| Campo | Obligatorio | Validación |
|---|---|---|
| Título | Sí | No vacío; se recorta el texto |
| Descripción | No | Se guarda «Sin descripción» si está vacía |
| Prioridad | Sí | Debe elegirse Alta, Media o Baja |
| Estado | Solo al editar | Pendiente o Completada; al crear inicia pendiente |
| Fecha límite | No | Selector de fecha en español; se puede quitar |

En la edición, el formulario se precarga con los datos actuales. Mientras la
API responde, el botón se deshabilita y muestra «Guardando…» para impedir
envíos duplicados. Si la escritura falla, se muestra un `SnackBar`
recuperable y **los datos escritos se conservan**; si funciona, se confirma
con «Tarea creada.» o «Tarea actualizada.» y se vuelve a la pantalla anterior.

### 8.3 CRUD remoto (sesión 10)

| Acción | Solicitud | Efecto en el listado | Confirmación |
|---|---|---|---|
| Crear desde `/new` | `POST` con `toJson()` | Se agrega la tarea devuelta | «Tarea creada.» |
| Editar desde el detalle | `PATCH` con `toJson()` | Se reemplaza la tarea por id | «Tarea actualizada.» |
| Eliminar desde el detalle | `DELETE` tras diálogo | Se quita la tarea por id | «Tarea eliminada.» |

Antes de eliminar se pide confirmación con el título de la tarea; **Cancelar**
no envía nada. Si una operación falla, el ViewModel devuelve `false`, la lista
no cambia y la pantalla muestra un mensaje que invita a revisar la conexión.
Tras crear o eliminar se vuelve al listado; tras editar se vuelve al detalle,
que ya muestra los datos actualizados.

## 9. Estructura actual del proyecto

```text
lib/
├── main.dart                          # Punto de entrada
├── app/
│   └── app.dart                       # TaskFlowApp, providers y router
├── core/
│   └── theme/app_theme.dart           # Recursos visuales comunes
└── features/
    └── tasks/
        ├── data/
        │   ├── api_config.dart        # URL base y espacio de nombres
        │   ├── task.dart              # Modelo + fromJson() y toJson()
        │   ├── task_api_service.dart  # dio: GET, POST, PATCH y DELETE
        │   └── task_repository.dart   # Contrato + repositorios API/local
        └── presentation/
            ├── tasks_screen.dart      # Listado
            ├── task_form_screen.dart  # Formulario de creación y edición
            ├── task_detail_screen.dart# Detalle + editar/eliminar
            ├── tasks_view_model.dart  # Estado y acciones del CRUD
            └── widgets/
                └── task_card.dart     # Tarjeta reutilizable

test/
├── widget_test.dart                   # Flujos de listado, formulario y CRUD
├── tasks_view_model_test.dart         # Estados, reintento y escrituras
├── task_model_test.dart               # JSON de ida y vuelta y fecha
├── task_repository_test.dart          # CRUD del repositorio local
└── task_api_service_test.dart         # Verbos, rutas y cuerpos HTTP

tool/
├── seed_tasks.dart                    # Siembra la API de práctica
└── smoke_crud.dart                    # Comprueba GET, POST, PATCH y DELETE
```

## 10. Avance por sesiones

| Semana | Sesiones | Estado |
|---|---|---|
| 1 | 1–2 | ✅ Bienvenida con estado y paleta propia |
| 2 | 3–4 | ✅ Listado estático con `TaskCard` y navegación `go_router` |
| 3 | 5 | ✅ Especificación, modelo con usuario y README |
| 3 | 6 | ✅ MVVM con `provider`: ViewModel, Repository y estructura por funcionalidades |
| 4 | 7 | ✅ `TaskApiService` con `dio`, `fromJson()` y tareas remotas |
| 4 | 8 | ✅ Estados de carga, éxito, vacío y error + `Reintentar` y actualización manual |
| 5 | 9 | ✅ Formulario «Nueva tarea» con validaciones, prioridad y fecha opcional |
| 5 | 10 | ✅ CRUD remoto: `POST`, `PATCH` y `DELETE`, edición, confirmación y `SnackBar` |
| 6–8 | 11–16 | ⏳ Resiliencia, pruebas, persistencia, búsqueda, documentación y APK |

## 11. Cómo ejecutar

Requisitos: Flutter 3.47 o superior, Android SDK y un dispositivo o emulador.

Requiere conexión a internet: la app lee y escribe en la API de práctica.

```bash
flutter pub get
dart run tool/seed_tasks.dart   # opcional: restaura las tareas de ejemplo
flutter devices
flutter run -d <id-del-dispositivo>
```

Calidad:

```bash
dart format .
flutter analyze
flutter test
```

---

Curso Flutter · Proyecto integrador TaskFlow · 2026
