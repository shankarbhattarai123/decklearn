import '../../domain/models/models.dart';
import '../db/app_database.dart';

class SettingsRepository {
  SettingsRepository(this._db);

  final AppDatabase _db;

  static const _kReminderTime = 'reminderTime';
  static const _kReminderEnabled = 'reminderEnabled';
  static const _kDarkMode = 'darkMode';
  static const _kShowLocalPronunciation = 'showLocalPronunciation';
  static const _kAutoPlayAudio = 'autoPlayAudio';
  static const _kTtsRate = 'ttsRate';
  static const _kDailyNewLimit = 'dailyNewLimit';
  static const _kSelectedDeckId = 'selectedDeckId';
  static const _kHasCompletedOnboarding = 'hasCompletedOnboarding';

  Future<AppSettings> getSettings() async {
    final rows = await _db.settingsDao.getAllSettings();
    return _fromRows(rows);
  }

  Stream<AppSettings> watchSettings() {
    return _db.settingsDao.watchAllSettings().map(_fromRows);
  }

  Future<void> saveSettings(AppSettings settings) {
    return _db.transaction(() async {
      await _db.settingsDao.setValue(_kReminderTime, settings.reminderTime);
      await _db.settingsDao
          .setValue(_kReminderEnabled, settings.reminderEnabled.toString());
      await _db.settingsDao.setValue(_kDarkMode, settings.darkMode);
      await _db.settingsDao.setValue(
        _kShowLocalPronunciation,
        settings.showLocalPronunciation.toString(),
      );
      await _db.settingsDao
          .setValue(_kAutoPlayAudio, settings.autoPlayAudio.toString());
      await _db.settingsDao.setValue(_kTtsRate, settings.ttsRate.toString());
      await _db.settingsDao
          .setValue(_kDailyNewLimit, settings.dailyNewLimit.toString());
      if (settings.selectedDeckId != null) {
        await _db.settingsDao
            .setValue(_kSelectedDeckId, settings.selectedDeckId.toString());
      }
      await _db.settingsDao.setValue(
        _kHasCompletedOnboarding,
        settings.hasCompletedOnboarding.toString(),
      );
    });
  }

  Future<void> saveSelectedDeckId(int? deckId) async {
    if (deckId == null) return;
    await _db.settingsDao.setValue(_kSelectedDeckId, deckId.toString());
  }

  Future<void> saveOnboardingCompleted(bool completed) async {
    await _db.settingsDao
        .setValue(_kHasCompletedOnboarding, completed.toString());
  }

  AppSettings _fromRows(List<SettingRow> rows) {
    final map = {for (final r in rows) r.key: r.value};
    const defaults = AppSettings();
    return AppSettings(
      reminderTime: map[_kReminderTime] ?? defaults.reminderTime,
      reminderEnabled: map[_kReminderEnabled] == null
          ? defaults.reminderEnabled
          : map[_kReminderEnabled] == 'true',
      darkMode: map[_kDarkMode] ?? defaults.darkMode,
      showLocalPronunciation: map[_kShowLocalPronunciation] == null
          ? defaults.showLocalPronunciation
          : map[_kShowLocalPronunciation] == 'true',
      autoPlayAudio: map[_kAutoPlayAudio] == null
          ? defaults.autoPlayAudio
          : map[_kAutoPlayAudio] == 'true',
      ttsRate: double.tryParse(map[_kTtsRate] ?? '') ?? defaults.ttsRate,
      dailyNewLimit:
          int.tryParse(map[_kDailyNewLimit] ?? '') ?? defaults.dailyNewLimit,
      selectedDeckId: int.tryParse(map[_kSelectedDeckId] ?? ''),
      hasCompletedOnboarding: map[_kHasCompletedOnboarding] == null
          ? defaults.hasCompletedOnboarding
          : map[_kHasCompletedOnboarding] == 'true',
    );
  }
}
