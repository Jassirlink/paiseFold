import '../../../core/database/ledger_database.dart';
import '../../../core/utils/ledger_date.dart';
import '../domain/ledger_entry.dart';

LedgerCategory mapCategory(CategoryRow row) => LedgerCategory(
  id: row.id,
  kind: EntryKind.values.byName(row.kind),
  name: row.name,
  iconKey: row.iconKey,
  colorKey: row.colorKey,
);

LedgerEntry mapEntry(EntryRow row, CategoryRow category) => LedgerEntry(
  id: row.id,
  category: mapCategory(category),
  amountPaise: row.amountMinor,
  date: LedgerDate.fromKey(row.dateKey),
  createdAtUtc: DateTime.fromMillisecondsSinceEpoch(
    row.createdAtUtc,
    isUtc: true,
  ),
  updatedAtUtc: DateTime.fromMillisecondsSinceEpoch(
    row.updatedAtUtc,
    isUtc: true,
  ),
  note: row.note,
  paymentMethod: row.paymentMethod == null
      ? null
      : PaymentMethod.fromKey(row.paymentMethod!),
);
