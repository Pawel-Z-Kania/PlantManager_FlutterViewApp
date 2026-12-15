import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:plant_app/features/plant_list/domain/plant_pot.dart';
import 'package:plant_app/features/plant_list/presentation/widgets/plant_card.dart';

void main() {
  final now = DateTime(2026, 10, 3, 12);

  PlantPot plant({
    DateTime? lastWatered,
    DateTime? nextWatered,
    int? batteryMv,
    List<PlantAlert> alerts = const [],
  }) =>
      PlantPot(
        id: 'pot-1',
        boardId: 'board-1',
        name: 'Skrzydłokwiat',
        moistureValue: 450,
        lastUpdate: now.subtract(const Duration(minutes: 5)),
        dryCalibration: 600,
        wetCalibration: 400,
        batteryMv: batteryMv,
        alerts: alerts,
        lastWateredAt: lastWatered,
        nextWateredDate: nextWatered,
      );

  PlantAlert alert(String code, String label, AlertSeverity severity) => PlantAlert.fromJson({
        'code': code,
        'label': label,
        'severity': severity == AlertSeverity.error ? 'error' : 'warning',
      });

  Future<void> pump(WidgetTester tester, PlantPot pot) {
    return tester.pumpWidget(MaterialApp(
      home: Scaffold(
        body: PlantCard(plant: pot, now: now, onTap: () {}, onSettingsTap: () {}),
      ),
    ));
  }

  testWidgets('hides the forecast and the last watering without data', (tester) async {
    await pump(tester, plant());

    expect(find.textContaining('Brak prognozy'), findsNothing);
    expect(find.textContaining('Podlej'), findsNothing);
    expect(find.textContaining('Podlano'), findsNothing);
  });

  testWidgets('keeps the last watering when there is no forecast', (tester) async {
    await pump(tester, plant(lastWatered: now.subtract(const Duration(days: 4))));

    expect(find.text('Podlano 4 dni temu'), findsOneWidget);
    expect(find.textContaining('Podlej'), findsNothing);
  });

  testWidgets('shows battery state in the indicator instead of a separate alert badge', (tester) async {
    await pump(
      tester,
      plant(
        batteryMv: 2780,
        alerts: [alert('LOW_BATTERY', 'Bateria 2780mV', AlertSeverity.warning)],
      ),
    );

    expect(find.text('2.78V · niska'), findsOneWidget);
    expect(find.text('Bateria 2780mV'), findsNothing);

    await pump(
      tester,
      plant(
        batteryMv: 2600,
        alerts: [alert('CRITICAL_BATTERY', 'Bateria 2600mV', AlertSeverity.error)],
      ),
    );

    expect(find.text('2.60V · krytyczna'), findsOneWidget);
    expect(find.text('Bateria 2600mV'), findsNothing);
  });

  testWidgets('shows a plain voltage for a healthy battery', (tester) async {
    await pump(tester, plant(batteryMv: 3100));

    expect(find.text('3.10V'), findsOneWidget);
  });

  testWidgets('keeps the disconnection badge', (tester) async {
    await pump(
      tester,
      plant(alerts: [alert('DISCONNECTION', 'Brak połączenia', AlertSeverity.error)]),
    );

    expect(find.text('Brak połączenia'), findsOneWidget);
  });

  testWidgets('shows "Błąd" instead of the moisture state with a sensor error alert', (tester) async {
    await pump(
      tester,
      plant(alerts: [alert('SENSOR_ERROR', 'Błąd czujnika', AlertSeverity.error)]),
    );

    expect(find.text('Błąd'), findsOneWidget);
    expect(find.text('Błąd czujnika'), findsOneWidget);
    expect(find.text('Wilgotny'), findsNothing);
  });

  testWidgets('shows the upcoming and due soon chips', (tester) async {
    await pump(tester, plant(nextWatered: now.add(const Duration(days: 3))));
    expect(find.text('Podlej za 3 dni'), findsOneWidget);

    await pump(tester, plant(nextWatered: now.add(const Duration(hours: 6))));
    expect(find.text('Podlej za 6 godz.'), findsOneWidget);
  });

  testWidgets('shows how long the forecast has been exceeded and the last watering', (tester) async {
    await pump(
      tester,
      plant(
        lastWatered: now.subtract(const Duration(days: 9)),
        nextWatered: now.subtract(const Duration(days: 2, hours: 3)),
      ),
    );

    expect(find.text('Przekroczono o 2 dni'), findsOneWidget);
    expect(find.text('Podlano 9 dni temu'), findsOneWidget);
  });
}
