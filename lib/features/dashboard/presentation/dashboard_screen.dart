import 'package:flutter/material.dart';

import '../../../core/theme/constructly_theme.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/widgets/dashboard_widgets.dart';
import '../../../models/apartment.dart';
import '../../../models/app_user.dart';
import '../../../models/construction_project.dart';
import '../../../models/financial_record.dart';
import '../../../models/worker_task.dart';
import '../../../repositories/auth_repository.dart';
import '../../../repositories/financial_repository.dart';
import '../../../repositories/project_repository.dart';
import '../../../repositories/worker_management_repository.dart';
import '../../apartments/presentation/apartment_list_screen.dart';
import '../../auth/presentation/login_screen.dart';
import '../../finance/presentation/cost_tracking_screen.dart';
import '../../finance/presentation/supplier_screen.dart';
import '../../finance/presentation/worker_screen.dart';

class DashboardScreen extends StatefulWidget {
  const DashboardScreen({
    super.key,
    this.userName = 'Mert',
    this.isDemo = true,
    this.user,
  });

  final String userName;
  final bool isDemo;
  final AppUser? user;

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  ProjectRepository? _projects;
  FinancialRepository? _financials;
  WorkerManagementRepository? _workers;
  String? _selectedProjectId;

  @override
  void initState() {
    super.initState();
    if (!widget.isDemo) {
      _projects = FirestoreProjectRepository();
      _financials = FirestoreFinancialRepository();
      _workers = FirestoreWorkerManagementRepository();
    }
  }

  Future<void> _signOut() async {
    if (!widget.isDemo) await FirebaseAuthRepository().signOut();
    if (!mounted) return;
    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute<void>(builder: (_) => const LoginScreen()),
      (_) => false,
    );
  }

  Future<void> _createProject() async {
    final draft = await showDialog<_ProjectDraft>(
      context: context,
      builder: (_) => const _ProjectDialog(),
    );
    if (draft == null || !mounted || widget.user == null) return;
    try {
      final id = await _projects!.createProject(
        name: draft.name,
        location: draft.location,
        budget: draft.budget,
        ownerId: widget.user!.id,
      );
      if (!mounted) return;
      setState(() => _selectedProjectId = id);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Proje Firestore üzerinde oluşturuldu.')),
      );
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text('Proje oluşturulamadı.')));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Constructly'),
        actions: [
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 9),
            child: CircleAvatar(
              backgroundColor: ConstructlyColors.blue.withValues(alpha: 0.1),
              child: Text(
                widget.userName.isEmpty
                    ? '?'
                    : widget.userName.substring(0, 1).toUpperCase(),
                style: const TextStyle(
                  color: ConstructlyColors.blue,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
          ),
          IconButton(
            tooltip: 'Çıkış yap',
            onPressed: _signOut,
            icon: const Icon(Icons.logout_rounded),
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: widget.isDemo ? _buildDemo() : _buildLive(),
    );
  }

  Widget _buildDemo() {
    final project = ConstructionProject(
      id: 'demo-project',
      name: 'Constructly Sitesi',
      location: 'İzmir · Bornova',
      memberIds: const ['demo-admin'],
      budget: 12000000,
      createdAt: DateTime(2026),
    );
    return _DashboardContent(
      userName: widget.userName,
      isDemo: true,
      project: project,
      projects: [project],
      apartments: const [],
      records: const [],
      tasks: const [],
      demoApartmentCount: 24,
      demoTaskCount: 9,
      demoBudgetUsage: 0.62,
      onProjectChanged: (_) {},
      onCreateProject: null,
      adminId: 'demo-admin',
    );
  }

  Widget _buildLive() {
    final user = widget.user;
    if (user == null) {
      return const _DashboardState(
        icon: Icons.person_off_outlined,
        title: 'Kullanıcı profili bulunamadı',
        message: 'Çıkış yapıp tekrar giriş yapın.',
      );
    }
    return StreamBuilder<List<ConstructionProject>>(
      stream: _projects!.watchProjects(user.id),
      builder: (context, projectSnapshot) {
        if (projectSnapshot.hasError) {
          return const _DashboardState(
            icon: Icons.cloud_off_outlined,
            title: 'Projeler yüklenemedi',
            message:
                'Firestore bağlantısını ve erişim kurallarını kontrol edin.',
          );
        }
        if (!projectSnapshot.hasData) {
          return const Center(child: CircularProgressIndicator());
        }
        final projects = projectSnapshot.data!;
        if (projects.isEmpty) {
          return _DashboardState(
            icon: Icons.add_business_outlined,
            title: 'İlk projenizi oluşturun',
            message: 'Daire, maliyet, tedarikçi ve çalışan kayıtlarını canlı kullanmak için bir proje oluşturun.',
            actionLabel: 'Proje oluştur',
            onAction: _createProject,
          );
        }
        final selected = projects.firstWhere(
          (item) => item.id == _selectedProjectId,
          orElse: () => projects.first,
        );
        return StreamBuilder<List<Apartment>>(
          stream: _projects!.watchApartments(selected.id),
          builder: (context, apartmentSnapshot) {
            return StreamBuilder<List<FinancialRecord>>(
              stream: _financials!.watchRecords(selected.id),
              builder: (context, financialSnapshot) {
                return StreamBuilder<List<WorkerTask>>(
                  stream: _workers!.watchProjectTasks(selected.id),
                  builder: (context, taskSnapshot) {
                    if (apartmentSnapshot.hasError ||
                        financialSnapshot.hasError ||
                        taskSnapshot.hasError) {
                      return const _DashboardState(
                        icon: Icons.sync_problem_outlined,
                        title: 'Proje verileri yüklenemedi',
                        message:
                            'Firestore koleksiyonlarını ve erişim izinlerini kontrol edin.',
                      );
                    }
                    if (!apartmentSnapshot.hasData ||
                        !financialSnapshot.hasData ||
                        !taskSnapshot.hasData) {
                      return const Center(child: CircularProgressIndicator());
                    }
                    return _DashboardContent(
                      userName: widget.userName,
                      isDemo: false,
                      project: selected,
                      projects: projects,
                      apartments: apartmentSnapshot.data!,
                      records: financialSnapshot.data!,
                      tasks: taskSnapshot.data!,
                      onProjectChanged: (id) =>
                          setState(() => _selectedProjectId = id),
                      onCreateProject: _createProject,
                      adminId: user.id,
                    );
                  },
                );
              },
            );
          },
        );
      },
    );
  }
}

