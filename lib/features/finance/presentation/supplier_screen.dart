import 'package:flutter/material.dart';

import '../../../core/theme/constructly_theme.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/widgets/constructly_scaffold.dart';
import '../../../models/payment_records.dart';
import '../../../repositories/financial_repository.dart';

class SupplierScreen extends StatefulWidget {
  const SupplierScreen({
    super.key,
    this.projectId,
    this.isDemo = true,
    this.repository,
  });

  final String? projectId;
  final bool isDemo;
  final FinancialRepository? repository;

  @override
  State<SupplierScreen> createState() => _SupplierScreenState();
}

class _SupplierScreenState extends State<SupplierScreen> {
  late final FinancialRepository _repository;
  late List<SupplierDebt> _demoDebts;

  @override
  void initState() {
    super.initState();
    _repository = widget.repository ?? FirestoreFinancialRepository();
    final now = DateTime.now();
    _demoDebts = [
      SupplierDebt(
        id: 'demo-supplier-1',
        projectId: 'demo-project',
        supplierName: 'Ege Beton A.Ş.',
        totalAmount: 215000,
        paidAmount: 85000,
        dueDate: now.add(const Duration(days: 12)),
      ),
      SupplierDebt(
        id: 'demo-supplier-2',
        projectId: 'demo-project',
        supplierName: 'İzmir Yapı Market',
        totalAmount: 128800,
        paidAmount: 0,
        dueDate: now.add(const Duration(days: 5)),
      ),
      SupplierDebt(
        id: 'demo-supplier-3',
        projectId: 'demo-project',
        supplierName: 'Nova Elektrik',
        totalAmount: 82500,
        paidAmount: 42500,
        dueDate: now.add(const Duration(days: 2)),
      ),
    ];
  }

  Future<void> _addSupplier() async {
    final draft = await showDialog<_SupplierDraft>(
      context: context,
      builder: (_) => const _SupplierDialog(),
    );
    if (draft == null || !mounted) return;
    final debt = SupplierDebt(
      id: widget.isDemo ? 'demo-${DateTime.now().microsecondsSinceEpoch}' : '',
      projectId: widget.projectId ?? 'demo-project',
      supplierName: draft.name,
      totalAmount: draft.total,
      paidAmount: draft.paid,
      dueDate: draft.dueDate,
    );
    try {
      if (widget.isDemo) {
        setState(() => _demoDebts = [..._demoDebts, debt]);
      } else {
        await _repository.saveSupplierDebt(debt);
      }
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Tedarikçi borcu kaydedildi.')),
      );
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Tedarikçi kaydedilemedi.')));
    }
  }

  @override
  Widget build(BuildContext context) {
    return ConstructlyScaffold(
      title: 'Tedarikçiler',
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _addSupplier,
        icon: const Icon(Icons.add_business_outlined),
        label: const Text('Tedarikçi ekle'),
      ),
      child: widget.isDemo
          ? _SupplierContent(debts: _demoDebts)
          : StreamBuilder<List<SupplierDebt>>(
              stream: _repository.watchSupplierDebts(widget.projectId!),
              builder: (context, snapshot) {
                if (snapshot.hasError) {
                  return const _SupplierState(
                    icon: Icons.cloud_off_outlined,
                    title: 'Tedarikçiler yüklenemedi',
                    message: 'Firestore bağlantısını kontrol edin.',
                  );
                }
                if (!snapshot.hasData) {
                  return const Center(child: CircularProgressIndicator());
                }
                return _SupplierContent(debts: snapshot.data!);
              },
            ),
    );
  }
}

class _SupplierContent extends StatelessWidget {
  const _SupplierContent({required this.debts});

  final List<SupplierDebt> debts;

  @override
  Widget build(BuildContext context) {
    final total = debts.fold<double>(
      0,
      (sum, item) => sum + item.remainingAmount,
    );
    final overdue = debts.where(
      (item) =>
          item.remainingAmount > 0 && item.dueDate.isBefore(DateTime.now()),
    );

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
                'Toplam kalan borç',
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
                '${debts.length} tedarikçi · ${overdue.length} gecikmiş ödeme',
                style: const TextStyle(color: Colors.white70),
              ),
            ],
          ),
        ),
        const SizedBox(height: 22),
        Text(
          'Tedarikçi hesapları',
          style: Theme.of(context).textTheme.titleLarge,
        ),
        const SizedBox(height: 12),
        if (debts.isEmpty)
          const _SupplierState(
            icon: Icons.local_shipping_outlined,
            title: 'Henüz tedarikçi yok',
            message: 'İlk tedarikçi ve borç kaydını ekleyebilirsiniz.',
          )
        else
          for (final debt in debts) _SupplierCard(debt: debt),
      ],
    );
  }
}

