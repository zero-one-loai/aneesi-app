import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import '../../app/app_controller.dart';
import '../../app/theme/app_theme.dart';
import '../../core/constants/app_identity.dart';
import '../../core/database/quran_database_service.dart';
import '../../core/models/quran_models.dart';
import '../../core/utils/date_formatter.dart';

class SurahReaderScreen extends StatefulWidget {
  final AppController controller;
  final Surah initialSurah;
  final List<Surah> allSurahs;
  final int? highlightAyahNumber;

  const SurahReaderScreen({
    super.key,
    required this.controller,
    required this.initialSurah,
    required this.allSurahs,
    this.highlightAyahNumber,
  });

  @override
  State<SurahReaderScreen> createState() => _SurahReaderScreenState();
}

class _SurahReaderScreenState extends State<SurahReaderScreen> {
  final QuranDatabaseService _db = QuranDatabaseService.instance;
  late Surah _currentSurah;
  List<Ayah> _ayahs = [];
  bool _loading = true;
  bool _hasError = false;
  int? _selectedAyahNumber;

  @override
  void initState() {
    super.initState();
    _currentSurah = widget.initialSurah;
    _selectedAyahNumber = widget.highlightAyahNumber;
    _loadAyahs();
  }

  Future<void> _loadAyahs() async {
    setState(() {
      _loading = true;
      _hasError = false;
    });
    try {
      final ayahs = await _db.getAyahsBySurah(_currentSurah.id);
      if (!mounted) return;
      setState(() {
        _ayahs = ayahs;
        _loading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _hasError = true;
      });
    }
  }

  void _switchToSurah(Surah surah) {
    setState(() {
      _currentSurah = surah;
      _selectedAyahNumber = null;
    });
    _loadAyahs();
  }

