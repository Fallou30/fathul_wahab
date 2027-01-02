import 'package:fathoul_wahab/ui/qadr.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('la nuit d’Al-Qadr commence toujours un jeudi soir', () {
    for (var i = 0; i < 7; i++) {
      expect(qadrEvening(DateTime(2027, 2, 8 + i)).weekday, DateTime.thursday);
    }
    expect(qadrEvening(DateTime(2027, 2, 8)), DateTime(2027, 2, 25));
  });
}
