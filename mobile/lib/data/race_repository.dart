import 'package:uuid/uuid.dart';

import '../domain/models.dart';
import 'api_client.dart';
import 'local_store.dart';

class SyncReport {
  const SyncReport(this.synced, this.rejected);
  final int synced;
  final int rejected;
}

/// Une SQLite y la API con la regla offline-first: primero se guarda en el
/// celular y la red se usa solo al sincronizar.
class RaceRepository {
  RaceRepository(this._store, this._api, this._trackIds);

  static const batchSize = 100;

  final LocalStore _store;
  final ApiClient _api;
  final List<String> _trackIds;
  Future<SyncReport>? _running;

  /// No repite el mínimo de 40 s: esa regla vive en `business/` del backend,
  /// que marca como `rejected` la vuelta que no la cumpla.
  Future<Lap> registerLap({
    required String pilotId,
    required String trackId,
    required int lapMs,
  }) async {
    final lap = Lap(
      id: const Uuid().v4(),
      pilotId: pilotId,
      trackId: trackId,
      lapMs: lapMs,
      recordedAt: DateTime.now().toUtc(),
    );
    await _store.insertLap(lap);
    return lap;
  }

  /// Siempre SQLite. Los puntos vienen calculados del servidor: repetir esa
  /// regla aquí la pondría en dos sitios.
  Future<List<LeaderboardEntry>> leaderboard(String trackId) =>
      _store.leaderboard(trackId);

  Future<List<Lap>> unsyncedLaps(String trackId) =>
      _store.unsyncedLaps(trackId);

  Future<int> pendingCount() => _store.pendingCount();

  /// Si ya hay una sincronización en curso, devuelve esa misma.
  Future<SyncReport> sync() =>
      _running ??= _sync().whenComplete(() => _running = null);

  Future<SyncReport> _sync() async {
    var synced = 0;
    var rejected = 0;

    while (true) {
      final batch = await _store.pendingLaps(limit: batchSize);
      if (batch.isEmpty) break;
      final sent = {for (final lap in batch) lap.id};
      final results = [
        for (final result in await _api.syncBatch(batch))
          if (sent.contains(result.id) && result.status != SyncStatus.pending)
            result,
      ];
      // Sin avances, repetir sería un bucle infinito.
      if (results.isEmpty) {
        throw const ApiException('El servidor no confirmó las vueltas');
      }
      await _store.applyResults(results);
      for (final result in results) {
        result.status == SyncStatus.synced ? synced++ : rejected++;
      }
    }

    for (final trackId in _trackIds) {
      final update = await _api.leaderboard(
        trackId,
        await _store.syncMark(trackId),
      );
      final mark = update.updatedAt;
      if (update.changed && mark != null) {
        await _store.replaceLeaderboard(trackId, update.entries, mark);
      }
    }
    return SyncReport(synced, rejected);
  }
}
