import 'package:flutter/material.dart';
import '../core/constants/app_identity.dart';
import '../core/database/settings_store.dart';
import '../core/models/audio_models.dart';
import '../core/models/quran_models.dart';
import '../core/services/native_reminder_bridge.dart';
import '../core/services/prayer_location_service.dart';
import 'l10n/app_localizations.dart';

class AppController extends ChangeNotifier {
  final SettingsStore _store = SettingsStore.instance;
  final NativeReminderBridge _bridge = NativeReminderBridge.instance;

  String _languageCode = 'ar';
  bool _isDarkMode = false;
  ReaderSurfaceTheme _readerTheme = ReaderSurfaceTheme.sepia;
  double _readerFontSize = 26.0;
  ReadingBookmark? _bookmark;

  bool _azkarEnabled = false;
  int _azkarIntervalMinutes = 10;
  bool _quietHoursEnabled = true;
  int _quietStartHour = 23;
  int _quietEndHour = 5;
  bool _salawatEnabled = false;
  int _salawatIntervalMinutes = 30;
  bool _salawatMuteAtNight = true;
  bool _adhanEnabled = false;
  SavedPrayerLocation _savedLocation = SavedPrayerLocation.defaultSanaa;
  Set<int> _favoriteDuaIds = {};
  List<CustomAudioPlaylist> _customPlaylists = [];

  String get languageCode => _languageCode;
  bool get isDarkMode => _isDarkMode;
  ReaderSurfaceTheme get readerTheme => _readerTheme;
  double get readerFontSize => _readerFontSize;
  ReadingBookmark? get bookmark => _bookmark;

  bool get azkarEnabled => _azkarEnabled;
  int get azkarIntervalMinutes => _azkarIntervalMinutes;
  bool get quietHoursEnabled => _quietHoursEnabled;
  int get quietStartHour => _quietStartHour;
  int get quietEndHour => _quietEndHour;
  bool get salawatEnabled => _salawatEnabled;
  int get salawatIntervalMinutes => _salawatIntervalMinutes;
  bool get salawatMuteAtNight => _salawatMuteAtNight;
  bool get adhanEnabled => _adhanEnabled;
  SavedPrayerLocation get savedLocation => _savedLocation;
  Set<int> get favoriteDuaIds => _favoriteDuaIds;
  List<CustomAudioPlaylist> get customPlaylists => _customPlaylists;
  LastAudioSession? get lastAudioSession => _store.lastAudioSession;

  AppLocalizations get l10n => AppLocalizations(_languageCode);

  Future<void> load() async {
    await _store.init();
    _languageCode = _store.languageCode;
    _isDarkMode = _store.isDarkMode;
    _readerTheme = _store.readerTheme;
    _readerFontSize = _store.readerFontSize;
    _bookmark = _store.readingBookmark;
    _azkarEnabled = _store.azkarEnabled;
    _azkarIntervalMinutes = _store.azkarIntervalMinutes;
    _quietHoursEnabled = _store.quietHoursEnabled;
    _quietStartHour = _store.quietStartHour;
    _quietEndHour = _store.quietEndHour;
    _salawatEnabled = _store.salawatEnabled;
    _salawatIntervalMinutes = _store.salawatIntervalMinutes;
    _salawatMuteAtNight = _store.salawatMuteAtNight;
    _adhanEnabled = _store.adhanEnabled;
    _savedLocation = _store.savedLocation;
    _favoriteDuaIds = _store.favoriteDuaIds;
    _customPlaylists = _store.customPlaylists;
    notifyListeners();
  }

  Future<void> setLanguage(String code) async {
    if (_languageCode == code) return;
    _languageCode = code;
    await _store.setLanguageCode(code);
    if (_azkarEnabled) {
      await _bridge.configureAzkarReminder(
        enabled: true,
        intervalMinutes: _azkarIntervalMinutes,
        useArabic: l10n.isRtl,
      );
    }
    if (_adhanEnabled) {
      await _bridge.scheduleAdhanAlarms(
        enabled: true,
        location: _savedLocation,
        useArabic: l10n.isRtl,
      );
    }
    notifyListeners();
  }

  Future<void> setDarkMode(bool value) async {
    if (_isDarkMode == value) return;
    _isDarkMode = value;
    await _store.setDarkMode(value);
    notifyListeners();
  }

  Future<void> setReaderTheme(ReaderSurfaceTheme theme) async {
    if (_readerTheme == theme) return;
    _readerTheme = theme;
    await _store.setReaderTheme(theme);
    notifyListeners();
  }

