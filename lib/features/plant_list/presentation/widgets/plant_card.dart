import 'package:flutter/material.dart';
import '../../domain/moisture_state.dart';
import '../../domain/plant_pot.dart';
import '../../domain/watering_forecast.dart';
import 'alert_badge.dart';
import 'battery_indicator.dart';
import 'moisture_status_block.dart';

class PlantCard extends StatelessWidget {
  const PlantCard({
    super.key,
    required this.plant,
    required this.now,
    required this.onTap,
    required this.onSettingsTap,
  });

  final PlantPot plant;
  final DateTime now;
  final VoidCallback onTap;
  final VoidCallback onSettingsTap;

  @override
  Widget build(BuildContext context) {
    final bool hasError = plant.hasError;
    final bool hasWarning = plant.hasWarning;
    final moistureState = plant.moistureState;
    final alerts = plant.visibleAlerts;

    final Color cardBgColor = hasError
        ? Colors.red.shade50.withValues(alpha: 0.6)
        : Colors.white;

    final BorderSide borderSide = hasError
        ? BorderSide(color: Colors.red.shade400, width: 1.5)
        : hasWarning
            ? BorderSide(color: Colors.amber.shade600, width: 1.5)
            : BorderSide.none;

    // Alerty ustawiają kolory jako pierwsze; bez alertu o kolorze ikony decyduje wilgotność.
    final Color iconBgColor = hasError
        ? Colors.red.shade100
        : hasWarning
            ? Colors.amber.shade100
            : switch (moistureState) {
                MoistureState.dry => Colors.yellow.shade50,
                MoistureState.wet => Colors.blue.shade50,
                MoistureState.humid => Colors.green.shade50,
                MoistureState.error => Colors.red.shade100,
              };

    final Color iconColor = hasError
        ? Colors.red.shade700
        : hasWarning
            ? Colors.amber.shade900
            : switch (moistureState) {
                MoistureState.dry => MoistureState.dry.color,
                MoistureState.wet => Colors.blue,
                MoistureState.humid => Colors.green,
                MoistureState.error => Colors.red.shade700,
              };

    final IconData mainIcon = hasError ? Icons.warning_amber_rounded : Icons.grass;

    return Card(
      margin: const EdgeInsets.only(bottom: 16),
      elevation: 4,
      shadowColor: hasError ? Colors.red.withValues(alpha: 0.2) : Colors.black12,
      color: cardBgColor,
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: borderSide,
      ),
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    width: 60,
                    height: 60,
                    decoration: BoxDecoration(
                      color: iconBgColor,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Icon(mainIcon, size: 36, color: iconColor),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Text(
                      plant.name,
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                        color: hasError ? Colors.red.shade900 : Colors.black87,
                      ),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.settings, size: 24),
                    color: Colors.grey.shade700,
                    tooltip: 'Ustawienia',
                    onPressed: onSettingsTap,
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(child: MoistureStatusBlock(plant: plant, now: now)),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        _LastUpdate(
                          elapsed: now.difference(plant.lastUpdate),
                          stale: plant.hasDisconnection,
                        ),
                        if (plant.batteryLevel != BatteryLevel.unknown) ...[
                          const SizedBox(height: 8),
                          BatteryIndicator(level: plant.batteryLevel, batteryMv: plant.batteryMv),
                        ],
                        if (alerts.isNotEmpty) ...[
                          const SizedBox(height: 8),
                          Wrap(
                            alignment: WrapAlignment.end,
                            spacing: 6,
                            runSpacing: 6,
                            children: [for (final alert in alerts) AlertBadge(alert: alert)],
                          ),
                        ],
                      ],
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Czas ostatniego pomiaru; przy braku połączenia podświetlony na czerwono.
class _LastUpdate extends StatelessWidget {
  const _LastUpdate({required this.elapsed, required this.stale});

  final Duration elapsed;
  final bool stale;

  @override
  Widget build(BuildContext context) {
    final color = stale ? Colors.red.shade800 : Colors.grey.shade700;

    return Container(
      padding: stale ? const EdgeInsets.symmetric(horizontal: 8, vertical: 3) : EdgeInsets.zero,
      decoration: BoxDecoration(
        color: stale ? Colors.red.shade100 : null,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.history_toggle_off, size: 16, color: color),
          const SizedBox(width: 4),
          Flexible(
            child: Text(
              'Ostatni: ${_capitalize(formatAgoPl(elapsed))}',
              style: TextStyle(
                fontSize: 13,
                fontWeight: stale ? FontWeight.bold : FontWeight.normal,
                color: color,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

String _capitalize(String text) => text[0].toUpperCase() + text.substring(1);
