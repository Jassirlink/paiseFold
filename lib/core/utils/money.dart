const maxTransactionPaise = 9999999999;

final _amountPattern = RegExp(r'^(\d+)(?:\.(\d{1,2}))?$');

int parseAmountPaise(String input) {
  final text = input.trim();
  if (text.isEmpty) throw const FormatException('Enter an amount.');
  if (text.startsWith('-') || text.startsWith('−')) {
    throw const FormatException('Enter an amount greater than zero.');
  }

  final match = _amountPattern.firstMatch(text);
  if (match == null) {
    throw const FormatException('Use digits and up to two decimal places.');
  }

  final rupees = int.tryParse(match[1]!);
  const maxRupees = maxTransactionPaise ~/ 100;
  if (rupees == null || rupees > maxRupees) {
    throw FormatException('Enter ${formatInr(maxTransactionPaise)} or less.');
  }

  final fraction = (match[2] ?? '').padRight(2, '0');
  final paise = rupees * 100 + int.parse(fraction);
  if (paise == 0) {
    throw const FormatException('Enter an amount greater than zero.');
  }
  return paise;
}

String amountForInput(int paise) =>
    '${paise ~/ 100}.${(paise % 100).toString().padLeft(2, '0')}';

String formatInr(int paise, {bool showPlus = false}) {
  final whole = (paise ~/ 100).abs().toString();
  final fraction = paise.remainder(100).abs().toString().padLeft(2, '0');
  final cutoff = whole.length - 3;
  final grouped = StringBuffer();
  for (var i = 0; i < whole.length; i++) {
    if (i > 0 && i <= cutoff && (cutoff - i).isEven) grouped.write(',');
    grouped.write(whole[i]);
  }
  final sign = paise < 0 ? '−' : (showPlus && paise > 0 ? '+' : '');
  return '$sign₹$grouped.$fraction';
}
