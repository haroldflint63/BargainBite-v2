final _dollars = RegExp(r'\$\s?(\d+(?:,\d{3})*(?:\.\d+)?)');

/// Every dollar amount written in [text], in cents.
Set<int> amountsIn(String text) => {
      for (final match in _dollars.allMatches(text))
        _cents(double.parse(match.group(1)!.replaceAll(',', ''))),
    };

/// Every amount a tool returned, in cents: number fields ending in `_usd`, at
/// any depth, plus amounts written inside text fields.
Set<int> verifiedAmounts(Object? data) => switch (data) {
      final Map<String, dynamic> map => {
          for (final MapEntry(:key, :value) in map.entries)
            if (value is num && key.endsWith('_usd'))
              _cents(value.toDouble())
            else
              ...verifiedAmounts(value),
        },
      final List<dynamic> list => {
          for (final item in list) ...verifiedAmounts(item),
        },
      final String text => amountsIn(text),
      _ => const {},
    };

/// The amounts in [answer] that no tool returned and the student did not
/// mention. An answer with any of these must not be shown.
Set<int> unverifiedAmounts(String answer, Set<int> verified) =>
    amountsIn(answer).difference(verified);

String formatCents(int cents) => '\$${(cents / 100).toStringAsFixed(2)}';

int _cents(double dollars) => (dollars * 100).round();
