import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../plant_history/data/history_repository.dart';
import '../../plant_history/providers/history_providers.dart';
import '../data/plant_repository.dart';
import '../domain/plant_ordering.dart';
import '../domain/plant_pot.dart';
import '../domain/plant_type.dart';

final plantRepositoryProvider = Provider<PlantRepository>(
  (ref) => PlantRepository(),
);

/// Lista typów roślin zmienia się rzadko, więc jest pobierana raz na sesję.
final plantTypesProvider = FutureProvider<List<PlantType>>(
  (ref) => ref.read(plantRepositoryProvider).fetchPlantTypes(),
);

/// Co minutę odświeża teksty "przekroczono o ..." bez zapytań do serwera.
final minuteClockProvider = StreamProvider.autoDispose<DateTime>((ref) async* {
  yield DateTime.now();
  yield* Stream.periodic(const Duration(minutes: 1), (_) => DateTime.now());
});

final plantsProvider = AsyncNotifierProvider<PlantsNotifier, List<PlantPot>>(
  PlantsNotifier.new,
);

class PlantsNotifier extends AsyncNotifier<List<PlantPot>> {
  Future<List<PlantPot>> _fetchSorted() async =>
      sortByAlertPriority(await ref.read(plantRepositoryProvider).fetchPlants());

  @override
  Future<List<PlantPot>> build() => _fetchSorted();

  Future<void> refresh() async {
    state = const AsyncLoading<List<PlantPot>>();
    state = await AsyncValue.guard(_fetchSorted);
  }

  /// Zapisuje ustawienia doniczki i odświeża listę; rzuca wyjątek dalej, żeby UI mógł go pokazać.
  Future<void> updateSettings(
    String id,
    String name,
    int dry,
    int wet, {
    String? plantType,
  }) async {
    await ref
        .read(plantRepositoryProvider)
        .updateSettings(id, name, dry, wet, plantType: plantType);
    await refresh();
  }

  final _boardsBeingCleared = <String>{};

  /// Kasuje historię doniczki; ponowne wywołanie dla tej samej doniczki w trakcie jest ignorowane.
  /// Lista jest odświeżana przez invalidate (bez spinnera) po sukcesie i po 404; inne błędy lecą dalej bez zmiany stanu.
  Future<void> deleteHistory(String boardId) async {
    if (!_boardsBeingCleared.add(boardId)) return;
    try {
      await ref.read(historyRepositoryProvider).deletePotHistory(boardId);
      ref.invalidate(historyWindowProvider(boardId));
      ref.invalidateSelf();
    } on HistoryDeleteException catch (e) {
      if (e.isNotFound) ref.invalidateSelf();
      rethrow;
    } finally {
      _boardsBeingCleared.remove(boardId);
    }
  }
}
