import 'package:flutter/material.dart';
import '../../domain/moisture_state.dart';
import '../../domain/plant_pot.dart';
import '../../domain/watering_forecast.dart';

/// Stan wilgotności z odczytem ADC oraz informacje o podlewaniu w jednym tle.
class MoistureStatusBlock extends StatelessWidget {
  const MoistureStatusBlock({super.key, required this.plant, required this.now});

  final PlantPot plant;
  final DateTime now;

  @override
  Widget build(BuildContext context) {
    final state = plant.moistureState;
    final forecast = plant.wateringForecast(now);
    final lastWatered = plant.lastWateredAt;
    final showForecast = forecast.status != WateringStatus.noForecast;

    // Jasne tło wymaga ciemniejszego odcienia tekstu niż kolor ikony stanu.
    final textColor = HSLColor.fromColor(state.color).withLightness(0.28).toColor();

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: state.color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            spacing: 6,
            runSpacing: 2,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              // Przy wąskim bloku i dużej czcionce etykieta się zmniejsza zamiast łamać słowo.
              FittedBox(
                fit: BoxFit.scaleDown,
                alignment: Alignment.centerLeft,
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(state.icon, color: state.color, size: 20),
                    const SizedBox(width: 4),
                    Text(
                      state.label,
                      style: TextStyle(color: textColor, fontWeight: FontWeight.bold, fontSize: 16),
                    ),
                  ],
                ),
              ),
              Text(
                '${plant.moistureValue} / 1024',
                style: TextStyle(fontSize: 12, color: Colors.grey.shade700),
              ),
            ],
          ),
          if (lastWatered != null) ...[
            const SizedBox(height: 8),
            _InfoRow(
              icon: Icons.water_drop_outlined,
              text: 'Podlano ${formatAgoPl(now.difference(lastWatered))}',
              color: Colors.grey.shade800,
            ),
          ],
          if (showForecast) ...[
            const SizedBox(height: 6),
            _ForecastRow(forecast: forecast),
          ],
        ],
      ),
    );
  }
}

class _InfoRow extends StatelessWidget {
  const _InfoRow({
    required this.icon,
    required this.text,
    required this.color,
    this.bold = false,
  });

  final IconData icon;
  final String text;
  final Color color;
  final bool bold;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(top: 1),
          child: Icon(icon, color: color, size: 16),
        ),
        const SizedBox(width: 4),
        Expanded(
          child: Text(
            text,
            style: TextStyle(
              color: color,
              fontSize: 13,
              fontWeight: bold ? FontWeight.bold : FontWeight.normal,
            ),
          ),
        ),
      ],
    );
  }
}

class _ForecastRow extends StatelessWidget {
  const _ForecastRow({required this.forecast});

  final WateringForecast forecast;

  @override
  Widget build(BuildContext context) {
    final urgent = forecast.status == WateringStatus.dueSoon ||
        forecast.status == WateringStatus.overdue;

    return _InfoRow(
      icon: _icon(forecast.status),
      text: forecast.label,
      color: _color(forecast.status),
      bold: urgent,
    );
  }

  // Czerwień zostaje zarezerwowana dla alertów (połączenie, bateria).
  static Color _color(WateringStatus status) {
    switch (status) {
      case WateringStatus.noForecast:
      case WateringStatus.upcoming:
        return Colors.grey.shade800;
      case WateringStatus.dueSoon:
        return Colors.amber.shade900;
      case WateringStatus.overdue:
        return Colors.deepOrange.shade800;
    }
  }

  static IconData _icon(WateringStatus status) {
    switch (status) {
      case WateringStatus.noForecast:
      case WateringStatus.upcoming:
        return Icons.event_outlined;
      case WateringStatus.dueSoon:
        return Icons.schedule;
      case WateringStatus.overdue:
        return Icons.alarm;
    }
  }
}
