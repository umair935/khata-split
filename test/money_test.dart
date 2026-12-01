import 'package:flutter_test/flutter_test.dart';
import 'package:khata_split/src/money.dart';

void main() {
  test('formatPkr', () {
    expect(formatPkr(0), 'Rs 0');
    expect(formatPkr(125000), 'Rs 1,250');
    expect(formatPkr(125050), 'Rs 1,250.50');
    expect(formatPkr(123456789), 'Rs 1,234,567.89');
    expect(formatPkr(-5005), '-Rs 50.05');
  });

  test('parseAmount', () {
    expect(parseAmount('1250'), 125000);
    expect(parseAmount(' 1,250.5 '), 125050);
    expect(parseAmount('0.05'), 5);
    expect(parseAmount('12.345'), isNull);
    expect(parseAmount('-3'), isNull);
    expect(parseAmount('abc'), isNull);
    expect(parseAmount(''), isNull);
  });

  test('parsePercent', () {
    expect(parsePercent('33.33'), 3333);
    expect(parsePercent('100'), 10000);
    expect(parsePercent('100.01'), isNull);
  });

  test('formatDate', () {
    expect(formatDate(DateTime(2026, 12, 2)), '2 Dec 2026');
  });
}
