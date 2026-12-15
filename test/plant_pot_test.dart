import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:plant_app/features/plant_list/domain/moisture_state.dart';
import 'package:plant_app/features/plant_list/domain/plant_ordering.dart';
import 'package:plant_app/features/plant_list/domain/plant_pot.dart';

void main() {
  PlantPot pot({
    int moisture = 500,
    int dry = 600,
    int wet = 400,
    int? batteryMv,
    List<PlantAlert> alerts = const [],
  }) =>
      PlantPot(
        id: 'pot-1',
        boardId: 'board-1',
        name: 'Test',
        moistureValue: moisture,
        lastUpdate: DateTime(2026, 10, 3),
        dryCalibration: dry,
        wetCalibration: wet,
        batteryMv: batteryMv,
        alerts: alerts,
      );

  PlantAlert alert(String code) => PlantAlert(
        code: code,
        label: code,
        icon: Icons.error,
        color: Colors.red,
        severity: AlertSeverity.warning,
      );

  group('moisture', () {
    test('identical calibration gives a neutral state', () {
      expect(pot(dry: 500, wet: 500).moistureState, MoistureState.humid);
    });

    test('state thresholds are 25% and 75% of the range', () {
      expect(pot(moisture: 550).moistureState, MoistureState.dry);
      expect(pot(moisture: 450).moistureState, MoistureState.wet);
      expect(pot(moisture: 500).moistureState, MoistureState.humid);
    });

    test('the sensor error alert overrides the calibration-based state', () {
      expect(pot(moisture: 5, alerts: [alert('SENSOR_ERROR')]).moistureState, MoistureState.error);
    });
  });

  group('ordering', () {
    PlantPot named(String name, {AlertSeverity? severity}) => PlantPot(
          id: name,
          boardId: name,
          name: name,
          moistureValue: 500,
          lastUpdate: DateTime(2026, 10, 3),
          dryCalibration: 600,
          wetCalibration: 400,
          alerts: [
            if (severity != null)
              PlantAlert(
                code: 'X',
                label: 'X',
                icon: Icons.error,
                color: Colors.red,
                severity: severity,
              ),
          ],
        );

    test('puts errors first, then warnings, keeping the original order within groups', () {
      final sorted = sortByAlertPriority([
        named('a'),
        named('b', severity: AlertSeverity.warning),
        named('c'),
        named('d', severity: AlertSeverity.error),
        named('e', severity: AlertSeverity.warning),
        named('f', severity: AlertSeverity.error),
      ]);

      expect(sorted.map((p) => p.name), ['d', 'f', 'b', 'e', 'a', 'c']);
    });
  });

  group('battery', () {
    test('level comes from the backend alert codes', () {
      expect(pot(batteryMv: 2600, alerts: [alert('CRITICAL_BATTERY')]).batteryLevel,
          BatteryLevel.critical);
      expect(pot(batteryMv: 2750, alerts: [alert('LOW_BATTERY')]).batteryLevel,
          BatteryLevel.low);
      expect(pot(batteryMv: 3000).batteryLevel, BatteryLevel.ok);
      expect(pot().batteryLevel, BatteryLevel.unknown);
    });

    test('battery alerts are excluded from the visible alerts', () {
      final p = pot(
        batteryMv: 2600,
        alerts: [alert('CRITICAL_BATTERY'), alert('DISCONNECTION')],
      );

      expect(p.visibleAlerts.map((a) => a.code), ['DISCONNECTION']);
      expect(p.hasDisconnection, isTrue);
    });
  });
}
