import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;

import '../domain/models.dart';
import 'local_store.dart';

/// No se pudo completar la petición. Las vueltas siguen guardadas.
class ApiException implements Exception {
  const ApiException(this.message);
  final String message;

  @override
  String toString() => message;
}

class LeaderboardUpdate {
  const LeaderboardUpdate(this.changed, this.updatedAt, this.entries);
  final bool changed;
  final String? updatedAt;
  final List<LeaderboardEntry> entries;
}

class ApiClient {
  ApiClient(this.baseUrl, {http.Client? client})
    : _client = client ?? http.Client();

  final Uri baseUrl;
  final http.Client _client;

  Future<List<LapResult>> syncBatch(List<Lap> laps) async {
    final body = await _json(
      () => _client.post(
        baseUrl.resolve('/sync/batch'),
        headers: {'content-type': 'application/json'},
        body: jsonEncode({
          'laps': [
            for (final lap in laps)
              {
                'id': lap.id,
                'pilot_id': lap.pilotId,
                'track_id': lap.trackId,
                'lap_ms': lap.lapMs,
                'recorded_at': lap.recordedAt.toUtc().toIso8601String(),
              },
          ],
        }),
      ),
    );
    return [
      for (final item in body['results'] as List)
        LapResult(
          item['id'] as String,
          // `already_exists` también es éxito: un envío anterior sí llegó
          // aunque el celular no recibiera la respuesta.
          switch (item['status']) {
            'created' || 'already_exists' => SyncStatus.synced,
            'rejected' => SyncStatus.rejected,
            _ => SyncStatus.pending,
          },
          item['reason'] as String?,
        ),
    ];
  }

  Future<LeaderboardUpdate> leaderboard(String trackId, String? after) async {
    final uri = baseUrl
        .resolve('/leaderboard')
        .replace(
          queryParameters: {'track_id': trackId, 'updated_after': ?after},
        );
    final body = await _json(() => _client.get(uri));
    return LeaderboardUpdate(
      body['changed'] as bool,
      body['updated_at'] as String?,
      [
        for (final item in body['entries'] as List)
          LeaderboardEntry(
            position: item['position'] as int,
            pilotId: item['pilot_id'] as String,
            bestLapMs: item['best_lap_ms'] as int,
            points: item['points'] as int,
          ),
      ],
    );
  }

  Future<Map<String, dynamic>> _json(
    Future<http.Response> Function() request,
  ) async {
    final http.Response response;
    try {
      response = await request().timeout(const Duration(seconds: 8));
    } on TimeoutException {
      throw const ApiException('El servidor tardó demasiado en responder');
    } on http.ClientException {
      throw const ApiException('Sin conexión con el servidor');
    }
    if (response.statusCode != 200) {
      throw ApiException('El servidor respondió ${response.statusCode}');
    }
    return jsonDecode(utf8.decode(response.bodyBytes)) as Map<String, dynamic>;
  }
}
