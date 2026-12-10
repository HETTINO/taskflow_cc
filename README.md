# TaskFlow

Aplicación Flutter para organizar las actividades del curso de Flutter y saber cuáles faltan por entregar.

**Problema:** necesito organizar las actividades del curso de Flutter y saber cuáles faltan por entregar.

**Usuario objetivo:** estudiante de séptimo nivel de Tecnologías de la Información que planifica sus entregas semanales.

## Funciones

- Lista de tareas cargada desde una API, con estados de carga, éxito, vacío y error.
- Detalle de una tarea, con opción de marcarla como completada.
- Crear, editar el título y eliminar tareas (POST, PATCH y DELETE).
- Mensajes de error comprensibles y botón **Reintentar**.
- Búsqueda por título y filtro "Solo pendientes".
- Nombre de usuario recordado entre sesiones (pantalla de Configuración).

## Requisitos

- Flutter SDK (el proyecto usa Dart `^3.13.7`, indicado en `pubspec.yaml`).
- Android SDK y un emulador, o un teléfono Android con la depuración USB activada.
- Conexión a internet para consultar la API.
- Git, para clonar el repositorio.

## Instalación

```bash
git clone https://github.com/HETTINO/taskflow_cc.git
cd taskflow_cc
flutter pub get
flutter run
```

Si hay varios dispositivos conectados, `flutter devices` muestra sus identificadores y `flutter run -d <id>` elige uno.

## Por dónde empezar a leer el código

| Ruta | Qué contiene |
|---|---|
| `lib/main.dart` | Punto de entrada: crea el Repository y el ViewModel y arranca la app |
| `lib/app/taskflow_app.dart` | Rutas de la app (`/`, `/task/:id`, `/new`, `/settings`) |
| `lib/core/` | Tema, `TaskFailure` (errores), `UserPreferences` y `SettingsScreen` |
| `lib/features/tasks/domain/task.dart` | Modelo `Task` |
| `lib/features/tasks/data/` | `TaskRepository`, `RemoteTaskRepository` y `TaskApiService` (Dio) |
| `lib/features/tasks/presentation/` | Pantallas y `TasksViewModel` |
| `test/` | Pruebas automáticas y `FakeTaskRepository` |

## Arquitectura

```
View → ViewModel → Repository → TaskApiService → API
```

- **View** (`task_list_screen.dart`, `task_detail_screen.dart`, `task_form_screen.dart`): dibuja la interfaz con `context.watch` y nunca hace peticiones HTTP.
- **ViewModel** (`TasksViewModel`): guarda el estado (`isLoading`, `isSaving`, `errorMessage`, `query`, `onlyPending` y la lista de tareas) y avisa con `notifyListeners`.
- **Repository** (`TaskRepository`): contrato de acceso a los datos. `RemoteTaskRepository` es la implementación que usa la app y traduce los errores de Dio a `TaskFailure`.
- **TaskApiService**: único lugar donde se usa Dio y se conocen las rutas de la API.
- `LocalTaskRepository` es una implementación en memoria de las primeras sesiones; la app actual ya no la usa.

Navegación con `go_router` y estado con `provider`.

## Alcance de TaskFlow

### Historias de usuario y criterios de aceptación

1. Como estudiante, quiero listar mis tareas para ver qué debo hacer.
   - Criterio: la lista muestra título, prioridad y estado de cada tarea.
2. Como estudiante, quiero abrir una tarea para leer su descripción.
   - Criterio: al tocar una tarjeta aparece el detalle de la tarea elegida.
3. Como estudiante, quiero crear una tarea para registrar un pendiente.
   - Criterio: el formulario guarda una tarea válida y la lista la muestra.
4. Como estudiante, quiero editar una tarea para corregir sus datos.
   - Criterio: los cambios guardados aparecen en la lista y en el detalle.
5. Como estudiante, quiero eliminar una tarea terminada para limpiar la lista.
   - Criterio: después de confirmar, la tarea desaparece de la lista.

### Modelo de datos

**Task:**
- `id`: entero único
- `title`: texto
- `description`: texto
- `priority`: Alta, Media o Baja
- `isCompleted`: verdadero o falso
- `userId`: entero que identifica al usuario de prueba

### Requisitos no funcionales

- La navegación debe tener textos comprensibles.
- Un id inexistente debe mostrar un mensaje en vez de cerrar la app.

## API y limitaciones

