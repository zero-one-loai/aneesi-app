import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import '../../app/app_controller.dart';
import '../../core/constants/app_identity.dart';
import '../../core/database/hisn_database_service.dart';
import '../../core/models/hisn_models.dart';
import 'hisn_chapter_detail_screen.dart';

class HisnMuslimScreen extends StatefulWidget {
  final AppController controller;
  final bool isEnglishMode;

  const HisnMuslimScreen({
    super.key,
    required this.controller,
    this.isEnglishMode = false,
  });

  @override
  State<HisnMuslimScreen> createState() => _HisnMuslimScreenState();
}

class _HisnMuslimScreenState extends State<HisnMuslimScreen> {
  final HisnDatabaseService _db = HisnDatabaseService.instance;
  final TextEditingController _searchCtrl = TextEditingController();

  List<HisnGroup> _featured = [];
  List<HisnGroup> _chapters = [];
  HisnSearchResult? _searchResult;
  bool _loading = true;
  bool _hasError = false;
  String _query = '';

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
      final featured = await _db.getFeaturedGroups();
      final chapters = await _db.getAllChapters();
      if (!mounted) return;
      setState(() {
        _featured = featured;
        _chapters = chapters;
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

  Future<void> _onSearchChanged(String val) async {
    setState(() => _query = val);
    if (val.trim().isEmpty) {
      setState(() => _searchResult = null);
      return;
    }
    final res = await _db.searchAll(val);
    if (!mounted) return;
    setState(() => _searchResult = res);
  }

  void _openGroup(HisnGroup group) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => HisnChapterDetailScreen(
          controller: widget.controller,
          group: group,
          isEnglishMode: widget.isEnglishMode,
        ),
      ),
    );
  }

  void _openFavorites() {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => HisnChapterDetailScreen(
          controller: widget.controller,
          showFavoritesOnly: true,
          isEnglishMode: widget.isEnglishMode,
        ),
      ),
    );
  }

  IconData _iconForFeatured(String? key) {
    switch (key) {
      case 'morning':
        return LucideIcons.sunrise;
      case 'evening':
        return LucideIcons.sunset;
      case 'sleep':
        return LucideIcons.moon;
      case 'after_prayer':
        return LucideIcons.checkCircle2;
      default:
        return LucideIcons.bookOpen;
    }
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
        final accentColor = isDark ? AppColors.darkAccent : AppColors.lightAccent;

        final isEn = widget.isEnglishMode;
        final title = isEn ? 'Hisn al-Muslim (English)' : l10n.cardHisnAr;
        final searchHint = isEn
            ? 'Search chapters or supplications...'
            : l10n.hisnSearchHint;

        return Directionality(
          textDirection: isEn ? TextDirection.ltr : TextDirection.rtl,
          child: Scaffold(
            appBar: AppBar(
              title: Text(
                title,
                style: const TextStyle(fontWeight: FontWeight.w700),
              ),
              actions: [
                IconButton(
                  tooltip: isEn ? 'Favorites' : l10n.hisnFavoritesTitle,
                  onPressed: _openFavorites,
                  icon: const Icon(LucideIcons.bookmark, size: 19),
                ),
              ],
            ),
            body: _loading
                ? const Center(child: CircularProgressIndicator())
                : _hasError
                    ? Center(
                        child: OutlinedButton.icon(
                          onPressed: _loadData,
                          icon: const Icon(LucideIcons.refreshCw, size: 16),
                          label: Text(l10n.retry),
                        ),
                      )
                    : Column(
                        children: [
                          Padding(
                            padding: const EdgeInsets.fromLTRB(16, 6, 16, 10),
                            child: TextField(
                              controller: _searchCtrl,
                              onChanged: _onSearchChanged,
                              decoration: InputDecoration(
                                hintText: searchHint,
                                prefixIcon:
                                    const Icon(LucideIcons.search, size: 18),
                                suffixIcon: _query.isNotEmpty
                                    ? IconButton(
                                        icon: const Icon(LucideIcons.x, size: 18),
                                        onPressed: () {
                                          _searchCtrl.clear();
                                          _onSearchChanged('');
                                        },
                                      )
                                    : null,
                              ),
                            ),
                          ),
                          Expanded(
                            child: _query.trim().isNotEmpty &&
                                    _searchResult != null
                                ? _buildSearchResults(
                                    theme,
                                    borderColor,
                                    secondaryText,
                                    softPrimary,
                                    isEn,
                                    l10n,
                                  )
                                : _buildMainDirectory(
                                    theme,
                                    borderColor,
                                    secondaryText,
                                    softPrimary,
                                    accentColor,
                                    isEn,
                                    l10n,
                                  ),
                          ),
                        ],
                      ),
          ),
        );
      },
    );
  }

  Widget _buildMainDirectory(
    ThemeData theme,
    Color borderColor,
    Color secondaryText,
    Color softPrimary,
    Color accentColor,
    bool isEn,
    dynamic l10n,
  ) {
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 28),
      children: [
        Text(
          isEn ? 'Essential Daily Adhkar' : l10n.hisnFeaturedLabel,
          style: theme.textTheme.labelLarge?.copyWith(
            color: secondaryText,
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: 10),
        GridView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: 2,
            mainAxisSpacing: 10,
            crossAxisSpacing: 10,
            childAspectRatio: 1.75,
          ),
          itemCount: _featured.length,
          itemBuilder: (context, idx) {
            final g = _featured[idx];
            return Material(
              color: theme.colorScheme.surface,
              borderRadius: BorderRadius.circular(14),
              child: InkWell(
                borderRadius: BorderRadius.circular(14),
                onTap: () => _openGroup(g),
                child: Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(
                      color: theme.colorScheme.primary.withValues(alpha: 0.28),
                    ),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Container(
                            width: 32,
                            height: 32,
                            decoration: BoxDecoration(
                              color: softPrimary,
                              borderRadius: BorderRadius.circular(9),
                            ),
                            child: Icon(
                              _iconForFeatured(g.featuredKey),
                              size: 17,
                              color: theme.colorScheme.primary,
                            ),
                          ),
                          Text(
                            '${g.duasCount}',
                            style: theme.textTheme.labelMedium?.copyWith(
                              color: accentColor,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ],
                      ),
                      Text(
                        isEn ? g.enTitle : g.arTitle,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.labelLarge?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            );
          },
        ),
        const SizedBox(height: 18),
        Text(
          isEn
              ? 'All Chapters (${_chapters.length})'
              : '${l10n.hisnAllChaptersLabel} (${_chapters.length})',
          style: theme.textTheme.labelLarge?.copyWith(
            color: secondaryText,
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: 10),
        for (final g in _chapters) ...[
          _ChapterTile(
            group: g,
            isEn: isEn,
            borderColor: borderColor,
            secondaryText: secondaryText,
            softPrimary: softPrimary,
            onTap: () => _openGroup(g),
          ),
          const SizedBox(height: 8),
        ],
      ],
    );
  }

  Widget _buildSearchResults(
    ThemeData theme,
    Color borderColor,
    Color secondaryText,
    Color softPrimary,
    bool isEn,
    dynamic l10n,
  ) {
    final res = _searchResult!;
    if (res.matchingGroups.isEmpty && res.matchingDuas.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Text(
            isEn ? 'No matching chapters or supplications.' : l10n.hisnEmptySearch,
            style: theme.textTheme.bodyMedium?.copyWith(color: secondaryText),
            textAlign: TextAlign.center,
          ),
        ),
      );
    }

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 28),
      children: [
        if (res.matchingGroups.isNotEmpty) ...[
          Text(
            isEn
                ? 'Matching Chapters (${res.matchingGroups.length})'
                : '${l10n.hisnMatchingChapters} (${res.matchingGroups.length})',
            style: theme.textTheme.labelLarge?.copyWith(
              color: secondaryText,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 8),
          for (final g in res.matchingGroups) ...[
            _ChapterTile(
              group: g,
              isEn: isEn,
              borderColor: borderColor,
              secondaryText: secondaryText,
              softPrimary: softPrimary,
              onTap: () => _openGroup(g),
            ),
            const SizedBox(height: 8),
          ],
          const SizedBox(height: 10),
        ],
        if (res.matchingDuas.isNotEmpty) ...[
          Text(
            isEn
                ? 'Matching Supplications (${res.matchingDuas.length})'
                : '${l10n.hisnMatchingDuas} (${res.matchingDuas.length})',
            style: theme.textTheme.labelLarge?.copyWith(
              color: secondaryText,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 8),
          for (final d in res.matchingDuas) ...[
            Material(
              color: theme.colorScheme.surface,
              borderRadius: BorderRadius.circular(14),
              child: InkWell(
                borderRadius: BorderRadius.circular(14),
                onTap: () {
                  final group = _chapters.firstWhere(
                    (c) => c.id == d.groupId,
                    orElse: () => HisnGroup(
                      id: d.groupId,
                      arTitle: d.groupTitleAr ?? '',
                      enTitle: d.groupTitleEn ?? '',
                      isFeatured: false,
                    ),
                  );
                  _openGroup(group);
                },
                child: Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: borderColor),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        isEn
                            ? (d.groupTitleEn ?? '')
                            : (d.groupTitleAr ?? ''),
                        style: theme.textTheme.labelMedium?.copyWith(
                          color: theme.colorScheme.primary,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        isEn ? d.enTranslation : d.arDua,
                        maxLines: 3,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.bodyMedium?.copyWith(
                          height: 1.55,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            const SizedBox(height: 8),
          ],
        ],
      ],
    );
  }
}

class _ChapterTile extends StatelessWidget {
  final HisnGroup group;
  final bool isEn;
  final Color borderColor;
  final Color secondaryText;
  final Color softPrimary;
  final VoidCallback onTap;

  const _ChapterTile({
    required this.group,
    required this.isEn,
    required this.borderColor,
    required this.secondaryText,
    required this.softPrimary,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Material(
      color: theme.colorScheme.surface,
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: borderColor, width: 1),
          ),
          child: Row(
            children: [
              Container(
                width: 38,
                height: 38,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: softPrimary,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text(
                  '${group.id <= 132 ? group.id : ''}',
                  style: theme.textTheme.titleSmall?.copyWith(
                    color: theme.colorScheme.primary,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  isEn ? group.enTitle : group.arTitle,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    fontWeight: FontWeight.w600,
                    height: 1.4,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Text(
                '${group.duasCount}',
                style: theme.textTheme.labelMedium?.copyWith(
                  color: secondaryText,
                ),
              ),
              const SizedBox(width: 4),
              Icon(
                isEn ? LucideIcons.chevronRight : LucideIcons.chevronLeft,
                size: 18,
                color: secondaryText,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
