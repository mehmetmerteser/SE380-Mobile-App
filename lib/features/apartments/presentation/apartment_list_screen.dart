import 'package:flutter/material.dart';

import '../../../core/theme/constructly_theme.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/widgets/constructly_scaffold.dart';
import '../../../core/widgets/dashboard_widgets.dart';
import '../../../models/apartment.dart';
import '../../../repositories/project_repository.dart';
import 'apartment_detail_screen.dart';

class ApartmentListScreen extends StatefulWidget {
  const ApartmentListScreen({
    super.key,
    this.projectId,
    this.isDemo = true,
    this.repository,
  });

  final String? projectId;
  final bool isDemo;
  final ProjectRepository? repository;

  @override
  State<ApartmentListScreen> createState() => _ApartmentListScreenState();
}

class _ApartmentListScreenState extends State<ApartmentListScreen> {
  static const _demoApartments = [
    Apartment(
      id: 'demo-a-01',
      projectId: 'demo-project',
      code: 'A-01',
      block: 'A Blok',
      floor: 1,
      status: ApartmentStatus.completed,
      budget: 2450000,
      ownerName: 'Ayşe Kaya',
    ),
    Apartment(
      id: 'demo-a-02',
      projectId: 'demo-project',
      code: 'A-02',
      block: 'A Blok',
      floor: 1,
      status: ApartmentStatus.inProgress,
      budget: 2190000,
    ),
    Apartment(
      id: 'demo-b-05',
      projectId: 'demo-project',
      code: 'B-05',
      block: 'B Blok',
      floor: 3,
      status: ApartmentStatus.inProgress,
      budget: 1980000,
    ),
    Apartment(
      id: 'demo-b-08',
      projectId: 'demo-project',
      code: 'B-08',
      block: 'B Blok',
      floor: 4,
      status: ApartmentStatus.planned,
      budget: 2320000,
    ),
  ];

  late final ProjectRepository _repository;
  String _query = '';
  List<Apartment> _demoItems = _demoApartments;

  @override
  void initState() {
    super.initState();
    _repository = widget.repository ?? FirestoreProjectRepository();
  }

  Future<void> _addApartment() async {
    final draft = await showDialog<_ApartmentDraft>(
      context: context,
      builder: (_) => const _ApartmentDialog(),
    );
    if (draft == null || !mounted) return;

    final apartment = Apartment(
      id: widget.isDemo ? 'demo-${DateTime.now().microsecondsSinceEpoch}' : '',
      projectId: widget.projectId ?? 'demo-project',
      code: draft.code,
      block: draft.block,
      floor: draft.floor,
      status: draft.status,
      budget: draft.budget,
      ownerName: draft.ownerName.isEmpty ? null : draft.ownerName,
    );

    try {
      if (widget.isDemo) {
        setState(() => _demoItems = [..._demoItems, apartment]);
      } else {
        await _repository.saveApartment(apartment);
      }
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Daire kaydı oluşturuldu.')));
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text('Daire kaydedilemedi.')));
    }
  }

  @override
  Widget build(BuildContext context) {
    return ConstructlyScaffold(
      title: 'Daire yönetimi',
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _addApartment,
        icon: const Icon(Icons.add_home_work_outlined),
        label: const Text('Daire ekle'),
      ),
      child: widget.isDemo
          ? _ApartmentContent(
              apartments: _demoItems,
              query: _query,
              onQueryChanged: (value) => setState(() => _query = value),
            )
          : StreamBuilder<List<Apartment>>(
              stream: _repository.watchApartments(widget.projectId!),
              builder: (context, snapshot) {
                if (snapshot.hasError) {
                  return const _StateMessage(
                    icon: Icons.cloud_off_outlined,
                    title: 'Daireler yüklenemedi',
                    message: 'Bağlantınızı kontrol edip tekrar deneyin.',
                  );
                }
                if (!snapshot.hasData) {
                  return const Center(child: CircularProgressIndicator());
                }
                return _ApartmentContent(
                  apartments: snapshot.data!,
                  query: _query,
                  onQueryChanged: (value) => setState(() => _query = value),
                );
              },
            ),
    );
  }
}

