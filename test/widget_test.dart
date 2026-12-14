import 'dart:ui' show Size;

import 'package:flutter_test/flutter_test.dart';
import 'package:se380_mobile_app/app/constructly_app.dart';

void main() {
  testWidgets('admin demo opens the management dashboard', (tester) async {
    tester.view.physicalSize = const Size(1024, 1000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(const ConstructlyApp());

    expect(find.text('Constructly'), findsOneWidget);
    expect(find.text('Yönetici demosunu aç'), findsOneWidget);
    expect(find.text('Çalışan demosunu aç'), findsOneWidget);

    await tester.tap(find.text('Yönetici demosunu aç'));
    await tester.pumpAndSettle();

    expect(find.text('Merhaba, Mert'), findsOneWidget);
    expect(find.text('Daireler'), findsOneWidget);
    expect(find.text('Maliyetler'), findsOneWidget);
  });

  testWidgets('admin can open worker task assignment', (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(const ConstructlyApp());
    await tester.tap(find.text('Yönetici demosunu aç'));
    await tester.pumpAndSettle();

    await tester.ensureVisible(find.text('Çalışanlar'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Çalışanlar'));
    await tester.pumpAndSettle();

    expect(find.text('Ekip görünümü'), findsOneWidget);
    expect(find.text('Görev ata'), findsOneWidget);
    expect(find.textContaining('Atayan:'), findsWidgets);

    await tester.tap(find.text('Görev ata'));
    await tester.pumpAndSettle();

    expect(find.text('Çalışana görev ata'), findsOneWidget);
    expect(find.text('Atayan kişi: Mert'), findsOneWidget);
  });

  testWidgets('worker demo opens tasks and payment portal', (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(const ConstructlyApp());

    await tester.tap(find.text('Çalışan demosunu aç'));
    await tester.pumpAndSettle();

    expect(find.text('Merhaba, Ahmet Yılmaz'), findsOneWidget);
    expect(find.text('Aktif görev'), findsOneWidget);
    expect(find.text('Elektrik tesisatı kontrolü'), findsOneWidget);
    expect(find.text('Ödemeler'), findsOneWidget);

    await tester.tap(find.text('İşlemler'));
    await tester.pumpAndSettle();

    expect(find.text('Günlük İşlemler'), findsOneWidget);
    expect(find.text('Mesaiyi başlat'), findsOneWidget);

    await tester.tap(find.text('Mesaiyi başlat'));
    await tester.pumpAndSettle();

    expect(find.text('Mesai devam ediyor'), findsOneWidget);

    await tester.tap(find.text('Ödemeler'));
    await tester.pumpAndSettle();

    expect(find.text('Yevmiye ve Ödemeler'), findsOneWidget);
    expect(find.text('Bekleyen ödeme'), findsOneWidget);
  });
}
