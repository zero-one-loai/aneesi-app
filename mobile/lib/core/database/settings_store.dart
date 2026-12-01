import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import '../constants/app_identity.dart';
import '../models/audio_models.dart';
import '../models/quran_models.dart';
import '../services/prayer_location_service.dart';

class SettingsStore {
  SettingsStore._();
  static final SettingsStore instance = SettingsStore._();

  static const _kLangCode = 'app_language_code';
  static const _kDarkMode = 'app_dark_mode';
  static const _kReaderTheme = 'reader_surface_theme';
  static const _kReaderFontSize = 'reader_font_size';
  static const _kBookmarkSurahId = 'bookmark_surah_id';
  static const _kBookmarkAyah = 'bookmark_ayah_number';
  static const _kBookmarkSurahAr = 'bookmark_surah_ar';
  static const _kBookmarkSurahEn = 'bookmark_surah_en';
  static const _kBookmarkUpdatedAt = 'bookmark_updated_at';

  // Card #3: On-screen Azkar, Quiet Hours, Salawat & Adhan settings
  static const _kAzkarEnabled = 'azkar_overlay_enabled';
  static const _kAzkarIntervalMin = 'azkar_interval_minutes';
  static const _kQuietEnabled = 'quiet_hours_enabled';
  static const _kQuietStartHour = 'quiet_start_hour';
  static const _kQuietEndHour = 'quiet_end_hour';
  static const _kSalawatEnabled = 'salawat_sound_enabled';
  static const _kSalawatIntervalMin = 'salawat_interval_minutes';
  static const _kSalawatMuteAtNight = 'salawat_mute_at_night';
  static const _kAdhanEnabled = 'adhan_alarm_enabled';
  static const _kSavedLocationJson = 'saved_prayer_location_json';
  static const _kFavoriteDuaIds = 'favorite_hisn_dua_ids';
  static const _kCustomPlaylistsJson = 'audio_custom_playlists_json';
  static const _kLastAudioSessionJson = 'audio_last_session_json';

  SharedPreferences? _prefs;

  Future<void> init() async {
    _prefs ??= await SharedPreferences.getInstance();
  }

  String get languageCode => _prefs?.getString(_kLangCode) ?? 'ar';
  Future<void> setLanguageCode(String code) async {
    await init();
    await _prefs!.setString(_kLangCode, code);
  }

  bool get isDarkMode => _prefs?.getBool(_kDarkMode) ?? false;
  Future<void> setDarkMode(bool value) async {
    await init();
    await _prefs!.setBool(_kDarkMode, value);
  }

  ReaderSurfaceTheme get readerTheme {
    final idx = _prefs?.getInt(_kReaderTheme) ?? 1;
    return ReaderSurfaceTheme.values[idx.clamp(0, ReaderSurfaceTheme.values.length - 1)];
  }

  Future<void> setReaderTheme(ReaderSurfaceTheme theme) async {
    await init();
    await _prefs!.setInt(_kReaderTheme, theme.index);
  }

  double get readerFontSize => _prefs?.getDouble(_kReaderFontSize) ?? 26.0;
  Future<void> setReaderFontSize(double size) async {
    await init();
    await _prefs!.setDouble(_kReaderFontSize, size.clamp(18.0, 42.0));
  }

  ReadingBookmark? get readingBookmark {
    final surahId = _prefs?.getInt(_kBookmarkSurahId);
    final ayahNum = _prefs?.getInt(_kBookmarkAyah);
    if (surahId == null || ayahNum == null) return null;
    return ReadingBookmark(
      surahId: surahId,
      ayahNumber: ayahNum,
      surahNameAr: _prefs?.getString(_kBookmarkSurahAr) ?? '',
      surahNameEn: _prefs?.getString(_kBookmarkSurahEn) ?? '',
      updatedAt: DateTime.tryParse(_prefs?.getString(_kBookmarkUpdatedAt) ?? '') ??
          DateTime.now(),
    );
  }

  Future<void> saveReadingBookmark({
    required int surahId,
    required int ayahNumber,
    required String surahNameAr,
    required String surahNameEn,
  }) async {
    await init();
    await _prefs!.setInt(_kBookmarkSurahId, surahId);
    await _prefs!.setInt(_kBookmarkAyah, ayahNumber);
    await _prefs!.setString(_kBookmarkSurahAr, surahNameAr);
    await _prefs!.setString(_kBookmarkSurahEn, surahNameEn);
    await _prefs!.setString(_kBookmarkUpdatedAt, DateTime.now().toIso8601String());
  }

