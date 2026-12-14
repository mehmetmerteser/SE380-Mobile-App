import 'package:flutter/material.dart';

import '../../../core/theme/constructly_theme.dart';
import '../../../core/widgets/dashboard_widgets.dart';
import '../../../models/app_user.dart';
import '../../../models/worker_task.dart';
import '../../../repositories/worker_management_repository.dart';
import '../../worker/data/worker_demo_data.dart';

class WorkerScreen extends StatefulWidget {
  const WorkerScreen({
    required this.adminId,
    required this.adminName,
    required this.isDemo,
    super.key,
    this.projectId,
    this.repository,
  });

  final String adminId;
  final String adminName;
  final bool isDemo;
  final String? projectId;
  final WorkerManagementRepository? repository;

  @override
  State<WorkerScreen> createState() => _WorkerScreenState();
}

class _WorkerScreenState extends State<WorkerScreen> {
  static const _demoWorkers = [
    AppUser(
      id: 'demo-worker',
      name: 'Ahmet Yılmaz',
      email: 'ahmet@constructly.demo',
      role: UserRole.worker,
      projectIds: ['demo-project'],
    ),
    AppUser(
      id: 'demo-worker-2',
      name: 'Mehmet Kaya',
      email: 'mehmet@constructly.demo',
      role: UserRole.worker,
      projectIds: ['demo-project'],
    ),
    AppUser(
      id: 'demo-worker-3',
      name: 'Ayşe Demir',
      email: 'ayse@constructly.demo',
      role: UserRole.worker,
      projectIds: ['demo-project'],
    ),
  ];

  late List<WorkerTask> _demoTasks;
  WorkerManagementRepository? _repository;

  @override
  void initState() {
    super.initState();
    _demoTasks = buildDemoWorkerTasks();
    if (!widget.isDemo) {
      _repository = widget.repository ?? FirestoreWorkerManagementRepository();
    }
  }

