/// What a cook can say with messy hands.
enum CookCommand { next, back, repeat, startTimer, stopTimer }

/// The command in [words], such as "okay, next step". Null when there is none.
///
/// Commands are short. A longer sentence is people talking in the kitchen.
CookCommand? commandIn(String words) {
  final said = RegExp(r"[a-z']+")
      .allMatches(words.toLowerCase())
      .map((m) => m[0]!)
      .toSet();
  bool any(Set<String> choices) => said.any(choices.contains);
  if (said.length > 5) return null;
  if (any(const {'timer', 'timers'})) {
    return any(const {'stop', 'pause', 'cancel'})
        ? CookCommand.stopTimer
        : CookCommand.startTimer;
  }
  if (any(const {'back', 'previous'})) return CookCommand.back;
  if (any(const {'next', 'continue'})) return CookCommand.next;
  if (any(const {'repeat', 'again', 'read'})) return CookCommand.repeat;
  return null;
}
