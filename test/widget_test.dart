import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:flutter_application_1/main.dart';

void main() {
  testWidgets('signed-out users are prompted to sign in with Google', (
    tester,
  ) async {
    await tester.pumpWidget(
      MyApp(
        authService: _FakeAuthService(null),
        taskRepository: _FakeTaskRepository(),
      ),
    );
    await tester.pumpAndSettle();

    expect(
      find.text('Organize your chaos into effortless flow'),
      findsOneWidget,
    );
    expect(find.text('Continue with Google'), findsOneWidget);
    expect(find.text('Get Started'), findsNothing);
  });

  testWidgets('a new task can be created and stored', (tester) async {
    final repository = _FakeTaskRepository();
    addTearDown(repository.close);
    await _pumpSignedIn(tester, repository);

    await tester.tap(find.byKey(const Key('addTaskButton')));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byKey(const Key('taskTitleField')),
      'Prepare demo',
    );
    await tester.drag(find.byType(ListView), const Offset(0, -600));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('saveTaskButton')));
    await tester.pumpAndSettle();
    await tester.drag(find.byType(CustomScrollView), const Offset(0, -500));
    await tester.pumpAndSettle();

    expect(find.text('Prepare demo'), findsOneWidget);
    expect(repository.tasks.single.title, 'Prepare demo');
  });

  testWidgets('a task can be marked complete and saved', (tester) async {
    final repository = _FakeTaskRepository(_todayTasks());
    addTearDown(repository.close);
    await _pumpSignedIn(tester, repository);

    final checkbox = find.byKey(const Key('task-checkbox-1'));
    await tester.ensureVisible(checkbox);
    await tester.tap(checkbox);
    await tester.pumpAndSettle();

    expect(find.text('3 of 5 completed'), findsOneWidget);
    expect(
      repository.tasks.singleWhere((task) => task.id == '1').isCompleted,
      isTrue,
    );
  });
}

Future<void> _pumpSignedIn(
  WidgetTester tester,
  _FakeTaskRepository repository,
) async {
  await tester.pumpWidget(
    MyApp(
      authService: _FakeAuthService('test-user'),
      taskRepository: repository,
    ),
  );
  await tester.pumpAndSettle();
}

List<TaskItem> _todayTasks() {
  final today = DateTime.now();
  return List.generate(
    5,
    (index) => TaskItem(
      id: '${index + 1}',
      title: 'Task ${index + 1}',
      description: '',
      category: 'Work',
      priority: TaskPriority.medium,
      time: '3:00 PM',
      dueDate: today,
      isCompleted: index == 3 || index == 4,
    ),
  );
}

class _FakeAuthService implements AuthService {
  _FakeAuthService(this.userId);

  final String? userId;

  @override
  Stream<String?> get userIdChanges => Stream.value(userId);

  @override
  Future<void> signInWithGoogle() async {}

  @override
  Future<void> signOut() async {}
}

class _FakeTaskRepository implements TaskRepository {
  _FakeTaskRepository([List<TaskItem> tasks = const []]) : _tasks = tasks;

  List<TaskItem> _tasks;
  int _nextId = 0;
  final Map<String, StreamController<List<TaskItem>>> _controllers = {};

  List<TaskItem> get tasks => _tasks;

  @override
  Stream<List<TaskItem>> watchTasks(String userId) {
    final controller = _controllers.putIfAbsent(
      userId,
      () => StreamController<List<TaskItem>>.broadcast(sync: true),
    );
    return Stream<List<TaskItem>>.multi((events) {
      events.add(List.unmodifiable(_tasks));
      final subscription = controller.stream.listen(
        events.add,
        onError: events.addError,
      );
      events.onCancel = subscription.cancel;
    });
  }

  @override
  String newTaskId(String userId) => 'new-${_nextId++}';

  @override
  Future<void> saveTask(String userId, TaskItem task) async {
    _tasks = [..._tasks.where((existing) => existing.id != task.id), task];
    _controllers[userId]?.add(List.unmodifiable(_tasks));
  }

  Future<void> close() async {
    for (final controller in _controllers.values) {
      await controller.close();
    }
  }
}
