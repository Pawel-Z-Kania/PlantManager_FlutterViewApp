import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import '../../../core/config/env.dart';
import '../domain/history_measurement.dart';

class DeleteHistoryResult {
  final int deletedMeasurements;
  final int deletedWateringEvents;
  final int deletedPredictionLogs;

  const DeleteHistoryResult({
    required this.deletedMeasurements,
    required this.deletedWateringEvents,
    required this.deletedPredictionLogs,
  });
}

class HistoryDeleteException implements Exception {
  final int statusCode;
  final String message;

  const HistoryDeleteException(this.statusCode, this.message);

  bool get isNotFound => statusCode == 404;

  @override
  String toString() => message;
}

/// 200 jest sukcesem także przy nieczytelnym body (licznik wtedy 0), bo kasowanie już się wykonało.
@visibleForTesting
DeleteHistoryResult parseDeleteHistoryResponse(int statusCode, String body) {
  if (statusCode != 200) {
    throw HistoryDeleteException(statusCode, switch (statusCode) {
      400 => 'Brak identyfikatora doniczki',
      401 => 'Brak autoryzacji do usunięcia historii',
      404 => 'Nie znaleziono doniczki',
      _ => 'Błąd serwera: $statusCode',
    });
  }
  Map<String, dynamic> json = const {};
  try {
    final decoded = jsonDecode(body);
    if (decoded is Map<String, dynamic>) json = decoded;
  } on FormatException {
    // Zostają zera.
  }
  int count(String key) => json[key] is num ? (json[key] as num).toInt() : 0;
  return DeleteHistoryResult(
    deletedMeasurements: count('deleted_measurements'),
    deletedWateringEvents: count('deleted_watering_events'),
    deletedPredictionLogs: count('deleted_prediction_logs'),
  );
}

class HistoryRepository {
  /// Kasuje całą historię doniczki (pomiary, podlewania, log predykcji); sama doniczka zostaje.
  Future<DeleteHistoryResult> deletePotHistory(
    String boardId, {
    String apiKey = Env.apiSecretKey,
  }) async {
    if (boardId.isEmpty) throw Exception('Brak board_id dla tej doniczki');
    final uri = Uri.parse('${Env.vercelApiUrl}/api/history')
        .replace(queryParameters: {'board_id': boardId});
    final response = await http
        .delete(uri, headers: {if (apiKey.isNotEmpty) 'x-api-key': apiKey})
        .timeout(const Duration(seconds: 10));
    if (response.statusCode != 200) {
      debugPrint('[HistoryRepository] DELETE $uri -> ${response.statusCode}: ${response.body}');
    }
    return parseDeleteHistoryResponse(response.statusCode, response.body);
  }

  Future<List<HistoryMeasurement>> fetchHistory(
    String boardId, {
    required DateTime from,
    required DateTime to,
    int bucketMinutes = 0,
  }) async {
    if (boardId.isEmpty) throw Exception('Brak board_id dla tej doniczki');
    final params = {
      'board_id': boardId,
      'from': from.toUtc().toIso8601String(),
      'to': to.toUtc().toIso8601String(),
      if (bucketMinutes > 0) 'bucket_minutes': bucketMinutes.toString(),
    };
    final uri = Uri.parse('${Env.vercelApiUrl}/api/history').replace(queryParameters: params);
    final response = await http.get(uri).timeout(const Duration(seconds: 15));
    if (response.statusCode != 200) {
      debugPrint('[HistoryRepository] GET $uri -> ${response.statusCode}: ${response.body}');
      throw Exception('Błąd serwera: ${response.statusCode}');
    }
    final body = jsonDecode(response.body) as Map<String, dynamic>;
    final list = body['data'] as List<dynamic>;
    final measurements = list
        .map((e) => HistoryMeasurement.fromJson(e as Map<String, dynamic>))
        .where((measurement) {
          final isInRequestedRange =
              !measurement.measuredAt.isBefore(from) && !measurement.measuredAt.isAfter(to);
          if (!isInRequestedRange) {
            debugPrint(
              '[HistoryRepository] Ignoring measurement outside requested range: '
              '${measurement.measuredAt.toIso8601String()} not in '
              '${from.toIso8601String()} - ${to.toIso8601String()}',
            );
          }
          return isInRequestedRange;
        })
        .toList();

    final byTimestamp = <int, HistoryMeasurement>{
      for (final measurement in measurements)
        measurement.measuredAt.millisecondsSinceEpoch: measurement,
    };
    final normalized = byTimestamp.values.toList()
      ..sort((first, second) => first.measuredAt.compareTo(second.measuredAt));
    if (normalized.length != measurements.length) {
      debugPrint('[HistoryRepository] Removed duplicate measurement timestamps from API response');
    }
    return normalized;
  }
}
