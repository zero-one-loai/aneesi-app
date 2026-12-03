import 'package:flutter/material.dart';
import 'app_languages.dart';
import 'translations_data.dart';

class AppLocalizations {
  final String languageCode;

  const AppLocalizations(this.languageCode);

  AppLanguageOption get language => AppLanguages.byCode(languageCode);
  bool get isRtl => language.isRtl;
  bool get isArabic => languageCode == 'ar';
  TextDirection get textDirection => isRtl ? TextDirection.rtl : TextDirection.ltr;

  String tr(String key) {
    final langMap = kTranslationsData[languageCode];
    if (langMap != null && langMap.containsKey(key)) {
      return langMap[key]!;
    }
    return kTranslationsData['en']?[key] ?? kTranslationsData['ar']?[key] ?? key;
  }

  String get appTitle => tr('app_title');
  String get chooseLanguage => tr('choose_language');
  String get searchLanguage => tr('search_language');
  String get settings => tr('settings');
  String get darkMode => tr('dark_mode');
  String get developerTitle => tr('developer_title');
  String get privacyPolicy => tr('privacy_policy');
  String get privacyBody => tr('privacy_body');
  String get whatsapp => tr('whatsapp');
  String get telegram => tr('telegram');
  String get instagram => tr('instagram');
  String get email => tr('email');
  String get versionLabel => tr('version_label');

  // Home Cards
  String get cardOfflineQuran => tr('card_offline_quran');
  String get cardOfflineQuranSub => tr('card_offline_quran_sub');
  String get cardReadQuran => tr('card_read_quran');
  String get cardReadQuranSub => tr('card_read_quran_sub');
  String get cardAzkarReminder => tr('card_azkar_reminder');
  String get cardAzkarReminderSub => tr('card_azkar_reminder_sub');
  String get cardPrayerTimes => tr('card_prayer_times');
  String get cardPrayerTimesSub => tr('card_prayer_times_sub');
  String get cardQibla => tr('card_qibla');
  String get cardQiblaSub => tr('card_qibla_sub');
  String get cardHisnAr => tr('card_hisn_ar');
  String get cardHisnArSub => tr('card_hisn_ar_sub');
  String get cardHisnEn => tr('card_hisn_en');
  String get cardHisnEnSub => tr('card_hisn_en_sub');
  String get nextStageBadge => tr('next_stage_badge');
  String get upcomingNotice => tr('upcoming_notice');

  // Card #2: Quran Reader
  String get searchSurahHint => tr('search_surah_hint');
  String get continueReading => tr('continue_reading');
  String get ayahLabel => tr('ayah_label');
  String get ayahsCountLabel => tr('ayahs_count_label');
  String get meccan => tr('meccan');
  String get medinan => tr('medinan');
  String get juzLabel => tr('juz_label');
  String get pageLabel => tr('page_label');
  String get allSurahsTab => tr('all_surahs_tab');
  String get juzTab => tr('juz_tab');
  String get fontSizeLabel => tr('font_size_label');
  String get readingThemeLabel => tr('reading_theme_label');
  String get themeLight => tr('theme_light');
  String get themeSepia => tr('theme_sepia');
  String get themeDark => tr('theme_dark');
  String get copyAyah => tr('copy_ayah');
  String get bookmarkAyah => tr('bookmark_ayah');
  String get shareAyah => tr('share_ayah');
  String get copiedSuccess => tr('copied_success');
  String get bookmarkedSuccess => tr('bookmarked_success');
  String get emptySearch => tr('empty_search');
  String get loadError => tr('load_error');
  String get retry => tr('retry');
  String get close => tr('close');
  String get previousSurah => tr('previous_surah');
  String get nextSurah => tr('next_surah');

