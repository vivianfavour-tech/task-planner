import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:material_ui/material_ui.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/services.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'firebase_options.dart';

const _background = Color(0xFFF8F9FF);
const _surfaceLow = Color(0xFFEFF4FF);
const _surface = Colors.white;
const _ink = Color(0xFF0B1C30);
const _muted = Color(0xFF64647A);
const _primary = Color(0xFF4F46E5);
const _teal = Color(0xFF006B5F);
const _red = Color(0xFFBA1A1A);
const _amber = Color(0xFF885500);

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({
    super.key,
    this.authService,
    this.taskRepository,
  });

  final AuthService? authService;
  final TaskRepository? taskRepository;

  @override
  Widget build(BuildContext context) {
    final resolvedAuthService = authService ?? FirebaseGoogleAuthService();
    final resolvedTaskRepository =
        taskRepository ?? FirestoreTaskRepository();
    return MaterialApp(
      title: 'TaskFlow',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        scaffoldBackgroundColor: _background,
        colorScheme: ColorScheme.fromSeed(
          seedColor: _primary,
          surface: _background,
          primary: _primary,
          secondary: _teal,
        ),
        appBarTheme: const AppBarTheme(
          backgroundColor: _background,
          foregroundColor: _ink,
          elevation: 0,
          centerTitle: false,
        ),
        inputDecorationTheme: InputDecorationTheme(
          filled: true,
          fillColor: _surfaceLow,
          hintStyle: TextStyle(color: _muted.withValues(alpha: 0.8)),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(14),
            borderSide: BorderSide.none,
          ),
          contentPadding: const EdgeInsets.symmetric(
            horizontal: 16,
            vertical: 15,
          ),
        ),
      ),
      home: AuthGate(
        authService: resolvedAuthService,
        taskRepository: resolvedTaskRepository,
      ),
    );
  }
}

abstract interface class AuthService {
  Stream<String?> get userIdChanges;
  Future<void> signInWithGoogle();
  Future<void> signOut();
}

class FirebaseGoogleAuthService implements AuthService {
  FirebaseGoogleAuthService({
    FirebaseAuth? auth,
    GoogleSignIn? googleSignIn,
  }) : _auth = auth ?? FirebaseAuth.instance,
       _googleSignIn = googleSignIn ?? GoogleSignIn();

  final FirebaseAuth _auth;
  final GoogleSignIn _googleSignIn;

  @override
  Stream<String?> get userIdChanges =>
      _auth.authStateChanges().map((user) => user?.uid);

  @override
  Future<void> signInWithGoogle() async {
    if (kIsWeb) {
      await _auth.signInWithPopup(GoogleAuthProvider());
      return;
    }

    final googleUser = await _googleSignIn.signIn();
    if (googleUser == null) return;

    final googleAuth = await googleUser.authentication;
    final credential = GoogleAuthProvider.credential(
      accessToken: googleAuth.accessToken,
      idToken: googleAuth.idToken,
    );
    await _auth.signInWithCredential(credential);
  }

  @override
  Future<void> signOut() async {
    await _auth.signOut();
    if (!kIsWeb) await _googleSignIn.signOut();
  }
}

class AuthGate extends StatefulWidget {
  const AuthGate({
    required this.authService,
    required this.taskRepository,
    super.key,
  });

  final AuthService authService;
  final TaskRepository taskRepository;

  @override
  State<AuthGate> createState() => _AuthGateState();
}

class _AuthGateState extends State<AuthGate> {
  bool _isSigningIn = false;
  String? _signInError;
  late final Stream<String?> _userIdChanges = widget.authService.userIdChanges;

  Future<void> _signIn() async {
    setState(() {
      _isSigningIn = true;
      _signInError = null;
    });
    try {
      await widget.authService.signInWithGoogle();
    } on FirebaseAuthException catch (error) {
      if (mounted) setState(() => _signInError = error.message ?? error.code);
    } on PlatformException catch (error) {
      if (mounted) {
        setState(() => _signInError = error.message ?? 'Google sign-in failed.');
      }
    } finally {
      if (mounted) setState(() => _isSigningIn = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<String?>(
      stream: _userIdChanges,
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return _StartupErrorPage(
            message: 'Could not check your sign-in status: ${snapshot.error}',
          );
        }
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Scaffold(
            body: Center(child: CircularProgressIndicator()),
          );
        }

        final userId = snapshot.data;
        if (userId == null) {
          return WelcomePage(
            onContinue: _signIn,
            isSigningIn: _isSigningIn,
            error: _signInError,
          );
        }
        return TaskFlowShell(
          key: ValueKey(userId),
          userId: userId,
          authService: widget.authService,
          taskRepository: widget.taskRepository,
        );
      },
    );
  }
}

class _StartupErrorPage extends StatelessWidget {
  const _StartupErrorPage({required this.message});

  final String message;

  @override
  Widget build(BuildContext context) => Scaffold(
    body: Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Text(message, textAlign: TextAlign.center),
      ),
    ),
  );
}

enum TaskPriority { low, medium, high }

enum TaskFilter { all, today, upcoming, completed }

class TaskItem {
  const TaskItem({
    required this.id,
    required this.title,
    required this.description,
    required this.category,
    required this.priority,
    required this.time,
    required this.dueDate,
    this.isCompleted = false,
  });

  final String id;
  final String title;
  final String description;
  final String category;
  final TaskPriority priority;
  final String time;
  final DateTime dueDate;
  final bool isCompleted;

  bool get isDueToday => _sameDay(dueDate, DateTime.now());