class _SupplierCard extends StatelessWidget {
  const _SupplierCard({required this.debt});

  final SupplierDebt debt;

  @override
  Widget build(BuildContext context) {
    final paidRatio = debt.totalAmount == 0
        ? 0.0
        : (debt.paidAmount / debt.totalAmount).clamp(0.0, 1.0);
    final overdue =
        debt.remainingAmount > 0 && debt.dueDate.isBefore(DateTime.now());
    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                CircleAvatar(
                  backgroundColor: ConstructlyColors.orange.withValues(
                    alpha: 0.1,
                  ),
                  child: const Icon(
                    Icons.local_shipping_outlined,
                    color: ConstructlyColors.orange,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    debt.supplierName,
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                ),
                Text(
                  formatCurrency(debt.remainingAmount),
                  style: Theme.of(context).textTheme.titleMedium,
                ),
              ],
            ),
            const SizedBox(height: 16),
            LinearProgressIndicator(
              value: paidRatio,
              minHeight: 7,
              borderRadius: BorderRadius.circular(999),
              color: ConstructlyColors.success,
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                  child: Text(
                    'Ödenen ${formatCurrency(debt.paidAmount)} / ${formatCurrency(debt.totalAmount)}',
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                ),
                Text(
                  '${overdue ? 'Gecikti' : 'Vade'} · ${formatDate(debt.dueDate)}',
                  style: TextStyle(
                    color: overdue
                        ? ConstructlyColors.danger
                        : ConstructlyColors.navy,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _SupplierState extends StatelessWidget {
  const _SupplierState({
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

class _SupplierDialog extends StatefulWidget {
  const _SupplierDialog();

  @override
  State<_SupplierDialog> createState() => _SupplierDialogState();
}

class _SupplierDialogState extends State<_SupplierDialog> {
  final _formKey = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _total = TextEditingController();
  final _paid = TextEditingController(text: '0');
  DateTime _dueDate = DateTime.now().add(const Duration(days: 14));

  @override
  void dispose() {
    _name.dispose();
    _total.dispose();
    _paid.dispose();
    super.dispose();
  }

  Future<void> _selectDate() async {
    final selected = await showDatePicker(
      context: context,
      initialDate: _dueDate,
      firstDate: DateTime.now().subtract(const Duration(days: 365)),
      lastDate: DateTime.now().add(const Duration(days: 730)),
    );
    if (selected != null) setState(() => _dueDate = selected);
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Yeni tedarikçi hesabı'),
      content: SizedBox(
        width: 480,
        child: Form(
          key: _formKey,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextFormField(
                  controller: _name,
                  decoration: const InputDecoration(labelText: 'Tedarikçi adı'),
                  validator: _required,
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: TextFormField(
                        controller: _total,
                        keyboardType: TextInputType.number,
                        decoration: const InputDecoration(
                          labelText: 'Toplam borç',
                        ),
                        validator: _number,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: TextFormField(
                        controller: _paid,
                        keyboardType: TextInputType.number,
                        decoration: const InputDecoration(labelText: 'Ödenen'),
                        validator: _number,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: const Icon(Icons.event_outlined),
                  title: const Text('Son ödeme tarihi'),
                  subtitle: Text(formatDate(_dueDate)),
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
          onPressed: () => Navigator.pop(context),
          child: const Text('İptal'),
        ),
        FilledButton(
          onPressed: () {
            if (!_formKey.currentState!.validate()) return;
            final total = double.parse(_total.text.trim());
            final paid = double.parse(_paid.text.trim());
            if (paid > total) {
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text('Ödenen tutar toplam borçtan büyük olamaz.'),
                ),
              );
              return;
            }
            Navigator.pop(
              context,
              _SupplierDraft(
                name: _name.text.trim(),
                total: total,
                paid: paid,
                dueDate: _dueDate,
              ),
            );
          },
          child: const Text('Kaydet'),
        ),
      ],
    );
  }
}

class _SupplierDraft {
  const _SupplierDraft({
    required this.name,
    required this.total,
    required this.paid,
    required this.dueDate,
  });

  final String name;
  final double total;
  final double paid;
  final DateTime dueDate;
}

String? _required(String? value) =>
    value == null || value.trim().isEmpty ? 'Bu alan zorunludur.' : null;

String? _number(String? value) =>
    double.tryParse(value ?? '') == null ? 'Geçerli bir tutar girin.' : null;