TaskFlow obtiene sus tareas de JSONPlaceholder, una API pública de prueba, usando el cliente HTTP Dio.

- **URL base:** `https://jsonplaceholder.typicode.com`
- **Tiempos de espera:** 10 segundos para conectar y 10 para recibir la respuesta.
- **Parámetro `userId`:** filtra las tareas de un solo usuario. Se define en la constante `TaskApiService.userId` y su valor es `2`.

| Método | Ruta | Operación en la app |
|---|---|---|
| `GET` | `/todos?userId=2` | Cargar la lista |
| `POST` | `/todos` | Crear una tarea |
| `PATCH` | `/todos/{id}` | Editar el título |
| `DELETE` | `/todos/{id}` | Eliminar una tarea |

### Campos que llegan de la API

| Campo de la API | Campo en `Task` | Nota |
|---|---|---|
| `id` | `id` | Se usa como número entero. |
| `title` | `title` | Texto de la tarea. |
| `completed` | `isCompleted` | `fromJson` acepta `completed` o `isCompleted`. |
| `userId` | `userId` | Corresponde al usuario consultado. |

### Valores que TaskFlow completa por defecto

La API no entrega `description` ni `priority`, por lo que `Task.fromJson` usa estos valores cuando faltan:

- `description`: `Sin descripción (API)`
- `priority`: `Sin prioridad (API)`

Estos valores no vienen del servidor.

### Limitaciones conocidas

- **JSONPlaceholder simula las escrituras y no las conserva.** Responde como si guardara, pero al reiniciar la app o volver a consultar, las tareas creadas, editadas o eliminadas vuelven a su estado original.
- Al crear una tarea, la API responde siempre con el mismo `id` (201), por lo que dos tareas creadas seguidas comparten identificador.
- Editar o eliminar una tarea creada en la sesión puede fallar, porque ese `id` no existe realmente en el servidor.
- La API solo recibe `title`, `completed` y `userId`. La descripción, la prioridad y la fecha límite del formulario son datos locales y no se envían.
- **Marcar una tarea como completada es local:** solo se guarda en una copia en memoria (`RemoteTaskRepository.save`) y no se envía a la API. Al actualizar la lista, la tarea vuelve a su estado original.
- La búsqueda ignora mayúsculas, pero **distingue tildes** ("título" no coincide con "titulo").
- El nombre de usuario es una preferencia local, no una sesión autenticada.

## Estados de la lista de tareas

La pantalla "Mis tareas" distingue cuatro situaciones. `TasksViewModel` guarda el estado (`isLoading`, `errorMessage` y la lista de tareas) y `TaskListScreen` dibuja la pantalla correspondiente con `context.watch`.

| Estado | Qué se muestra | Acción disponible |
|---|---|---|
| Carga | Indicador circular de progreso | El icono de actualizar se desactiva para evitar consultas repetidas |
| Éxito | Una tarjeta por cada tarea | Tocar una tarea abre su detalle; también se puede actualizar con el icono o deslizando hacia abajo |
| Vacío | "No tienes tareas pendientes por ahora." | Botón **Volver a consultar** |
| Error | Mensaje según la causa (ver "Errores y recuperación") | Botón **Reintentar** |

**Diferencia entre vacío y error:** vacío es una respuesta válida (el servidor respondió `HTTP 200` con una lista sin tareas). Error significa que la consulta falló y no se sabe qué tareas hay.

### Cómo provocar cada estado

- **Carga:** iniciar la app o pulsar el icono de actualizar; el indicador aparece mientras llega la respuesta.
- **Éxito:** abrir la app con internet y con `userId = 2` en `TaskApiService`.
- **Vacío:** cambiar temporalmente `userId` a `9999` en `TaskApiService` y reiniciar la app. La API responde `HTTP 200` con una lista vacía. Después se restaura el valor `2`.
- **Error:** desactivar el Wi-Fi y los datos del celular y pulsar el icono de actualizar. Al reactivar internet y pulsar **Reintentar**, la lista se recupera sin reiniciar la app.

## Formulario de tareas

La pantalla "Nueva tarea" (`/new`) valida los datos antes de crear la tarea. Se abre con el botón flotante **Nueva tarea** de la lista.