class _ApartmentContent extends StatelessWidget {
  const _ApartmentContent({
    required this.apartments,
    required this.query,
    required this.onQueryChanged,
  });

  final List<Apartment> apartments;
  final String query;
  final ValueChanged<String> onQueryChanged;

  @override
  Widget build(BuildContext context) {
    final filtered = apartments.where((apartment) {
      final searchable =
          '${apartment.code} ${apartment.block} ${_statusLabel(apartment.status)} ${apartment.ownerName ?? ''}'
              .toLowerCase();
      return searchable.contains(query.toLowerCase());
    }).toList();
    final completed = apartments
        .where((item) => item.status == ApartmentStatus.completed)
        .length;

    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 20, 20, 96),
      children: [
        Row(
          children: [
            Expanded(
              child: _MiniStat(
                label: 'Toplam daire',
                value: '${apartments.length}',
                icon: Icons.domain_outlined,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _MiniStat(
                label: 'Tamamlanan',
                value: '$completed',
                icon: Icons.task_alt_rounded,
                color: ConstructlyColors.success,
              ),
            ),
          ],
        ),
        const SizedBox(height: 18),
        TextField(
          onChanged: onQueryChanged,
          decoration: const InputDecoration(
            hintText: 'Daire, blok, malik veya durum ara',
            prefixIcon: Icon(Icons.search_rounded),
          ),
        ),
        const SizedBox(height: 18),
        Row(
          children: [
            Text('Daireler', style: Theme.of(context).textTheme.titleLarge),
            const Spacer(),
            Text('${filtered.length} kayıt'),
          ],
        ),
        const SizedBox(height: 12),
        if (filtered.isEmpty)
          const _StateMessage(
            icon: Icons.apartment_outlined,
            title: 'Daire bulunamadı',
            message:
                'Yeni bir daire ekleyebilir veya aramayı değiştirebilirsiniz.',
          )
        else
          for (final apartment in filtered) ...[
            _ApartmentCard(
              apartment: apartment,
              onTap: () => Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => ApartmentDetailScreen(apartment: apartment),
                ),
              ),
            ),
            const SizedBox(height: 12),
          ],
      ],
    );
  }
}

class _ApartmentCard extends StatelessWidget {
  const _ApartmentCard({required this.apartment, required this.onTap});

  final Apartment apartment;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final statusColor = _statusColor(apartment.status);
    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(18),
          child: Column(
            children: [
              Row(
                children: [
                  Container(
                    width: 48,
                    height: 48,
                    decoration: BoxDecoration(
                      color: statusColor.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Center(
                      child: Text(
                        apartment.code.substring(0, 1).toUpperCase(),
                        style: TextStyle(
                          color: statusColor,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          apartment.code,
                          style: Theme.of(context).textTheme.titleMedium,
                        ),
                        const SizedBox(height: 3),
                        Text('${apartment.block} · ${apartment.floor}. Kat'),
                      ],
                    ),
                  ),
                  StatusChip(
                    label: _statusLabel(apartment.status),
                    color: statusColor,
                  ),
                ],
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  Expanded(
                    child: LinearProgressIndicator(
                      value: _statusProgress(apartment.status),
                      minHeight: 7,
                      borderRadius: BorderRadius.circular(999),
                      color: statusColor,
                    ),
                  ),
                  const SizedBox(width: 14),
                  Text(
                    formatCurrency(apartment.budget),
                    style: Theme.of(context).textTheme.titleSmall,
                  ),
                  const SizedBox(width: 4),
                  const Icon(Icons.chevron_right_rounded),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _MiniStat extends StatelessWidget {
  const _MiniStat({
    required this.label,
    required this.value,
    required this.icon,
    this.color = ConstructlyColors.blue,
  });

  final String label;
  final String value;
  final IconData icon;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          children: [
            Icon(icon, color: color),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(value, style: Theme.of(context).textTheme.titleLarge),
                  Text(label, style: Theme.of(context).textTheme.bodySmall),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _StateMessage extends StatelessWidget {
  const _StateMessage({
    required this.icon,
    required this.title,
    required this.message,
  });

  final IconData icon;
  final String title;
  final String message;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 48, color: ConstructlyColors.blue),
            const SizedBox(height: 14),
            Text(title, style: Theme.of(context).textTheme.titleLarge),
            const SizedBox(height: 6),
            Text(message, textAlign: TextAlign.center),
          ],
        ),
      ),
    );
  }
}

class _ApartmentDialog extends StatefulWidget {
  const _ApartmentDialog();

