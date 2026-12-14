import 'package:flutter/material.dart';

import '../../../core/theme/constructly_theme.dart';
import '../../../core/widgets/dashboard_widgets.dart';
import '../../../models/app_user.dart';
import '../../../models/payment_records.dart';
import '../../../models/worker_task.dart';
import '../../../repositories/auth_repository.dart';
import '../../../repositories/worker_repository.dart';
import '../../auth/presentation/login_screen.dart';
import '../data/worker_demo_data.dart';
import 'worker_actions_view.dart';

class WorkerPortalScreen extends StatefulWidget {
  const WorkerPortalScreen({
    required this.worker,
    super.key,
    this.isDemo = false,
    this.repository,
  });

  const WorkerPortalScreen.demo({super.key})
    : worker = const AppUser(
        id: 'demo-worker',
        name: 'Ahmet Yılmaz',
        email: 'worker.demo@constructly.app',
        role: UserRole.worker,
        projectIds: ['demo-project'],
      ),
      isDemo = true,
      repository = null;

  final AppUser worker;
  final bool isDemo;
  final WorkerRepository? repository;

  @override
  State<WorkerPortalScreen> createState() => _WorkerPortalScreenState();
}

class _WorkerPortalScreenState extends State<WorkerPortalScreen> {
  late List<WorkerTask> _demoTasks;
  late List<WorkerPayment> _demoPayments;
  WorkerRepository? _repository;
  int _selectedIndex = 0;

  @override
  void initState() {
    super.initState();
    _demoTasks = buildDemoWorkerTasks();
    _demoPayments = buildDemoWorkerPayments();
    if (!widget.isDemo) {
      _repository = widget.repository ?? FirestoreWorkerRepository();
    }
  }

  Future<void> _logout() async {
    if (!widget.isDemo) {
      await FirebaseAuthRepository().signOut();
    }
    if (!mounted) return;
    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute<void>(builder: (_) => const LoginScreen()),
      (_) => false,
    );
  }

  Future<void> _updateTaskStatus(
    WorkerTask task,
    WorkerTaskStatus status,
  ) async {
    if (widget.isDemo) {
      setState(() {
        _demoTasks = _demoTasks
            .map(
              (item) =>
                  item.id == task.id ? item.copyWith(status: status) : item,
            )
            .toList();
      });
      _showTaskMessage(status);
      return;
    }

    try {
      await _repository!.updateTaskStatus(
        projectId: task.projectId,
        taskId: task.id,
        status: status,
      );
      if (mounted) _showTaskMessage(status);
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Görev durumu güncellenemedi. Tekrar deneyin.'),
        ),
      );
    }
  }

  void _showTaskMessage(WorkerTaskStatus status) {
    final message = status == WorkerTaskStatus.completed
        ? 'Görev tamamlandı olarak işaretlendi.'
        : 'Görev çalışmaya başlandı olarak güncellendi.';
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) {
    if (widget.isDemo) {
      return _buildShell(tasks: _demoTasks, payments: _demoPayments);
    }

    if (widget.worker.projectIds.isEmpty) {
      return _WorkerEmptyProjectScreen(onLogout: _logout);
    }

    final projectId = widget.worker.projectIds.first;
    return StreamBuilder<List<WorkerTask>>(
      stream: _repository!.watchTasks(
        projectId: projectId,
        workerId: widget.worker.id,
      ),
      builder: (context, taskSnapshot) {
        if (taskSnapshot.hasError) {
          return _WorkerLoadErrorScreen(onLogout: _logout);
        }
        if (!taskSnapshot.hasData) {
          return const _WorkerLoadingScreen();
        }
        return StreamBuilder<List<WorkerPayment>>(
          stream: _repository!.watchPayments(
            projectId: projectId,
            workerId: widget.worker.id,
          ),
          builder: (context, paymentSnapshot) {
            if (paymentSnapshot.hasError) {
              return _WorkerLoadErrorScreen(onLogout: _logout);
            }
            if (!paymentSnapshot.hasData) {
              return const _WorkerLoadingScreen();
            }
            return _buildShell(
              tasks: taskSnapshot.data!,
              payments: paymentSnapshot.data!,
            );
          },
        );
      },
    );
  }

  Widget _buildShell({
    required List<WorkerTask> tasks,
    required List<WorkerPayment> payments,
  }) {
    return _WorkerPortalShell(
      worker: widget.worker,
      isDemo: widget.isDemo,
      selectedIndex: _selectedIndex,
      tasks: tasks,
      payments: payments,
      repository: _repository,
      onSelected: (index) => setState(() => _selectedIndex = index),
      onTaskStatusChanged: _updateTaskStatus,
      onLogout: _logout,
    );
  }
}