  Future<void> _openAssignment(
    List<AppUser> workers,
    List<WorkerTask> tasks, {
    String? initialWorkerId,
  }) async {
    if (workers.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Görev atamak için önce projeye çalışan ekleyin.'),
        ),
      );
      return;
    }

    final draft = await showDialog<_TaskAssignmentDraft>(
      context: context,
      builder: (_) => _TaskAssignmentDialog(
        workers: workers,
        assignedByName: widget.adminName,
        initialWorkerId: initialWorkerId,
      ),
    );
    if (draft == null || !mounted) return;

    final worker = workers.firstWhere((item) => item.id == draft.workerId);
    final task = WorkerTask(
      id: widget.isDemo
          ? 'demo-assignment-${DateTime.now().microsecondsSinceEpoch}'
          : '',
      projectId: widget.projectId ?? 'demo-project',
      workerId: worker.id,
      workerName: worker.name,
      title: draft.title,
      description: draft.description,
      location: draft.location,
      dueDate: draft.dueDate,
      status: WorkerTaskStatus.assigned,
      priority: draft.priority,
      assignedById: widget.adminId,
      assignedByName: widget.adminName,
    );

    try {
      if (widget.isDemo) {
        setState(() => _demoTasks = [...tasks, task]);
      } else {
        await _repository!.assignTask(task);
      }
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('${worker.name} için görev oluşturuldu.')),
      );
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Görev atanamadı. Tekrar deneyin.')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    if (widget.isDemo) {
      return _buildScreen(workers: _demoWorkers, tasks: _demoTasks);
    }

    final projectId = widget.projectId;
    if (projectId == null || projectId.isEmpty) {
      return const Scaffold(
        body: Center(child: Text('Görev atamak için aktif proje bulunamadı.')),
      );
    }

    return StreamBuilder<List<AppUser>>(
      stream: _repository!.watchWorkers(projectId),
      builder: (context, workerSnapshot) {
        if (workerSnapshot.hasError) {
          return const Scaffold(
            body: Center(child: Text('Çalışanlar yüklenemedi.')),
          );
        }
        if (!workerSnapshot.hasData) {
          return const Scaffold(
            body: Center(child: CircularProgressIndicator()),
          );
        }
        return StreamBuilder<List<WorkerTask>>(
          stream: _repository!.watchProjectTasks(projectId),
          builder: (context, taskSnapshot) {
            if (taskSnapshot.hasError) {
              return const Scaffold(
                body: Center(child: Text('Görevler yüklenemedi.')),
              );
            }
            if (!taskSnapshot.hasData) {
              return const Scaffold(
                body: Center(child: CircularProgressIndicator()),
              );
            }
            return _buildScreen(
              workers: workerSnapshot.data!,
              tasks: taskSnapshot.data!,
            );
          },
        );
      },
    );
  }

  Widget _buildScreen({
    required List<AppUser> workers,
    required List<WorkerTask> tasks,
  }) {
    final activeTasks = tasks.where((task) => !task.isCompleted).length;
    final completedTasks = tasks.where((task) => task.isCompleted).length;

    return Scaffold(
      appBar: AppBar(title: const Text('Çalışan ve Görev Yönetimi')),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _openAssignment(workers, tasks),
        icon: const Icon(Icons.assignment_add),
        label: const Text('Görev ata'),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 20, 20, 96),
        children: [
          Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 1050),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Ekip görünümü',
                    style: Theme.of(context).textTheme.headlineMedium,
                  ),
                  const SizedBox(height: 6),
                  const Text(
                    'Çalışanları görüntüleyin, görev atayın ve ilerlemeyi takip edin.',
                  ),
                  const SizedBox(height: 18),
                  _AdminSummaryCards(
                    workers: workers.length,
                    activeTasks: activeTasks,
                    completedTasks: completedTasks,
                  ),
                  const SizedBox(height: 26),
                  Text(
                    'Çalışanlar',
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                  const SizedBox(height: 12),
                  if (workers.isEmpty)
                    const _AdminEmptyCard(
                      message: 'Bu projeye eklenmiş çalışan bulunmuyor.',
                    )
                  else
                    for (final worker in workers)
                      Card(
                        margin: const EdgeInsets.only(bottom: 10),
                        child: ListTile(
                          contentPadding: const EdgeInsets.symmetric(
                            horizontal: 18,
                            vertical: 8,
                          ),
                          leading: CircleAvatar(
                            child: Text(
                              worker.name.isEmpty
                                  ? '?'
                                  : worker.name.substring(0, 1).toUpperCase(),
                            ),
                          ),
                          title: Text(worker.name),
                          subtitle: Text(
                            '${worker.email} · ${tasks.where((task) => task.workerId == worker.id && !task.isCompleted).length} aktif görev',
                          ),
                          trailing: IconButton(
                            tooltip: 'Görev ata',
                            onPressed: () => _openAssignment(
                              workers,
                              tasks,
                              initialWorkerId: worker.id,
                            ),
                            icon: const Icon(Icons.add_task_rounded),
                          ),
                        ),
                      ),
                  const SizedBox(height: 22),
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          'Son görev atamaları',
                          style: Theme.of(context).textTheme.titleLarge,
                        ),
                      ),
                      TextButton.icon(
                        onPressed: () => _openAssignment(workers, tasks),
                        icon: const Icon(Icons.add_rounded),
                        label: const Text('Yeni görev'),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  if (tasks.isEmpty)
                    const _AdminEmptyCard(
                      message: 'Henüz görev ataması yapılmadı.',
                    )
                  else
                    for (final task in tasks.reversed.take(8))
                      _AdminTaskCard(task: task),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _AdminSummaryCards extends StatelessWidget {
  const _AdminSummaryCards({
    required this.workers,
    required this.activeTasks,
    required this.completedTasks,
  });

  final int workers;
  final int activeTasks;
  final int completedTasks;

  @override
  Widget build(BuildContext context) {
    final cards = [
      SummaryCard(
        label: 'Toplam çalışan',
        value: '$workers',
        icon: Icons.groups_outlined,
      ),
      SummaryCard(
        label: 'Aktif görev',
        value: '$activeTasks',
        icon: Icons.assignment_outlined,
        accent: ConstructlyColors.orange,
      ),
      SummaryCard(
        label: 'Tamamlanan görev',
        value: '$completedTasks',
        icon: Icons.task_alt_rounded,
        accent: ConstructlyColors.success,
      ),
    ];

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
          childAspectRatio: 1.8,
          children: cards,
        );
      },
    );
  }
}

class _AdminTaskCard extends StatelessWidget {
  const _AdminTaskCard({required this.task});

  final WorkerTask task;

  @override
  Widget build(BuildContext context) {
    final color = switch (task.status) {
      WorkerTaskStatus.assigned => ConstructlyColors.blue,
      WorkerTaskStatus.inProgress => ConstructlyColors.orange,
      WorkerTaskStatus.completed => ConstructlyColors.success,
    };
    final label = switch (task.status) {
      WorkerTaskStatus.assigned => 'Atandı',
      WorkerTaskStatus.inProgress => 'Devam ediyor',
      WorkerTaskStatus.completed => 'Tamamlandı',
    };

    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 18,
          vertical: 10,
        ),
        title: Text(task.title),
        subtitle: Text(
          '${task.workerName} · ${task.location}\nAtayan: ${task.assignedByName} · Son tarih: ${_date(task.dueDate)}',
        ),
        isThreeLine: true,
        trailing: StatusChip(label: label, color: color),
      ),
    );
  }
}

class _AdminEmptyCard extends StatelessWidget {
  const _AdminEmptyCard({required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Row(
          children: [
            const Icon(
              Icons.info_outline_rounded,
              color: ConstructlyColors.blue,
            ),
            const SizedBox(width: 12),
            Expanded(child: Text(message)),
          ],
        ),
      ),
    );
  }
}