  TaskItem copyWith({
    String? title,
    String? description,
    String? category,
    TaskPriority? priority,
    String? time,
    DateTime? dueDate,
    bool? isCompleted,
  }) {
    return TaskItem(
      id: id,
      title: title ?? this.title,
      description: description ?? this.description,
      category: category ?? this.category,
      priority: priority ?? this.priority,
      time: time ?? this.time,
      dueDate: dueDate ?? this.dueDate,
      isCompleted: isCompleted ?? this.isCompleted,
    );
  }
}

bool _sameDay(DateTime first, DateTime second) =>
    first.year == second.year &&
    first.month == second.month &&
    first.day == second.day;

abstract interface class TaskRepository {
  Stream<List<TaskItem>> watchTasks(String userId);
  String newTaskId(String userId);
  Future<void> saveTask(String userId, TaskItem task);
}

class FirestoreTaskRepository implements TaskRepository {
  FirestoreTaskRepository({FirebaseFirestore? firestore})
    : _firestore = firestore ?? FirebaseFirestore.instance;

  final FirebaseFirestore _firestore;

  CollectionReference<Map<String, dynamic>> _tasksFor(String userId) =>
      _firestore.collection('users').doc(userId).collection('tasks');

  @override
  Stream<List<TaskItem>> watchTasks(String userId) =>
      _tasksFor(userId).snapshots().map(
        (snapshot) => snapshot.docs
            .map(
              (document) => TaskItem(
                id: document.id,
                title: document.data()['title'] as String,
                description: document.data()['description'] as String,
                category: document.data()['category'] as String,
                priority: TaskPriority.values.byName(
                  document.data()['priority'] as String,
                ),
                time: document.data()['time'] as String,
                dueDate: (document.data()['dueDate'] as Timestamp).toDate(),
                isCompleted: document.data()['isCompleted'] as bool,
              ),
            )
            .toList(),
      );

  @override
  String newTaskId(String userId) => _tasksFor(userId).doc().id;

  @override
  Future<void> saveTask(String userId, TaskItem task) =>
      _tasksFor(userId).doc(task.id).set({
        'title': task.title,
        'description': task.description,
        'category': task.category,
        'priority': task.priority.name,
        'time': task.time,
        'dueDate': Timestamp.fromDate(task.dueDate),
        'isCompleted': task.isCompleted,
      });
}

class TaskFlowShell extends StatefulWidget {
  const TaskFlowShell({
    required this.userId,
    required this.authService,
    required this.taskRepository,
    super.key,
  });

  final String userId;
  final AuthService authService;
  final TaskRepository taskRepository;

  @override
  State<TaskFlowShell> createState() => _TaskFlowShellState();
}

