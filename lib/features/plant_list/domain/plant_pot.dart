import 'package:flutter/material.dart';
import 'moisture_state.dart';
import 'plant_type.dart';
import 'watering_forecast.dart';

enum AlertSeverity { error, warning }

enum BatteryLevel { unknown, ok, low, critical }

// Kody alertów baterii zwracane przez backend (progi mV są w jego system_config).
const String criticalBatteryAlertCode = 'CRITICAL_BATTERY';
const String lowBatteryAlertCode = 'LOW_BATTERY';
const String disconnectionAlertCode = 'DISCONNECTION';
const String sensorErrorAlertCode = 'SENSOR_ERROR';

class PlantAlert {
  final String code;
  final String label;
  final IconData icon;
  final Color color;
  final AlertSeverity severity;

  const PlantAlert({
    required this.code,
    required this.label,
    required this.icon,
    required this.color,
    required this.severity,
  });

  factory PlantAlert.fromJson(Map<String, dynamic> json) {
    final String severityStr = json['severity']?.toString() ?? 'warning';
    final AlertSeverity severity = severityStr.toLowerCase() == 'error'
        ? AlertSeverity.error
        : AlertSeverity.warning;

    final String iconName = json['icon']?.toString() ?? json['code']?.toString() ?? '';
    final IconData icon = _mapIconName(iconName, severity);

    final Color color = severity == AlertSeverity.error ? Colors.red : Colors.amber;

    return PlantAlert(
      code: json['code']?.toString() ?? 'ALERT',
      label: json['label']?.toString() ?? 'Alert',
      icon: icon,
      color: color,
      severity: severity,
    );
  }

  static IconData _mapIconName(String iconName, AlertSeverity severity) {
    final lower = iconName.toLowerCase();
    if (lower.contains('wifi') || lower.contains('disconnect')) {
      return Icons.wifi_off_rounded;
    }
    if (lower.contains('battery') && (lower.contains('0') || lower.contains('critical'))) {
      return Icons.battery_0_bar_rounded;
    }
    if (lower.contains('battery')) {
      return Icons.battery_3_bar_rounded;
    }
    return severity == AlertSeverity.error
        ? Icons.error_outline_rounded
        : Icons.warning_amber_rounded;
  }

  Map<String, dynamic> toJson() => {
        'code': code,
        'label': label,
        'icon': code.toLowerCase(),
        'severity': severity == AlertSeverity.error ? 'error' : 'warning',
      };
}

class PlantPot {
  final String id;
  final String name;
  final int moistureValue;
  final DateTime lastUpdate;

  final String boardId;
  final int dryCalibration;
  final int wetCalibration;
  final int? batteryMv;
  final int? intervalMinutes;
  final List<PlantAlert> alerts;
  final String plantType;
  final DateTime? lastWateredAt;
  final DateTime? nextWateredDate;

  PlantPot({
    required this.id,
    required this.boardId,
    required this.name,
    required this.moistureValue,
    required this.lastUpdate,
    required this.dryCalibration,
    required this.wetCalibration,
    this.batteryMv,
    this.intervalMinutes,
    this.alerts = const [],
    this.plantType = unknownPlantType,
    this.lastWateredAt,
    this.nextWateredDate,
  });

  WateringForecast wateringForecast(DateTime now) =>
      WateringForecast.fromDate(nextWateredDate, now);

  MoistureState get moistureState {
    // Odczyt z uszkodzonego czujnika nie mówi nic o wilgotności, więc alert backendu ma pierwszeństwo.
    if (alerts.any((a) => a.code == sensorErrorAlertCode)) return MoistureState.error;
    if (dryCalibration == wetCalibration) return MoistureState.humid;

    final pct = (moistureValue - wetCalibration) / (dryCalibration - wetCalibration);

    if (pct >= 0.75) return MoistureState.dry;
    if (pct <= 0.25) return MoistureState.wet;
    return MoistureState.humid;
  }

  BatteryLevel get batteryLevel {
    if (alerts.any((a) => a.code == criticalBatteryAlertCode)) return BatteryLevel.critical;
    if (alerts.any((a) => a.code == lowBatteryAlertCode)) return BatteryLevel.low;
    return batteryMv == null ? BatteryLevel.unknown : BatteryLevel.ok;
  }

  /// Alerty pokazywane jako osobne badge'e; bateria jest sygnalizowana przy jej znaczniku.
  List<PlantAlert> get visibleAlerts => [
        for (final a in alerts)
          if (a.code != criticalBatteryAlertCode && a.code != lowBatteryAlertCode) a,
      ];

  bool get hasError =>
      alerts.any((a) => a.severity == AlertSeverity.error);

  bool get hasWarning =>
      alerts.any((a) => a.severity == AlertSeverity.warning);

  bool get hasDisconnection => alerts.any((a) => a.code == disconnectionAlertCode);
}
