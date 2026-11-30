import 'package:flutter_test/flutter_test.dart';
import 'package:paisafold/core/utils/ledger_date.dart';

void main() {
  test('month bounds are local calendar keys with an exclusive end', () {
    final february = LedgerMonth(2024, 2);
    expect(february.startKey, 20240201);
    expect(february.endKey, 20240301);
    expect(LedgerDate(2024, 2, 29).key, lessThan(february.endKey));
    expect(LedgerMonth(2024, 12).endKey, 20250101);
    expect(LedgerMonth(2024, 12).shift(1), LedgerMonth(2025, 1));
    expect(LedgerMonth(2025, 1).shift(-1), LedgerMonth(2024, 12));
    expect(LedgerMonth(1900, 1).hasPrevious, isFalse);
    expect(LedgerMonth(9999, 12).hasNext, isFalse);
    expect(LedgerMonth(9999, 12).endKey, 100000101);
  });

  test('preserves the calendar components and rejects rollover dates', () {
    final date = LedgerDate(2026, 11, 27);
    expect(LedgerDate.fromDateTime(DateTime(2026, 11, 27, 23, 58)), date);
    expect(LedgerDate.fromKey(date.key), date);
    expect(date.toCalendarDate(), DateTime.utc(2026, 11, 27));
    expect(() => LedgerDate.fromKey(20260229), throwsArgumentError);
    expect(() => LedgerDate.fromKey(20260431), throwsArgumentError);
  });
}
