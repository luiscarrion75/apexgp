import 'package:material_ui/material_ui.dart';

import '../domain/catalog.dart';
import '../domain/lap_simulation.dart';
import '../domain/models.dart';
import 'race_page.dart';
import 'theme.dart';

class LeaderboardPage extends StatelessWidget {
  const LeaderboardPage({
    super.key,
    required this.track,
    required this.onTrackChanged,
    required this.entries,
    required this.unsynced,
  });

  final Track track;
  final ValueChanged<Track> onTrackChanged;
  final List<LeaderboardEntry> entries;
  final List<Lap> unsynced;

  @override
  Widget build(BuildContext context) {
    final titles = Theme.of(context).textTheme.titleMedium;
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        TrackPicker(selected: track, onChanged: onTrackChanged),
        const SizedBox(height: 16),
        if (entries.isEmpty)
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 40),
            child: Text(
              'Todavía no hay clasificación de este circuito.\n'
              'Registra una vuelta y sincroniza.',
              textAlign: TextAlign.center,
            ),
          ),
        for (final entry in entries) _EntryTile(entry, entries.first.bestLapMs),
        if (unsynced.isNotEmpty) ...[
          const SizedBox(height: 24),
          Text('Vueltas fuera de la clasificación', style: titles),
          for (final lap in unsynced)
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: Icon(
                lap.status == SyncStatus.pending
                    ? Icons.cloud_upload_outlined
                    : Icons.error_outline,
              ),
              title: Text(pilotName(lap.pilotId)),
              subtitle: Text(
                lap.status == SyncStatus.pending
                    ? 'Pendiente de sincronizar'
                    : 'Rechazada: ${lap.rejectReason ?? 'sin motivo'}',
              ),
              trailing: _Time(lap.lapMs),
            ),
        ],
      ],
    );
  }
}

class _EntryTile extends StatelessWidget {
  const _EntryTile(this.entry, this.leaderMs);
  final LeaderboardEntry entry;
  final int leaderMs;

  @override
  Widget build(BuildContext context) {
    final leader = entry.position == 1;
    final gap = (entry.bestLapMs - leaderMs) / 1000;
    return Card(
      color: surface,
      margin: const EdgeInsets.only(bottom: 8),
      child: ListTile(
        leading: SizedBox(
          width: 32,
          child: Text(
            '${entry.position}',
            style: TextStyle(
              fontSize: 24,
              fontWeight: FontWeight.w700,
              color: leader ? amber : null,
              fontFeatures: tabular,
            ),
          ),
        ),
        title: Text(pilotName(entry.pilotId)),
        subtitle: Text('${entry.points} puntos'),
        trailing: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            _Time(entry.bestLapMs),
            if (!leader)
              Text(
                '+${gap.toStringAsFixed(3)}',
                style: Theme.of(context).textTheme.bodySmall
                    ?.copyWith(fontFeatures: tabular),
              ),
          ],
        ),
      ),
    );
  }
}

class _Time extends StatelessWidget {
  const _Time(this.ms);
  final int ms;

  @override
  Widget build(BuildContext context) => Text(
    formatLap(ms),
    style: const TextStyle(
      fontSize: 16,
      fontWeight: FontWeight.w600,
      fontFeatures: tabular,
    ),
  );
}
