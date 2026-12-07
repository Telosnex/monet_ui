import 'package:flutter_test/flutter_test.dart';
import 'package:monet_ui/flux/rk4_spring.dart';

void main() {
  test('monotonic queries step only the elapsed delta', () {
    // AnimatedMonetTheme asks value/velocity/isDone for every channel on every
    // frame. Each frame must integrate only that frame's delta -- not replay
    // the simulation from t=0. This counts RK4 steps instead of timing them,
    // so a slow CI runner cannot fail it.
    const frame = 1 / 60;
    final sim = RK4SpringSim(start: 0, end: 100);

    // Irregular start time: each frame commits at most one full grid step
    // and evaluates at most one fractional step.
    var time = 0.0071;
    sim.value(time);
    var sawMoving = false;
    var sawSettled = false;
    for (var i = 0; i < 120; i++) {
      final wasSettled = sim.isDone(time);
      time += frame;
      final before = sim.debugIntegrationSteps;
      sim
        ..value(time)
        ..velocity(time)
        ..isDone(time);
      final steps = sim.debugIntegrationSteps - before;
      if (wasSettled) {
        sawSettled = true;
        expect(steps, 0, reason: 'a settled spring needs no steps at t=$time');
      } else {
        sawMoving = true;
        expect(
          steps,
          inInclusiveRange(1, 2),
          reason: 'one frame at t=$time must not replay the simulation',
        );
      }
    }
    expect(sawMoving, isTrue);
    expect(sawSettled, isTrue);
  });

  test('a large first query integrates only until the spring settles', () {
    final sim = RK4SpringSim(start: 0, end: 100)..value(5.0);
    final settleSteps = sim.debugIntegrationSteps;
    expect(settleSteps, lessThan(5.0 * 60));

    sim
      ..value(5.0 + 1 / 60)
      ..velocity(5.0 + 1 / 60)
      ..isDone(5.0 + 1 / 60);
    expect(sim.debugIntegrationSteps, settleSteps);
  });

  test('position and velocity do not depend on sampling cadence', () {
    for (final initialVelocity in [0.0, 3.0, -3.0]) {
      final incrementallySampled = RK4SpringSim(
        start: 0,
        end: 100,
        velocity: initialVelocity,
      );
      var time = 0.0;
      for (var frame = 0; frame < 180; frame++) {
        // Deliberately irregular intervals exercise fractional RK4 steps.
        time += [1 / 60, 1 / 47, 1 / 90, 0.031][frame % 4];
        final directlySampled = RK4SpringSim(
          start: 0,
          end: 100,
          velocity: initialVelocity,
        );

        expect(
          incrementallySampled.value(time),
          closeTo(directlySampled.value(time), 1e-9),
          reason: 'position at t=$time, initial velocity=$initialVelocity',
        );
        expect(
          incrementallySampled.velocity(time),
          closeTo(directlySampled.velocity(time), 1e-9),
          reason: 'velocity at t=$time, initial velocity=$initialVelocity',
        );
        expect(incrementallySampled.isDone(time), directlySampled.isDone(time));
      }
    }
  });

  test('60 Hz and 120 Hz histories agree at shared frame times', () {
    final at60Hz = RK4SpringSim(start: 0, end: 100, velocity: -2);
    final at120Hz = RK4SpringSim(start: 0, end: 100, velocity: -2);

    for (var frame120 = 1; frame120 <= 360; frame120++) {
      final time = frame120 / 120;
      at120Hz.value(time);
      if (frame120.isEven) {
        expect(at120Hz.value(time), closeTo(at60Hz.value(time), 1e-9));
        expect(at120Hz.velocity(time), closeTo(at60Hz.velocity(time), 1e-9));
        expect(at120Hz.isDone(time), at60Hz.isDone(time));
      }
    }
  });

  test('backward and arbitrary-time queries are deterministic', () {
    final queriedOutOfOrder = RK4SpringSim(start: -20, end: 80, velocity: 4)
      ..value(2)
      ..velocity(0.7)
      ..isDone(4);

    for (final time in [0.1, 1.3, 0.4, 5.0, 0.0, 0.8]) {
      final fresh = RK4SpringSim(start: -20, end: 80, velocity: 4);
      expect(queriedOutOfOrder.value(time), closeTo(fresh.value(time), 1e-9));
      expect(
        queriedOutOfOrder.velocity(time),
        closeTo(fresh.velocity(time), 1e-9),
      );
      expect(queriedOutOfOrder.isDone(time), fresh.isDone(time));
    }
  });

  test('retargeting preserves interrupted position and velocity', () {
    for (final newTarget in [-50.0, 200.0]) {
      final interrupted = RK4SpringSim(start: 0, end: 100, velocity: 2);
      // Reach the interruption through an irregular frame history.
      var time = 0.0;
      for (final dt in [0.013, 0.021, 0.008, 0.019, 0.014]) {
        time += dt;
        interrupted.value(time);
      }
      final position = interrupted.value(time);
      final velocity = interrupted.velocity(time);
      final retargeted = RK4SpringSim(
        start: position,
        end: newTarget,
        velocity: velocity,
      );

      expect(retargeted.value(0), position);
      expect(retargeted.velocity(0), velocity);
      expect(retargeted.isDone(0), isFalse);

      // It must immediately continue moving rather than pause after the
      // interruption. RK4Spring exposes normalized progress velocity, not the
      // numerical derivative of its output value, so continuity is asserted
      // through the exact carried velocity above.
      expect(retargeted.value(1 / 120), isNot(position));
    }
  });
}
