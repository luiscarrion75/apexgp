import 'dart:math';

import 'package:f1_mobile/domain/catalog.dart';
import 'package:f1_mobile/domain/lap_simulation.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('los tiempos simulados son válidos y la telemetría es creíble', () {
    final random = Random(1);
    for (final track in tracks) {
      for (var i = 0; i < 200; i++) {
        final lap = LapSimulation(track, random);
        expect(lap.lapMs, greaterThan(40000));
        expect(lap.elapsedMs(1), lap.lapMs);
        for (var p = 0.0; p <= 1; p += 0.05) {
          expect(lap.speedKmh(p), inInclusiveRange(0, 340));
          expect(lap.gear(p), inInclusiveRange(1, 8));
          expect(lap.sector(p), inInclusiveRange(1, 3));
        }
      }
    }
  });

  test('formatea los tiempos', () {
    expect(formatLap(81500), '1:21.500');
    expect(formatLap(60007), '1:00.007');
  });
}