class _WorkerPortalShell extends StatelessWidget {
  const _WorkerPortalShell({
    required this.worker,
    required this.isDemo,
    required this.selectedIndex,
    required this.tasks,
    required this.payments,
    required this.repository,
    required this.onSelected,
    required this.onTaskStatusChanged,
    required this.onLogout,
  });

  final AppUser worker;
  final bool isDemo;
  final int selectedIndex;
  final List<WorkerTask> tasks;
  final List<WorkerPayment> payments;
  final WorkerRepository? repository;
  final ValueChanged<int> onSelected;
  final Future<void> Function(WorkerTask, WorkerTaskStatus) onTaskStatusChanged;
  final VoidCallback onLogout;

  @override
  Widget build(BuildContext context) {
    final pages = [
      _WorkerHomeView(
        worker: worker,
        isDemo: isDemo,
        tasks: tasks,
        payments: payments,
        onNavigate: onSelected,
        onTaskStatusChanged: onTaskStatusChanged,
      ),
      _WorkerTasksView(tasks: tasks, onTaskStatusChanged: onTaskStatusChanged),
      WorkerActionsView(
        worker: worker,
        isDemo: isDemo,
        projectId: worker.projectIds.isEmpty
            ? 'demo-project'
            : worker.projectIds.first,
        repository: repository,
      ),
      _WorkerPaymentsView(payments: payments),
    ];

    return LayoutBuilder(
      builder: (context, constraints) {
        final wide = constraints.maxWidth >= 820;
        final content = IndexedStack(index: selectedIndex, children: pages);
        return Scaffold(
          appBar: AppBar(
            title: const Text('Constructly · Çalışan'),
            actions: [
              if (isDemo)
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 12),
                  child: StatusChip(
                    label: 'DEMO',
                    color: ConstructlyColors.orange,
                  ),
                ),
              IconButton(
                tooltip: 'Çıkış yap',
                onPressed: onLogout,
                icon: const Icon(Icons.logout_rounded),
              ),
              const SizedBox(width: 6),
            ],
          ),
          body: wide
              ? Row(
                  children: [
                    NavigationRail(
                      selectedIndex: selectedIndex,
                      onDestinationSelected: onSelected,
                      labelType: NavigationRailLabelType.all,
                      leading: const Padding(
                        padding: EdgeInsets.only(bottom: 12),
                        child: CircleAvatar(
                          backgroundColor: Color(0xFFEAF0FE),
                          child: Icon(
                            Icons.engineering_rounded,
                            color: ConstructlyColors.blue,
                          ),
                        ),
                      ),
                      destinations: _destinations
                          .map(
                            (destination) => NavigationRailDestination(
                              icon: destination.icon,
                              selectedIcon:
                                  destination.selectedIcon ?? destination.icon,
                              label: Text(destination.label),
                            ),
                          )
                          .toList(),
                    ),
                    const VerticalDivider(width: 1),
                    Expanded(child: content),
                  ],
                )
              : content,
          bottomNavigationBar: wide
              ? null
              : NavigationBar(
                  selectedIndex: selectedIndex,
                  onDestinationSelected: onSelected,
                  destinations: _destinations,
                ),
        );
      },
    );
  }
}

const _destinations = [
  NavigationDestination(
    icon: Icon(Icons.home_outlined),
    selectedIcon: Icon(Icons.home_rounded),
    label: 'Ana Sayfa',
  ),
  NavigationDestination(
    icon: Icon(Icons.task_alt_outlined),
    selectedIcon: Icon(Icons.task_alt_rounded),
    label: 'Görevler',
  ),
  NavigationDestination(
    icon: Icon(Icons.handyman_outlined),
    selectedIcon: Icon(Icons.handyman_rounded),
    label: 'İşlemler',
  ),
  NavigationDestination(
    icon: Icon(Icons.payments_outlined),
    selectedIcon: Icon(Icons.payments_rounded),
    label: 'Ödemeler',
  ),
];

