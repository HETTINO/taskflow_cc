# Presentación escrita de TaskFlow

## 1. Proyecto

- Repositorio: https://github.com/HETTINO/taskflow_cc
- APK: https://github.com/HETTINO/taskflow_cc/releases/tag/v1.0.0 (archivo `taskflow-v1.0.0.apk`, en la sección Assets)
- Problema que resuelve: organizar las actividades del curso de Flutter y saber cuáles faltan por entregar. La aplicación muestra las tareas en una lista, permite abrir su detalle, crear, editar y eliminar tareas, y buscarlas por título.
- Usuario objetivo: estudiante de séptimo nivel de Tecnologías de la Información que planifica sus entregas semanales.
- Historial: el repositorio muestra al menos 16 commits del curso.

## 2. Resultado de la aplicación

![Listado remoto de tareas](capturas/lista.png)

**Lista de tareas:** la pantalla principal consulta la API al abrir y muestra una tarjeta por tarea, con su título, prioridad y estado.

![Detalle de una tarea](capturas/detalle.png)

**Detalle:** al tocar una tarea se abre su información completa, con botones para marcarla como completada, editar su título o eliminarla.

![Formulario y validación](capturas/formulario.png)

**Formulario:** permite crear una tarea y valida el título antes de guardar.

![Error recuperable y Reintentar](capturas/error.png)

**Error de conexión:** sin internet, la lista muestra "Revisa tu conexión a internet." con el botón Reintentar, que recupera la lista sin reiniciar la app.

## 3. Cómo funciona

- **Arquitectura:** View → ViewModel → Repository → TaskApiService → API. Las pantallas no hacen peticiones HTTP: el estado vive en `TasksViewModel` y el acceso a los datos en `RemoteTaskRepository` y `TaskApiService`, que usa Dio.
- **API y endpoints:** JSONPlaceholder (`https://jsonplaceholder.typicode.com`), con `GET /todos?userId=2` para listar, `POST /todos` para crear, `PATCH /todos/{id}` para editar el título y `DELETE /todos/{id}` para eliminar.
- **Flujo comprobado:** listar, abrir el detalle, crear una tarea, editar un título, eliminar una tarea, provocar un error de conexión y recuperarse con Reintentar. Se probó también en el APK release instalado en un celular Android.
- **Pruebas:** `flutter analyze` termina con "No issues found!" y `flutter test` ejecuta 5 pruebas automáticas que pasan sin conexión.
- **Limitaciones conocidas:** JSONPlaceholder simula las escrituras y no las conserva, por lo que las tareas creadas, editadas o eliminadas vuelven a su estado original al reiniciar la app. Marcar una tarea como completada es un cambio local que no se envía a la API. La búsqueda ignora mayúsculas, pero distingue tildes.