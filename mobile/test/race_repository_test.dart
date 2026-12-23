import 'dart:convert';

import 'package:f1_mobile/data/api_client.dart';
import 'package:f1_mobile/data/local_store.dart';
import 'package:f1_mobile/data/race_repository.dart';
import 'package:f1_mobile/domain/models.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

const track = 'circuito-costa';

void main() {
  late LocalStore store;
  late List<http.Request> requests;

  setUp(() async {
    sqfliteFfiInit();
    store = await LocalStore.open(
      databaseFactoryFfiNoIsolate,
      inMemoryDatabasePath,
    );
    requests = [];
  });
  tearDown(() => store.close());

  RaceRepository repository(
    Future<http.Response> Function(http.Request) handler,
  ) => RaceRepository(
    store,
    ApiClient(
      Uri.parse('http://pc'),
      client: MockClient((request) {
        requests.add(request);
        return handler(request);
      }),
    ),
    const [track],
  );

  http.Response json(Object body) => http.Response(jsonEncode(body), 200);

  /// Servidor falso: rechaza las vueltas de `malo` y acepta las demás.
  Future<http.Response> server(http.Request request) async {
    if (request.method == 'POST') {
      final laps = (jsonDecode(request.body) as Map)['laps'] as List;
      return json({
        'results': [
          for (final lap in laps)
            lap['pilot_id'] == 'malo'
                ? {'id': lap['id'], 'status': 'rejected', 'reason': 'no existe'}
                : {'id': lap['id'], 'status': 'created'},
        ],
      });
    }
    final again = request.url.queryParameters['updated_after'] == 'marca-1';
    return json({
      'track_id': track,
      'updated_at': 'marca-1',
      'changed': !again,
      'entries': [
        if (!again)
          {
            'position': 1,
            'pilot_id': 'piloto-01',
            'best_lap_ms': 80000,
            'points': 25,
          },
      ],
    });
  }

  Future<Lap> save(RaceRepository repo, [String pilot = 'piloto-01']) =>
      repo.registerLap(pilotId: pilot, trackId: track, lapMs: 80000);

  test('sin conexión la vuelta queda guardada como pendiente', () async {
    final repo = repository((_) => throw http.ClientException('sin red'));
    final lap = await save(repo);
    expect(requests, isEmpty, reason: 'guardar no debe usar la red');

    await expectLater(repo.sync(), throwsA(isA<ApiException>()));

    final pending = await store.pendingLaps();
    expect(pending.single.id, lap.id);
    expect(pending.single.status, SyncStatus.pending);
  });

  test('sincroniza, separa las rechazadas y guarda la clasificación', () async {
    final repo = repository(server);
    await save(repo);
    await save(repo, 'malo');

    final report = await repo.sync();

    expect((report.synced, report.rejected), (1, 1));
    expect(await repo.pendingCount(), 0);
    final outside = await repo.unsyncedLaps(track);
    expect(outside.single.rejectReason, 'no existe');
    expect((await repo.leaderboard(track)).single.points, 25);
  });

  test('la segunda vez envía updated_after y conserva lo guardado', () async {
    final repo = repository(server);
    await repo.sync();
    await repo.sync();

    expect(requests.map((r) => r.url.queryParameters['updated_after']), [
      null,
      'marca-1',
    ]);
    expect(await repo.leaderboard(track), hasLength(1));
  });

  test('si se pierde la respuesta, reenvía el mismo id', () async {
    var fail = true;
    final repo = repository((request) {
      if (!fail) return server(request);
      fail = false;
      throw http.ClientException('cable desconectado');
    });
    final lap = await save(repo);
    await expectLater(repo.sync(), throwsA(isA<ApiException>()));
    await repo.sync();

    final ids = [
      for (final r in requests.where((r) => r.method == 'POST'))
        ((jsonDecode(r.body) as Map)['laps'] as List).single['id'],
    ];
    expect(ids, [lap.id, lap.id]);
    expect(await repo.pendingCount(), 0);
  });

  test('envía en lotes', () async {
    final repo = repository(server);
    for (var i = 0; i < RaceRepository.batchSize + 1; i++) {
      await save(repo);
    }
    final report = await repo.sync();
    expect(report.synced, RaceRepository.batchSize + 1);
    expect(requests.where((r) => r.method == 'POST'), hasLength(2));
  });
}