class _DashboardContent extends StatelessWidget {
  const _DashboardContent({
    required this.userName,
    required this.isDemo,
    required this.project,
    required this.projects,
    required this.apartments,
    required this.records,
    required this.tasks,
    required this.onProjectChanged,
    required this.onCreateProject,
    required this.adminId,
    this.demoApartmentCount,
    this.demoTaskCount,
    this.demoBudgetUsage,
  });

  final String userName;
  final bool isDemo;
  final ConstructionProject project;
  final List<ConstructionProject> projects;
  final List<Apartment> apartments;
  final List<FinancialRecord> records;
  final List<WorkerTask> tasks;
  final ValueChanged<String> onProjectChanged;
  final VoidCallback? onCreateProject;
  final String adminId;
  final int? demoApartmentCount;
  final int? demoTaskCount;
  final double? demoBudgetUsage;

  void _open(BuildContext context, Widget screen) {
    Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => screen));
  }

  @override
  Widget build(BuildContext context) {
    final totalSpent = records.fold<double>(
      0,
      (sum, item) => sum + item.amount,
    );
    final budgetUsage =
        demoBudgetUsage ??
        (project.budget == 0 ? 0.0 : totalSpent / project.budget);
    final apartmentCount = demoApartmentCount ?? apartments.length;
    final activeTasks =
        demoTaskCount ?? tasks.where((task) => !task.isCompleted).length;

    return SafeArea(
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 1100),
          child: ListView(
            padding: const EdgeInsets.all(20),
            children: [
              Container(
                padding: const EdgeInsets.all(24),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [ConstructlyColors.navy, Color(0xFF29486F)],
                  ),
                  borderRadius: BorderRadius.circular(26),
                  boxShadow: const [
                    BoxShadow(
                      color: Color(0x24152238),
                      blurRadius: 24,
                      offset: Offset(0, 12),
                    ),
                  ],
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Merhaba, $userName',
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 26,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                              const SizedBox(height: 6),
                              Text(
                                project.location,
                                style: const TextStyle(
                                  color: Color(0xFFC7D2E1),
                                ),
                              ),
                            ],
                          ),
                        ),
                        if (!isDemo)
                          PopupMenuButton<String>(
                            tooltip: 'Proje değiştir',
                            onSelected: (value) {
                              if (value == '__new__') {
                                onCreateProject?.call();
                              } else {
                                onProjectChanged(value);
                              }
                            },
                            itemBuilder: (_) => [
                              for (final item in projects)
                                PopupMenuItem(
                                  value: item.id,
                                  child: Text(item.name),
                                ),
                              const PopupMenuDivider(),
                              const PopupMenuItem(
                                value: '__new__',
                                child: Text('Yeni proje oluştur'),
                              ),
                            ],
                            icon: const Icon(
                              Icons.swap_horiz_rounded,
                              color: Colors.white,
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(height: 22),
                    Text(
                      project.name,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 20,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        Expanded(
                          child: LinearProgressIndicator(
                            value: budgetUsage.clamp(0, 1),
                            minHeight: 8,
                            borderRadius: BorderRadius.circular(999),
                            backgroundColor: Colors.white24,
                            color: ConstructlyColors.orange,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Text(
                          '${formatPercent(budgetUsage)} bütçe',
                          style: const TextStyle(color: Colors.white),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 18),
              LayoutBuilder(
                builder: (context, constraints) {
                  final columns = constraints.maxWidth > 760 ? 3 : 1;
                  return GridView.count(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    crossAxisCount: columns,
                    mainAxisSpacing: 12,
                    crossAxisSpacing: 12,
                    childAspectRatio: columns == 1 ? 3.4 : 2.1,
                    children: [
                      SummaryCard(
                        label: 'Toplam daire',
                        value: '$apartmentCount',
                        icon: Icons.apartment_rounded,
                      ),
                      SummaryCard(
                        label: 'Aktif görev',
                        value: '$activeTasks',
                        icon: Icons.construction_rounded,
                        accent: ConstructlyColors.orange,
                      ),
                      SummaryCard(
                        label: 'Toplam harcama',
                        value: isDemo ? '₺7,4 Mn' : formatCurrency(totalSpent),
                        icon: Icons.account_balance_wallet_outlined,
                        accent: ConstructlyColors.success,
                      ),
                    ],
                  );
                },
              ),
              const SizedBox(height: 28),
              Text(
                'Yönetim merkezi',
                style: Theme.of(context).textTheme.titleLarge,
              ),
              const SizedBox(height: 6),
              Text(
                'Projenizin temel alanlarına hızlıca ulaşın.',
                style: Theme.of(context).textTheme.bodyMedium,
              ),
              const SizedBox(height: 14),
              LayoutBuilder(
                builder: (context, constraints) {
                  final columns = constraints.maxWidth > 760 ? 4 : 2;
                  return GridView.count(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    crossAxisCount: columns,
                    mainAxisSpacing: 12,
                    crossAxisSpacing: 12,
                    childAspectRatio: columns == 2 ? 0.82 : 1.02,
                    children: [
                      FeatureTile(
                        title: 'Daireler',
                        subtitle: 'Durum, bütçe ve malik bilgilerini yönetin',
                        icon: Icons.domain_rounded,
                        onTap: () => _open(
                          context,
                          ApartmentListScreen(
                            projectId: project.id,
                            isDemo: isDemo,
                          ),
                        ),
                      ),
                      FeatureTile(
                        title: 'Maliyetler',
                        subtitle: 'Canlı gider ve bütçe takibi yapın',
                        icon: Icons.account_balance_wallet_rounded,
                        onTap: () => _open(
                          context,
                          CostTrackingScreen(
                            projectId: project.id,
                            createdBy: adminId,
                            isDemo: isDemo,
                          ),
                        ),
                      ),
                      FeatureTile(
                        title: 'Tedarikçiler',
                        subtitle: 'Borç, ödeme ve vade durumlarını izleyin',
                        icon: Icons.local_shipping_rounded,
                        onTap: () => _open(
                          context,
                          SupplierScreen(projectId: project.id, isDemo: isDemo),
                        ),
                      ),
                      FeatureTile(
                        title: 'Çalışanlar',
                        subtitle: 'Görev atayın ve saha ilerlemesini izleyin',
                        icon: Icons.engineering_rounded,
                        onTap: () => _open(
                          context,
                          WorkerScreen(
                            adminId: adminId,
                            adminName: userName,
                            projectId: project.id,
                            isDemo: isDemo,
                          ),
                        ),
                      ),
                    ],
                  );
                },
              ),
              const SizedBox(height: 22),
              Card(
                child: ListTile(
                  contentPadding: const EdgeInsets.all(18),
                  leading: CircleAvatar(
                    backgroundColor:
                        (isDemo
                                ? ConstructlyColors.orange
                                : ConstructlyColors.success)
                            .withValues(alpha: 0.1),
                    child: Icon(
                      isDemo
                          ? Icons.science_outlined
                          : Icons.cloud_done_outlined,
                      color: isDemo
                          ? ConstructlyColors.orange
                          : ConstructlyColors.success,
                    ),
                  ),
                  title: Text(
                    isDemo ? 'Demo görünümü' : 'Canlı Firestore verileri',
                  ),
                  subtitle: Text(
                    isDemo ? 'Bu ekrandaki kayıtlar sadece tanıtım amaçlıdır.' : 'Daire, maliyet, tedarikçi ve görev kayıtları anlık olarak Firebase ile senkronize edilir.',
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

class _DashboardState extends StatelessWidget {
  const _DashboardState({
    required this.icon,
    required this.title,
    required this.message,
    this.actionLabel,
    this.onAction,
  });

  final IconData icon;
  final String title;
  final String message;
  final String? actionLabel;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 480),
        child: Padding(
          padding: const EdgeInsets.all(28),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 72,
                height: 72,
                decoration: BoxDecoration(
                  color: ConstructlyColors.blue.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(22),
                ),
                child: Icon(icon, size: 36, color: ConstructlyColors.blue),
              ),
              const SizedBox(height: 20),
              Text(title, style: Theme.of(context).textTheme.headlineMedium),
              const SizedBox(height: 8),
              Text(message, textAlign: TextAlign.center),
              if (actionLabel != null) ...[
                const SizedBox(height: 22),
                FilledButton(onPressed: onAction, child: Text(actionLabel!)),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _ProjectDialog extends StatefulWidget {
  const _ProjectDialog();

  @override
  State<_ProjectDialog> createState() => _ProjectDialogState();
}

class _ProjectDialogState extends State<_ProjectDialog> {
  final _formKey = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _location = TextEditingController();
  final _budget = TextEditingController();

  @override
  void dispose() {
    _name.dispose();
    _location.dispose();
    _budget.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Yeni proje oluştur'),
      content: SizedBox(
        width: 480,
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextFormField(
                controller: _name,
                decoration: const InputDecoration(labelText: 'Proje adı'),
                validator: _required,
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _location,
                decoration: const InputDecoration(labelText: 'Konum'),
                validator: _required,
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _budget,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(labelText: 'Toplam bütçe'),
                validator: (value) => double.tryParse(value ?? '') == null
                    ? 'Geçerli bir tutar girin.'
                    : null,
              ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('İptal'),
        ),
        FilledButton(
          onPressed: () {
            if (!_formKey.currentState!.validate()) return;
            Navigator.pop(
              context,
              _ProjectDraft(
                name: _name.text.trim(),
                location: _location.text.trim(),
                budget: double.parse(_budget.text.trim()),
              ),
            );
          },
          child: const Text('Oluştur'),
        ),
      ],
    );
  }
}

class _ProjectDraft {
  const _ProjectDraft({
    required this.name,
    required this.location,
    required this.budget,
  });

  final String name;
  final String location;
  final double budget;
}

String? _required(String? value) =>
    value == null || value.trim().isEmpty ? 'Bu alan zorunludur.' : null;
