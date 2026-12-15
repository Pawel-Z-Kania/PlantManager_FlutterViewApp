import 'package:flutter/material.dart';
import '../../domain/plant_pot.dart';

/// Znacznik baterii: poziom pochodzi z alertów backendu, więc klient nie ma własnych progów.
class BatteryIndicator extends StatelessWidget {
  const BatteryIndicator({super.key, required this.level, required this.batteryMv});

  final BatteryLevel level;
  final int? batteryMv;

  @override
  Widget build(BuildContext context) {
    if (level == BatteryLevel.unknown) return const SizedBox.shrink();

    final voltage = batteryMv == null ? null : '${(batteryMv! / 1000).toStringAsFixed(2)}V';

    switch (level) {
      case BatteryLevel.ok:
      case BatteryLevel.unknown:
        return Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.battery_full_rounded, size: 16, color: Colors.grey.shade600),
            if (voltage != null) ...[
              const SizedBox(width: 2),
              Text(voltage, style: TextStyle(fontSize: 13, color: Colors.grey.shade700)),
            ],
          ],
        );
      case BatteryLevel.low:
        return _pill(
          icon: Icons.battery_3_bar_rounded,
          text: voltage == null ? 'Niska' : '$voltage · niska',
          foreground: Colors.amber.shade900,
          background: Colors.amber.shade100,
        );
      case BatteryLevel.critical:
        return _pill(
          icon: Icons.battery_0_bar_rounded,
          text: voltage == null ? 'Krytyczna' : '$voltage · krytyczna',
          foreground: Colors.red.shade800,
          background: Colors.red.shade100,
        );
    }
  }

  Widget _pill({
    required IconData icon,
    required String text,
    required Color foreground,
    required Color background,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 16, color: foreground),
          const SizedBox(width: 4),
          Text(
            text,
            style: TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: foreground),
          ),
        ],
      ),
    );
  }
}