class _TaskFlowShellState extends State<TaskFlowShell> {
  int _selectedTab = 0;
  TaskFilter _filter = TaskFilter.today;
  String _search = '';
  final TextEditingController _searchController = TextEditingController();
  late final Stream<List<TaskItem>> _taskStream = widget.taskRepository
      .watchTasks(widget.userId);
  List<TaskItem> _tasks = [];

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _saveTask(TaskItem task) async {
    try {
      await widget.taskRepository.saveTask(widget.userId, task);
    } on FirebaseException catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Could not save task: ${error.message ?? error.code}')),
      );
    }
  }

  Future<void> _signOut() async {
    try {
      await widget.authService.signOut();
    } on FirebaseAuthException catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Could not sign out: ${error.message ?? error.code}')),
      );
    } on PlatformException catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Could not sign out: ${error.message ?? 'Google sign-out failed.'}')),
      );
    }
  }

  Future<void> _openTaskForm({TaskItem? task}) async {
    final taskId = task?.id ?? widget.taskRepository.newTaskId(widget.userId);
    final result = await Navigator.of(context).push<TaskItem>(
      MaterialPageRoute(
        builder: (_) => TaskFormPage(task: task, newId: taskId),
      ),
    );
    if (result == null || !mounted) return;
    await _saveTask(result);
  }

  Future<void> _openTaskDetails(TaskItem task) async {
    final result = await Navigator.of(context).push<TaskItem>(
      MaterialPageRoute(
        builder: (_) => TaskDetailsPage(
          task: task,
          onEdit: () => Navigator.of(context).push<TaskItem>(
            MaterialPageRoute(
              builder: (_) => TaskFormPage(task: task, newId: task.id),
            ),
          ),
        ),
      ),
    );
    if (result != null && mounted) await _saveTask(result);
  }

  List<TaskItem> get _filteredTasks {
    final query = _search.trim().toLowerCase();
    return _tasks.where((task) {
      final matchesFilter = switch (_filter) {
        TaskFilter.all => true,
        TaskFilter.today => task.isDueToday,
        TaskFilter.upcoming => !task.isDueToday && !task.isCompleted,
        TaskFilter.completed => task.isCompleted,
      };
      final matchesTab = _selectedTab != 1 || !task.isDueToday;
      final matchesSearch =
          query.isEmpty ||
          task.title.toLowerCase().contains(query) ||
          task.category.toLowerCase().contains(query) ||
          task.description.toLowerCase().contains(query);
      return matchesFilter && matchesTab && matchesSearch;
    }).toList()..sort((a, b) {
      if (a.isCompleted != b.isCompleted) {
        return a.isCompleted ? 1 : -1;
      }
      return _priorityRank(b.priority).compareTo(_priorityRank(a.priority));
    });
  }

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<List<TaskItem>>(
      stream: _taskStream,
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return _StartupErrorPage(
            message: 'Could not load your tasks: ${snapshot.error}',
          );
        }
        if (!snapshot.hasData) {
          return const Scaffold(
            body: Center(child: CircularProgressIndicator()),
          );
        }
        _tasks = snapshot.data!;
        return _buildTaskFlow();
      },
    );
  }

  Widget _buildTaskFlow() {
    return Scaffold(
      body: SafeArea(
        child: _selectedTab == 3
            ? _profilePage()
            : _selectedTab == 2
            ? _projectsPage()
            : _homePage(),
      ),
      floatingActionButton: _selectedTab == 3
          ? null
          : FloatingActionButton(
              key: const Key('addTaskButton'),
              onPressed: _openTaskForm,
              backgroundColor: _primary,
              foregroundColor: Colors.white,
              elevation: 5,
              child: const Icon(Icons.add, size: 30),
            ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _selectedTab,
        onDestinationSelected: (index) => setState(() {
          _selectedTab = index;
          if (index == 1) _filter = TaskFilter.upcoming;
          if (index == 0) _filter = TaskFilter.today;
        }),
        backgroundColor: _surface,
        indicatorColor: const Color(0xFFE2DFFF),
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.check_box_outlined),
            selectedIcon: Icon(Icons.check_box),
            label: 'Today',
          ),
          NavigationDestination(
            icon: Icon(Icons.calendar_month_outlined),
            selectedIcon: Icon(Icons.calendar_month),
            label: 'Calendar',
          ),
          NavigationDestination(
            icon: Icon(Icons.grid_view_outlined),
            selectedIcon: Icon(Icons.grid_view),
            label: 'Projects',
          ),
          NavigationDestination(
            icon: Icon(Icons.person_outline),
            selectedIcon: Icon(Icons.person),
            label: 'Profile',
          ),
        ],
      ),
    );
  }

  Widget _homePage() {
    final visibleTasks = _filteredTasks;
    final todayTasks = _tasks.where((task) => task.isDueToday).toList();
    final completedToday = todayTasks.where((task) => task.isCompleted).length;
    final progress = todayTasks.isEmpty
        ? 0.0
        : completedToday / todayTasks.length;
    final title = _selectedTab == 1
        ? 'Upcoming tasks'
        : switch (_filter) {
            TaskFilter.all => 'All tasks',
            TaskFilter.today => 'Tasks for Today',
            TaskFilter.upcoming => 'Upcoming tasks',
            TaskFilter.completed => 'Completed tasks',
          };

    return CustomScrollView(
      keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
      slivers: [
        SliverPadding(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
          sliver: SliverToBoxAdapter(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _HomeHeader(
                  onProfileTap: () => setState(() => _selectedTab = 3),
                ),
                const SizedBox(height: 18),
                TextField(
                  controller: _searchController,
                  onChanged: (value) => setState(() => _search = value),
                  decoration: InputDecoration(
                    hintText: 'Search tasks, tags, or projects...',
                    prefixIcon: const Icon(Icons.search, color: _primary),
                    suffixIcon: _search.isEmpty
                        ? null
                        : IconButton(
                            tooltip: 'Clear search',
                            onPressed: () {
                              _searchController.clear();
                              setState(() => _search = '');
                            },
                            icon: const Icon(Icons.close),
                          ),
                  ),
                ),
                const SizedBox(height: 18),
                _ProductivityCard(
                  completed: completedToday,
                  total: todayTasks.length,
                  progress: progress,
                ),
                const SizedBox(height: 18),
                SizedBox(
                  height: 40,
                  child: ListView(
                    scrollDirection: Axis.horizontal,
                    children: TaskFilter.values.map((filter) {
                      final count = switch (filter) {
                        TaskFilter.all => _tasks.length,
                        TaskFilter.today =>
                          _tasks.where((task) => task.isDueToday).length,
                        TaskFilter.upcoming =>
                          _tasks
                              .where(
                                (task) => !task.isDueToday && !task.isCompleted,
                              )
                              .length,
                        TaskFilter.completed =>
                          _tasks.where((task) => task.isCompleted).length,
                      };
                      return Padding(
                        padding: const EdgeInsets.only(right: 8),
                        child: ChoiceChip(
                          label: Text('${_filterLabel(filter)}  $count'),
                          selected: _filter == filter,
                          onSelected: (_) => setState(() => _filter = filter),
                          showCheckmark: false,
                          selectedColor: _primary,
                          backgroundColor: const Color(0xFFE5EEFF),
                          labelStyle: TextStyle(
                            color: _filter == filter ? Colors.white : _ink,
                            fontWeight: FontWeight.w600,
                          ),
                          side: BorderSide.none,
                          padding: const EdgeInsets.symmetric(horizontal: 8),
                        ),
                      );
                    }).toList(),
                  ),
                ),
                const SizedBox(height: 18),
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        title,
                        style: const TextStyle(
                          color: _ink,
                          fontSize: 21,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    const Icon(Icons.swap_vert, size: 19, color: _muted),
                    const SizedBox(width: 4),
                    const Text('Priority', style: TextStyle(color: _muted)),
                  ],
                ),
              ],
            ),
          ),
        ),
        if (visibleTasks.isEmpty)
          const SliverFillRemaining(hasScrollBody: false, child: _EmptyTasks())
        else
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
            sliver: SliverList.separated(
              itemCount: visibleTasks.length,
              itemBuilder: (context, index) {
                final task = visibleTasks[index];
                return TaskCard(
                  task: task,
                  onTap: () => _openTaskDetails(task),
                  onToggle: () => _saveTask(
                    task.copyWith(isCompleted: !task.isCompleted),
                  ),
                );
              },
              separatorBuilder: (_, _) => const SizedBox(height: 10),
            ),
          ),
      ],
    );
  }

  Widget _projectsPage() {
    final categories = <String, List<TaskItem>>{};
    for (final task in _tasks) {
      categories.putIfAbsent(task.category, () => []).add(task);
    }
    return CustomScrollView(
      slivers: [
        SliverPadding(
          padding: const EdgeInsets.all(20),
          sliver: SliverList(
            delegate: SliverChildListDelegate([
              const Text(
                'Projects',
                style: TextStyle(fontSize: 28, fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 6),
              const Text(
                'Your tasks, grouped by category.',
                style: TextStyle(color: _muted),
              ),
              const SizedBox(height: 20),
              ...categories.entries.map(
                (entry) => Card(
                  color: _surface,
                  elevation: 0,
                  margin: const EdgeInsets.only(bottom: 12),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(18),
                  ),
                  child: ListTile(
                    leading: CircleAvatar(
                      backgroundColor: const Color(0xFFE5EEFF),
                      foregroundColor: _primary,
                      child: Text(entry.key.characters.first.toUpperCase()),
                    ),
                    title: Text(
                      entry.key,
                      style: const TextStyle(fontWeight: FontWeight.w600),
                    ),
                    subtitle: Text('${entry.value.length} tasks'),
                    trailing: const Icon(Icons.chevron_right),
                  ),
                ),
              ),
            ]),
          ),
        ),
      ],
    );
  }

  Widget _profilePage() {
    final complete = _tasks.where((task) => task.isCompleted).length;
    return ListView(
      padding: const EdgeInsets.all(24),
      children: [
        const SizedBox(height: 24),
        const CircleAvatar(
          radius: 42,
          backgroundColor: Color(0xFFE2DFFF),
          foregroundColor: _primary,
          child: Text('A', style: TextStyle(fontSize: 32)),
        ),
        const SizedBox(height: 14),
        const Center(
          child: Text(
            'Google account',
            style: TextStyle(fontSize: 24, fontWeight: FontWeight.w700),
          ),
        ),
        const Center(
          child: Text(
            'Your personal productivity space',
            style: TextStyle(color: _muted),
          ),
        ),
        const SizedBox(height: 28),
        Card(
          color: _surface,
          elevation: 0,
          child: ListTile(
            leading: const Icon(Icons.task_alt, color: _teal),
            title: const Text('Tasks completed'),
            trailing: Text('$complete'),
          ),
        ),
        Card(
          color: _surface,
          elevation: 0,
          child: const ListTile(
            leading: Icon(Icons.notifications_none, color: _primary),
            title: Text('Reminders'),
            trailing: Icon(Icons.chevron_right),
          ),
        ),
        const SizedBox(height: 18),
        OutlinedButton.icon(
          onPressed: _signOut,
          icon: const Icon(Icons.logout),
          label: const Text('Sign out'),
        ),
      ],
    );
  }

  String _filterLabel(TaskFilter filter) => switch (filter) {
    TaskFilter.all => 'All',
    TaskFilter.today => 'Today',
    TaskFilter.upcoming => 'Upcoming',
    TaskFilter.completed => 'Completed',
  };
}

