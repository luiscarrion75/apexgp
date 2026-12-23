import 'package:material_ui/material_ui.dart';

import '../data/api_client.dart';
import '../data/race_repository.dart';
import '../domain/catalog.dart';
import '../domain/models.dart';
import 'leaderboard_page.dart';
import 'race_page.dart';
import 'race_scene.dart';
import 'theme.dart';

class F1App extends StatelessWidget {
  const F1App({super.key, required this.repository});
  final RaceRepository repository;

  @override
  Widget build(BuildContext context) => MaterialApp(
    title: 'Fórmula Uno',
    debugShowCheckedModeBanner: false,
    theme: appTheme,
    home: HomePage(repository: repository),
  );
}

class HomePage extends StatefulWidget {
  const HomePage({super.key, required this.repository});
  final RaceRepository repository;

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  int _tab = 0;
  Track _track = tracks.first;
  List<LeaderboardEntry> _entries = const [];
  List<Lap> _unsynced = const [];
  int _pending = 0;
  bool _syncing = false;

  @override
  void initState() {
    super.initState();
    _reload();
  }

  /// Lee todo de SQLite; nunca espera a la red.
  Future<void> _reload() async {
    final track = _track;
    final repository = widget.repository;
    final entries = await repository.leaderboard(track.id);
    final unsynced = await repository.unsyncedLaps(track.id);
    final pending = await repository.pendingCount();
    // Si el circuito cambió durante la lectura, estos datos ya no sirven.
    if (!mounted || track != _track) return;
    setState(() {
      _entries = entries;
      _unsynced = unsynced;
      _pending = pending;
    });
  }

  void _selectTrack(Track track) {
    setState(() {
      _track = track;
      _entries = const [];
      _unsynced = const [];
    });
    _reload();
  }

  Future<void> _saveLap(Pilot pilot, Track track, int lapMs) async {
    await widget.repository.registerLap(
      pilotId: pilot.id,
      trackId: track.id,
      lapMs: lapMs,
    );
    await _reload();
  }

  Future<void> _sync() async {
    setState(() => _syncing = true);
    String message;
    try {
      final report = await widget.repository.sync();
      message = switch (report) {
        SyncReport(synced: 0, rejected: 0) => 'Clasificación al día',
        SyncReport(:final synced, rejected: 0) =>
          'Vueltas sincronizadas: $synced',
        SyncReport(:final synced, :final rejected) =>
          'Vueltas sincronizadas: $synced. Rechazadas: $rejected',
      };
    } on ApiException catch (error) {
      message = '$error. Tus vueltas siguen guardadas.';
    } catch (_) {
      message = 'No se pudo sincronizar. Tus vueltas siguen guardadas.';
    }
    await _reload();
    if (!mounted) return;
    setState(() => _syncing = false);
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Fórmula Uno'),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 12),
            child: Badge(
              isLabelVisible: _pending > 0,
              label: Text('$_pending'),
              child: TextButton.icon(
                onPressed: _syncing ? null : _sync,
                icon: const Icon(Icons.sync),
                label: Text(_syncing ? 'Sincronizando' : 'Sincronizar'),
              ),
            ),
          ),
        ],
      ),
      body: SafeArea(
        // Conserva el auto cargado al cambiar de pestaña.
        child: IndexedStack(
          index: _tab,
          children: [
            RacePage(
              track: _track,
              onTrackChanged: _selectTrack,
              onLapFinished: _saveLap,
              sceneBuilder: RaceScene.new,
            ),
            LeaderboardPage(
              track: _track,
              onTrackChanged: _selectTrack,
              entries: _entries,
              unsynced: _unsynced,
            ),
          ],
        ),
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _tab,
        onDestinationSelected: (index) => setState(() => _tab = index),
        destinations: const [
          NavigationDestination(icon: Icon(Icons.speed), label: 'Pista'),
          NavigationDestination(
            icon: Icon(Icons.leaderboard),
            label: 'Clasificación',
          ),
        ],
      ),
    );
  }
}
