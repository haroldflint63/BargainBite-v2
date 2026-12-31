final _dollars = RegExp(r'\$\s?(\d+(?:,\d{3})*(?:\.\d+)?)');

/// Every dollar amount written in [text], in cents.
Set<int> amountsIn(String text) => {
      for (final match in _dollars.allMatches(text))
        _cents(double.parse(match.group(1)!.replaceAll(',', ''))),
    };

/// Such as "$4.50".
String formatCents(int cents) => '\$${(cents / 100).toStringAsFixed(2)}';

/// What someone typed, in cents. Null unless it is an amount up to $500.
int? parseDollars(String text) {
  final dollars = double.tryParse(text.replaceAll('\$', '').trim());
  return dollars == null || dollars.isNegative || dollars > 500
      ? null
      : _cents(dollars);
}

int _cents(double dollars) => (dollars * 100).round();
