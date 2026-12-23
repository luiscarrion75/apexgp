import 'package:flutter_3d_controller/flutter_3d_controller.dart';
import 'package:material_ui/material_ui.dart';

import '../domain/models.dart';

enum SceneView { car, circuit }

/// Los modelos hechos en Blender: el auto de cerca y el circuito elegido, con
/// el auto recorriéndolo durante la vuelta.
class RaceScene extends StatelessWidget {
  const RaceScene({
    super.key,
    required this.track,
    required this.view,
    required this.running,
    required this.onCircuitReady,
  });

  final Track track;
  final SceneView view;
  final bool running;

  /// Avisa que el circuito ya se puede animar, para arrancar a la par del
  /// cronómetro.
  final VoidCallback onCircuitReady;

  @override
  Widget build(BuildContext context) => IndexedStack(
    index: view.index,
    sizing: StackFit.expand,
    children: [
      const _Model(
        src: 'assets/models/auto.glb',
        animation: 'Rodar',
        orbit: (38, 72, 108),
        running: false,
      ),
      _Model(
        key: ValueKey(track.id),
        src: 'assets/models/${track.modelName}.glb',
        animation: 'Vuelta',
        orbit: (24, 42, 104),
        running: running,
        onReady: onCircuitReady,
      ),
    ],
  );
}

class _Model extends StatefulWidget {
  const _Model({
    super.key,
    required this.src,
    required this.animation,
    required this.orbit,
    required this.running,
    this.onReady,
  });

  final String src;
  final String animation;

  /// Ángulo horizontal, ángulo vertical y distancia (%) de la cámara.
  final (double, double, double) orbit;
  final bool running;
  final VoidCallback? onReady;

  @override
  State<_Model> createState() => _ModelState();
}

class _ModelState extends State<_Model> {
  final _controller = Flutter3DController();
  bool _loaded = false;
  bool _failed = false;

  @override
  void didUpdateWidget(_Model old) {
    super.didUpdateWidget(old);
    if (_loaded && old.running != widget.running) {
      widget.running
          ? _controller.playAnimation(
              animationName: widget.animation,
              loopCount: 1,
            )
          // Vuelve al inicio, listo para la siguiente vuelta.
          : _controller.stopAnimation();
    }
  }

  void _onLoad(String _) {
    _loaded = true;
    final (theta, phi, radius) = widget.orbit;
    _controller.setCameraOrbit(theta, phi, radius);
    _controller.stopAnimation();
    widget.onReady?.call();
  }

  void _onError(String _) {
    // Sin 3D la app sigue sirviendo para registrar vueltas.
    if (mounted) setState(() => _failed = true);
    widget.onReady?.call();
  }

  @override
  Widget build(BuildContext context) => _failed
      ? const Center(child: Text('No se pudo mostrar el modelo 3D'))
      : Flutter3DViewer(
          controller: _controller,
          src: widget.src,
          progressBarColor: Theme.of(context).colorScheme.primary,
          onLoad: _onLoad,
          onError: _onError,
        );
}