class _HomeHeader extends StatelessWidget {
  const _HomeHeader({required this.onProfileTap});

  final VoidCallback onProfileTap;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        const Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Good morning, Alex 👋',
                style: TextStyle(
                  color: _ink,
                  fontSize: 25,
                  fontWeight: FontWeight.w700,
                  letterSpacing: -0.5,
                ),
              ),
              SizedBox(height: 4),
              _TodayCaption(),
            ],
          ),
        ),
        const SizedBox(width: 8),
        InkWell(
          onTap: onProfileTap,
          borderRadius: BorderRadius.circular(30),
          child: const CircleAvatar(
            radius: 25,
            backgroundColor: Color(0xFFE2DFFF),
            foregroundColor: _primary,
            child: Text('A', style: TextStyle(fontWeight: FontWeight.w700)),
          ),
        ),
      ],
    );
  }
}

class _TodayCaption extends StatelessWidget {
  const _TodayCaption();

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    return Row(
      children: [
        Text(
          '${_weekday(now.weekday)}, ${_month(now.month)} ${now.day}',
          style: const TextStyle(color: _muted),
        ),
        const SizedBox(width: 8),
        const Icon(Icons.local_fire_department, size: 16, color: _primary),
        const Text('5-day streak!', style: TextStyle(color: _primary)),
      ],
    );
  }
}

class _ProductivityCard extends StatelessWidget {
  const _ProductivityCard({
    required this.completed,
    required this.total,
    required this.progress,
  });

  final int completed;
  final int total;
  final double progress;

