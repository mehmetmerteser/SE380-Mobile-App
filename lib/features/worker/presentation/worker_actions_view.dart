import 'package:flutter/material.dart';

import '../../../core/theme/constructly_theme.dart';
import '../../../models/app_user.dart';
import '../../../models/worker_activity.dart';
import '../../../repositories/worker_repository.dart';

class WorkerActionsView extends StatefulWidget {
  const WorkerActionsView({
    required this.worker,
    required this.isDemo,
    required this.projectId,
    required this.repository,
    super.key,
  });

  final AppUser worker;
  final bool isDemo;
  final String projectId;
  final WorkerRepository? repository;

  @override
  State<WorkerActionsView> createState() => _WorkerActionsViewState();
}

class _WorkerActionsViewState extends State<WorkerActionsView> {
  WorkerAttendance? _demoAttendance;
  bool _busy = false;

  List<WorkerAnnouncement> get _demoAnnouncements {
    final now = DateTime.now();
    return [
      WorkerAnnouncement(
        id: 'demo-announcement-1',
        title: 'İskele güvenlik kontrolü',
        message: 'A Blok kuzey cephesindeki iskele yarın 08.30’da kontrol edilecektir.',
        publishedAt: now.subtract(const Duration(hours: 3)),
        isImportant: true,
      ),
      WorkerAnnouncement(
        id: 'demo-announcement-2',
        title: 'Malzeme teslimatı',
        message: 'Seramik teslimatı öğleden sonra yapılacaktır. Depo girişini açık bırakın.',
        publishedAt: now.subtract(const Duration(days: 1)),
      ),
    ];
  }

  @override
  Widget build(BuildContext context) {
    if (widget.isDemo) {
      return _buildContent(
        attendance: _demoAttendance,
        announcements: _demoAnnouncements,
      );
    }

    return StreamBuilder<WorkerAttendance?>(
      stream: widget.repository!.watchTodayAttendance(
        projectId: widget.projectId,
        workerId: widget.worker.id,
      ),
      builder: (context, attendanceSnapshot) {
        if (attendanceSnapshot.hasError) {
          return const Center(child: Text('Mesai bilgileri yüklenemedi.'));
        }
        return StreamBuilder<List<WorkerAnnouncement>>(
          stream: widget.repository!.watchAnnouncements(widget.projectId),
          builder: (context, announcementSnapshot) {
            if (announcementSnapshot.hasError) {
              return const Center(child: Text('Duyurular yüklenemedi.'));
            }
            if (!announcementSnapshot.hasData) {
              return const Center(child: CircularProgressIndicator());
            }
            return _buildContent(
              attendance: attendanceSnapshot.data,
              announcements: announcementSnapshot.data!,
            );
          },
        );
      },
    );
  }

