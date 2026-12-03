import 'package:flutter_test/flutter_test.dart';
import 'package:taskflow/features/tasks/presentation/tasks_view_model.dart';

import 'fake_task_repository.dart';

void main() {
  test('lista vacía después de cargar cero tareas', () async {
    final model = TasksViewModel(FakeTaskRepository([]));
    await model.loadTasks();
    expect(model.isEmpty, isTrue);
    expect(model.errorMessage, isNull);
  });

  test('guarda el mensaje cuando la carga falla', () async {
    final model = TasksViewModel(FakeTaskRepository([], shouldFail: true));
    await model.loadTasks();
    expect(model.errorMessage, 'Revisa tu conexión a internet.');
    expect(model.tasks, isEmpty);
    expect(model.isLoading, isFalse);
  });
}