| Campo | Regla | Mensaje de validación |
|---|---|---|
| Título | Obligatorio, entre 3 y 60 caracteres | "Escribe un título para tu tarea." / "El título debe tener al menos 3 caracteres." / "El título no puede pasar de 60 caracteres." |
| Descripción | Opcional | No tiene validación |
| Prioridad | Alta, Media o Baja (por defecto Media) | No necesita validación |
| Fecha límite | Opcional, con selector de calendario (`showDatePicker`) | No se exige para guardar; se puede quitar con ✕ |

**Cómo funciona:** `Form` agrupa los campos y `GlobalKey<FormState>` permite llamar a `validate()` al pulsar **Guardar**. Si todo es válido, `context.pop(draft)` devuelve un `TaskDraft` a la lista, que crea la tarea con un `POST` y muestra "Tarea creada" si la API respondió bien.

### Cómo probarlo

- **Título vacío:** pulsar Guardar sin escribir. Aparece el mensaje de título obligatorio.
- **Título de dos caracteres:** escribir `ab`. Aparece el mensaje de longitud mínima.
- **Formulario válido:** escribir un título de 3 o más caracteres. El formulario se cierra y aparece "Tarea creada".
- **Cancelar:** volver con la flecha ←. No se crea ninguna tarea.

## CRUD de tareas (POST, PATCH y DELETE)

TaskFlow crea, edita y elimina tareas mediante peticiones HTTP con Dio. La capa de datos sigue el recorrido: pantalla → `TasksViewModel` → `TaskRepository` → `TaskApiService` → API.

| Operación | Método HTTP | Endpoint | Dónde se usa en la app |
|---|---|---|---|
| Crear | `POST` | `/todos` | Botón **Nueva tarea** y formulario (`/new`) |
| Editar título | `PATCH` | `/todos/{id}` | Botón **Editar título** en el detalle |
| Eliminar | `DELETE` | `/todos/{id}` | Botón **Eliminar tarea** en el detalle, con diálogo de confirmación |

**Regla de éxito:** el mensaje de éxito ("Tarea creada", "Tarea actualizada") se muestra solo después del `await`, cuando la API respondió bien. Si la petición falla, el `catch` muestra un mensaje de error ("No se pudo crear la tarea", "No se pudo actualizar", "No se pudo eliminar la tarea") y la lista no cambia.

### Cómo probarlo

- **Crear:** pulsar **Nueva tarea**, llenar el formulario y guardar. Aparece "Tarea creada" y la tarea queda al final de la lista.
- **Editar:** abrir una tarea original, pulsar **Editar título**, escribir un título de 3 o más caracteres y guardar. Aparece "Tarea actualizada".
- **Eliminar:** abrir una tarea original, pulsar **Eliminar tarea** y confirmar. La app vuelve a la lista sin esa tarea. Al pulsar **Cancelar** en el diálogo, la tarea se conserva.
- **Error:** desactivar el internet y repetir una operación. Aparece el mensaje de error y no el de éxito.

## Errores y recuperación

TaskFlow distingue los fallos de conexión, la espera agotada y las respuestas del servidor, y muestra un mensaje comprensible en lugar de detalles técnicos.

### Cómo se traduce un error

`RemoteTaskRepository.getTasks()` captura el `DioException` de Dio y lanza un `TaskFailure` (`lib/core/task_failure.dart`), una excepción propia del proyecto que solo lleva un mensaje para el usuario. `TasksViewModel.loadTasks()` captura `TaskFailure`, guarda el mensaje en `errorMessage` y la lista lo muestra con el botón **Reintentar**.

| Situación | Cómo se detecta | Mensaje que ve el usuario |
|---|---|---|
| Espera agotada | `connectionTimeout` o `receiveTimeout` | "El servidor tardó demasiado." |
| Respuesta del servidor | El error trae `response.statusCode` (4xx o 5xx) | "La API respondió con HTTP {código}." |
| Sin conexión | Cualquier otro `DioException` | "Revisa tu conexión a internet." |
| Datos inesperados | `FormatException` | "La API devolvió datos inesperados." |
| Error no previsto | Cualquier otra excepción | "Ocurrió un problema inesperado." |

El detalle técnico de los errores inesperados solo se imprime en la consola con `debugPrint`; nunca se muestra en pantalla.

### Control de envíos repetidos

`TasksViewModel` usa la bandera `isSaving`. Mientras una operación de escritura espera la respuesta, los botones **Nueva tarea**, **Editar título** y **Eliminar tarea** muestran "Guardando..." o se deshabilitan. La bandera vuelve a `false` en un bloque `finally`, de modo que se habilitan tanto si la petición salió bien como si falló. Así un toque rápido no envía dos peticiones y no duplica la tarea.

