final _dollars = RegExp(r'\$\s?(\d+(?:,\d{3})*(?:\.\d+)?)');

/// Every dollar amount written in [text], in cents.
Set<int> amountsIn(String text) => {
      for (final match in _dollars.allMatches(text))
        _cents(double.parse(match.group(1)!.replaceAll(',', ''))),
    };

String formatCents(int cents) => '\$${(cents / 100).toStringAsFixed(2)}';

int _cents(double dollars) => (dollars * 100).round();
