import 'package:sqflite/sqflite.dart';

import '../domain/models.dart';

class LapResult {
  const LapResult(this.id, this.status, [this.reason]);
  final String id;
  final SyncStatus status;
  final String? reason;
}

/// SQLite del celular. Es la fuente de datos de las pantallas: la red solo
/// sirve para ponerla al día.
class LocalStore {
  LocalStore._(this._db);
  final Database _db;

  static Future<LocalStore> open(DatabaseFactory factory, String path) async {
    final db = await factory.openDatabase(
      path,
      options: OpenDatabaseOptions(version: 1, onCreate: _create),
    );
    return LocalStore._(db);
  }

  static Future<void> _create(Database db, int version) async {
    await db.execute('''
      CREATE TABLE laps (
        id            TEXT PRIMARY KEY,
        pilot_id      TEXT NOT NULL,
        track_id      TEXT NOT NULL,
        lap_ms        INTEGER NOT NULL,
        recorded_at   TEXT NOT NULL,
        sync_status   TEXT NOT NULL DEFAULT 'pending'
                      CHECK (sync_status IN ('pending', 'synced', 'rejected')),
        reject_reason TEXT
      )''');
    await db.execute(
      'CREATE INDEX laps_status_idx ON laps (sync_status, recorded_at)',
    );
    await db.execute('''
      CREATE TABLE leaderboard (
        track_id    TEXT NOT NULL,
        position    INTEGER NOT NULL,
        pilot_id    TEXT NOT NULL,
        best_lap_ms INTEGER NOT NULL,
        points      INTEGER NOT NULL,
        PRIMARY KEY (track_id, pilot_id)
      )''');
    await db.execute('''
      CREATE TABLE sync_marks (
        track_id   TEXT PRIMARY KEY,
        updated_at TEXT NOT NULL
      )''');
  }

  Future<void> insertLap(Lap lap) => _db.insert('laps', {
    'id': lap.id,
    'pilot_id': lap.pilotId,
    'track_id': lap.trackId,
    'lap_ms': lap.lapMs,
    'recorded_at': lap.recordedAt.toUtc().toIso8601String(),
    'sync_status': lap.status.name,
  });

  Future<List<Lap>> pendingLaps({int? limit}) => _laps(
    where: "sync_status = 'pending'",
    orderBy: 'recorded_at, id',
    limit: limit,
  );

  /// Vueltas de este celular que no están en la clasificación oficial.
  Future<List<Lap>> unsyncedLaps(String trackId) => _laps(
    where: "track_id = ? AND sync_status <> 'synced'",
    whereArgs: [trackId],
    orderBy: 'recorded_at DESC, id',
  );

  Future<List<Lap>> _laps({
    required String where,
    required String orderBy,
    List<Object?>? whereArgs,
    int? limit,
  }) async {
    final rows = await _db.query(
      'laps',
      where: where,
      whereArgs: whereArgs,
      orderBy: orderBy,
      limit: limit,
    );
    return [
      for (final row in rows)
        Lap(
          id: row['id']! as String,
          pilotId: row['pilot_id']! as String,
          trackId: row['track_id']! as String,
          lapMs: row['lap_ms']! as int,
          recordedAt: DateTime.parse(row['recorded_at']! as String),
          status: SyncStatus.values.byName(row['sync_status']! as String),
          rejectReason: row['reject_reason'] as String?,
        ),
    ];
  }

  Future<int> pendingCount() async {
    final rows = await _db.rawQuery(
      "SELECT count(*) AS total FROM laps WHERE sync_status = 'pending'",
    );
    return rows.first['total']! as int;
  }

  Future<void> applyResults(List<LapResult> results) =>
      _db.transaction((txn) async {
        for (final result in results) {
          await txn.update(
            'laps',
            {'sync_status': result.status.name, 'reject_reason': result.reason},
            where: 'id = ?',
            whereArgs: [result.id],
          );
        }
      });

  Future<List<LeaderboardEntry>> leaderboard(String trackId) async {
    final rows = await _db.query(
      'leaderboard',
      where: 'track_id = ?',
      whereArgs: [trackId],
      orderBy: 'position',
    );
    return [
      for (final row in rows)
        LeaderboardEntry(
          position: row['position']! as int,
          pilotId: row['pilot_id']! as String,
          bestLapMs: row['best_lap_ms']! as int,
          points: row['points']! as int,
        ),
    ];
  }

  Future<String?> syncMark(String trackId) async {
    final rows = await _db.query(
      'sync_marks',
      where: 'track_id = ?',
      whereArgs: [trackId],
    );
    return rows.isEmpty ? null : rows.first['updated_at']! as String;
  }

  /// Reemplaza la clasificación y su marca juntas: si la app se cierra a la
  /// mitad, no queda una marca nueva con datos viejos.
  Future<void> replaceLeaderboard(
    String trackId,
    List<LeaderboardEntry> entries,
    String mark,
  ) => _db.transaction((txn) async {
    await txn.delete(
      'leaderboard',
      where: 'track_id = ?',
      whereArgs: [trackId],
    );
    for (final entry in entries) {
      await txn.insert('leaderboard', {
        'track_id': trackId,
        'position': entry.position,
        'pilot_id': entry.pilotId,
        'best_lap_ms': entry.bestLapMs,
        'points': entry.points,
      });
    }
    await txn.insert('sync_marks', {
      'track_id': trackId,
      'updated_at': mark,
    }, conflictAlgorithm: ConflictAlgorithm.replace);
  });

  Future<void> close() => _db.close();
}
