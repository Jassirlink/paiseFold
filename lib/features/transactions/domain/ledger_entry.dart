import '../../../core/utils/ledger_date.dart';
import '../../../core/utils/money.dart';

enum EntryKind { expense, income }

enum PaymentMethod {
  cash('cash', 'Cash'),
  upi('upi', 'UPI'),
  card('card', 'Card'),
  bankTransfer('bank_transfer', 'Bank transfer'),
  other('other', 'Other');

  const PaymentMethod(this.key, this.label);

  final String key;
  final String label;

  static PaymentMethod fromKey(String key) =>
      values.firstWhere((method) => method.key == key);
}

final class LedgerCategory {
  const LedgerCategory({
    required this.id,
    required this.kind,
    required this.name,
    required this.iconKey,
    required this.colorKey,
  });

  final String id;
  final EntryKind kind;
  final String name;
  final String iconKey;
  final String colorKey;
}

final class LedgerEntry {
  const LedgerEntry({
    required this.id,
    required this.category,
    required this.amountPaise,
    required this.date,
    required this.createdAtUtc,
    required this.updatedAtUtc,
    this.note,
    this.paymentMethod,
  });

  final String id;
  final LedgerCategory category;
  final int amountPaise;
  final LedgerDate date;
  final DateTime createdAtUtc;
  final DateTime updatedAtUtc;
  final String? note;
  final PaymentMethod? paymentMethod;

  EntryKind get kind => category.kind;
}

const maxNoteLength = 250;

final class EntryDraft {
  EntryDraft({
    required this.kind,
    required this.amountPaise,
    required this.categoryId,
    required this.date,
    String? note,
    this.paymentMethod,
  }) : note = note == null || note.trim().isEmpty ? null : note.trim() {
    RangeError.checkValueInInterval(
      amountPaise,
      1,
      maxTransactionPaise,
      'amountPaise',
    );
    if ((this.note?.runes.length ?? 0) > maxNoteLength) {
      throw ArgumentError('Note exceeds $maxNoteLength characters.');
    }
  }

  final EntryKind kind;
  final int amountPaise;
  final String categoryId;
  final LedgerDate date;
  final String? note;
  final PaymentMethod? paymentMethod;
}
