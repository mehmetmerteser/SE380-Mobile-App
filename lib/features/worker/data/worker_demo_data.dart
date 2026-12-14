import '../../../models/payment_records.dart';
import '../../../models/worker_task.dart';

List<WorkerTask> buildDemoWorkerTasks() {
  final today = DateTime.now();
  final startOfToday = DateTime(today.year, today.month, today.day);

  return [
    WorkerTask(
      id: 'demo-task-1',
      projectId: 'demo-project',
      workerId: 'demo-worker',
      workerName: 'Ahmet Yılmaz',
      title: 'Elektrik tesisatı kontrolü',
      description:
          'Kabloları ve priz bağlantılarını kontrol edip eksikleri bildirin.',
      location: 'A Blok · Daire 12',
      dueDate: startOfToday.add(const Duration(hours: 12)),
      status: WorkerTaskStatus.inProgress,
      priority: WorkerTaskPriority.high,
      assignedById: 'demo-admin',
      assignedByName: 'Mehmet Mert Eser',
    ),
    WorkerTask(
      id: 'demo-task-2',
      projectId: 'demo-project',
      workerId: 'demo-worker',
      workerName: 'Ahmet Yılmaz',
      title: 'Alçı yüzey hazırlığı',
      description:
          'Salon duvarlarını boya öncesi zımparalayın ve yüzeyi temizleyin.',
      location: 'B Blok · Daire 7',
      dueDate: startOfToday.add(const Duration(hours: 16)),
      status: WorkerTaskStatus.assigned,
      priority: WorkerTaskPriority.normal,
      assignedById: 'demo-admin',
      assignedByName: 'Mehmet Mert Eser',
    ),
    WorkerTask(
      id: 'demo-task-3',
      projectId: 'demo-project',
      workerId: 'demo-worker',
      workerName: 'Ahmet Yılmaz',
      title: 'Malzeme teslim kontrolü',
      description:
          'Teslim edilen seramikleri sipariş listesiyle karşılaştırın.',
      location: 'Malzeme Deposu',
      dueDate: startOfToday.add(const Duration(days: 1, hours: 10)),
      status: WorkerTaskStatus.assigned,
      priority: WorkerTaskPriority.normal,
      assignedById: 'demo-admin',
      assignedByName: 'Yasin Polat',
    ),
    WorkerTask(
      id: 'demo-task-4',
      projectId: 'demo-project',
      workerId: 'demo-worker',
      workerName: 'Ahmet Yılmaz',
      title: 'Gün sonu alan temizliği',
      description:
          'Çalışma alanındaki atıkları ayırın ve geçiş yollarını açık bırakın.',
      location: 'A Blok · 3. Kat',
      dueDate: startOfToday.subtract(const Duration(days: 1)),
      status: WorkerTaskStatus.completed,
      priority: WorkerTaskPriority.low,
      assignedById: 'demo-admin',
      assignedByName: 'Yasin Polat',
    ),
  ];
}

List<WorkerPayment> buildDemoWorkerPayments() {
  final now = DateTime.now();

  return [
    WorkerPayment(
      id: 'demo-payment-current',
      projectId: 'demo-project',
      workerId: 'demo-worker',
      workerName: 'Ahmet Yılmaz',
      workDays: 9,
      dailyWage: 1200,
      periodStart: DateTime(now.year, now.month, 1),
      periodEnd: DateTime(now.year, now.month, 15),
      isPaid: false,
    ),
    WorkerPayment(
      id: 'demo-payment-previous',
      projectId: 'demo-project',
      workerId: 'demo-worker',
      workerName: 'Ahmet Yılmaz',
      workDays: 13,
      dailyWage: 1200,
      periodStart: DateTime(now.year, now.month - 1, 16),
      periodEnd: DateTime(now.year, now.month - 1 + 1, 0),
      isPaid: true,
    ),
    WorkerPayment(
      id: 'demo-payment-older',
      projectId: 'demo-project',
      workerId: 'demo-worker',
      workerName: 'Ahmet Yılmaz',
      workDays: 14,
      dailyWage: 1150,
      periodStart: DateTime(now.year, now.month - 1, 1),
      periodEnd: DateTime(now.year, now.month - 1, 15),
      isPaid: true,
    ),
  ];
}