  // Card #3: On-Screen Azkar & Adhan
  String get overlayPermTitle => tr('overlay_perm_title');
  String get overlayPermDesc => tr('overlay_perm_desc');
  String get permissionGranted => tr('permission_granted');
  String get permissionRequired => tr('permission_required');
  String get grantPermission => tr('grant_permission');
  String get allowNotifications => tr('allow_notifications');
  String get allowExactAlarms => tr('allow_exact_alarms');
  String get enableAzkarTitle => tr('enable_azkar_title');
  String get enableAzkarSubtitle => tr('enable_azkar_subtitle');
  String get intervalLabel => tr('interval_label');
  String get previewAzkarBtn => tr('preview_azkar_btn');
  String get enableAdhanTitle => tr('enable_adhan_title');
  String get enableAdhanSubtitle => tr('enable_adhan_subtitle');
  String get detectGpsBtn => tr('detect_gps_btn');
  String get chooseCityBtn => tr('choose_city_btn');
  String get searchCityHint => tr('search_city_hint');
  String get upcomingPrayersLabel => tr('upcoming_prayers_label');
  String get previewAdhanBtn => tr('preview_adhan_btn');
  String get gpsUnavailableMsg => tr('gps_unavailable_msg');
  String get locationUpdatedMsg => tr('location_updated_msg');
  String get quietHoursTitle => tr('quiet_hours_title');
  String get quietHoursSubtitle => tr('quiet_hours_subtitle');
  String get quietFromLabel => tr('quiet_from_label');
  String get quietToLabel => tr('quiet_to_label');
  String get salawatTitle => tr('salawat_title');
  String get salawatSubtitle => tr('salawat_subtitle');
  String get salawatIntervalLabel => tr('salawat_interval_label');
  String get salawatMuteNightTitle => tr('salawat_mute_night_title');
  String get salawatMuteNightSub => tr('salawat_mute_night_sub');
  String get previewSalawatBtn => tr('preview_salawat_btn');

  // Card #4: Prayer Times
  String get currentLocationLabel => tr('current_location_label');
  String get nextPrayerLabel => tr('next_prayer_label');
  String get calcMethodLabel => tr('calc_method_label');
  String get prayerFajr => tr('prayer_fajr');
  String get prayerSunrise => tr('prayer_sunrise');
  String get prayerDhuhr => tr('prayer_dhuhr');
  String get prayerAsr => tr('prayer_asr');
  String get prayerMaghrib => tr('prayer_maghrib');
  String get prayerIsha => tr('prayer_isha');
  String get nightMiddleLabel => tr('night_middle_label');
  String get nightLastThirdLabel => tr('night_last_third_label');

  // Card #5: Qibla Compass
  String get qiblaAlignedMsg => tr('qibla_aligned_msg');
  String get qiblaRotateHint => tr('qibla_rotate_hint');
  String get compassUnavailable => tr('compass_unavailable');
  String get qiblaAngleLabel => tr('qibla_angle_label');
  String get deviceHeadingLabel => tr('device_heading_label');
  String get kmUnit => tr('km_unit');
  String get qiblaCalibrationTip => tr('qibla_calibration_tip');

  // Card #6: Hisn al-Muslim
  String get hisnSearchHint => tr('hisn_search_hint');
  String get hisnFeaturedLabel => tr('hisn_featured_label');
  String get hisnAllChaptersLabel => tr('hisn_all_chapters_label');
  String get hisnMatchingChapters => tr('hisn_matching_chapters');
  String get hisnMatchingDuas => tr('hisn_matching_duas');
  String get hisnEmptySearch => tr('hisn_empty_search');
  String get hisnFavoritesTitle => tr('hisn_favorites_title');
  String get hisnEmptyFavorites => tr('hisn_empty_favorites');

  // Card #1: Offline Quran & Smart Player
  String get recitersSectionTitle => tr('reciters_section_title');
  String get favoritePlaylistsTitle => tr('favorite_playlists_title');
  String get emptyPlaylistsHint => tr('empty_playlists_hint');
  String get resumeListeningTitle => tr('resume_listening_title');
  String get surahsAvailableSuffix => tr('surahs_available_suffix');
  String get addFavoritesBtn => tr('add_favorites_btn');
  String get selectedCountSuffix => tr('selected_count_suffix');
  String get selectSurahsInstruction => tr('select_surahs_instruction');
  String get longPressSelectTip => tr('long_press_select_tip');
  String get playSelectedOnlyBtn => tr('play_selected_only_btn');
  String get savePlaylistBtn => tr('save_playlist_btn');
  String get selectedSurahsLabel => tr('selected_surahs_label');
  String get namePlaylistTitle => tr('name_playlist_title');
  String get namePlaylistHint => tr('name_playlist_hint');
  String get saveLabel => tr('save_label');
  String get playlistSavedMsg => tr('playlist_saved_msg');
  String get sleepTimerTitle => tr('sleep_timer_title');
  String get sleepTimerActive => tr('sleep_timer_active');
  String get stopAfterSurahLabel => tr('stop_after_surah_label');
  String get cancelSleepTimerLabel => tr('cancel_sleep_timer_label');
  String get playbackSpeedTitle => tr('playback_speed_title');
  String get repeatModeTitle => tr('repeat_mode_title');
  String get upNextQueueTitle => tr('up_next_queue_title');
  String get noAudioSelected => tr('no_audio_selected');

  // Sadaqah Jariyah Dedication
  String get dedicationTitle => tr('dedication_title');
  String get dedicationBody => tr('dedication_body');
  String get dedicationDua => tr('dedication_dua');
}