class _TaskAssignmentDialog extends StatefulWidget {
  const _TaskAssignmentDialog({
    required this.workers,
    required this.assignedByName,
    this.initialWorkerId,
  });

  final List<AppUser> workers;
  final String assignedByName;
  final String? initialWorkerId;

  @override
  State<_TaskAssignmentDialog> createState() => _TaskAssignmentDialogState();
}

class _TaskAssignmentDialogState extends State<_TaskAssignmentDialog> {
  final _formKey = GlobalKey<FormState>();
  final _titleController = TextEditingController();
  final _descriptionController = TextEditingController();
  final _locationController = TextEditingController();
  late String _workerId;
  DateTime _dueDate = DateTime.now().add(const Duration(days: 1));
  WorkerTaskPriority _priority = WorkerTaskPriority.normal;

  @override
  void initState() {
    super.initState();
    _workerId =
        widget.workers.any((worker) => worker.id == widget.initialWorkerId)
        ? widget.initialWorkerId!
        : widget.workers.first.id;
  }

  @override
  void dispose() {
    _titleController.dispose();
    _descriptionController.dispose();
    _locationController.dispose();
    super.dispose();
  }

  Future<void> _selectDate() async {
    final selected = await showDatePicker(
      context: context,
      initialDate: _dueDate,
      firstDate: DateTime.now(),
      lastDate: DateTime.now().add(const Duration(days: 365)),
    );
    if (selected != null) setState(() => _dueDate = selected);
  }

  void _submit() {
    if (!_formKey.currentState!.validate()) return;
    Navigator.of(context).pop(
      _TaskAssignmentDraft(
        workerId: _workerId,
        title: _titleController.text.trim(),
        description: _descriptionController.text.trim(),
        location: _locationController.text.trim(),
        dueDate: _dueDate,
        priority: _priority,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Çalışana görev ata'),
      content: SizedBox(
        width: 480,
        child: Form(
          key: _formKey,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: ConstructlyColors.blue.withValues(alpha: 0.08),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Row(
                    children: [
                      const Icon(
                        Icons.admin_panel_settings_outlined,
                        color: ConstructlyColors.blue,
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          'Atayan kişi: ${widget.assignedByName}',
                          style: const TextStyle(fontWeight: FontWeight.w700),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
                DropdownButtonFormField<String>(
                  initialValue: _workerId,
                  decoration: const InputDecoration(labelText: 'Çalışan'),
                  items: widget.workers
                      .map(
                        (worker) => DropdownMenuItem(
                          value: worker.id,
                          child: Text(worker.name),
                        ),
                      )
                      .toList(),
                  onChanged: (value) => setState(() => _workerId = value!),
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _titleController,
                  decoration: const InputDecoration(labelText: 'Görev başlığı'),
                  validator: _required,
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _descriptionController,
                  decoration: const InputDecoration(
                    labelText: 'Görev açıklaması',
                  ),
                  minLines: 2,
                  maxLines: 4,
                  validator: _required,
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _locationController,
                  decoration: const InputDecoration(
                    labelText: 'Konum (blok, kat veya daire)',
                  ),
                  validator: _required,
                ),
                const SizedBox(height: 12),
                DropdownButtonFormField<WorkerTaskPriority>(
                  initialValue: _priority,
                  decoration: const InputDecoration(labelText: 'Öncelik'),
                  items: const [
                    DropdownMenuItem(
                      value: WorkerTaskPriority.low,
                      child: Text('Düşük'),
                    ),
                    DropdownMenuItem(
                      value: WorkerTaskPriority.normal,
                      child: Text('Normal'),
                    ),
                    DropdownMenuItem(
                      value: WorkerTaskPriority.high,
                      child: Text('Yüksek'),
                    ),
                  ],
                  onChanged: (value) => setState(() => _priority = value!),
                ),
                const SizedBox(height: 12),
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: const Icon(Icons.event_outlined),
                  title: const Text('Son teslim tarihi'),
                  subtitle: Text(_date(_dueDate)),
                  trailing: TextButton(
                    onPressed: _selectDate,
                    child: const Text('Değiştir'),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('İptal'),
        ),
        FilledButton(onPressed: _submit, child: const Text('Görevi ata')),
      ],
    );
  }
}

class _TaskAssignmentDraft {
  const _TaskAssignmentDraft({
    required this.workerId,
    required this.title,
    required this.description,
    required this.location,
    required this.dueDate,
    required this.priority,
  });

  final String workerId;
  final String title;
  final String description;
  final String location;
  final DateTime dueDate;
  final WorkerTaskPriority priority;
}

String? _required(String? value) {
  return value == null || value.trim().isEmpty ? 'Bu alan zorunludur.' : null;
}

String _date(DateTime date) {
  final day = date.day.toString().padLeft(2, '0');
  final month = date.month.toString().padLeft(2, '0');
  return '$day.$month.${date.year}';
}