  Future<void> setReaderFontSize(double size) async {
    _readerFontSize = size.clamp(18.0, 42.0);
    await _store.setReaderFontSize(_readerFontSize);
    notifyListeners();
  }

  Future<void> saveBookmark({
    required int surahId,
    required int ayahNumber,
    required String surahNameAr,
    required String surahNameEn,
  }) async {
    await _store.saveReadingBookmark(
      surahId: surahId,
      ayahNumber: ayahNumber,
      surahNameAr: surahNameAr,
      surahNameEn: surahNameEn,
    );
    _bookmark = _store.readingBookmark;
    notifyListeners();
  }

  Future<void> setAzkarReminder({
    required bool enabled,
    int? intervalMinutes,
  }) async {
    _azkarEnabled = enabled;
    if (intervalMinutes != null) {
      _azkarIntervalMinutes = intervalMinutes;
      await _store.setAzkarIntervalMinutes(intervalMinutes);
    }
    await _store.setAzkarEnabled(enabled);
    await _bridge.configureAzkarReminder(
      enabled: _azkarEnabled,
      intervalMinutes: _azkarIntervalMinutes,
      useArabic: l10n.isRtl,
    );
    notifyListeners();
  }

  Future<void> setQuietHours({
    bool? enabled,
    int? startHour,
    int? endHour,
  }) async {
    if (enabled != null) {
      _quietHoursEnabled = enabled;
      await _store.setQuietHoursEnabled(enabled);
    }
    if (startHour != null) {
      _quietStartHour = startHour;
      await _store.setQuietStartHour(startHour);
    }
    if (endHour != null) {
      _quietEndHour = endHour;
      await _store.setQuietEndHour(endHour);
    }
    await _bridge.configureQuietHours(
      enabled: _quietHoursEnabled,
      startHour: _quietStartHour,
      endHour: _quietEndHour,
    );
    notifyListeners();
  }

  Future<void> setSalawatReminder({
    bool? enabled,
    int? intervalMinutes,
    bool? muteAtNight,
  }) async {
    if (enabled != null) {
      _salawatEnabled = enabled;
      await _store.setSalawatEnabled(enabled);
    }
    if (intervalMinutes != null) {
      _salawatIntervalMinutes = intervalMinutes;
      await _store.setSalawatIntervalMinutes(intervalMinutes);
    }
    if (muteAtNight != null) {
      _salawatMuteAtNight = muteAtNight;
      await _store.setSalawatMuteAtNight(muteAtNight);
    }
    await _bridge.configureSalawatReminder(
      enabled: _salawatEnabled,
      intervalMinutes: _salawatIntervalMinutes,
      muteAtNight: _salawatMuteAtNight,
    );
    notifyListeners();
  }

  Future<void> setAdhanEnabled(bool enabled) async {
    _adhanEnabled = enabled;
    await _store.setAdhanEnabled(enabled);
    await _bridge.scheduleAdhanAlarms(
      enabled: _adhanEnabled,
      location: _savedLocation,
      useArabic: l10n.isRtl,
    );
    notifyListeners();
  }

  Future<void> updateSavedLocation(SavedPrayerLocation location) async {
    _savedLocation = location;
    await _store.setSavedLocation(location);
    if (_adhanEnabled) {
      await _bridge.scheduleAdhanAlarms(
        enabled: true,
        location: _savedLocation,
        useArabic: l10n.isRtl,
      );
    }
    notifyListeners();
  }

  Future<void> toggleFavoriteDua(int duaId) async {
    final next = Set<int>.from(_favoriteDuaIds);
    if (next.contains(duaId)) {
      next.remove(duaId);
    } else {
      next.add(duaId);
    }
    _favoriteDuaIds = next;
    await _store.setFavoriteDuaIds(next);
    notifyListeners();
  }

  Future<void> createAudioPlaylist({
    required String reciterId,
    required String name,
    required List<int> surahIds,
  }) async {
    final cleanName = name.trim();
    if (cleanName.isEmpty || surahIds.isEmpty) return;
    final item = CustomAudioPlaylist(
      id: DateTime.now().microsecondsSinceEpoch.toString(),
      reciterId: reciterId,
      name: cleanName,
      surahIds: List<int>.from(surahIds)..sort(),
      createdAt: DateTime.now(),
    );
    _customPlaylists = [item, ..._customPlaylists];
    await _store.setCustomPlaylists(_customPlaylists);
    notifyListeners();
  }

  Future<void> deleteAudioPlaylist(String id) async {
    _customPlaylists = _customPlaylists.where((p) => p.id != id).toList();
    await _store.setCustomPlaylists(_customPlaylists);
    notifyListeners();
  }
}
