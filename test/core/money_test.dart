import 'package:flutter_test/flutter_test.dart';
import 'package:paisafold/core/utils/money.dart';

void main() {
  test('parses decimal text directly into integer paise', () {
    expect(parseAmountPaise('125.50'), 12550);
    expect(parseAmountPaise('125'), 12500);
    expect(parseAmountPaise(' 125.5 '), 12550);
    expect(parseAmountPaise('0.01'), 1);
    expect(parseAmountPaise('0001.07'), 107);
    expect(parseAmountPaise('99999999.99'), maxTransactionPaise);
    expect(
      parseAmountPaise(amountForInput(maxTransactionPaise)),
      maxTransactionPaise,
    );
  });

  test(
    'rejects zero, negatives, excess precision, malformed text and overflow',
    () {
      for (final input in [
        '',
        '  ',
        '0',
        '0.00',
        '-1.00',
        '−1',
        '+1',
        '1.234',
        '1.2.3',
        '2e3',
        '₹100',
        '1,000.00',
        '1 00',
        '1.',
        '.25',
        '100000000',
        '100000000000000000000000000000000000',
      ]) {
        expect(
          () => parseAmountPaise(input),
          throwsFormatException,
          reason: input,
        );
      }
    },
  );

  test('formats Indian groups, exact fractions and signed amounts', () {
    expect(formatInr(0), '₹0.00');
    expect(formatInr(5), '₹0.05');
    expect(formatInr(12345678901), '₹12,34,56,789.01');
    expect(formatInr(-12345678), '−₹1,23,456.78');
    expect(formatInr(5010, showPlus: true), '+₹50.10');
    expect(amountForInput(5010), '50.10');
  });
}