  bool get azkarEnabled => _prefs?.getBool(_kAzkarEnabled) ?? false;
  Future<void> setAzkarEnabled(bool value) async {
    await init();
    await _prefs!.setBool(_kAzkarEnabled, value);
  }

  int get azkarIntervalMinutes => _prefs?.getInt(_kAzkarIntervalMin) ?? 10;
  Future<void> setAzkarIntervalMinutes(int minutes) async {
    await init();
    await _prefs!.setInt(_kAzkarIntervalMin, minutes);
  }

  bool get quietHoursEnabled => _prefs?.getBool(_kQuietEnabled) ?? true;
  Future<void> setQuietHoursEnabled(bool value) async {
    await init();
    await _prefs!.setBool(_kQuietEnabled, value);
  }

  int get quietStartHour => _prefs?.getInt(_kQuietStartHour) ?? 23;
  Future<void> setQuietStartHour(int hour) async {
    await init();
    await _prefs!.setInt(_kQuietStartHour, hour);
  }

  int get quietEndHour => _prefs?.getInt(_kQuietEndHour) ?? 5;
  Future<void> setQuietEndHour(int hour) async {
    await init();
    await _prefs!.setInt(_kQuietEndHour, hour);
  }

  bool get salawatEnabled => _prefs?.getBool(_kSalawatEnabled) ?? false;
  Future<void> setSalawatEnabled(bool value) async {
    await init();
    await _prefs!.setBool(_kSalawatEnabled, value);
  }

  int get salawatIntervalMinutes => _prefs?.getInt(_kSalawatIntervalMin) ?? 30;
  Future<void> setSalawatIntervalMinutes(int minutes) async {
    await init();
    await _prefs!.setInt(_kSalawatIntervalMin, minutes);
  }

  bool get salawatMuteAtNight => _prefs?.getBool(_kSalawatMuteAtNight) ?? true;
  Future<void> setSalawatMuteAtNight(bool value) async {
    await init();
    await _prefs!.setBool(_kSalawatMuteAtNight, value);
  }

  bool get adhanEnabled => _prefs?.getBool(_kAdhanEnabled) ?? false;
  Future<void> setAdhanEnabled(bool value) async {
    await init();
    await _prefs!.setBool(_kAdhanEnabled, value);
  }

  SavedPrayerLocation get savedLocation {
    final raw = _prefs?.getString(_kSavedLocationJson);
    if (raw == null || raw.isEmpty) {
      return SavedPrayerLocation.defaultSanaa;
    }
    try {
      return SavedPrayerLocation.fromJson(
        jsonDecode(raw) as Map<String, dynamic>,
      );
    } catch (_) {
      return SavedPrayerLocation.defaultSanaa;
    }
  }

  Future<void> setSavedLocation(SavedPrayerLocation location) async {
    await init();
    await _prefs!.setString(_kSavedLocationJson, jsonEncode(location.toJson()));
  }

  Set<int> get favoriteDuaIds {
    final list = _prefs?.getStringList(_kFavoriteDuaIds) ?? [];
    return list.map(int.tryParse).whereType<int>().toSet();
  }

  Future<void> setFavoriteDuaIds(Set<int> ids) async {
    await init();
    await _prefs!.setStringList(
      _kFavoriteDuaIds,
      ids.map((e) => e.toString()).toList(),
    );
  }

  List<CustomAudioPlaylist> get customPlaylists {
    final raw = _prefs?.getString(_kCustomPlaylistsJson);
    if (raw == null || raw.isEmpty) return [];
    try {
      final list = (jsonDecode(raw) as List).cast<Map<String, dynamic>>();
      return list.map(CustomAudioPlaylist.fromJson).toList();
    } catch (_) {
      return [];
    }
  }

  Future<void> setCustomPlaylists(List<CustomAudioPlaylist> playlists) async {
    await init();
    await _prefs!.setString(
      _kCustomPlaylistsJson,
      jsonEncode(playlists.map((e) => e.toJson()).toList()),
    );
  }

  LastAudioSession? get lastAudioSession {
    final raw = _prefs?.getString(_kLastAudioSessionJson);
    if (raw == null || raw.isEmpty) return null;
    try {
      return LastAudioSession.fromJson(
        jsonDecode(raw) as Map<String, dynamic>,
      );
    } catch (_) {
      return null;
    }
  }

  Future<void> setLastAudioSession(LastAudioSession session) async {
    await init();
    await _prefs!.setString(
      _kLastAudioSessionJson,
      jsonEncode(session.toJson()),
    );
  }
}
