class SupplierDebt {
  const SupplierDebt({
    required this.id,
    required this.projectId,
    required this.supplierName,
    required this.totalAmount,
    required this.paidAmount,
    required this.dueDate,
  });

  final String id;
  final String projectId;
  final String supplierName;
  final double totalAmount;
  final double paidAmount;
  final DateTime dueDate;

  double get remainingAmount => totalAmount - paidAmount;

  factory SupplierDebt.fromMap(String id, Map<String, Object?> map) {
    return SupplierDebt(
      id: id,
      projectId: map['projectId'] as String? ?? '',
      supplierName: map['supplierName'] as String? ?? '',
      totalAmount: (map['totalAmount'] as num?)?.toDouble() ?? 0,
      paidAmount: (map['paidAmount'] as num?)?.toDouble() ?? 0,
      dueDate:
          DateTime.tryParse(map['dueDate'] as String? ?? '') ??
          DateTime.fromMillisecondsSinceEpoch(0),
    );
  }

  Map<String, Object?> toMap() => {
    'projectId': projectId,
    'supplierName': supplierName,
    'totalAmount': totalAmount,
    'paidAmount': paidAmount,
    'dueDate': dueDate.toIso8601String(),
  };
}

class WorkerPayment {
  const WorkerPayment({
    required this.id,
    required this.projectId,
    required this.workerId,
    required this.workerName,
    required this.workDays,
    required this.dailyWage,
    required this.periodStart,
    required this.periodEnd,
    required this.isPaid,
  });

  final String id;
  final String projectId;
  final String workerId;
  final String workerName;
  final int workDays;
  final double dailyWage;
  final DateTime periodStart;
  final DateTime periodEnd;
  final bool isPaid;

  double get totalAmount => workDays * dailyWage;

  factory WorkerPayment.fromMap(String id, Map<String, Object?> map) {
    return WorkerPayment(
      id: id,
      projectId: map['projectId'] as String? ?? '',
      workerId: map['workerId'] as String? ?? '',
      workerName: map['workerName'] as String? ?? '',
      workDays: (map['workDays'] as num?)?.toInt() ?? 0,
      dailyWage: (map['dailyWage'] as num?)?.toDouble() ?? 0,
      periodStart:
          DateTime.tryParse(map['periodStart'] as String? ?? '') ??
          DateTime.fromMillisecondsSinceEpoch(0),
      periodEnd:
          DateTime.tryParse(map['periodEnd'] as String? ?? '') ??
          DateTime.fromMillisecondsSinceEpoch(0),
      isPaid: map['isPaid'] as bool? ?? false,
    );
  }

  Map<String, Object?> toMap() => {
    'projectId': projectId,
    'workerId': workerId,
    'workerName': workerName,
    'workDays': workDays,
    'dailyWage': dailyWage,
    'periodStart': periodStart.toIso8601String(),
    'periodEnd': periodEnd.toIso8601String(),
    'isPaid': isPaid,
  };
}