  Widget _buildContent({
    required WorkerAttendance? attendance,
    required List<WorkerAnnouncement> announcements,
  }) {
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
                  'Günlük İşlemler',
                  style: Theme.of(context).textTheme.headlineMedium,
                ),
                const SizedBox(height: 6),
                const Text(
                  'Mesainizi kaydedin, günlük rapor gönderin ve saha ihtiyaçlarını yöneticinize iletin.',
                ),
                const SizedBox(height: 18),
                _AttendanceCard(
                  attendance: attendance,
                  busy: _busy,
                  onPressed: () => _toggleShift(attendance),
                ),
                const SizedBox(height: 22),
                Text(
                  'Hızlı işlemler',
                  style: Theme.of(context).textTheme.titleLarge,
                ),
                const SizedBox(height: 12),
                Column(
                  children: [
                    _ActionTile(
                      icon: Icons.description_outlined,
                      title: 'Günlük çalışma raporu',
                      subtitle: 'Tamamladığınız işleri ve karşılaştığınız engelleri bildirin.',
                      onTap: _openDailyReport,
                    ),
                    const SizedBox(height: 12),
                    _ActionTile(
                      icon: Icons.inventory_2_outlined,
                      title: 'Malzeme talebi',
                      subtitle: 'İhtiyaç duyduğunuz malzemeyi ve miktarını yöneticinize iletin.',
                      onTap: _openMaterialRequest,
                    ),
                    const SizedBox(height: 12),
                    _ActionTile(
                      icon: Icons.report_problem_outlined,
                      title: 'Arıza veya risk bildir',
                      subtitle: 'Teknik arızaları ve güvenlik risklerini konumuyla bildirin.',
                      color: ConstructlyColors.danger,
                      onTap: _openIssueReport,
                    ),
                    const SizedBox(height: 12),
                    const _ActionTile(
                      icon: Icons.support_agent_outlined,
                      title: 'Yöneticiyle iletişim',
                      subtitle:
                          'Acil durumlarda saha yöneticinize doğrudan ulaşın.',
                    ),
                  ],
                ),
                const SizedBox(height: 26),
                Text(
                  'Şantiye duyuruları',
                  style: Theme.of(context).textTheme.titleLarge,
                ),
                const SizedBox(height: 12),
                if (announcements.isEmpty)
                  const Card(
                    child: ListTile(
                      contentPadding: EdgeInsets.all(18),
                      leading: Icon(Icons.notifications_none_rounded),
                      title: Text('Yeni duyuru bulunmuyor'),
                    ),
                  )
                else
                  for (final announcement in announcements)
                    Card(
                      margin: const EdgeInsets.only(bottom: 10),
                      child: ListTile(
                        contentPadding: const EdgeInsets.all(18),
                        leading: CircleAvatar(
                          backgroundColor:
                              (announcement.isImportant
                                      ? ConstructlyColors.orange
                                      : ConstructlyColors.blue)
                                  .withValues(alpha: 0.12),
                          child: Icon(
                            announcement.isImportant
                                ? Icons.priority_high_rounded
                                : Icons.campaign_outlined,
                            color: announcement.isImportant
                                ? ConstructlyColors.orange
                                : ConstructlyColors.blue,
                          ),
                        ),
                        title: Text(announcement.title),
                        subtitle: Text(
                          '${announcement.message}\n${_dateTime(announcement.publishedAt)}',
                        ),
                        isThreeLine: true,
                      ),
                    ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Future<void> _toggleShift(WorkerAttendance? attendance) async {
    if (_busy || attendance?.checkOutAt != null) return;
    setState(() => _busy = true);
    try {
      if (widget.isDemo) {
        final now = DateTime.now();
        setState(() {
          _demoAttendance = attendance == null
              ? WorkerAttendance(
                  id: 'demo-attendance',
                  projectId: widget.projectId,
                  workerId: widget.worker.id,
                  workDate: DateTime(now.year, now.month, now.day),
                  checkInAt: now,
                )
              : WorkerAttendance(
                  id: attendance.id,
                  projectId: attendance.projectId,
                  workerId: attendance.workerId,
                  workDate: attendance.workDate,
                  checkInAt: attendance.checkInAt,
                  checkOutAt: now,
                );
        });
      } else if (attendance == null) {
        await widget.repository!.startShift(
          projectId: widget.projectId,
          workerId: widget.worker.id,
        );
      } else {
        await widget.repository!.endShift(
          projectId: widget.projectId,
          workerId: widget.worker.id,
        );
      }
      if (!mounted) return;
      _success(
        attendance == null
            ? 'Mesai başlangıcı kaydedildi.'
            : 'Mesai bitişi kaydedildi.',
      );
    } catch (_) {
      if (mounted) _error('Mesai kaydı güncellenemedi.');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _openDailyReport() async {
    final result = await showDialog<_DailyReportDraft>(
      context: context,
      builder: (_) => const _DailyReportDialog(),
    );
    if (result == null || !mounted) return;
    try {
      if (!widget.isDemo) {
        await widget.repository!.submitDailyReport(
          projectId: widget.projectId,
          workerId: widget.worker.id,
          summary: result.summary,
          blockers: result.blockers,
        );
      }
      if (mounted) _success('Günlük çalışma raporu gönderildi.');
    } catch (_) {
      if (mounted) _error('Rapor gönderilemedi.');
    }
  }

  Future<void> _openMaterialRequest() async {
    final result = await showDialog<_MaterialRequestDraft>(
      context: context,
      builder: (_) => const _MaterialRequestDialog(),
    );
    if (result == null || !mounted) return;
    try {
      if (!widget.isDemo) {
        await widget.repository!.submitMaterialRequest(
          projectId: widget.projectId,
          workerId: widget.worker.id,
          material: result.material,
          quantity: result.quantity,
          note: result.note,
        );
      }
      if (mounted) _success('Malzeme talebi yöneticinize iletildi.');
    } catch (_) {
      if (mounted) _error('Malzeme talebi gönderilemedi.');
    }
  }

  Future<void> _openIssueReport() async {
    final result = await showDialog<_IssueReportDraft>(
      context: context,
      builder: (_) => const _IssueReportDialog(),
    );
    if (result == null || !mounted) return;
    try {
      if (!widget.isDemo) {
        await widget.repository!.submitIssueReport(
          projectId: widget.projectId,
          workerId: widget.worker.id,
          category: result.category,
          location: result.location,
          description: result.description,
          isUrgent: result.isUrgent,
        );
      }
      if (mounted) _success('Bildirim saha yöneticisine gönderildi.');
    } catch (_) {
      if (mounted) _error('Bildirim gönderilemedi.');
    }
  }

  void _success(String message) {
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message)));
  }