### Reintentos

Solo se ofrece reintento para la **carga de la lista** (`GET`), porque repetirla es seguro. Crear una tarea no se reintenta automáticamente: repetir un `POST` podría crear la misma tarea dos veces.

### Cómo probarlo

- **Sin conexión:** desactivar Wi-Fi y datos, pulsar el icono de actualizar y ver "Revisa tu conexión a internet.". Reactivar internet y pulsar **Reintentar**; la lista vuelve sin reiniciar la app.
- **Respuesta del servidor:** cambiar temporalmente `/todos` por `/ruta-inexistente` dentro de `getTasks`, reiniciar y ver "La API respondió con HTTP 404.". Restaurar la ruta y pulsar **Reintentar**.
- **Espera agotada (opcional):** cambiar `receiveTimeout` a `Duration(milliseconds: 1)` y actualizar. Restaurar `Duration(seconds: 10)` al terminar.

Las rutas y tiempos de prueba no se dejan en el commit.

## Preferencias de usuario

TaskFlow recuerda el nombre mostrado aunque se cierre la aplicación. Se guarda con `shared_preferences` (`SharedPreferencesAsync`) bajo la clave `user_name`, mediante la clase `UserPreferences` (`lib/core/user_preferences.dart`).

- **Pantalla:** Configuración (`/settings`), a la que se llega con el icono de engranaje de la lista.
- **Nombre inicial:** si todavía no hay nada guardado, se muestra "Estudiante".
- **Alcance:** es una preferencia local del dispositivo. **No es una sesión autenticada**: la API de práctica no pide autenticación, por eso no se guarda ningún token ni contraseña.
- **Encabezado:** la lista de tareas muestra "Hola, *nombre*" con el nombre guardado, y se actualiza al volver de Configuración.

## Búsqueda y filtros

La lista de tareas permite buscar por título y filtrar por estado sin volver a consultar la API.

- **Buscar por título:** compara el texto escrito con el título sin distinguir mayúsculas ni espacios sobrantes.
- **Solo pendientes:** oculta las tareas completadas.
- **Limpiar filtros:** borra el texto y apaga el interruptor para recuperar la lista completa.
- **Sin resultados:** si ninguna tarea cumple los filtros, se muestra "No hay resultados para estos filtros." Es un estado distinto de la lista remota vacía.
- **Limitación conocida:** la búsqueda ignora mayúsculas, pero **distingue tildes** ("título" no coincide con "titulo").

**Cómo funciona:** `TasksViewModel` conserva la lista original (`tasks`) y calcula `visibleTasks` a partir de ella con `query` y `onlyPending`. Un filtro solo cambia qué se muestra y no elimina datos. Los controles viven en `task_search_controls.dart`, con un `TextEditingController` propio para no perder el foco.

**Accesibilidad:** los botones con solo icono (Actualizar y Configuración) tienen `tooltip`, y el estado de cada tarea se indica con un icono además del color.

## Pruebas

```bash
flutter analyze
flutter test
```

`flutter analyze` revisa el código sin ejecutarlo y debe terminar con "No issues found!". `flutter test` ejecuta 5 pruebas automáticas que no dependen de internet: usan un `FakeTaskRepository` en memoria en lugar de consultar JSONPlaceholder.

| Archivo | Qué comprueba |
|---|---|
| `test/task_model_test.dart` | `Task.fromJson` convierte `completed` y completa los campos ausentes con valores por defecto |
| `test/tasks_view_model_test.dart` | El ViewModel queda vacío tras cargar cero tareas y guarda el mensaje cuando la carga falla |
| `test/task_widgets_test.dart` | El formulario rechaza un título vacío y la lista muestra el estado vacío |

`test/fake_task_repository.dart` es el Repository falso que usan las pruebas del ViewModel y de widgets.

## Capturas

| Pantalla | Captura |
|---|---|
| Lista de tareas | ![Lista de tareas](docs/capturas/lista.png) |
| Detalle de una tarea | ![Detalle de una tarea](docs/capturas/detalle.png) |
| Formulario de nueva tarea | ![Formulario de nueva tarea](docs/capturas/formulario.png) |
| Error de conexión con Reintentar | ![Error de conexión](docs/capturas/error.png) |