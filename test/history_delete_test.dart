import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:plant_app/features/plant_history/data/history_repository.dart';

void main() {
  group('parseDeleteHistoryResponse', () {
    test('maps counters from a 200 response', () {
      final result = parseDeleteHistoryResponse(
        200,
        '{"success": true, "deleted_measurements": 120, '
        '"deleted_watering_events": 3, "deleted_prediction_logs": 7}',
      );

      expect(result.deletedMeasurements, 120);
      expect(result.deletedWateringEvents, 3);
      expect(result.deletedPredictionLogs, 7);
    });

    test('treats 200 with an unreadable body as success with zero counters', () {
      final result = parseDeleteHistoryResponse(200, 'not json');

      expect(result.deletedMeasurements, 0);
    });

    test('maps 404 to a not-found error', () {
      expect(
        () => parseDeleteHistoryResponse(404, '{"error": "Nie znaleziono doniczki"}'),
        throwsA(
          isA<HistoryDeleteException>()
              .having((e) => e.isNotFound, 'isNotFound', isTrue)
              .having((e) => e.message, 'message', 'Nie znaleziono doniczki'),
        ),
      );
    });

    test('maps 401 and 500 to readable errors that are not "not found"', () {
      expect(
        () => parseDeleteHistoryResponse(401, ''),
        throwsA(
          isA<HistoryDeleteException>()
              .having((e) => e.isNotFound, 'isNotFound', isFalse)
              .having((e) => e.message, 'message', 'Brak autoryzacji do usunięcia historii'),
        ),
      );
      expect(
        () => parseDeleteHistoryResponse(500, '{"error": "boom"}'),
        throwsA(
          isA<HistoryDeleteException>().having((e) => e.message, 'message', 'Błąd serwera: 500'),
        ),
      );
    });
  });

  group('HistoryRepository.deletePotHistory', () {
    http.Request? captured;

    Future<DeleteHistoryResult> run(String apiKey) {
      return http.runWithClient(
        () => HistoryRepository().deletePotHistory('board-1', apiKey: apiKey),
        () => MockClient((request) async {
          captured = request;
          return http.Response('{"success": true, "deleted_measurements": 5}', 200);
        }),
      );
    }

    test('sends DELETE with board_id, no body and the api key', () async {
      final result = await run('secret');

      expect(captured!.method, 'DELETE');
      expect(captured!.url.path, '/api/history');
      expect(captured!.url.queryParameters, {'board_id': 'board-1'});
      expect(captured!.body, isEmpty);
      expect(captured!.headers['x-api-key'], 'secret');
      expect(result.deletedMeasurements, 5);
    });

    test('omits the api key header when no key is configured', () async {
      await run('');

      expect(captured!.headers.containsKey('x-api-key'), isFalse);
    });
  });
}
