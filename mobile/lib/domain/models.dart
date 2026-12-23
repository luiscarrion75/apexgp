class Pilot {
  const Pilot(this.id, this.name);
  final String id;
  final String name;
}

class Track {
  const Track(this.id, this.name, this.baseLapMs, this.modelName);
  final String id;
  final String name;

  /// Tiempo típico de una vuelta. Solo lo usa la simulación.
  final int baseLapMs;

  /// Archivo del circuito 3D en `assets/models/`.
  final String modelName;
}

/// `pending`: falta enviarla. `synced`: el servidor la tiene.
/// `rejected`: el servidor la rechazó y reenviarla no serviría.
enum SyncStatus { pending, synced, rejected }

class Lap {
  const Lap({
    required this.id,
    required this.pilotId,
    required this.trackId,
    required this.lapMs,
    required this.recordedAt,
    this.status = SyncStatus.pending,
    this.rejectReason,
  });

  /// UUID creado en el celular: permite reenviar sin duplicar la vuelta.
  final String id;
  final String pilotId;
  final String trackId;
  final int lapMs;
  final DateTime recordedAt;
  final SyncStatus status;
  final String? rejectReason;
}

class LeaderboardEntry {
  const LeaderboardEntry({
    required this.position,
    required this.pilotId,
    required this.bestLapMs,
    required this.points,
  });

  final int position;
  final String pilotId;
  final int bestLapMs;
  final int points;
}
