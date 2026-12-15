import 'plant_pot.dart';

/// Doniczki z błędem, potem z ostrzeżeniem, potem pozostałe; kolejność z backendu zostaje w grupach.
List<PlantPot> sortByAlertPriority(List<PlantPot> plants) {
  int priority(PlantPot p) => p.hasError ? 0 : (p.hasWarning ? 1 : 2);

  // List.sort nie jest stabilne, więc remisy rozstrzyga pierwotny indeks.
  final indexed = [for (var i = 0; i < plants.length; i++) (index: i, plant: plants[i])];
  indexed.sort((a, b) {
    final byPriority = priority(a.plant).compareTo(priority(b.plant));
    return byPriority != 0 ? byPriority : a.index.compareTo(b.index);
  });
  return [for (final e in indexed) e.plant];
}