  void _error(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: ConstructlyColors.danger,
      ),
    );
  }
}

class _AttendanceCard extends StatelessWidget {
  const _AttendanceCard({
    required this.attendance,
    required this.busy,
    required this.onPressed,
  });

  final WorkerAttendance? attendance;
  final bool busy;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final completed = attendance?.checkOutAt != null;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [ConstructlyColors.navy, Color(0xFF29486F)],
        ),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Bugünkü mesai',
                style: TextStyle(color: Color(0xFFC7D2E1)),
              ),
              const SizedBox(height: 6),
              Text(
                attendance == null
                    ? 'Henüz başlatılmadı'
                    : completed
                    ? 'Mesai tamamlandı'
                    : 'Mesai devam ediyor',
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 22,
                  fontWeight: FontWeight.w800,
                ),
              ),
              if (attendance != null) ...[
                const SizedBox(height: 8),
                Text(
                  'Başlangıç: ${_time(attendance!.checkInAt)}${completed ? ' · Bitiş: ${_time(attendance!.checkOutAt!)}' : ''}',
                  style: const TextStyle(color: Color(0xFFC7D2E1)),
                ),
              ],
            ],
          ),
          const SizedBox(height: 18),
          FilledButton.icon(
            onPressed: busy || completed ? null : onPressed,
            style: FilledButton.styleFrom(
              minimumSize: const Size.fromHeight(48),
              backgroundColor: completed
                  ? ConstructlyColors.success
                  : ConstructlyColors.orange,
            ),
            icon: Icon(
              attendance == null
                  ? Icons.login_rounded
                  : completed
                  ? Icons.done_all_rounded
                  : Icons.logout_rounded,
            ),
            label: Text(
              attendance == null
                  ? 'Mesaiyi başlat'
                  : completed
                  ? 'Tamamlandı'
                  : 'Mesaiyi bitir',
            ),
          ),
        ],
      ),
    );
  }
}

class _ActionTile extends StatelessWidget {
  const _ActionTile({
    required this.icon,
    required this.title,
    required this.subtitle,
    this.onTap,
    this.color = ConstructlyColors.blue,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback? onTap;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap:
            onTap ??
            () => ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(
                content: Text(
                  'Yönetici iletişim bilgileri proje profilinden alınacaktır.',
                ),
              ),
            ),
        child: Padding(
          padding: const EdgeInsets.all(18),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 46,
                height: 46,
                decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Icon(icon, color: color),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(title, style: Theme.of(context).textTheme.titleMedium),
                    const SizedBox(height: 5),
                    Text(subtitle),
                  ],
                ),
              ),
              const Icon(Icons.arrow_forward_rounded, size: 20),
            ],
          ),
        ),
      ),
    );
  }
}

class _DailyReportDialog extends StatefulWidget {
  const _DailyReportDialog();

  @override
  State<_DailyReportDialog> createState() => _DailyReportDialogState();
}

class _DailyReportDialogState extends State<_DailyReportDialog> {
  final _formKey = GlobalKey<FormState>();
  final _summary = TextEditingController();
  final _blockers = TextEditingController();

  @override
  void dispose() {
    _summary.dispose();
    _blockers.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Günlük çalışma raporu'),
      content: Form(
        key: _formKey,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextFormField(
                controller: _summary,
                decoration: const InputDecoration(
                  labelText: 'Bugün tamamlanan işler',
                ),
                minLines: 3,
                maxLines: 5,
                validator: _required,
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _blockers,
                decoration: const InputDecoration(
                  labelText: 'Engel veya ek not (isteğe bağlı)',
                ),
                minLines: 2,
                maxLines: 4,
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
              _DailyReportDraft(
                summary: _summary.text.trim(),
                blockers: _blockers.text.trim(),
              ),
            );
          },
          child: const Text('Raporu gönder'),
        ),
      ],
    );
  }
}

