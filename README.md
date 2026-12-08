# taskflow

A new Flutter project.

## Getting Started

This project is a starting point for a Flutter application.

A few resources to get you started if this is your first Flutter project:

- [Learn Flutter](https://docs.flutter.dev/get-started/learn-flutter)
- [Write your first Flutter app](https://docs.flutter.dev/get-started/codelab)
- [Flutter learning resources](https://docs.flutter.dev/reference/learning-resources)

For help getting started with Flutter development, view the
[online documentation](https://docs.flutter.dev/), which offers tutorials,
samples, guidance on mobile development, and a full API reference.


## Alcance de TaskFlow

**Problema:** necesito organizar las actividades del curso de Flutter y saber cuáles faltan por entregar.

**Usuario objetivo:** estudiante de séptimo nivel de Tecnologías de la Información que planifica sus entregas semanales.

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

### Tareas de ejemplo actuales

| id | Título | Prioridad | Estado |
|----|--------|-----------|--------|
| 1 | Instalar Flutter | Alta | Completada |
| 2 | Agregar estado a TaskFlow | Alta | Completada |
| 3 | Crear listado de tareas | Media | Completada |
| 4 | Navegar al detalle | Media | Completada |
| 5 | Especificar TaskFlow | Alta | Pendiente |

### Pantallas previstas

- **Lista:** tarjetas de tareas y acción para crear.
- **Detalle:** información completa y futuras acciones de editar o eliminar.
- **Formulario:** campos de título, descripción y prioridad.

### Requisitos no funcionales

- La navegación debe tener textos comprensibles.
- Un id inexistente debe mostrar un mensaje en vez de cerrar la app.

### Contrato de API que necesitaremos

| Método | Ruta | Operación |
|--------|------|-----------|
| GET | /tasks | Listar tareas |
| GET | /tasks/:id | Consultar detalle |
| POST | /tasks | Crear tarea |
| PATCH | /tasks/:id | Actualizar tarea |
| DELETE | /tasks/:id | Eliminar tarea |

La API concreta se elegirá después. Estas rutas son requisitos, no direcciones de un servidor ya conectado.


## API de tareas

TaskFlow obtiene sus tareas de JSONPlaceholder, una API pública de prueba, usando el cliente HTTP Dio.

- **URL exacta:** `https://jsonplaceholder.typicode.com/todos?userId=2`
- **Método:** `GET`
- **Parámetro `userId`:** filtra las tareas de un solo usuario. En el código se define en la constante `TaskApiService.userId`, y el valor elegido es `2`.

### Campos que llegan de la API

| Campo de la API | Campo en `Task` | Nota |
|---|---|---|
| `id` | `id` | Se usa como número entero. |
| `title` | `title` | Texto de la tarea. |
| `completed` | `isCompleted` | `fromJson` acepta `completed` o `isCompleted`. |
| `userId` | `userId` | Corresponde al usuario consultado. |

### Valores que TaskFlow completa por defecto

La API no entrega `description` ni `priority`, por lo que `Task.fromJson` usa estos valores de ejemplo cuando faltan:

- `description`: `Sin descripción (API)`
- `priority`: `Sin prioridad (API)`

Estos valores no vienen del servidor.

### Marcar una tarea sigue siendo local

Al marcar una tarea como completada, el cambio solo se guarda en una copia en memoria (`RemoteTaskRepository.save`). JSONPlaceholder no guarda cambios permanentes, así que al reiniciar la app la tarea vuelve a su estado original. Las operaciones remotas de escritura se estudiarán en sesiones posteriores.

### Recorrido de los datos

`main.dart` → `TasksViewModel.loadTasks()` → `RemoteTaskRepository.getTasks()` → `TaskApiService.getTasks()` → Dio hace `GET` → `Task.fromJson()` → `notifyListeners()` → la pantalla muestra la lista.

## Estados de la lista de tareas

La pantalla "Mis tareas" distingue cuatro situaciones. `TasksViewModel` guarda el estado (`isLoading`, `errorMessage` y la lista de tareas) y `TaskListScreen` dibuja la pantalla correspondiente con `context.watch`.

| Estado | Qué se muestra | Acción disponible |
|---|---|---|
| Carga | Indicador circular de progreso | El icono de actualizar se desactiva para evitar consultas repetidas |
| Éxito | Una tarjeta por cada tarea | Tocar una tarea abre su detalle; también se puede actualizar con el icono o deslizando hacia abajo |
| Vacío | "No tienes tareas pendientes por ahora." | Botón **Volver a consultar** |
| Error | "No pudimos cargar tus tareas. Revisa tu conexión a internet." | Botón **Reintentar** |

**Diferencia entre vacío y error:** vacío es una respuesta válida (el servidor respondió `HTTP 200` con una lista sin tareas). Error significa que la consulta falló y no se sabe qué tareas hay.

### Cómo provocar cada estado

- **Carga:** iniciar la app o pulsar el icono de actualizar; el indicador aparece mientras llega la respuesta.
- **Éxito:** abrir la app con internet y con `userId = 2` en `TaskApiService`.
- **Vacío:** cambiar temporalmente `userId` a `9999` en `TaskApiService` y reiniciar la app. La API responde `HTTP 200` con una lista vacía. Después se restaura el valor `2`.
- **Error:** desactivar el Wi-Fi y los datos del celular y pulsar el icono de actualizar. Al reactivar internet y pulsar **Reintentar**, la lista se recupera sin reiniciar la app.

### Nota

Actualizar vuelve a leer el servidor, por lo que una tarea marcada como completada de forma local puede volver a su estado original. Los cambios permanentes se estudiarán en las sesiones de CRUD.

## Formulario de tareas

La pantalla "Nueva tarea" (`/new`) valida los datos antes de preparar una tarea. Se abre con el botón flotante **Nueva tarea** de la lista.

| Campo | Regla | Mensaje de validación |
|---|---|---|
| Título | Obligatorio, entre 3 y 60 caracteres | "Escribe un título para tu tarea." / "El título debe tener al menos 3 caracteres." / "El título no puede pasar de 60 caracteres." |
| Descripción | Opcional | No tiene validación |
| Prioridad | Alta, Media o Baja (por defecto Media) | No necesita validación |
| Fecha límite | Opcional, con selector de calendario (`showDatePicker`) | No se exige para guardar; se puede quitar con ✕ |

**Cómo funciona:** `Form` agrupa los campos y `GlobalKey<FormState>` permite llamar a `validate()` al pulsar **Guardar**. Si todo es válido, `context.pop(draft)` devuelve un `TaskDraft` (título, descripción, prioridad y fecha opcional) a la lista, que muestra un mensaje de confirmación.

**Importante:** Guardar todavía no crea la tarea en la API. Solo valida y devuelve el borrador; en la sesión 10 se conectará con `POST`.

### Cómo probarlo

- **Título vacío:** pulsar Guardar sin escribir. Aparece el mensaje de título obligatorio.
- **Título de dos caracteres:** escribir `ab`. Aparece el mensaje de longitud mínima.
- **Formulario válido:** escribir un título de 3 o más caracteres. El formulario se cierra y la lista muestra "Formulario válido: ...".
- **Con fecha:** elegir un día en el calendario. El mensaje agrega "(para el dd/mm/aaaa)".
- **Cancelar:** volver con la flecha ←. No aparece ningún mensaje.

## CRUD de tareas (POST, PATCH y DELETE)

TaskFlow crea, edita y elimina tareas mediante peticiones HTTP con Dio. La capa de datos sigue el recorrido: pantalla → `TasksViewModel` → `TaskRepository` → `TaskApiService` → API.

| Operación | Método HTTP | Endpoint | Dónde se usa en la app |
|---|---|---|---|
| Crear | `POST` | `/todos` | Botón **Nueva tarea** y formulario (`/new`) |
| Editar título | `PATCH` | `/todos/{id}` | Botón **Editar título** en el detalle |
| Eliminar | `DELETE` | `/todos/{id}` | Botón **Eliminar tarea** en el detalle, con diálogo de confirmación |

**Regla de éxito:** el mensaje de éxito ("Tarea creada", "Tarea actualizada") se muestra solo después del `await`, cuando la API respondió bien. Si la petición falla, el `catch` muestra un mensaje de error ("No se pudo crear la tarea", "No se pudo actualizar", "No se pudo eliminar la tarea") y la lista no cambia.

**Qué envía la API:** solo `title`, `completed` y `userId`. La descripción y la prioridad son datos locales de TaskFlow y no se envían al servidor.

### JSONPlaceholder simula las escrituras

JSONPlaceholder responde como si guardara los cambios, pero **no los conserva**. Por eso:

- Al reiniciar la app o volver a consultar, las tareas creadas, editadas o eliminadas vuelven a su estado original.
- Al crear una tarea, la API responde siempre con el mismo `id` (201), por lo que dos tareas creadas seguidas comparten identificador.
- Editar o eliminar una tarea creada en la sesión puede fallar, porque ese `id` no existe realmente en el servidor.
- La fecha límite del formulario (sesión 9) no se envía ni se guarda, porque la API y el modelo `Task` no tienen ese campo.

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

`TasksViewModel` usa la bandera `isSaving`. Mientras una operación de escritura espera la respuesta, el botón **Nueva tarea** muestra "Guardando..." y se deshabilita. La bandera vuelve a `false` en un bloque `finally`, de modo que el botón se habilita tanto si la petición salió bien como si falló. Así un toque rápido no envía dos `POST` y no duplica la tarea.

### Reintentos

Solo se ofrece reintento para la **carga de la lista** (`GET`), porque repetirla es seguro. Crear una tarea no se reintenta automáticamente: repetir un `POST` podría crear la misma tarea dos veces.

### Cómo probarlo

- **Sin conexión:** desactivar Wi-Fi y datos, pulsar el icono de actualizar y ver "Revisa tu conexión a internet.". Reactivar internet y pulsar **Reintentar**; la lista vuelve sin reiniciar la app.
- **Respuesta del servidor:** cambiar temporalmente `/todos` por `/ruta-inexistente` dentro de `getTasks`, reiniciar y ver "La API respondió con HTTP 404.". Restaurar la ruta y pulsar **Reintentar**.
- **Espera agotada (opcional):** cambiar `receiveTimeout` a `Duration(milliseconds: 1)` y actualizar. Restaurar `Duration(seconds: 10)` al terminar.

Las rutas y tiempos de prueba no se dejan en el commit.

## Pruebas automáticas

TaskFlow incluye pruebas que no dependen de internet: usan un `FakeTaskRepository` en memoria en lugar de consultar JSONPlaceholder.

| Archivo | Qué comprueba |
|---|---|
| `test/task_model_test.dart` | `Task.fromJson` convierte `completed` y completa los campos ausentes con valores por defecto |
| `test/tasks_view_model_test.dart` | El ViewModel queda vacío tras cargar cero tareas y guarda el mensaje cuando la carga falla |
| `test/task_widgets_test.dart` | El formulario rechaza un título vacío y la lista muestra el estado vacío |

`test/fake_task_repository.dart` es el Repository falso que usan las pruebas del ViewModel y de widgets.

**Cómo ejecutarlas:** `flutter test` desde la raíz del proyecto.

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

**Cómo funciona:** `TasksViewModel` conserva la lista original (`tasks`) y calcula `visibleTasks` a partir de ella con `query` y `onlyPending`. Un filtro solo cambia qué se muestra y no elimina datos. Los controles viven en `task_search_controls.dart`, con un `TextEditingController` propio para no perder el foco.

**Accesibilidad:** los botones con solo icono (Actualizar y Configuración) tienen `tooltip`, y el estado de cada tarea se indica con un icono además del color.