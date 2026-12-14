import 'package:flutter/material.dart';

import '../../../core/theme/constructly_theme.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/widgets/constructly_scaffold.dart';
import '../../../models/apartment.dart';

class ApartmentDetailScreen extends StatelessWidget {
  const ApartmentDetailScreen({required this.apartment, super.key});

  final Apartment apartment;

  @override
  Widget build(BuildContext context) {
    final progress = switch (apartment.status) {
      ApartmentStatus.planned => 0.12,
      ApartmentStatus.inProgress => 0.58,
      ApartmentStatus.completed => 1.0,
    };
    final status = switch (apartment.status) {
      ApartmentStatus.planned => 'Planlandı',
      ApartmentStatus.inProgress => 'Devam ediyor',
      ApartmentStatus.completed => 'Tamamlandı',
    };

    return ConstructlyScaffold(
      title: 'Daire ${apartment.code}',
      child: ListView(
        padding: const EdgeInsets.all(20),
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
                Text(
                  '${apartment.block} · ${apartment.floor}. Kat',
                  style: const TextStyle(color: Color(0xFFC7D2E1)),
                ),
                const SizedBox(height: 8),
                Text(
                  status,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 26,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 18),
                LinearProgressIndicator(
                  value: progress,
                  minHeight: 9,
                  borderRadius: BorderRadius.circular(999),
                  backgroundColor: Colors.white24,
                  color: ConstructlyColors.orange,
                ),
                const SizedBox(height: 8),
                Text(
                  '%${(progress * 100).round()} ilerleme',
                  style: const TextStyle(color: Colors.white70),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(
                child: _DetailValue(
                  label: 'Tahmini bütçe',
                  value: formatCurrency(apartment.budget),
                  icon: Icons.account_balance_wallet_outlined,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _DetailValue(
                  label: 'Malik',
                  value: apartment.ownerName ?? 'Atanmadı',
                  icon: Icons.person_outline_rounded,
                ),
              ),
            ],
          ),
          const SizedBox(height: 22),
          Text('İş kalemleri', style: Theme.of(context).textTheme.titleLarge),
          const SizedBox(height: 12),
          const _WorkItem(
            title: 'Elektrik tesisatı',
            state: 'Tamamlandı',
            done: true,
          ),
          const _WorkItem(
            title: 'Boya ve badana',
            state: 'Devam ediyor',
            done: false,
          ),
          const _WorkItem(
            title: 'Mutfak montajı',
            state: 'Planlandı',
            done: false,
          ),
        ],
      ),
    );
  }
}

class _DetailValue extends StatelessWidget {
  const _DetailValue({
    required this.label,
    required this.value,
    required this.icon,
  });

  final String label;
  final String value;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icon, color: ConstructlyColors.blue),
            const SizedBox(height: 14),
            Text(label, style: Theme.of(context).textTheme.bodySmall),
            const SizedBox(height: 5),
            Text(
              value,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: Theme.of(context).textTheme.titleMedium,
            ),
          ],
        ),
      ),
    );
  }
}

class _WorkItem extends StatelessWidget {
  const _WorkItem({
    required this.title,
    required this.state,
    required this.done,
  });

  final String title;
  final String state;
  final bool done;

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(horizontal: 18, vertical: 6),
        leading: Icon(
          done
              ? Icons.check_circle_rounded
              : Icons.radio_button_unchecked_rounded,
          color: done ? ConstructlyColors.success : ConstructlyColors.orange,
        ),
        title: Text(title),
        subtitle: Text(state),
      ),
    );
  }
}
