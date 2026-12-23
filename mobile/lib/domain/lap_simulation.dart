import 'dart:math';

import 'models.dart';

/// Una vuelta simulada: el tiempo final se decide al salir y la telemetría se
/// deriva del avance (0 a 1), sin esperar el minuto y medio real.
class LapSimulation {
  LapSimulation(Track track, [Random? random])
    : this._(track, random ?? Random());

  LapSimulation._(Track track, Random random)
    // Entre 2,5 s más rápido y 4,5 s más lento que lo típico del circuito.
    : lapMs = track.baseLapMs - 2500 + random.nextInt(7001),
      _phase = track.baseLapMs / 9000;

  final int lapMs;
  final double _phase;

  int elapsedMs(double progress) => (lapMs * progress.clamp(0, 1)).round();

  /// Velocidad en km/h: rectas y frenadas que se repiten a lo largo de la pista.
  int speedKmh(double progress) {
    final launch = min(1.0, progress * 14);
    final corners =
        0.62 * sin(progress * pi * 10 + _phase) +
        0.38 * sin(progress * pi * 22 + _phase * 2);
    return (launch * (212 + 112 * corners)).round();
  }

  int gear(double progress) => (speedKmh(progress) / 40).ceil().clamp(1, 8);

  int sector(double progress) => min(3, (progress * 3).floor() + 1);
}

/// 81500 -> 1:21.500
String formatLap(int ms) {
  final minutes = ms ~/ 60000;
  final seconds = (ms % 60000) ~/ 1000;
  final millis = ms % 1000;
  return '$minutes:${seconds.toString().padLeft(2, '0')}'
      '.${millis.toString().padLeft(3, '0')}';
}
