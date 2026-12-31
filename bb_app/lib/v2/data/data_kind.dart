/// Where a number on the screen comes from. Shown with every live or worked-out
/// value, so nothing looks more certain than it is.
enum DataKind {
  observed('Recent observation'),
  forecast('Forecast'),
  historical('Historical'),
  estimated('Estimated'),
  cached('Cached'),
  unavailable('Unavailable'),
  demo('Example data');

  const DataKind(this.label);
  final String label;
}
