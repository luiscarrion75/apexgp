import 'package:f1_mobile/domain/catalog.dart';
import 'package:f1_mobile/domain/models.dart';
import 'package:f1_mobile/ui/race_page.dart';
import 'package:f1_mobile/ui/race_scene.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

/// Reemplaza el 3D y anota lo que la pantalla le pide.
class FakeScene {
  SceneView? view;
  bool running = false;
  late VoidCallback ready;

  Widget build({
    required Track track,
    required SceneView view,
    required bool running,
    required VoidCallback onCircuitReady,
  }) {
    this.view = view;
    this.running = running;
    ready = onCircuitReady;
    return const SizedBox();
  }
}

void main() {
  late FakeScene scene;
  late List<(String, String, int)> saved;

  Future<void> open(WidgetTester tester, {bool failSave = false}) {
    scene = FakeScene();
    saved = [];
    return tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: RacePage(
            track: tracks.first,
            onTrackChanged: (_) {},
            onLapFinished: (pilot, track, lapMs) async {
              if (failSave) throw StateError('disco lleno');
              saved.add((pilot.id, track.id, lapMs));
            },
            sceneBuilder: scene.build,
          ),
        ),
      ),
    );
  }

  testWidgets('espera al circuito, corre la vuelta y la guarda', (
    tester,
  ) async {
    await open(tester);
    await tester.tap(find.text('Iniciar vuelta'));
    await tester.pump(const Duration(seconds: 1));
    expect(scene.view, SceneView.circuit);
    expect(scene.running, isFalse, reason: 'el circuito aún no carga');

    scene.ready();
    await tester.pump();
    expect(scene.running, isTrue);
    expect(find.text('En pista'), findsOneWidget);

    await tester.pumpAndSettle();
    expect(saved.single.$1, pilots.first.id);
    expect(saved.single.$2, tracks.first.id);
    expect(scene.running, isFalse);
    expect(find.text('Vuelta guardada en el celular'), findsOneWidget);
  });

  testWidgets('si el 3D no carga, la vuelta se registra igual', (tester) async {
    await open(tester);
    await tester.tap(find.text('Iniciar vuelta'));
    await tester.pump(const Duration(seconds: 6));
    await tester.pumpAndSettle();
    expect(saved, hasLength(1));
  });

  testWidgets('avisa si no se pudo guardar', (tester) async {
    await open(tester, failSave: true);
    scene.ready();
    await tester.tap(find.text('Iniciar vuelta'));
    await tester.pumpAndSettle();
    expect(find.text('No se pudo guardar la vuelta'), findsOneWidget);
    expect(find.text('Iniciar vuelta'), findsOneWidget);
  });
}
