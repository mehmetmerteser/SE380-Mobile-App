import 'package:flutter/material.dart';

import '../../../core/theme/constructly_theme.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/widgets/constructly_scaffold.dart';
import '../../../models/financial_record.dart';
import '../../../repositories/financial_repository.dart';

class CostTrackingScreen extends StatefulWidget {
  const CostTrackingScreen({
    super.key,
    this.projectId,
    this.createdBy = 'demo-admin',
    this.isDemo = true,
    this.repository,
  });

  final String? projectId;
  final String createdBy;
  final bool isDemo;
  final FinancialRepository? repository;

  @override
  State<CostTrackingScreen> createState() => _CostTrackingScreenState();
}

class _CostTrackingScreenState extends State<CostTrackingScreen> {
  late final FinancialRepository _repository;
  late List<FinancialRecord> _demoRecords;

  @override
  void initState() {
    super.initState();
    _repository = widget.repository ?? FirestoreFinancialRepository();
    final now = DateTime.now();
    _demoRecords = [
      FinancialRecord(
        id: 'demo-cost-1',
        projectId: 'demo-project',
        title: 'Hazır beton',
        amount: 185000,
        type: FinancialRecordType.projectCost,
        recordedAt: now.subtract(const Duration(days: 2)),
        createdBy: 'demo-admin',
        notes: 'A Blok temel betonu',
      ),
      FinancialRecord(
        id: 'demo-cost-2',
        projectId: 'demo-project',
        title: 'Elektrik tesisatı',
        amount: 92500,
        type: FinancialRecordType.workerWage,
        recordedAt: now.subtract(const Duration(days: 4)),
        createdBy: 'demo-admin',
      ),
      FinancialRecord(
        id: 'demo-cost-3',
        projectId: 'demo-project',
        title: 'Seramik siparişi',
        amount: 71250,
        type: FinancialRecordType.supplierPayment,
        recordedAt: now.subtract(const Duration(days: 7)),
        createdBy: 'demo-admin',
      ),
    ];
  }

  Future<void> _addRecord() async {
    final draft = await showDialog<_CostDraft>(
      context: context,
      builder: (_) => const _CostDialog(),
    );
    if (draft == null || !mounted) return;

    final record = FinancialRecord(
      id: widget.isDemo ? 'demo-${DateTime.now().microsecondsSinceEpoch}' : '',
      projectId: widget.projectId ?? 'demo-project',
      title: draft.title,
      amount: draft.amount,
      type: draft.type,
      recordedAt: DateTime.now(),
      createdBy: widget.createdBy,
      notes: draft.notes.isEmpty ? null : draft.notes,
    );
    try {
      if (widget.isDemo) {
        setState(() => _demoRecords = [record, ..._demoRecords]);
      } else {
        await _repository.addRecord(record);
      }
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text('Gider kaydı eklendi.')));
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text('Gider kaydedilemedi.')));
    }
  }

  @override
  Widget build(BuildContext context) {
    return ConstructlyScaffold(
      title: 'Maliyet takibi',
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _addRecord,
        icon: const Icon(Icons.add_card_rounded),
        label: const Text('Gider ekle'),
      ),
      child: widget.isDemo
          ? _CostContent(records: _demoRecords)
          : StreamBuilder<List<FinancialRecord>>(
              stream: _repository.watchRecords(widget.projectId!),
              builder: (context, snapshot) {
                if (snapshot.hasError) {
                  return const _CostState(
                    icon: Icons.cloud_off_outlined,
                    title: 'Maliyetler yüklenemedi',
                    message: 'Firestore bağlantısını kontrol edin.',
                  );
                }
                if (!snapshot.hasData) {
                  return const Center(child: CircularProgressIndicator());
                }
                return _CostContent(records: snapshot.data!);
              },
            ),
    );
  }
}

class _CostContent extends StatelessWidget {
  const _CostContent({required this.records});

  final List<FinancialRecord> records;