class _WorkerHomeView extends StatelessWidget {
  const _WorkerHomeView({
    required this.worker,
    required this.isDemo,
    required this.tasks,
    required this.payments,
    required this.onNavigate,
    required this.onTaskStatusChanged,
  });

  final AppUser worker;
  final bool isDemo;
  final List<WorkerTask> tasks;
  final List<WorkerPayment> payments;
  final ValueChanged<int> onNavigate;
  final Future<void> Function(WorkerTask, WorkerTaskStatus) onTaskStatusChanged;

  @override
  Widget build(BuildContext context) {
    final activeTasks = tasks.where((task) => !task.isCompleted).toList();
    final completedTasks = tasks.where((task) => task.isCompleted).length;
    final pendingPayment = payments
        .where((payment) => !payment.isPaid)
        .fold<double>(0, (sum, payment) => sum + payment.totalAmount);
    final currentWorkDays = payments.isEmpty ? 0 : payments.first.workDays;

    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 1100),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(24),
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      colors: [ConstructlyColors.navy, Color(0xFF29486F)],
                    ),
                    borderRadius: BorderRadius.circular(22),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Merhaba, ${worker.name}',
                        style: Theme.of(context).textTheme.headlineMedium
                            ?.copyWith(color: Colors.white),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        isDemo
                            ? 'Constructly Sitesi · Çalışan demo görünümü'
                            : 'Atanmış şantiyenizdeki günlük çalışma görünümü',
                        style: const TextStyle(
                          color: Color(0xFFC7D2E1),
                          fontSize: 15,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 18),
                _ResponsiveSummaryCards(
                  cards: [
                    SummaryCard(
                      label: 'Aktif görev',
                      value: '${activeTasks.length}',
                      icon: Icons.assignment_outlined,
                    ),
                    SummaryCard(
                      label: 'Tamamlanan görev',
                      value: '$completedTasks',
                      icon: Icons.task_alt_rounded,
                      accent: ConstructlyColors.success,
                    ),
                    SummaryCard(
                      label: '$currentWorkDays gün · Bekleyen ödeme',
                      value: _currency(pendingPayment),
                      icon: Icons.account_balance_wallet_outlined,
                      accent: ConstructlyColors.orange,
                    ),
                  ],
                ),
                const SizedBox(height: 26),
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        'Öncelikli görevler',
                        style: Theme.of(context).textTheme.titleLarge,
                      ),
                    ),
                    TextButton(
                      onPressed: () => onNavigate(1),
                      child: const Text('Tümünü gör'),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                if (activeTasks.isEmpty)
                  const _EmptyCard(
                    icon: Icons.celebration_outlined,
                    title: 'Aktif göreviniz bulunmuyor',
                    message: 'Yeni görevler yönetici tarafından atandığında burada görünür.',
                  )
                else
                  for (final task in activeTasks.take(2))
                    _WorkerTaskCard(
                      task: task,
                      compact: true,
                      onStatusChanged: onTaskStatusChanged,
                    ),
                const SizedBox(height: 16),
                Card(
                  child: ListTile(
                    contentPadding: const EdgeInsets.all(18),
                    leading: const CircleAvatar(
                      backgroundColor: Color(0xFFFFF4DA),
                      child: Icon(
                        Icons.health_and_safety_outlined,
                        color: ConstructlyColors.orange,
                      ),
                    ),
                    title: const Text('Günlük güvenlik hatırlatması'),
                    subtitle: const Text(
                      'Koruyucu ekipmanınızı kontrol edin ve çalışma alanındaki riskleri yöneticinize bildirin.',
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

enum _TaskFilter { all, active, completed }

class _WorkerTasksView extends StatefulWidget {
  const _WorkerTasksView({
    required this.tasks,
    required this.onTaskStatusChanged,
  });

  final List<WorkerTask> tasks;
  final Future<void> Function(WorkerTask, WorkerTaskStatus) onTaskStatusChanged;

  @override
  State<_WorkerTasksView> createState() => _WorkerTasksViewState();
}

class _WorkerTasksViewState extends State<_WorkerTasksView> {
  _TaskFilter _filter = _TaskFilter.all;

  @override
  Widget build(BuildContext context) {
    final filtered = switch (_filter) {
      _TaskFilter.all => widget.tasks,
      _TaskFilter.active =>
        widget.tasks.where((task) => !task.isCompleted).toList(),
      _TaskFilter.completed =>
        widget.tasks.where((task) => task.isCompleted).toList(),
    };

    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 900),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Görevlerim',
                  style: Theme.of(context).textTheme.headlineMedium,
                ),
                const SizedBox(height: 6),
                const Text(
                  'Size atanan işleri takip edin ve ilerleme durumunu güncelleyin.',
                ),
                const SizedBox(height: 18),
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: SegmentedButton<_TaskFilter>(
                    segments: const [
                      ButtonSegment(
                        value: _TaskFilter.all,
                        label: Text('Tümü'),
                        icon: Icon(Icons.list_alt_rounded),
                      ),
                      ButtonSegment(
                        value: _TaskFilter.active,
                        label: Text('Aktif'),
                        icon: Icon(Icons.timelapse_rounded),
                      ),
                      ButtonSegment(
                        value: _TaskFilter.completed,
                        label: Text('Tamamlanan'),
                        icon: Icon(Icons.task_alt_rounded),
                      ),
                    ],
                    selected: {_filter},
                    onSelectionChanged: (selection) {
                      setState(() => _filter = selection.first);
                    },
                  ),
                ),
                const SizedBox(height: 18),
                if (filtered.isEmpty)
                  const _EmptyCard(
                    icon: Icons.assignment_outlined,
                    title: 'Bu bölümde görev bulunmuyor',
                    message: 'Görev durumları değiştikçe liste otomatik güncellenir.',
                  )
                else
                  for (final task in filtered)
                    _WorkerTaskCard(
                      task: task,
                      onStatusChanged: widget.onTaskStatusChanged,
                    ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _WorkerTaskCard extends StatelessWidget {
  const _WorkerTaskCard({
    required this.task,
    required this.onStatusChanged,
    this.compact = false,
  });

  final WorkerTask task;
  final bool compact;
  final Future<void> Function(WorkerTask, WorkerTaskStatus) onStatusChanged;

  @override
  Widget build(BuildContext context) {
    final status = _taskStatusStyle(task.status);
    final priority = _taskPriorityStyle(task.priority);
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Text(
                    task.title,
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                ),
                const SizedBox(width: 10),
                StatusChip(label: status.label, color: status.color),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              task.description,
              maxLines: compact ? 2 : null,
              overflow: compact ? TextOverflow.ellipsis : null,
            ),
            const SizedBox(height: 14),
            Wrap(
              spacing: 14,
              runSpacing: 8,
              children: [
                _TaskMetadata(
                  icon: Icons.location_on_outlined,
                  label: task.location,
                ),
                _TaskMetadata(
                  icon: Icons.event_outlined,
                  label: _date(task.dueDate),
                ),
                _TaskMetadata(
                  icon: Icons.flag_outlined,
                  label: priority.label,
                  color: priority.color,
                ),
                _TaskMetadata(
                  icon: Icons.person_outline_rounded,
                  label: 'Atayan: ${task.assignedByName}',
                ),
              ],
            ),
            if (!task.isCompleted) ...[
              const SizedBox(height: 16),
              Align(
                alignment: Alignment.centerRight,
                child: FilledButton.tonalIcon(
                  onPressed: () => onStatusChanged(
                    task,
                    task.status == WorkerTaskStatus.assigned
                        ? WorkerTaskStatus.inProgress
                        : WorkerTaskStatus.completed,
                  ),
                  icon: Icon(
                    task.status == WorkerTaskStatus.assigned
                        ? Icons.play_arrow_rounded
                        : Icons.check_rounded,
                  ),
                  label: Text(
                    task.status == WorkerTaskStatus.assigned
                        ? 'Göreve başla'
                        : 'Tamamlandı',
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _WorkerPaymentsView extends StatelessWidget {
  const _WorkerPaymentsView({required this.payments});

  final List<WorkerPayment> payments;

  @override
  Widget build(BuildContext context) {
    final paid = payments
        .where((payment) => payment.isPaid)
        .fold<double>(0, (sum, payment) => sum + payment.totalAmount);
    final pending = payments
        .where((payment) => !payment.isPaid)
        .fold<double>(0, (sum, payment) => sum + payment.totalAmount);
    final workDays = payments.fold<int>(
      0,
      (sum, payment) => sum + payment.workDays,
    );

    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 1000),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Yevmiye ve Ödemeler',
                  style: Theme.of(context).textTheme.headlineMedium,
                ),
                const SizedBox(height: 6),
                const Text(
                  'Çalışma günlerinizi, hesaplanan kazancınızı ve ödeme durumunu görüntüleyin.',
                ),
                const SizedBox(height: 18),
                _ResponsiveSummaryCards(
                  cards: [
                    SummaryCard(
                      label: 'Toplam çalışma günü',
                      value: '$workDays',
                      icon: Icons.calendar_month_outlined,
                    ),
                    SummaryCard(
                      label: 'Ödenen toplam',
                      value: _currency(paid),
                      icon: Icons.check_circle_outline_rounded,
                      accent: ConstructlyColors.success,
                    ),
                    SummaryCard(
                      label: 'Bekleyen ödeme',
                      value: _currency(pending),
                      icon: Icons.schedule_rounded,
                      accent: ConstructlyColors.orange,
                    ),
                  ],
                ),
                const SizedBox(height: 26),
                Text(
                  'Ödeme geçmişi',
                  style: Theme.of(context).textTheme.titleLarge,
                ),
                const SizedBox(height: 12),
                if (payments.isEmpty)
                  const _EmptyCard(
                    icon: Icons.payments_outlined,
                    title: 'Henüz ödeme kaydı bulunmuyor',
                    message: 'Yönetici tarafından oluşturulan yevmiye kayıtları burada görünür.',
                  )
                else
                  for (final payment in payments)
                    Card(
                      margin: const EdgeInsets.only(bottom: 10),
                      child: ListTile(
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 18,
                          vertical: 10,
                        ),
                        leading: CircleAvatar(
                          backgroundColor:
                              (payment.isPaid
                                      ? ConstructlyColors.success
                                      : ConstructlyColors.orange)
                                  .withValues(alpha: 0.12),
                          child: Icon(
                            payment.isPaid
                                ? Icons.done_rounded
                                : Icons.hourglass_bottom_rounded,
                            color: payment.isPaid
                                ? ConstructlyColors.success
                                : ConstructlyColors.orange,
                          ),
                        ),
                        title: Text(
                          '${_date(payment.periodStart)} – ${_date(payment.periodEnd)}',
                        ),
                        subtitle: Text(
                          '${payment.workDays} gün × ${_currency(payment.dailyWage)} · ${payment.isPaid ? 'Ödendi' : 'Ödeme bekliyor'}',
                        ),
                        trailing: Text(
                          _currency(payment.totalAmount),
                          style: Theme.of(context).textTheme.titleMedium,
                        ),
                      ),
                    ),
                const SizedBox(height: 8),
                const Card(
                  child: ListTile(
                    contentPadding: EdgeInsets.all(16),
                    leading: Icon(Icons.info_outline_rounded),
                    title: Text('Kayıtlarla ilgili bir hata mı var?'),
                    subtitle: Text(
                      'Yevmiye veya ödeme bilgilerindeki uyuşmazlığı şantiye yöneticinize bildirin.',
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _ResponsiveSummaryCards extends StatelessWidget {
  const _ResponsiveSummaryCards({required this.cards});

  final List<Widget> cards;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        if (constraints.maxWidth < 760) {
          return Column(
            children: [
              for (var index = 0; index < cards.length; index++) ...[
                cards[index],
                if (index != cards.length - 1) const SizedBox(height: 12),
              ],
            ],
          );
        }

        return GridView.count(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          crossAxisCount: 3,
          mainAxisSpacing: 12,
          crossAxisSpacing: 12,
          childAspectRatio: 1.7,
          children: cards,
        );
      },
    );
  }
}

class _TaskMetadata extends StatelessWidget {
  const _TaskMetadata({required this.icon, required this.label, this.color});

  final IconData icon;
  final String label;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    return ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 280),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 17, color: color ?? Colors.black54),
          const SizedBox(width: 5),
          Flexible(
            child: Text(
              label,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(color: color ?? Colors.black54),
            ),
          ),
        ],
      ),
    );
  }
}

class _EmptyCard extends StatelessWidget {
  const _EmptyCard({
    required this.icon,
    required this.title,
    required this.message,
  });

  final IconData icon;
  final String title;
  final String message;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(22),
        child: Row(
          children: [
            Icon(icon, size: 34, color: ConstructlyColors.blue),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: Theme.of(context).textTheme.titleMedium),
                  const SizedBox(height: 4),
                  Text(message),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _WorkerLoadingScreen extends StatelessWidget {
  const _WorkerLoadingScreen();

  @override
  Widget build(BuildContext context) {
    return const Scaffold(body: Center(child: CircularProgressIndicator()));
  }
}

class _WorkerEmptyProjectScreen extends StatelessWidget {
  const _WorkerEmptyProjectScreen({required this.onLogout});

  final VoidCallback onLogout;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Constructly · Çalışan'),
        actions: [
          IconButton(
            onPressed: onLogout,
            icon: const Icon(Icons.logout_rounded),
          ),
        ],
      ),
      body: const Center(
        child: Padding(
          padding: EdgeInsets.all(24),
          child: _EmptyCard(
            icon: Icons.domain_disabled_outlined,
            title: 'Atanmış proje bulunamadı',
            message: 'Şantiye yöneticinizden hesabınızı bir projeye eklemesini isteyin.',
          ),
        ),
      ),
    );
  }
}

class _WorkerLoadErrorScreen extends StatelessWidget {
  const _WorkerLoadErrorScreen({required this.onLogout});

  final VoidCallback onLogout;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Constructly · Çalışan'),
        actions: [
          IconButton(
            onPressed: onLogout,
            icon: const Icon(Icons.logout_rounded),
          ),
        ],
      ),
      body: const Center(
        child: Padding(
          padding: EdgeInsets.all(24),
          child: _EmptyCard(
            icon: Icons.cloud_off_outlined,
            title: 'Çalışan verileri yüklenemedi',
            message: 'Bağlantınızı kontrol edip uygulamayı yeniden açın.',
          ),
        ),
      ),
    );
  }
}

