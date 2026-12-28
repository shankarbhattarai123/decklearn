/// Injectable clock function so all time-dependent logic is deterministic in tests.
typedef Clock = DateTime Function();

/// Default production clock. Only called at the app root / provider level.
DateTime systemClock() => DateTime.now();

/// Returns midnight (local time) for the given [dateTime].
DateTime startOfDay(DateTime dateTime) =>
    DateTime(dateTime.year, dateTime.month, dateTime.day);
