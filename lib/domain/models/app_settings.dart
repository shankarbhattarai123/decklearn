class AppSettings {
  const AppSettings({
    this.reminderTime = '09:00',
    this.reminderEnabled = false,
    this.darkMode = 'system',
    this.showLocalPronunciation = true,
    this.autoPlayAudio = false,
    this.ttsRate = 1.0,
    this.dailyNewLimit = 20,
    this.selectedDeckId,
    this.hasCompletedOnboarding = false,
  });

  final String reminderTime;
  final bool reminderEnabled;

  /// `'system'`, `'light'`, or `'dark'`.
  final String darkMode;
  final bool showLocalPronunciation;
  final bool autoPlayAudio;
  final double ttsRate;
  final int dailyNewLimit;
  final int? selectedDeckId;
  final bool hasCompletedOnboarding;

  AppSettings copyWith({
    String? reminderTime,
    bool? reminderEnabled,
    String? darkMode,
    bool? showLocalPronunciation,
    bool? autoPlayAudio,
    double? ttsRate,
    int? dailyNewLimit,
    int? selectedDeckId,
    bool clearSelectedDeckId = false,
    bool? hasCompletedOnboarding,
  }) {
    return AppSettings(
      reminderTime: reminderTime ?? this.reminderTime,
      reminderEnabled: reminderEnabled ?? this.reminderEnabled,
      darkMode: darkMode ?? this.darkMode,
      showLocalPronunciation:
          showLocalPronunciation ?? this.showLocalPronunciation,
      autoPlayAudio: autoPlayAudio ?? this.autoPlayAudio,
      ttsRate: ttsRate ?? this.ttsRate,
      dailyNewLimit: dailyNewLimit ?? this.dailyNewLimit,
      selectedDeckId: clearSelectedDeckId
          ? null
          : (selectedDeckId ?? this.selectedDeckId),
      hasCompletedOnboarding:
          hasCompletedOnboarding ?? this.hasCompletedOnboarding,
    );
  }
}