class _MaterialRequestDialog extends StatefulWidget {
  const _MaterialRequestDialog();

  @override
  State<_MaterialRequestDialog> createState() => _MaterialRequestDialogState();
}

class _MaterialRequestDialogState extends State<_MaterialRequestDialog> {
  final _formKey = GlobalKey<FormState>();
  final _material = TextEditingController();
  final _quantity = TextEditingController();
  final _note = TextEditingController();

  @override
  void dispose() {
    _material.dispose();
    _quantity.dispose();
    _note.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Malzeme talebi'),
      content: Form(
        key: _formKey,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextFormField(
                controller: _material,
                decoration: const InputDecoration(labelText: 'Malzeme'),
                validator: _required,
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _quantity,
                decoration: const InputDecoration(
                  labelText: 'Miktar (ör. 10 paket)',
                ),
                validator: _required,
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _note,
                decoration: const InputDecoration(labelText: 'Ek not'),
                minLines: 2,
                maxLines: 4,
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
              _MaterialRequestDraft(
                material: _material.text.trim(),
                quantity: _quantity.text.trim(),
                note: _note.text.trim(),
              ),
            );
          },
          child: const Text('Talebi gönder'),
        ),
      ],
    );
  }
}

class _IssueReportDialog extends StatefulWidget {
  const _IssueReportDialog();

  @override
  State<_IssueReportDialog> createState() => _IssueReportDialogState();
}

class _IssueReportDialogState extends State<_IssueReportDialog> {
  final _formKey = GlobalKey<FormState>();
  final _location = TextEditingController();
  final _description = TextEditingController();
  String _category = 'Güvenlik riski';
  bool _isUrgent = false;

  @override
  void dispose() {
    _location.dispose();
    _description.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Arıza veya risk bildir'),
      content: Form(
        key: _formKey,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              DropdownButtonFormField<String>(
                initialValue: _category,
                decoration: const InputDecoration(labelText: 'Kategori'),
                items: const [
                  DropdownMenuItem(
                    value: 'Güvenlik riski',
                    child: Text('Güvenlik riski'),
                  ),
                  DropdownMenuItem(
                    value: 'Teknik arıza',
                    child: Text('Teknik arıza'),
                  ),
                  DropdownMenuItem(
                    value: 'Kalite sorunu',
                    child: Text('Kalite sorunu'),
                  ),
                ],
                onChanged: (value) => setState(() => _category = value!),
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _location,
                decoration: const InputDecoration(labelText: 'Konum'),
                validator: _required,
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _description,
                decoration: const InputDecoration(labelText: 'Açıklama'),
                minLines: 3,
                maxLines: 5,
                validator: _required,
              ),
              CheckboxListTile(
                contentPadding: EdgeInsets.zero,
                value: _isUrgent,
                onChanged: (value) => setState(() => _isUrgent = value!),
                title: const Text('Acil bildirim'),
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
              _IssueReportDraft(
                category: _category,
                location: _location.text.trim(),
                description: _description.text.trim(),
                isUrgent: _isUrgent,
              ),
            );
          },
          child: const Text('Bildirimi gönder'),
        ),
      ],
    );
  }
}

class _DailyReportDraft {
  const _DailyReportDraft({required this.summary, required this.blockers});

  final String summary;
  final String blockers;
}

class _MaterialRequestDraft {
  const _MaterialRequestDraft({
    required this.material,
    required this.quantity,
    required this.note,
  });

  final String material;
  final String quantity;
  final String note;
}

class _IssueReportDraft {
  const _IssueReportDraft({
    required this.category,
    required this.location,
    required this.description,
    required this.isUrgent,
  });

  final String category;
  final String location;
  final String description;
  final bool isUrgent;
}

String? _required(String? value) {
  return value == null || value.trim().isEmpty ? 'Bu alan zorunludur.' : null;
}

String _time(DateTime date) {
  final hour = date.hour.toString().padLeft(2, '0');
  final minute = date.minute.toString().padLeft(2, '0');
  return '$hour:$minute';
}

String _dateTime(DateTime date) {
  final day = date.day.toString().padLeft(2, '0');
  final month = date.month.toString().padLeft(2, '0');
  return '$day.$month.${date.year} · ${_time(date)}';
}