  @override
  Widget build(BuildContext context) {
    final percent = (progress * 100).round();
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: _surface,
        borderRadius: BorderRadius.circular(22),
        boxShadow: [
          BoxShadow(
            color: _primary.withValues(alpha: 0.07),
            blurRadius: 16,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Row(
                  children: [
                    Icon(Icons.insights, size: 18, color: _primary),
                    SizedBox(width: 6),
                    Text(
                      'TODAY’S PRODUCTIVITY',
                      style: TextStyle(
                        color: _primary,
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 0.7,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Text(
                  completed == total ? 'All done!' : 'You’re making progress',
                  style: const TextStyle(
                    fontSize: 19,
                    fontWeight: FontWeight.w700,
                    color: _ink,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  '${total - completed} tasks left for today.',
                  style: const TextStyle(color: _muted),
                ),
                const SizedBox(height: 11),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 5,
                  ),
                  decoration: BoxDecoration(
                    color: const Color(0xFFE5EEFF),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    '$completed of $total completed',
                    style: const TextStyle(color: _muted, fontSize: 12),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 14),
          SizedBox(
            width: 76,
            height: 76,
            child: Stack(
              alignment: Alignment.center,
              children: [
                SizedBox(
                  width: 76,
                  height: 76,
                  child: CircularProgressIndicator(
                    value: progress,
                    strokeWidth: 7,
                    strokeCap: StrokeCap.round,
                    backgroundColor: const Color(0xFFE5EEFF),
                    color: _primary,
                  ),
                ),
                Text(
                  '$percent%',
                  style: const TextStyle(
                    fontSize: 19,
                    fontWeight: FontWeight.w700,
                    color: _ink,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class TaskCard extends StatelessWidget {
  const TaskCard({
    required this.task,
    required this.onTap,
    required this.onToggle,
    super.key,
  });

  final TaskItem task;
  final VoidCallback onTap;
  final VoidCallback onToggle;

  @override
  Widget build(BuildContext context) {
    final priorityColor = _priorityColor(task.priority);
    return Material(
      color: task.isCompleted ? const Color(0xFFF0F3FF) : _surface,
      borderRadius: BorderRadius.circular(20),
      child: InkWell(
        borderRadius: BorderRadius.circular(20),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 16),
          child: Row(
            children: [
              IconButton(
                key: Key('task-checkbox-${task.id}'),
                tooltip: task.isCompleted ? 'Mark incomplete' : 'Complete task',
                onPressed: onToggle,
                padding: EdgeInsets.zero,
                constraints: const BoxConstraints.tightFor(
                  width: 30,
                  height: 30,
                ),
                icon: Container(
                  width: 25,
                  height: 25,
                  decoration: BoxDecoration(
                    color: task.isCompleted ? _teal : _surfaceLow,
                    borderRadius: BorderRadius.circular(8),
                    border: task.isCompleted
                        ? null
                        : Border.all(color: const Color(0xFFE5EEFF)),
                  ),
                  child: task.isCompleted
                      ? const Icon(Icons.check, color: Colors.white, size: 18)
                      : null,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      task.title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: task.isCompleted ? _muted : _ink,
                        fontSize: 15,
                        fontWeight: FontWeight.w600,
                        decoration: task.isCompleted
                            ? TextDecoration.lineThrough
                            : null,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Wrap(
                      crossAxisAlignment: WrapCrossAlignment.center,
                      spacing: 8,
                      children: [
                        Icon(
                          Icons.access_time,
                          size: 15,
                          color: task.priority == TaskPriority.high
                              ? _red
                              : _muted,
                        ),
                        Text(
                          task.time,
                          style: TextStyle(
                            color: task.priority == TaskPriority.high
                                ? _red
                                : _muted,
                            fontSize: 13,
                          ),
                        ),
                        _CategoryTag(category: task.category),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 7,
                ),
                decoration: BoxDecoration(
                  color: priorityColor.withValues(alpha: 0.13),
                  borderRadius: BorderRadius.circular(18),
                ),
                child: Text(
                  _priorityLabel(task.priority),
                  style: TextStyle(
                    color: priorityColor,
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _CategoryTag extends StatelessWidget {
  const _CategoryTag({required this.category});

  final String category;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
      decoration: BoxDecoration(
        color: const Color(0xFFE5EEFF),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(category, style: const TextStyle(color: _ink, fontSize: 12)),
    );
  }
}

class _EmptyTasks extends StatelessWidget {
  const _EmptyTasks();

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(28),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.task_alt, size: 50, color: _primary),
            const SizedBox(height: 12),
            const Text(
              'Nothing on your list',
              style: TextStyle(
                color: _ink,
                fontSize: 18,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 5),
            Text(
              'Add a task or try another filter.',
              style: TextStyle(color: _muted.withValues(alpha: 0.9)),
            ),
          ],
        ),
      ),
    );
  }
}

class WelcomePage extends StatelessWidget {
  const WelcomePage({
    required this.onContinue,
    required this.isSigningIn,
    this.error,
    super.key,
  });

  final Future<void> Function() onContinue;
  final bool isSigningIn;
  final String? error;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) {
            return SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
              child: ConstrainedBox(
                constraints: BoxConstraints(
                  minHeight: constraints.maxHeight - 32,
                ),
                child: Column(
                  children: [
                    Row(
                      children: [
                        Container(
                          width: 40,
                          height: 40,
                          decoration: BoxDecoration(
                            color: _primary,
                            borderRadius: BorderRadius.circular(14),
                          ),
                          child: const Icon(
                            Icons.done_all,
                            color: Colors.white,
                            size: 24,
                          ),
                        ),
                        const SizedBox(width: 10),
                        const Text(
                          'TaskFlow',
                          style: TextStyle(
                            color: _ink,
                            fontSize: 21,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const Spacer(),
                      ],
                    ),
                    const SizedBox(height: 14),
                    const _WelcomeIllustration(),
                    const SizedBox(height: 24),
                    const Text(
                      'Organize your chaos into effortless flow',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: _ink,
                        fontSize: 27,
                        height: 1.2,
                        fontWeight: FontWeight.w700,
                        letterSpacing: -0.5,
                      ),
                    ),
                    const SizedBox(height: 12),
                    const Text(
                      'Smart task scheduling, intuitive priorities, and delightful progress tracking built for your daily rhythm.',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: _muted,
                        fontSize: 16,
                        height: 1.6,
                      ),
                    ),
                    const SizedBox(height: 22),
                    const Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        _PageDot(active: true),
                        SizedBox(width: 9),
                        _PageDot(),
                        SizedBox(width: 9),
                        _PageDot(),
                      ],
                    ),
                    const SizedBox(height: 26),
                    SizedBox(
                      width: double.infinity,
                      height: 56,
                      child: FilledButton.icon(
                        onPressed: isSigningIn ? null : onContinue,
                        iconAlignment: IconAlignment.end,
                        icon: isSigningIn
                            ? const SizedBox(
                                width: 20,
                                height: 20,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  color: Colors.white,
                                ),
                              )
                            : const Icon(Icons.login),
                        label: Text(
                          isSigningIn ? 'Signing in...' : 'Continue with Google',
                          style: TextStyle(
                            fontSize: 17,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        style: FilledButton.styleFrom(
                          backgroundColor: _primary,
                          foregroundColor: Colors.white,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(16),
                          ),
                        ),
                      ),
                    ),
                    if (error != null) ...[
                      const SizedBox(height: 12),
                      Text(
                        error!,
                        textAlign: TextAlign.center,
                        style: const TextStyle(color: _red),
                      ),
                    ] else ...[
                      const SizedBox(height: 12),
                      const Text(
                        'Sign in to sync your tasks securely across devices.',
                        textAlign: TextAlign.center,
                        style: TextStyle(color: _muted),
                      ),
                    ],
                  ],
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}

class _WelcomeIllustration extends StatelessWidget {
  const _WelcomeIllustration();

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 310,
      width: double.infinity,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(30),
        boxShadow: [
          BoxShadow(
            color: _primary.withValues(alpha: 0.12),
            blurRadius: 24,
            offset: const Offset(0, 12),
          ),
        ],
      ),
      child: Stack(
        children: [
          Positioned(
            top: 20,
            left: 22,
            child: _pill(Icons.calendar_today, 'Today'),
          ),
          Positioned(
            top: 20,
            right: 28,
            child: CircleAvatar(
              radius: 38,
              backgroundColor: const Color(0xFFF8F7FF),
            ),
          ),
          Positioned(
            left: 24,
            right: 24,
            top: 82,
            child: _SampleTask(
              title: 'Design review with team',
              time: '09:30 AM',
              completed: true,
            ),
          ),
          Positioned(
            left: 42,
            right: 24,
            top: 164,
            child: _SampleTask(
              title: 'Launch sprint planner',
              time: 'High priority',
              completed: false,
            ),
          ),
          Positioned(
            left: 52,
            right: 52,
            bottom: 35,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
              decoration: BoxDecoration(
                color: const Color(0xFFDCE9FF),
                borderRadius: BorderRadius.circular(24),
              ),
              child: const Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.check_circle, color: _primary, size: 18),
                  SizedBox(width: 9),
                  Text(
                    '85% daily flow achieved',
                    style: TextStyle(color: _ink, fontSize: 13),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _pill(IconData icon, String label) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
    decoration: BoxDecoration(
      color: _surfaceLow,
      borderRadius: BorderRadius.circular(13),
    ),
    child: Row(
      children: [
        Icon(icon, size: 16, color: _amber),
        const SizedBox(width: 6),
        Text(label, style: const TextStyle(color: _ink)),
      ],
    ),
  );
}

class _SampleTask extends StatelessWidget {
  const _SampleTask({
    required this.title,
    required this.time,
    required this.completed,
  });

  final String title;
  final String time;
  final bool completed;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: const Color(0xFFF8F9FF),
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: _ink.withValues(alpha: 0.10),
            blurRadius: 10,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: Row(
        children: [
          Icon(
            completed ? Icons.check_circle : Icons.radio_button_unchecked,
            color: completed ? _teal : _primary,
            size: 26,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: _ink,
                    fontWeight: FontWeight.w600,
                    decoration: completed ? TextDecoration.lineThrough : null,
                  ),
                ),
                const SizedBox(height: 4),
                Text(time, style: const TextStyle(color: _muted, fontSize: 13)),
              ],
            ),
          ),
          if (completed)
            const _StatusPill(label: 'Done', color: Color(0xFF6DF5E1))
          else
            const Icon(Icons.bolt, color: _primary),
        ],
      ),
    );
  }
}

class _StatusPill extends StatelessWidget {
  const _StatusPill({required this.label, required this.color});

  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(label, style: const TextStyle(fontWeight: FontWeight.w600)),
    );
  }
}

class _PageDot extends StatelessWidget {
  const _PageDot({this.active = false});

  final bool active;

  @override
  Widget build(BuildContext context) => AnimatedContainer(
    duration: const Duration(milliseconds: 180),
    width: active ? 30 : 10,
    height: 10,
    decoration: BoxDecoration(
      color: active ? _primary : const Color(0xFFC7C4D8),
      borderRadius: BorderRadius.circular(10),
    ),
  );
}

class TaskFormPage extends StatefulWidget {
  const TaskFormPage({required this.newId, this.task, super.key});

  final String newId;
  final TaskItem? task;

  @override
  State<TaskFormPage> createState() => _TaskFormPageState();
}

class _TaskFormPageState extends State<TaskFormPage> {
  late final TextEditingController _titleController;
  late final TextEditingController _descriptionController;
  late DateTime _dueDate;
  late String _time;
  late String _category;
  late TaskPriority _priority;

  @override
  void initState() {
    super.initState();
    final task = widget.task;
    _titleController = TextEditingController(text: task?.title ?? '');
    _descriptionController = TextEditingController(
      text: task?.description ?? '',
    );
    _dueDate = task?.dueDate ?? DateTime.now();
    _time = task?.time ?? '3:00 PM';
    _category = task?.category ?? 'Work';
    _priority = task?.priority ?? TaskPriority.medium;
  }

  @override
  void dispose() {
    _titleController.dispose();
    _descriptionController.dispose();
    super.dispose();
  }

  Future<void> _pickDate() async {
    final selected = await showDatePicker(
      context: context,
      initialDate: _dueDate,
      firstDate: DateTime(2020),
      lastDate: DateTime(2100),
    );
    if (selected != null) setState(() => _dueDate = selected);
  }

  Future<void> _pickTime() async {
    final selected = await showTimePicker(
      context: context,
      initialTime: _parseTime(_time),
    );
    if (selected == null) return;
    setState(() {
      final hour = selected.hourOfPeriod == 0 ? 12 : selected.hourOfPeriod;
      _time =
          '$hour:${selected.minute.toString().padLeft(2, '0')} '
          '${selected.period == DayPeriod.am ? 'AM' : 'PM'}';
    });
  }

  void _save() {
    final title = _titleController.text.trim();
    if (title.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please enter a task title.')),
      );
      return;
    }
    final original = widget.task;
    Navigator.of(context).pop(
      TaskItem(
        id: original?.id ?? widget.newId,
        title: title,
        description: _descriptionController.text.trim(),
        category: _category,
        priority: _priority,
        time: _time,
        dueDate: _dueDate,
        isCompleted: original?.isCompleted ?? false,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          tooltip: 'Go back',
          onPressed: () => Navigator.pop(context),
          icon: const Icon(Icons.arrow_back),
        ),
        title: Text(widget.task == null ? 'Add task' : 'Edit task'),
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
          children: [
            Row(
              children: [
                const Icon(Icons.circle, size: 12, color: _primary),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    widget.task == null ? 'New Task' : 'Update Task',
                    style: const TextStyle(
                      color: _ink,
                      fontSize: 23,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                IconButton(
                  tooltip: 'Close',
                  onPressed: () => Navigator.pop(context),
                  icon: const Icon(Icons.close),
                  style: IconButton.styleFrom(
                    backgroundColor: const Color(0xFFE5EEFF),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            const _FieldLabel('Task Title'),
            TextField(
              key: const Key('taskTitleField'),
              controller: _titleController,
              textCapitalization: TextCapitalization.sentences,
              decoration: const InputDecoration(
                hintText: 'e.g., Prepare quarterly review slides',
              ),
            ),
            const SizedBox(height: 16),
            const _FieldLabel('Description'),
            TextField(
              controller: _descriptionController,
              textCapitalization: TextCapitalization.sentences,
              minLines: 3,
              maxLines: 5,
              decoration: const InputDecoration(
                hintText: 'Add notes, context, or links...',
              ),
            ),
            const SizedBox(height: 16),
            const _FieldLabel('Schedule'),
            Row(
              children: [
                Expanded(
                  child: _ScheduleButton(
                    icon: Icons.calendar_today,
                    label: 'Date',
                    value: _formatDate(_dueDate),
                    onPressed: _pickDate,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: _ScheduleButton(
                    icon: Icons.access_time,
                    label: 'Time',
                    value: _time,
                    onPressed: _pickTime,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            const _FieldLabel('Priority'),
            SegmentedButton<TaskPriority>(
              segments: const [
                ButtonSegment(
                  value: TaskPriority.low,
                  label: Text('Low'),
                  icon: Icon(Icons.circle, size: 10, color: _teal),
                ),
                ButtonSegment(
                  value: TaskPriority.medium,
                  label: Text('Medium'),
                  icon: Icon(Icons.circle, size: 10, color: _amber),
                ),
                ButtonSegment(
                  value: TaskPriority.high,
                  label: Text('High'),
                  icon: Icon(Icons.circle, size: 10, color: _red),
                ),
              ],
              selected: {_priority},
              onSelectionChanged: (selected) =>
                  setState(() => _priority = selected.first),
            ),
            const SizedBox(height: 16),
            const _FieldLabel('Category'),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: ['Work', 'Personal', 'Health', 'Study', 'Dev'].map((
                category,
              ) {
                final selected = category == _category;
                return ChoiceChip(
                  label: Text(category),
                  selected: selected,
                  onSelected: (_) => setState(() => _category = category),
                  selectedColor: _primary,
                  labelStyle: TextStyle(
                    color: selected ? Colors.white : _ink,
                    fontWeight: FontWeight.w500,
                  ),
                  side: BorderSide.none,
                );
              }).toList(),
            ),
            const SizedBox(height: 26),
            SizedBox(
              height: 54,
              child: FilledButton.icon(
                key: const Key('saveTaskButton'),
                onPressed: _save,
                icon: const Icon(Icons.check_circle_outline),
                label: Text(
                  widget.task == null ? 'Save Task' : 'Save Changes',
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
                style: FilledButton.styleFrom(
                  backgroundColor: _primary,
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(15),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _FieldLabel extends StatelessWidget {
  const _FieldLabel(this.label);

  final String label;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 7),
    child: Text(
      label,
      style: const TextStyle(
        color: _muted,
        fontSize: 13,
        fontWeight: FontWeight.w600,
      ),
    ),
  );
}

class _ScheduleButton extends StatelessWidget {
  const _ScheduleButton({
    required this.icon,
    required this.label,
    required this.value,
    required this.onPressed,
  });

  final IconData icon;
  final String label;
  final String value;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) => Material(
    color: _surface,
    borderRadius: BorderRadius.circular(15),
    child: InkWell(
      onTap: onPressed,
      borderRadius: BorderRadius.circular(15),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Row(
          children: [
            Container(
              width: 38,
              height: 38,
              decoration: BoxDecoration(
                color: const Color(0xFFE2DFFF),
                borderRadius: BorderRadius.circular(11),
              ),
              child: Icon(icon, color: _primary, size: 20),
            ),
            const SizedBox(width: 9),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    label,
                    style: const TextStyle(color: _muted, fontSize: 12),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    value,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: _ink,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    ),
  );
}

class TaskDetailsPage extends StatelessWidget {
  const TaskDetailsPage({required this.task, required this.onEdit, super.key});

  final TaskItem task;
  final Future<TaskItem?> Function() onEdit;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          tooltip: 'Go back',
          onPressed: () => Navigator.pop(context),
          icon: const Icon(Icons.arrow_back),
        ),
        title: const Text('Task Details'),
        actions: [
          IconButton(
            tooltip: 'Edit task',
            onPressed: () async {
              final edited = await onEdit();
              if (edited != null && context.mounted) {
                Navigator.pop(context, edited);
              }
            },
            icon: const Icon(Icons.edit_outlined),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
        children: [
          Row(
            children: [
              const Icon(Icons.folder_outlined, size: 16, color: _muted),
              const SizedBox(width: 7),
              Text(
                task.category.toUpperCase(),
                style: const TextStyle(
                  color: _muted,
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  letterSpacing: 0.7,
                ),
              ),
            ],
          ),
          const SizedBox(height: 18),
          Text(
            task.title,
            style: const TextStyle(
              color: _ink,
              fontSize: 26,
              height: 1.22,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 14),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              _DetailBadge(
                icon: task.isCompleted ? Icons.check_circle : Icons.timelapse,
                text: task.isCompleted ? 'Completed' : 'In Progress',
                color: const Color(0xFFDCE9FF),
                foreground: _primary,
              ),
              _DetailBadge(
                icon: Icons.flag_outlined,
                text: '${_priorityLabel(task.priority)} Priority',
                color: const Color(0xFFFFDAD6),
                foreground: _red,
              ),
              _DetailBadge(
                icon: Icons.circle,
                text: task.category,
                color: const Color(0xFFE2DFFF),
                foreground: _primary,
              ),
            ],
          ),
          const SizedBox(height: 20),
          _DetailsCard(
            children: [
              _InfoRow(
                icon: Icons.calendar_today,
                title: 'Due ${_formatDate(task.dueDate)} • ${task.time}',
                subtitle: task.isDueToday ? 'Due today' : 'Scheduled',
              ),
              const _InfoRow(
                icon: Icons.notifications_none,
                title: 'Reminder',
                subtitle: '15 minutes before',
              ),
              const _InfoRow(
                icon: Icons.sync,
                title: 'Repeat cycle',
                subtitle: 'Does not repeat',
              ),
            ],
          ),
          const SizedBox(height: 16),
          _DetailsCard(
            children: [
              const Text(
                'Description',
                style: TextStyle(
                  color: _ink,
                  fontSize: 19,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 10),
              Text(
                task.description.isEmpty
                    ? 'No description added.'
                    : task.description,
                style: const TextStyle(color: _muted, height: 1.55),
              ),
            ],
          ),
          const SizedBox(height: 16),
          SizedBox(
            height: 54,
            child: FilledButton.icon(
              onPressed: () => Navigator.pop(
                context,
                task.copyWith(isCompleted: !task.isCompleted),
              ),
              icon: Icon(
                task.isCompleted ? Icons.undo : Icons.check_circle_outline,
              ),
              label: Text(
                task.isCompleted ? 'Mark as Incomplete' : 'Mark as Complete',
                style: const TextStyle(fontWeight: FontWeight.w700),
              ),
              style: FilledButton.styleFrom(
                backgroundColor: _primary,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(15),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _DetailBadge extends StatelessWidget {
  const _DetailBadge({
    required this.icon,
    required this.text,
    required this.color,
    required this.foreground,
  });

  final IconData icon;
  final String text;
  final Color color;
  final Color foreground;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 7),
    decoration: BoxDecoration(
      color: color,
      borderRadius: BorderRadius.circular(20),
    ),
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 14, color: foreground),
        const SizedBox(width: 5),
        Text(
          text,
          style: TextStyle(
            color: foreground,
            fontSize: 12,
            fontWeight: FontWeight.w600,
          ),
        ),
      ],
    ),
  );
}

class _DetailsCard extends StatelessWidget {
  const _DetailsCard({required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(16),
    decoration: BoxDecoration(
      color: _surface,
      borderRadius: BorderRadius.circular(19),
      boxShadow: [
        BoxShadow(
          color: _primary.withValues(alpha: 0.05),
          blurRadius: 12,
          offset: const Offset(0, 3),
        ),
      ],
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: children,
    ),
  );
}

class _InfoRow extends StatelessWidget {
  const _InfoRow({
    required this.icon,
    required this.title,
    required this.subtitle,
  });

  final IconData icon;
  final String title;
  final String subtitle;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 8),
    child: Row(
      children: [
        CircleAvatar(
          radius: 20,
          backgroundColor: _surfaceLow,
          foregroundColor: _primary,
          child: Icon(icon, size: 19),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title, style: const TextStyle(color: _ink)),
              const SizedBox(height: 3),
              Text(
                subtitle,
                style: const TextStyle(color: _muted, fontSize: 13),
              ),
            ],
          ),
        ),
      ],
    ),
  );
}

int _priorityRank(TaskPriority priority) => switch (priority) {
  TaskPriority.low => 0,
  TaskPriority.medium => 1,
  TaskPriority.high => 2,
};

Color _priorityColor(TaskPriority priority) => switch (priority) {
  TaskPriority.low => _teal,
  TaskPriority.medium => _amber,
  TaskPriority.high => _red,
};

String _priorityLabel(TaskPriority priority) => switch (priority) {
  TaskPriority.low => 'Low',
  TaskPriority.medium => 'Medium',
  TaskPriority.high => 'High',
};

String _weekday(int weekday) => const [
  '',
  'Monday',
  'Tuesday',
  'Wednesday',
  'Thursday',
  'Friday',
  'Saturday',
  'Sunday',
][weekday];

String _month(int month) => const [
  '',
  'Jan',
  'Feb',
  'Mar',
  'Apr',
  'May',
  'Jun',
  'Jul',
  'Aug',
  'Sep',
  'Oct',
  'Nov',
  'Dec',
][month];

String _formatDate(DateTime date) =>
    '${_month(date.month)} ${date.day}, ${date.year}';

TimeOfDay _parseTime(String time) {
  final match = RegExp(
    r'^(\d{1,2}):(\d{2})\s*(AM|PM)$',
    caseSensitive: false,
  ).firstMatch(time.trim());
  if (match == null) return const TimeOfDay(hour: 15, minute: 0);
  var hour = int.parse(match.group(1)!);
  final minute = int.parse(match.group(2)!);
  final isPm = match.group(3)!.toUpperCase() == 'PM';
  if (hour == 12) hour = 0;
  if (isPm) hour += 12;
  return TimeOfDay(hour: hour, minute: minute);
}
