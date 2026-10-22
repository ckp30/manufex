import 'package:flutter_test/flutter_test.dart';
import 'package:manufex/features/production/domain/mix_box.dart';

void main() {
  test('a trailing type stays in the same product family', () {
    final brown37 = MixBox.familyOf('Dissa Brown - 37');
    final brown38 = MixBox.familyOf('Dissa Brown 38');
    final white = MixBox.familyOf('Dissa White Mix - 37');

    expect(brown37.key, brown38.key);
    expect(brown37.type, '37');
    expect(brown38.type, '38');
    expect(white.key, isNot(brown37.key));
  });

  test('mix lines count only the matching work order', () {
    const raw = 'wo-b:4,wo-a:5';
    expect(
      MixLines.units(
        workOrderId: 'wo-a',
        ownerId: 'wo-a',
        contentCounter: 9,
        mixLines: raw,
      ),
      5,
    );
    expect(
      MixLines.units(
        workOrderId: 'wo-b',
        ownerId: 'wo-a',
        contentCounter: 9,
        mixLines: raw,
      ),
      4,
    );
    expect(
      MixLines.units(
        workOrderId: 'wo-a',
        ownerId: 'wo-a',
        contentCounter: 9,
        mixLines: null,
      ),
      9,
    );
  });
}
