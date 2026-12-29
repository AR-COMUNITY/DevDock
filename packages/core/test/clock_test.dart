import 'package:devdock_core/devdock_core.dart';
import 'package:test/test.dart';

void main() {
  test('fixed clock normalizes an offset to UTC and does not move', () {
    final clock = FixedClock(DateTime.parse('2026-12-30T10:25:00+07:00'));

    expect(clock.now(), DateTime.utc(2026, 12, 30, 3, 25));
    expect(clock.now(), clock.now());
  });

  test('system clock reports UTC', () {
    expect(const SystemClock().now().isUtc, isTrue);
  });
}
