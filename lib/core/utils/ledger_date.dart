/// A Gregorian calendar date without a time zone or time of day.
final class LedgerDate {
  factory LedgerDate(int year, int month, int day) {
    final normalized = DateTime.utc(year, month, day);
    if (year < minYear ||
        year > maxYear ||
        normalized.year != year ||
        normalized.month != month ||
        normalized.day != day) {
      throw ArgumentError('Invalid ledger date: $year-$month-$day');
    }
    return LedgerDate._(year, month, day);
  }

  const LedgerDate._(this.year, this.month, this.day);

  factory LedgerDate.fromDateTime(DateTime date) =>
      LedgerDate(date.year, date.month, date.day);

  factory LedgerDate.fromKey(int key) =>
      LedgerDate(key ~/ 10000, key ~/ 100 % 100, key % 100);

  static const minYear = 1900;
  static const maxYear = 9999;

  final int year;
  final int month;
  final int day;

  int get key => year * 10000 + month * 100 + day;
  LedgerMonth get ledgerMonth => LedgerMonth(year, month);

  /// For calendar-only formatting and date-picker APIs.
  DateTime toCalendarDate() => DateTime.utc(year, month, day);

  @override
  bool operator ==(Object other) => other is LedgerDate && other.key == key;

  @override
  int get hashCode => key.hashCode;
}

final class LedgerMonth {
  LedgerMonth(this.year, this.month) {
    LedgerDate(year, month, 1);
  }

  factory LedgerMonth.current() =>
      LedgerDate.fromDateTime(DateTime.now()).ledgerMonth;

  final int year;
  final int month;

  LedgerDate get firstDay => LedgerDate(year, month, 1);
  int get startKey => firstDay.key;

  int get endKey => month == 12 ? (year + 1) * 10000 + 101 : startKey + 100;

  bool get hasPrevious => year > LedgerDate.minYear || month > 1;
  bool get hasNext => year < LedgerDate.maxYear || month < 12;

  LedgerMonth shift(int months) {
    final next = DateTime.utc(year, month + months);
    return LedgerMonth(next.year, next.month);
  }

  @override
  bool operator ==(Object other) =>
      other is LedgerMonth && other.year == year && other.month == month;

  @override
  int get hashCode => Object.hash(year, month);
}