({String label, Color color}) _taskStatusStyle(WorkerTaskStatus status) {
  return switch (status) {
    WorkerTaskStatus.assigned => (
      label: 'Atandı',
      color: ConstructlyColors.blue,
    ),
    WorkerTaskStatus.inProgress => (
      label: 'Devam ediyor',
      color: ConstructlyColors.orange,
    ),
    WorkerTaskStatus.completed => (
      label: 'Tamamlandı',
      color: ConstructlyColors.success,
    ),
  };
}

({String label, Color color}) _taskPriorityStyle(WorkerTaskPriority priority) {
  return switch (priority) {
    WorkerTaskPriority.low => (label: 'Düşük öncelik', color: Colors.blueGrey),
    WorkerTaskPriority.normal => (
      label: 'Normal öncelik',
      color: ConstructlyColors.blue,
    ),
    WorkerTaskPriority.high => (
      label: 'Yüksek öncelik',
      color: ConstructlyColors.danger,
    ),
  };
}

String _date(DateTime date) {
  const months = [
    'Oca',
    'Şub',
    'Mar',
    'Nis',
    'May',
    'Haz',
    'Tem',
    'Ağu',
    'Eyl',
    'Eki',
    'Kas',
    'Ara',
  ];
  return '${date.day} ${months[date.month - 1]} ${date.year}';
}

String _currency(double amount) {
  final digits = amount.round().toString();
  final buffer = StringBuffer();
  for (var index = 0; index < digits.length; index++) {
    if (index > 0 && (digits.length - index) % 3 == 0) buffer.write('.');
    buffer.write(digits[index]);
  }
  return '₺$buffer';
}
