final _spaces = RegExp('[\u00a0\u202f\u2009]');
final _marks = RegExp(r'\*\*|__|`|^ *#+ ', multiLine: true);
final _bullet = RegExp(r'^ *[*-] +', multiLine: true);
final _emptyBullet = RegExp(r'^ *[•*-] *(\n|$)', multiLine: true);

/// What a model wrote, as the screens show it: without marks for bold type or
/// headings, and without list items that say nothing.
///
/// It also swaps the no-break spaces and hyphens some models write for normal
/// ones, so that the checks find the names of meals and prices.
String plainText(String text) => text
    .replaceAll(_spaces, ' ')
    .replaceAll('\u2011', '-')
    .replaceAll(_emptyBullet, '')
    .replaceAll(_marks, '')
    .replaceAll(_bullet, '• ')
    .trim();