  @override
  State<_ApartmentDialog> createState() => _ApartmentDialogState();
}

class _ApartmentDialogState extends State<_ApartmentDialog> {
  final _formKey = GlobalKey<FormState>();
  final _code = TextEditingController();
  final _block = TextEditingController();
  final _floor = TextEditingController();
  final _budget = TextEditingController();
  final _owner = TextEditingController();
  ApartmentStatus _status = ApartmentStatus.planned;

  @override
  void dispose() {
    _code.dispose();
    _block.dispose();
    _floor.dispose();
    _budget.dispose();
    _owner.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Yeni daire'),
      content: SizedBox(
        width: 480,
        child: Form(
          key: _formKey,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextFormField(
                  controller: _code,
                  decoration: const InputDecoration(labelText: 'Daire kodu'),
                  validator: _required,
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _block,
                  decoration: const InputDecoration(labelText: 'Blok'),
                  validator: _required,
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: TextFormField(
                        controller: _floor,
                        keyboardType: TextInputType.number,
                        decoration: const InputDecoration(labelText: 'Kat'),
                        validator: _integer,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: TextFormField(
                        controller: _budget,
                        keyboardType: TextInputType.number,
                        decoration: const InputDecoration(labelText: 'Bütçe'),
                        validator: _number,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _owner,
                  decoration: const InputDecoration(
                    labelText: 'Malik adı (isteğe bağlı)',
                  ),
                ),
                const SizedBox(height: 12),
                DropdownButtonFormField<ApartmentStatus>(
                  initialValue: _status,
                  decoration: const InputDecoration(labelText: 'Durum'),
                  items: ApartmentStatus.values
                      .map(
                        (status) => DropdownMenuItem(
                          value: status,
                          child: Text(_statusLabel(status)),
                        ),
                      )
                      .toList(),
                  onChanged: (value) => setState(() => _status = value!),
                ),
              ],
            ),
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
              _ApartmentDraft(
                code: _code.text.trim().toUpperCase(),
                block: _block.text.trim(),
                floor: int.parse(_floor.text.trim()),
                budget: double.parse(_budget.text.trim()),
                ownerName: _owner.text.trim(),
                status: _status,
              ),
            );
          },
          child: const Text('Kaydet'),
        ),
      ],
    );
  }
}

class _ApartmentDraft {
  const _ApartmentDraft({
    required this.code,
    required this.block,
    required this.floor,
    required this.budget,
    required this.ownerName,
    required this.status,
  });

  final String code;
  final String block;
  final int floor;
  final double budget;
  final String ownerName;
  final ApartmentStatus status;
}

String _statusLabel(ApartmentStatus status) => switch (status) {
  ApartmentStatus.planned => 'Planlandı',
  ApartmentStatus.inProgress => 'Devam ediyor',
  ApartmentStatus.completed => 'Tamamlandı',
};

Color _statusColor(ApartmentStatus status) => switch (status) {
  ApartmentStatus.planned => Colors.blueGrey,
  ApartmentStatus.inProgress => ConstructlyColors.orange,
  ApartmentStatus.completed => ConstructlyColors.success,
};

double _statusProgress(ApartmentStatus status) => switch (status) {
  ApartmentStatus.planned => 0.12,
  ApartmentStatus.inProgress => 0.58,
  ApartmentStatus.completed => 1,
};

String? _required(String? value) =>
    value == null || value.trim().isEmpty ? 'Bu alan zorunludur.' : null;

String? _integer(String? value) =>
    int.tryParse(value ?? '') == null ? 'Geçerli bir sayı girin.' : null;

String? _number(String? value) =>
    double.tryParse(value ?? '') == null ? 'Geçerli bir tutar girin.' : null;