  void _showReadingControlsSheet() {
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: Theme.of(context).colorScheme.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) {
        return AnimatedBuilder(
          animation: widget.controller,
          builder: (context, _) {
            final l10n = widget.controller.l10n;
            final theme = Theme.of(context);
            final currentTheme = widget.controller.readerTheme;
            final fontSize = widget.controller.readerFontSize;

            return Padding(
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 28),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    l10n.readingThemeLabel,
                    style: theme.textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Expanded(
                        child: _ThemeOptionChip(
                          label: l10n.themeLight,
                          previewBg: AppColors.lightSurface,
                          previewText: AppColors.lightTextPrimary,
                          selected: currentTheme == ReaderSurfaceTheme.light,
                          onTap: () => widget.controller
                              .setReaderTheme(ReaderSurfaceTheme.light),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: _ThemeOptionChip(
                          label: l10n.themeSepia,
                          previewBg: AppColors.sepiaBg,
                          previewText: AppColors.sepiaText,
                          selected: currentTheme == ReaderSurfaceTheme.sepia,
                          onTap: () => widget.controller
                              .setReaderTheme(ReaderSurfaceTheme.sepia),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: _ThemeOptionChip(
                          label: l10n.themeDark,
                          previewBg: AppColors.darkBg,
                          previewText: AppColors.darkTextPrimary,
                          selected: currentTheme == ReaderSurfaceTheme.dark,
                          onTap: () => widget.controller
                              .setReaderTheme(ReaderSurfaceTheme.dark),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 20),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        l10n.fontSizeLabel,
                        style: theme.textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      Text(
                        '${fontSize.round()}',
                        style: theme.textTheme.labelLarge?.copyWith(
                          color: theme.colorScheme.primary,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                  Slider(
                    value: fontSize,
                    min: 18,
                    max: 42,
                    divisions: 12,
                    onChanged: widget.controller.setReaderFontSize,
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }

  void _showAyahActions(Ayah ayah) {
    setState(() => _selectedAyahNumber = ayah.ayahNumber);
    final l10n = widget.controller.l10n;
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: Theme.of(context).colorScheme.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 14, 16, 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                '${_currentSurah.nameAr}  •  ${l10n.ayahLabel} ${ayah.ayahNumber}',
                style: Theme.of(context).textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
              ),
              const SizedBox(height: 12),
              ListTile(
                leading: const Icon(LucideIcons.bookmark),
                title: Text(l10n.bookmarkAyah),
                onTap: () async {
                  await widget.controller.saveBookmark(
                    surahId: _currentSurah.id,
                    ayahNumber: ayah.ayahNumber,
                    surahNameAr: _currentSurah.nameAr,
                    surahNameEn: _currentSurah.nameEn,
                  );
                  if (ctx.mounted) Navigator.of(ctx).pop();
                  if (mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text(l10n.bookmarkedSuccess),
                        behavior: SnackBarBehavior.floating,
                      ),
                    );
                  }
                },
              ),
              ListTile(
                leading: const Icon(LucideIcons.copy),
                title: Text(l10n.copyAyah),
                onTap: () async {
                  await Clipboard.setData(ClipboardData(text: ayah.textUthmani));
                  if (ctx.mounted) Navigator.of(ctx).pop();
                  if (mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text(l10n.copiedSuccess),
                        behavior: SnackBarBehavior.floating,
                      ),
                    );
                  }
                },
              ),
              ListTile(
                leading: const Icon(LucideIcons.quote),
                title: Text(l10n.shareAyah),
                onTap: () async {
                  final formatted =
                      '﴿${ayah.textUthmani}﴾\n[${_currentSurah.nameAr}: ${ayah.ayahNumber}]';
                  await Clipboard.setData(ClipboardData(text: formatted));
                  if (ctx.mounted) Navigator.of(ctx).pop();
                  if (mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text(l10n.copiedSuccess),
                        behavior: SnackBarBehavior.floating,
                      ),
                    );
                  }
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: widget.controller,
      builder: (context, _) {
        final l10n = widget.controller.l10n;
        final readerTheme = widget.controller.readerTheme;
        final fontSize = widget.controller.readerFontSize;

        final Color pageBg;
        final Color cardBg;
        final Color pageText;
        final Color pageBorder;
        final Color ornamentColor;

        switch (readerTheme) {
          case ReaderSurfaceTheme.light:
            pageBg = AppColors.lightBg;
            cardBg = AppColors.lightSurface;
            pageText = AppColors.lightTextPrimary;
            pageBorder = AppColors.lightBorder;
            ornamentColor = AppColors.lightAccent;
          case ReaderSurfaceTheme.sepia:
            pageBg = AppColors.sepiaBg;
            cardBg = AppColors.sepiaSurface;
            pageText = AppColors.sepiaText;
            pageBorder = AppColors.sepiaBorder;
            ornamentColor = AppColors.sepiaAccent;
          case ReaderSurfaceTheme.dark:
            pageBg = AppColors.darkBg;
            cardBg = AppColors.darkSurface;
            pageText = AppColors.darkTextPrimary;
            pageBorder = AppColors.darkBorder;
            ornamentColor = AppColors.darkAccent;
        }

        final currentIdx =
            widget.allSurahs.indexWhere((s) => s.id == _currentSurah.id);
        final prevSurah = currentIdx > 0 ? widget.allSurahs[currentIdx - 1] : null;
        final nextSurah =
            (currentIdx >= 0 && currentIdx < widget.allSurahs.length - 1)
                ? widget.allSurahs[currentIdx + 1]
                : null;

        final juzNumber = _ayahs.isNotEmpty ? _ayahs.first.juzNumber : 1;

        return Scaffold(
          backgroundColor: pageBg,
          appBar: AppBar(
            backgroundColor: pageBg,
            foregroundColor: pageText,
            title: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '${_currentSurah.nameAr} • ${_currentSurah.nameEn}',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                    color: pageText,
                  ),
                ),
                Text(
                  '${l10n.juzLabel} $juzNumber  •  ${l10n.pageLabel} ${_currentSurah.pageStart}',
                  style: TextStyle(
                    fontSize: 12,
                    color: pageText.withValues(alpha: 0.65),
                  ),
                ),
              ],
            ),
            actions: [
              IconButton(
                tooltip: l10n.readingThemeLabel,
                onPressed: _showReadingControlsSheet,
                icon: const Icon(LucideIcons.type, size: 20),
              ),
            ],
          ),
          body: _loading
              ? const Center(child: CircularProgressIndicator())
              : _hasError
                  ? Center(
                      child: OutlinedButton.icon(
                        onPressed: _loadAyahs,
                        icon: const Icon(LucideIcons.refreshCw, size: 16),
                        label: Text(l10n.retry),
                      ),
                    )
                  : Column(
                      children: [
                        Expanded(
                          child: SingleChildScrollView(
                            padding: const EdgeInsets.fromLTRB(16, 8, 16, 28),
                            child: Container(
                              width: double.infinity,
                              padding: const EdgeInsets.fromLTRB(18, 20, 18, 24),
                              decoration: BoxDecoration(
                                color: cardBg,
                                borderRadius: BorderRadius.circular(16),
                                border: Border.all(color: pageBorder, width: 1),
                              ),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                children: [
                                  // Ornamental Surah Banner
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 14,
                                      vertical: 12,
                                    ),
                                    decoration: BoxDecoration(
                                      color: ornamentColor.withValues(alpha: 0.08),
                                      borderRadius: BorderRadius.circular(12),
                                      border: Border.all(
                                        color: ornamentColor.withValues(alpha: 0.35),
                                      ),
                                    ),
                                    child: Column(
                                      children: [
                                        Text(
                                          'سورة ${_currentSurah.nameAr}',
                                          textDirection: TextDirection.rtl,
                                          style: TextStyle(
                                            fontFamily: AppTheme.quranFontFamily,
                                            fontSize: 24,
                                            color: pageText,
                                          ),
                                        ),
                                        const SizedBox(height: 4),
                                        Text(
                                          '${_currentSurah.isMeccan ? l10n.meccan : l10n.medinan}  •  ${_currentSurah.versesCount} ${l10n.ayahsCountLabel}',
                                          style: TextStyle(
                                            fontSize: 12,
                                            color: pageText.withValues(alpha: 0.7),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),

                                  // Bismillah before every surah except Al-Fatihah (1:1 is Bismillah) & At-Tawbah (9)
                                  if (_currentSurah.bismillahPre) ...[
                                    const SizedBox(height: 18),
                                    Text(
                                      'بِسْمِ ٱللَّهِ ٱلرَّحْمَـٰنِ ٱلرَّحِيمِ',
                                      textAlign: TextAlign.center,
                                      textDirection: TextDirection.rtl,
                                      style: TextStyle(
                                        fontFamily: AppTheme.quranFontFamily,
                                        fontSize: fontSize * 0.95,
                                        color: pageText,
                                        height: 1.9,
                                      ),
                                    ),
                                  ],
                                  const SizedBox(height: 16),

                                  // Flowing Mushaf Text with clickable Ayahs
                                  Directionality(
                                    textDirection: TextDirection.rtl,
                                    child: Text.rich(
                                      TextSpan(
                                        children: [
                                          for (final ayah in _ayahs) ...[
                                            TextSpan(
                                              text: '${ayah.textUthmani} ',
                                              style: TextStyle(
                                                fontFamily:
                                                    AppTheme.quranFontFamily,
                                                fontSize: fontSize,
                                                height: 2.05,
                                                color: pageText,
                                                backgroundColor:
                                                    _selectedAyahNumber ==
                                                            ayah.ayahNumber
                                                        ? ornamentColor
                                                            .withValues(
                                                                alpha: 0.16)
                                                        : null,
                                              ),
                                              recognizer: TapGestureRecognizer()
                                                ..onTap = () =>
                                                    _showAyahActions(ayah),
                                            ),
                                            TextSpan(
                                              text:
                                                  '﴿${DateFormatterHelper.toArabicIndicDigits(ayah.ayahNumber)}﴾ ',
                                              style: TextStyle(
                                                fontFamily:
                                                    AppTheme.quranFontFamily,
                                                fontSize: fontSize * 0.82,
                                                height: 2.05,
                                                color: ornamentColor,
                                              ),
                                              recognizer: TapGestureRecognizer()
                                                ..onTap = () =>
                                                    _showAyahActions(ayah),
                                            ),
                                          ],
                                        ],
                                      ),
                                      textAlign: TextAlign.justify,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                        // Bottom Surah Navigation Bar
                        Container(
                          padding: const EdgeInsets.fromLTRB(16, 10, 16, 14),
                          decoration: BoxDecoration(
                            color: cardBg,
                            border: Border(
                              top: BorderSide(color: pageBorder, width: 1),
                            ),
                          ),
                          child: Row(
                            children: [
                              Expanded(
                                child: OutlinedButton.icon(
                                  onPressed: prevSurah == null
                                      ? null
                                      : () => _switchToSurah(prevSurah),
                                  icon: Icon(
                                    l10n.isRtl
                                        ? LucideIcons.arrowRight
                                        : LucideIcons.arrowLeft,
                                    size: 16,
                                  ),
                                  label: Text(
                                    prevSurah?.nameAr ?? l10n.previousSurah,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: OutlinedButton.icon(
                                  onPressed: nextSurah == null
                                      ? null
                                      : () => _switchToSurah(nextSurah),
                                  icon: Icon(
                                    l10n.isRtl
                                        ? LucideIcons.arrowLeft
                                        : LucideIcons.arrowRight,
                                    size: 16,
                                  ),
                                  label: Text(
                                    nextSurah?.nameAr ?? l10n.nextSurah,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
        );
      },
    );
  }
}

class _ThemeOptionChip extends StatelessWidget {
  final String label;
  final Color previewBg;
  final Color previewText;
  final bool selected;
  final VoidCallback onTap;

  const _ThemeOptionChip({
    required this.label,
    required this.previewBg,
    required this.previewText,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final primary = Theme.of(context).colorScheme.primary;
    return InkWell(
      borderRadius: BorderRadius.circular(12),
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 12),
        decoration: BoxDecoration(
          color: previewBg,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: selected ? primary : previewText.withValues(alpha: 0.2),
            width: selected ? 2 : 1,
          ),
        ),
        alignment: Alignment.center,
        child: Text(
          label,
          style: TextStyle(
            color: previewText,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
    );
  }
}