  @override
  Widget build(BuildContext context) {
    final total = records.fold<double>(0, (sum, item) => sum + item.amount);
    final material = records
        .where((item) => item.type == FinancialRecordType.projectCost)
        .fold<double>(0, (sum, item) => sum + item.amount);

    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 20, 20, 96),
      children: [
        Container(
          padding: const EdgeInsets.all(24),
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              colors: [ConstructlyColors.navy, Color(0xFF29486F)],
            ),
            borderRadius: BorderRadius.circular(24),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Toplam proje gideri',
                style: TextStyle(color: Color(0xFFC7D2E1)),
              ),
              const SizedBox(height: 7),
              Text(
                formatCurrency(total),
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 30,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 14),
              Text(
                '${records.length} kayıt · Malzeme ${formatCurrency(material)}',
                style: const TextStyle(color: Colors.white70),
              ),
            ],
          ),
        ),
        const SizedBox(height: 22),
        Text('Gider kayıtları', style: Theme.of(context).textTheme.titleLarge),
        const SizedBox(height: 12),
        if (records.isEmpty)
          const _CostState(
            icon: Icons.receipt_long_outlined,
            title: 'Henüz gider kaydı yok',
            message: 'İlk maliyet kaydını ekleyerek bütçe takibini başlatın.',
          )
        else
          for (final record in records)
            Card(
              margin: const EdgeInsets.only(bottom: 10),
              child: ListTile(
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: 18,
                  vertical: 10,
                ),
                leading: CircleAvatar(
                  backgroundColor: _typeColor(record.type)
                      .withValues(alpha: 0.1),
                  child: Icon(
                    _typeIcon(record.type),
                    color: _typeColor(record.type),
                  ),
                ),
                title: Text(record.title),
                subtitle: Text(
                  '${_typeLabel(record.type)} · ${formatDate(record.recordedAt)}${record.notes == null ? '' : '\n${record.notes}'}',
                ),
                isThreeLine: record.notes != null,
                trailing: Text(
                  formatCurrency(record.amount),
                  style: Theme.of(context).textTheme.titleMedium,
                ),
              ),
            ),
      ],
    );
  }
}

class _CostState extends StatelessWidget {
  const _CostState({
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

class _CostDialog extends StatefulWidget {
  const _CostDialog();

  @override
  State<_CostDialog> createState() => _CostDialogState();
}

class _CostDialogState extends State<_CostDialog> {
  final _formKey = GlobalKey<FormState>();
  final _title = TextEditingController();
  final _amount = TextEditingController();
  final _notes = TextEditingController();
  FinancialRecordType _type = FinancialRecordType.projectCost;

  @override
  void dispose() {
    _title.dispose();
    _amount.dispose();
    _notes.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Yeni gider kaydı'),
      content: SizedBox(
        width: 480,
        child: Form(
          key: _formKey,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextFormField(
                  controller: _title,
                  decoration: const InputDecoration(labelText: 'Gider başlığı'),
                  validator: _required,
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _amount,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(labelText: 'Tutar'),
                  validator: _amountValidator,
                ),
                const SizedBox(height: 12),
                DropdownButtonFormField<FinancialRecordType>(
                  initialValue: _type,
                  decoration: const InputDecoration(labelText: 'Kategori'),
                  items: FinancialRecordType.values
                      .map(
                        (type) => DropdownMenuItem(
                          value: type,
                          child: Text(_typeLabel(type)),
                        ),
                      )
                      .toList(),
                  onChanged: (value) => setState(() => _type = value!),
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _notes,
                  decoration: const InputDecoration(labelText: 'Açıklama'),
                  minLines: 2,
                  maxLines: 4,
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
              _CostDraft(
                title: _title.text.trim(),
                amount: double.parse(_amount.text.trim()),
                type: _type,
                notes: _notes.text.trim(),
              ),
            );
          },
          child: const Text('Kaydet'),
        ),
      ],
    );
  }
}

class _CostDraft {
  const _CostDraft({
    required this.title,
    required this.amount,
    required this.type,
    required this.notes,
  });

  final String title;
  final double amount;
  final FinancialRecordType type;
  final String notes;
}

String _typeLabel(FinancialRecordType type) => switch (type) {
  FinancialRecordType.projectCost => 'Malzeme / proje gideri',
  FinancialRecordType.supplierPayment => 'Tedarikçi ödemesi',
  FinancialRecordType.workerWage => 'İşçilik / yevmiye',
};

IconData _typeIcon(FinancialRecordType type) => switch (type) {
  FinancialRecordType.projectCost => Icons.inventory_2_outlined,
  FinancialRecordType.supplierPayment => Icons.local_shipping_outlined,
  FinancialRecordType.workerWage => Icons.engineering_outlined,
};

Color _typeColor(FinancialRecordType type) => switch (type) {
  FinancialRecordType.projectCost => ConstructlyColors.blue,
  FinancialRecordType.supplierPayment => ConstructlyColors.orange,
  FinancialRecordType.workerWage => ConstructlyColors.success,
};

String? _required(String? value) =>
    value == null || value.trim().isEmpty ? 'Bu alan zorunludur.' : null;

String? _amountValidator(String? value) =>
    double.tryParse(value ?? '') == null ? 'Geçerli bir tutar girin.' : null;
