class AppLanguageOption {
  final String code;
  final String nativeName;
  final String englishName;
  final bool isRtl;
  final String materialLocaleFallback;

  const AppLanguageOption({
    required this.code,
    required this.nativeName,
    required this.englishName,
    required this.isRtl,
    required this.materialLocaleFallback,
  });
}

/// Complete list of 25 supported world languages.
class AppLanguages {
  AppLanguages._();

  static const List<AppLanguageOption> all = [
    AppLanguageOption(code: 'ar', nativeName: 'العربية', englishName: 'Arabic', isRtl: true, materialLocaleFallback: 'ar'),
    AppLanguageOption(code: 'en', nativeName: 'English', englishName: 'English', isRtl: false, materialLocaleFallback: 'en'),
    AppLanguageOption(code: 'fr', nativeName: 'Français', englishName: 'French', isRtl: false, materialLocaleFallback: 'fr'),
    AppLanguageOption(code: 'ur', nativeName: 'اردو', englishName: 'Urdu', isRtl: true, materialLocaleFallback: 'ur'),
    AppLanguageOption(code: 'id', nativeName: 'Bahasa Indonesia', englishName: 'Indonesian', isRtl: false, materialLocaleFallback: 'id'),
    AppLanguageOption(code: 'ms', nativeName: 'Bahasa Melayu', englishName: 'Malay', isRtl: false, materialLocaleFallback: 'ms'),
    AppLanguageOption(code: 'tr', nativeName: 'Türkçe', englishName: 'Turkish', isRtl: false, materialLocaleFallback: 'tr'),
    AppLanguageOption(code: 'bn', nativeName: 'বাংলা', englishName: 'Bengali', isRtl: false, materialLocaleFallback: 'bn'),
    AppLanguageOption(code: 'es', nativeName: 'Español', englishName: 'Spanish', isRtl: false, materialLocaleFallback: 'es'),
    AppLanguageOption(code: 'de', nativeName: 'Deutsch', englishName: 'German', isRtl: false, materialLocaleFallback: 'de'),
    AppLanguageOption(code: 'ru', nativeName: 'Русский', englishName: 'Russian', isRtl: false, materialLocaleFallback: 'ru'),
    AppLanguageOption(code: 'zh', nativeName: '中文', englishName: 'Chinese', isRtl: false, materialLocaleFallback: 'zh'),
    AppLanguageOption(code: 'fa', nativeName: 'فارسی', englishName: 'Persian', isRtl: true, materialLocaleFallback: 'fa'),
    AppLanguageOption(code: 'ps', nativeName: 'پښتو', englishName: 'Pashto', isRtl: true, materialLocaleFallback: 'ar'),
    AppLanguageOption(code: 'hi', nativeName: 'हिन्दी', englishName: 'Hindi', isRtl: false, materialLocaleFallback: 'hi'),
    AppLanguageOption(code: 'sw', nativeName: 'Kiswahili', englishName: 'Swahili', isRtl: false, materialLocaleFallback: 'sw'),
    AppLanguageOption(code: 'ha', nativeName: 'Hausa', englishName: 'Hausa', isRtl: false, materialLocaleFallback: 'en'),
    AppLanguageOption(code: 'so', nativeName: 'Soomaali', englishName: 'Somali', isRtl: false, materialLocaleFallback: 'en'),
    AppLanguageOption(code: 'uz', nativeName: 'Oʻzbekcha', englishName: 'Uzbek', isRtl: false, materialLocaleFallback: 'uz'),
    AppLanguageOption(code: 'az', nativeName: 'Azərbaycanca', englishName: 'Azerbaijani', isRtl: false, materialLocaleFallback: 'az'),
    AppLanguageOption(code: 'bs', nativeName: 'Bosanski', englishName: 'Bosnian', isRtl: false, materialLocaleFallback: 'bs'),
    AppLanguageOption(code: 'sq', nativeName: 'Shqip', englishName: 'Albanian', isRtl: false, materialLocaleFallback: 'sq'),
    AppLanguageOption(code: 'pt', nativeName: 'Português', englishName: 'Portuguese', isRtl: false, materialLocaleFallback: 'pt'),
    AppLanguageOption(code: 'it', nativeName: 'Italiano', englishName: 'Italian', isRtl: false, materialLocaleFallback: 'it'),
    AppLanguageOption(code: 'ja', nativeName: '日本語', englishName: 'Japanese', isRtl: false, materialLocaleFallback: 'ja'),
  ];

  static AppLanguageOption byCode(String code) {
    return all.firstWhere(
      (lang) => lang.code == code,
      orElse: () => all.first,
    );
  }
}
