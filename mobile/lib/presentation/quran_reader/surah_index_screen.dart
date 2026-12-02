import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import '../../app/app_controller.dart';
import '../../core/constants/app_identity.dart';
import '../../core/database/quran_database_service.dart';
import '../../core/models/quran_models.dart';
import '../../core/utils/date_formatter.dart';
import 'surah_reader_screen.dart';

class SurahIndexScreen extends StatefulWidget {
  final AppController controller;

  const SurahIndexScreen({super.key, required this.controller});

  @override
  State<SurahIndexScreen> createState() => _SurahIndexScreenState();
}

class _SurahIndexScreenState extends State<SurahIndexScreen> {
  final QuranDatabaseService _db = QuranDatabaseService.instance;
  final TextEditingController _searchCtrl = TextEditingController();

  List<Surah> _surahs = [];
  List<Map<String, dynamic>> _juzs = [];
  bool _loading = true;
  bool _hasError = false;
  String _query = '';
  int _selectedTab = 0; // 0 = Surahs, 1 = Juzs

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  Future<void> _loadData() async {
    setState(() {
      _loading = true;
      _hasError = false;
    });
    try {
      final surahs = await _db.getAllSurahs();
      final juzs = await _db.getJuzDirectory();
      if (!mounted) return;
      setState(() {
        _surahs = surahs;
        _juzs = juzs;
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

  String _normalizeArabic(String input) {
    return input
        .replaceAll(RegExp(r'[\u064B-\u065F\u0670\u06D6-\u06ED]'), '')
        .replaceAll('أ', 'ا')
        .replaceAll('إ', 'ا')
        .replaceAll('آ', 'ا')
        .replaceAll('ٱ', 'ا')
        .replaceAll('ة', 'ه')
        .replaceAll('ى', 'ي')
        .trim()
        .toLowerCase();
  }

  List<Surah> get _filteredSurahs {
    if (_query.trim().isEmpty) return _surahs;
    final qRaw = _query.trim().toLowerCase();
    final qNorm = _normalizeArabic(_query);
    return _surahs.where((s) {
      if (s.id.toString() == qRaw) return true;
      if (_normalizeArabic(s.nameAr).contains(qNorm)) return true;
      if (s.nameEn.toLowerCase().contains(qRaw)) return true;
      if (s.meaningEn.toLowerCase().contains(qRaw)) return true;
      if (s.searchTags.toLowerCase().contains(qRaw)) return true;
      return false;
    }).toList();
  }

  void _openSurah(Surah surah, {int? highlightAyah}) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => SurahReaderScreen(
          controller: widget.controller,
          initialSurah: surah,
          allSurahs: _surahs,
          highlightAyahNumber: highlightAyah,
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
        final theme = Theme.of(context);
        final isDark = theme.brightness == Brightness.dark;
        final borderColor = isDark ? AppColors.darkBorder : AppColors.lightBorder;
        final secondaryText = isDark
            ? AppColors.darkTextSecondary
            : AppColors.lightTextSecondary;
        final softPrimary =
            isDark ? AppColors.darkPrimarySoft : AppColors.lightPrimarySoft;
        final bookmark = widget.controller.bookmark;

        return Scaffold(
          appBar: AppBar(
            title: Text(
              l10n.cardReadQuran,
              style: const TextStyle(fontWeight: FontWeight.w700),
            ),
          ),
          body: _loading
              ? _SurahListSkeleton(borderColor: borderColor)
              : _hasError
                  ? _ErrorState(
                      message: l10n.loadError,
                      retryLabel: l10n.retry,
                      onRetry: _loadData,
                    )
                  : Column(
                      children: [
                        Padding(
                          padding: const EdgeInsets.fromLTRB(16, 6, 16, 10),
                          child: Column(
                            children: [
                              if (bookmark != null && _surahs.isNotEmpty) ...[
                                _ContinueReadingBanner(
                                  bookmark: bookmark,
                                  title: l10n.continueReading,
                                  ayahLabel: l10n.ayahLabel,
                                  isArabic: l10n.isArabic,
                                  softPrimary: softPrimary,
                                  borderColor: borderColor,
                                  onTap: () {
                                    final target = _surahs.firstWhere(
                                      (s) => s.id == bookmark.surahId,
                                      orElse: () => _surahs.first,
                                    );
                                    _openSurah(
                                      target,
                                      highlightAyah: bookmark.ayahNumber,
                                    );
                                  },
                                ),
                                const SizedBox(height: 10),
                              ],
                              TextField(
                                controller: _searchCtrl,
                                onChanged: (val) =>
                                    setState(() => _query = val),
                                decoration: InputDecoration(
                                  hintText: l10n.searchSurahHint,
                                  prefixIcon: const Icon(
                                    LucideIcons.search,
                                    size: 18,
                                  ),
                                  suffixIcon: _query.isNotEmpty
                                      ? IconButton(
                                          icon: const Icon(
                                            LucideIcons.x,
                                            size: 18,
                                          ),
                                          onPressed: () {
                                            _searchCtrl.clear();
                                            setState(() => _query = '');
                                          },
                                        )
                                      : null,
                                ),
                              ),
                              const SizedBox(height: 10),
                              // Clean Surahs / Juzs segmented switch
                              Container(
                                padding: const EdgeInsets.all(4),
                                decoration: BoxDecoration(
                                  color: isDark
                                      ? AppColors.darkSurfaceMuted
                                      : AppColors.lightSurfaceMuted,
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                child: Row(
                                  children: [
                                    Expanded(
                                      child: _SegmentButton(
                                        label: '${l10n.allSurahsTab} (114)',
                                        selected: _selectedTab == 0,
                                        onTap: () =>
                                            setState(() => _selectedTab = 0),
                                      ),
                                    ),
                                    Expanded(
                                      child: _SegmentButton(
                                        label: '${l10n.juzTab} (30)',
                                        selected: _selectedTab == 1,
                                        onTap: () =>
                                            setState(() => _selectedTab = 1),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                        Expanded(
                          child: _selectedTab == 0
                              ? _buildSurahList(
                                  l10n,
                                  theme,
                                  borderColor,
                                  secondaryText,
                                  softPrimary,
                                )
                              : _buildJuzList(
                                  l10n,
                                  theme,
                                  borderColor,
                                  secondaryText,
                                  softPrimary,
                                ),
                        ),
                      ],
                    ),
        );
      },
    );
  }

  Widget _buildSurahList(
    dynamic l10n,
    ThemeData theme,
    Color borderColor,
    Color secondaryText,
    Color softPrimary,
  ) {
    final items = _filteredSurahs;
    if (items.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(LucideIcons.searchX, size: 36, color: secondaryText),
              const SizedBox(height: 12),
              Text(
                l10n.emptySearch,
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: secondaryText,
                ),
                textAlign: TextAlign.center,
              ),
            ],
          ),
        ),
      );
    }

    return ListView.separated(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
      itemCount: items.length,
      separatorBuilder: (_, __) => const SizedBox(height: 8),
      itemBuilder: (context, index) {
        final s = items[index];
        final revLabel = s.isMeccan ? l10n.meccan : l10n.medinan;
        final displayNumber = l10n.isArabic
            ? DateFormatterHelper.toArabicIndicDigits(s.id)
            : s.id.toString();

        return Material(
          color: theme.colorScheme.surface,
          borderRadius: BorderRadius.circular(14),
          child: InkWell(
            borderRadius: BorderRadius.circular(14),
            onTap: () => _openSurah(s),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: borderColor, width: 1),
              ),
              child: Row(
                children: [
                  Container(
                    width: 40,
                    height: 40,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: softPrimary,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Text(
                      displayNumber,
                      style: theme.textTheme.titleSmall?.copyWith(
                        color: theme.colorScheme.primary,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Text(
                              s.nameAr,
                              style: theme.textTheme.titleMedium?.copyWith(
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            const SizedBox(width: 8),
                            Flexible(
                              child: Text(
                                s.nameEn,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: theme.textTheme.bodySmall?.copyWith(
                                  color: secondaryText,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 4),
                        Text(
                          '$revLabel  •  ${s.versesCount} ${l10n.ayahsCountLabel}  •  ${l10n.pageLabel} ${s.pageStart}',
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: secondaryText,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Icon(
                    l10n.isRtl
                        ? LucideIcons.chevronLeft
                        : LucideIcons.chevronRight,
                    size: 18,
                    color: secondaryText,
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildJuzList(
    dynamic l10n,
    ThemeData theme,
    Color borderColor,
    Color secondaryText,
    Color softPrimary,
  ) {
    return ListView.separated(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
      itemCount: _juzs.length,
      separatorBuilder: (_, __) => const SizedBox(height: 8),
      itemBuilder: (context, index) {
        final juz = _juzs[index];
        final juzIndex = juz['index'] as int;
        final chaptersStr = (juz['chapters'] as String).split('-').first;
        final startSurahId = int.tryParse(chaptersStr) ?? 1;
        final names = juz['name'] as Map<String, dynamic>;
        final juzNameAr = names['ar'] as String? ?? '';
        final juzNameEn = names['en'] as String? ?? '';
        final pages = juz['pages'] as String? ?? '';

        return Material(
          color: theme.colorScheme.surface,
          borderRadius: BorderRadius.circular(14),
          child: InkWell(
            borderRadius: BorderRadius.circular(14),
            onTap: () {
              final target = _surahs.firstWhere(
                (s) => s.id == startSurahId,
                orElse: () => _surahs.first,
              );
              _openSurah(target);
            },
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: borderColor, width: 1),
              ),
              child: Row(
                children: [
                  Container(
                    width: 40,
                    height: 40,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: softPrimary,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Text(
                      '$juzIndex',
                      style: theme.textTheme.titleSmall?.copyWith(
                        color: theme.colorScheme.primary,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          '${l10n.juzLabel} $juzIndex  •  ${l10n.isArabic ? juzNameAr : juzNameEn}',
                          style: theme.textTheme.titleSmall?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 3),
                        Text(
                          '${l10n.pageLabel} $pages',
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: secondaryText,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Icon(
                    l10n.isRtl
                        ? LucideIcons.chevronLeft
                        : LucideIcons.chevronRight,
                    size: 18,
                    color: secondaryText,
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

class _SegmentButton extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;

  const _SegmentButton({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 160),
        padding: const EdgeInsets.symmetric(vertical: 9),
        decoration: BoxDecoration(
          color: selected ? theme.colorScheme.surface : Colors.transparent,
          borderRadius: BorderRadius.circular(9),
        ),
        alignment: Alignment.center,
        child: Text(
          label,
          style: theme.textTheme.labelLarge?.copyWith(
            fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
            color: selected
                ? theme.colorScheme.primary
                : theme.textTheme.bodySmall?.color,
          ),
        ),
      ),
    );
  }
}

class _ContinueReadingBanner extends StatelessWidget {
  final ReadingBookmark bookmark;
  final String title;
  final String ayahLabel;
  final bool isArabic;
  final Color softPrimary;
  final Color borderColor;
  final VoidCallback onTap;

  const _ContinueReadingBanner({
    required this.bookmark,
    required this.title,
    required this.ayahLabel,
    required this.isArabic,
    required this.softPrimary,
    required this.borderColor,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final surahTitle = isArabic ? bookmark.surahNameAr : bookmark.surahNameEn;
    return InkWell(
      borderRadius: BorderRadius.circular(14),
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        decoration: BoxDecoration(
          color: softPrimary,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: theme.colorScheme.primary.withValues(alpha: 0.25),
          ),
        ),
        child: Row(
          children: [
            Icon(
              LucideIcons.bookmark,
              size: 19,
              color: theme.colorScheme.primary,
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: theme.textTheme.labelMedium?.copyWith(
                      color: theme.colorScheme.primary,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    '$surahTitle  •  $ayahLabel ${bookmark.ayahNumber}',
                    style: theme.textTheme.bodyMedium?.copyWith(
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ),
            Icon(
              isArabic ? LucideIcons.chevronLeft : LucideIcons.chevronRight,
              size: 18,
              color: theme.colorScheme.primary,
            ),
          ],
        ),
      ),
    );
  }
}

class _SurahListSkeleton extends StatelessWidget {
  final Color borderColor;
  const _SurahListSkeleton({required this.borderColor});

  @override
  Widget build(BuildContext context) {
    return ListView.separated(
      padding: const EdgeInsets.all(16),
      itemCount: 8,
      separatorBuilder: (_, __) => const SizedBox(height: 10),
      itemBuilder: (_, __) => Container(
        height: 68,
        decoration: BoxDecoration(
          color: Theme.of(context).colorScheme.surface,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: borderColor),
        ),
      ),
    );
  }
}

class _ErrorState extends StatelessWidget {
  final String message;
  final String retryLabel;
  final VoidCallback onRetry;

  const _ErrorState({
    required this.message,
    required this.retryLabel,
    required this.onRetry,
  });

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(LucideIcons.alertCircle, size: 36, color: AppColors.error),
            const SizedBox(height: 12),
            Text(message, textAlign: TextAlign.center),
            const SizedBox(height: 14),
            OutlinedButton.icon(
              onPressed: onRetry,
              icon: const Icon(LucideIcons.refreshCw, size: 16),
              label: Text(retryLabel),
            ),
          ],
        ),
      ),
    );
  }
}
