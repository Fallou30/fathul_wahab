import 'package:fathoul_wahab/phone.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('numéros internationaux', () {
    expect(internationalNumber('+221', '77 123 45 67'), '+221771234567');
    expect(internationalNumber('+221', '00221771234567'), '+221771234567');
    expect(internationalNumber('+33', '06 12 34 56 78'), '+33612345678');
    expect(internationalNumber('+225', '0712345678'), '+2250712345678');
    expect(internationalNumber('', '+351 912 345 678'), '+351912345678');
    expect(internationalNumber('', '912345678'), isNull);
    expect(internationalNumber('+221', '7712'), isNull);
  });
}
