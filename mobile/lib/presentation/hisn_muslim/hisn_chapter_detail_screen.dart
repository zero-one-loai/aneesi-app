import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import '../../app/app_controller.dart';
import '../../core/constants/app_identity.dart';
import '../../core/database/hisn_database_service.dart';
import '../../core/models/hisn_models.dart';

class HisnChapterDetailScreen extends StatefulWidget {
  final AppController controller;
  final HisnGroup? group;
  final bool showFavoritesOnly;
  final bool isEnglishMode;

  const HisnChapterDetailScreen({
    super.key,
    required this.controller,
    this.group,
    this.showFavoritesOnly = false,
    required this.isEnglishMode,
  });

  @override
  State<HisnChapterDetailScreen> createState() =>
      _HisnChapterDetailScreenState();
}

class _HisnChapterDetailScreenState extends State<HisnChapterDetailScreen> {
  final HisnDatabaseService _db = HisnDatabaseService.instance;
  List<HisnDua> _duas = [];
  bool _loading = true;
  bool _hasError = false;
  double _fontSize = 19.0;
  bool _showArabicInEnglish = false;

  // Per-dua current tap progress
  final Map<int, int> _progress = {};

  @override
  void initState() {
    super.initState();
    _loadDuas();
  }

  Future<void> _loadDuas() async {
    setState(() {
      _loading = true;
      _hasError = false;
    });
    try {
      final list = widget.showFavoritesOnly
          ? await _db.getDuasByIds(widget.controller.favoriteDuaIds)
          : await _db.getDuasByGroup(widget.group!.id);
      if (!mounted) return;
      setState(() {
        _duas = list;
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

  void _incrementCounter(HisnDua dua) {
    final current = _progress[dua.id] ?? 0;
    if (current >= dua.repeatCount) return;
    HapticFeedback.lightImpact();
    setState(() {
      _progress[dua.id] = current + 1;
    });
  }

  void _resetCounter(HisnDua dua) {
    setState(() {
      _progress[dua.id] = 0;
    });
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

        final screenTitle = widget.showFavoritesOnly
            ? (widget.isEnglishMode ? 'Favorite Supplications' : l10n.hisnFavoritesTitle)
            : (widget.isEnglishMode
                ? widget.group!.enTitle
                : widget.group!.arTitle);

        return Directionality(
          textDirection:
              widget.isEnglishMode ? TextDirection.ltr : TextDirection.rtl,
          child: Scaffold(
            appBar: AppBar(
              title: Text(
                screenTitle,
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                ),
              ),
              actions: [
                if (widget.isEnglishMode)
                  IconButton(
                    tooltip: _showArabicInEnglish
                        ? 'Hide Arabic text'
                        : 'Show Arabic text',
                    onPressed: () {
                      setState(() {
                        _showArabicInEnglish = !_showArabicInEnglish;
                      });
                    },
                    icon: Icon(
                      _showArabicInEnglish
                          ? LucideIcons.languages
                          : LucideIcons.bookOpen,
                      size: 19,
                    ),
                  ),
                IconButton(
                  tooltip: l10n.fontSizeLabel,
                  onPressed: () {
                    setState(() {
                      _fontSize = _fontSize >= 25 ? 17.0 : _fontSize + 2.0;
                    });
                  },
                  icon: const Icon(LucideIcons.type, size: 19),
                ),
              ],
            ),
            body: _loading
                ? const Center(child: CircularProgressIndicator())
                : _hasError
                    ? Center(
                        child: OutlinedButton.icon(
                          onPressed: _loadDuas,
                          icon: const Icon(LucideIcons.refreshCw, size: 16),
                          label: Text(l10n.retry),
                        ),
                      )
                    : _duas.isEmpty
                        ? Center(
                            child: Padding(
                              padding: const EdgeInsets.all(24),
                              child: Text(
                                widget.isEnglishMode
                                    ? 'No favorite supplications saved yet.'
                                    : l10n.hisnEmptyFavorites,
                                style: theme.textTheme.bodyMedium?.copyWith(
                                  color: secondaryText,
                                ),
                                textAlign: TextAlign.center,
                              ),
                            ),
                          )
                        : ListView.separated(
                            padding: const EdgeInsets.fromLTRB(16, 10, 16, 28),
                            itemCount: _duas.length,
                            separatorBuilder: (_, __) =>
                                const SizedBox(height: 12),
                            itemBuilder: (context, idx) {
                              final dua = _duas[idx];
                              final countDone = _progress[dua.id] ?? 0;
                              final completed = countDone >= dua.repeatCount;
                              final isFav = widget.controller.favoriteDuaIds
                                  .contains(dua.id);

                              final mainText = widget.isEnglishMode
                                  ? dua.enTranslation
                                  : dua.arDua;
                              final refText = widget.isEnglishMode
                                  ? dua.enReference
                                  : dua.arReference;
                              final groupSub = widget.isEnglishMode
                                  ? dua.groupTitleEn
                                  : dua.groupTitleAr;

                              return Container(
                                padding: const EdgeInsets.all(16),
                                decoration: BoxDecoration(
                                  color: theme.colorScheme.surface,
                                  borderRadius: BorderRadius.circular(14),
                                  border: Border.all(
                                    color: completed
                                        ? AppColors.success
                                            .withValues(alpha: 0.45)
                                        : borderColor,
                                    width: completed ? 1.3 : 1,
                                  ),
                                ),
                                child: Column(
                                  crossAxisAlignment:
                                      CrossAxisAlignment.stretch,
                                  children: [
                                    if (widget.showFavoritesOnly &&
                                        groupSub != null &&
                                        groupSub.isNotEmpty) ...[
                                      Text(
                                        groupSub,
                                        style: theme.textTheme.labelMedium
                                            ?.copyWith(
                                          color: theme.colorScheme.primary,
                                          fontWeight: FontWeight.w700,
                                        ),
                                      ),
                                      const SizedBox(height: 8),
                                    ],
                                    SelectableText(
                                      mainText,
                                      style: TextStyle(
                                        fontSize: _fontSize,
                                        height: 1.85,
                                        fontWeight: FontWeight.w500,
                                      ),
                                    ),
                                    if (widget.isEnglishMode &&
                                        _showArabicInEnglish) ...[
                                      const SizedBox(height: 10),
                                      Container(
                                        padding: const EdgeInsets.all(10),
                                        decoration: BoxDecoration(
                                          color: isDark
                                              ? AppColors.darkSurfaceMuted
                                              : AppColors.lightSurfaceMuted,
                                          borderRadius:
                                              BorderRadius.circular(10),
                                        ),
                                        child: Text(
                                          dua.arDua,
                                          textDirection: TextDirection.rtl,
                                          style: const TextStyle(
                                            fontSize: 16,
                                            height: 1.75,
                                          ),
                                        ),
                                      ),
                                    ],
                                    if (refText.isNotEmpty) ...[
                                      const SizedBox(height: 10),
                                      Text(
                                        refText,
                                        style: theme.textTheme.bodySmall
                                            ?.copyWith(
                                          color: secondaryText,
                                          height: 1.5,
                                        ),
                                      ),
                                    ],
                                    const SizedBox(height: 14),
                                    Divider(color: borderColor, height: 1),
                                    const SizedBox(height: 10),
                                    Row(
                                      children: [
                                        // Interactive Repetition Counter
                                        Expanded(
                                          child: InkWell(
                                            borderRadius:
                                                BorderRadius.circular(10),
                                            onTap: () =>
                                                _incrementCounter(dua),
                                            child: Container(
                                              padding:
                                                  const EdgeInsets.symmetric(
                                                horizontal: 12,
                                                vertical: 9,
                                              ),
                                              decoration: BoxDecoration(
                                                color: completed
                                                    ? AppColors.success
                                                        .withValues(alpha: 0.14)
                                                    : softPrimary,
                                                borderRadius:
                                                    BorderRadius.circular(10),
                                              ),
                                              child: Row(
                                                mainAxisAlignment:
                                                    MainAxisAlignment.center,
                                                children: [
                                                  Icon(
                                                    completed
                                                        ? LucideIcons
                                                            .checkCircle2
                                                        : LucideIcons
                                                            .plusCircle,
                                                    size: 17,
                                                    color: completed
                                                        ? AppColors.success
                                                        : theme.colorScheme
                                                            .primary,
                                                  ),
                                                  const SizedBox(width: 8),
                                                  Text(
                                                    '$countDone / ${dua.repeatCount}',
                                                    style: theme
                                                        .textTheme.labelLarge
                                                        ?.copyWith(
                                                      fontWeight:
                                                          FontWeight.w700,
                                                      color: completed
                                                          ? AppColors.success
                                                          : theme.colorScheme
                                                              .primary,
                                                    ),
                                                  ),
                                                ],
                                              ),
                                            ),
                                          ),
                                        ),
                                        const SizedBox(width: 8),
                                        if (countDone > 0)
                                          IconButton(
                                            tooltip: widget.isEnglishMode
                                                ? 'Reset'
                                                : 'إعادة العد',
                                            onPressed: () => _resetCounter(dua),
                                            icon: Icon(
                                              LucideIcons.rotateCcw,
                                              size: 18,
                                              color: secondaryText,
                                            ),
                                          ),
                                        IconButton(
                                          tooltip: widget.isEnglishMode
                                              ? 'Copy'
                                              : 'نسخ',
                                          onPressed: () async {
                                            await Clipboard.setData(
                                              ClipboardData(text: mainText),
                                            );
                                            if (context.mounted) {
                                              ScaffoldMessenger.of(context)
                                                  .showSnackBar(
                                                SnackBar(
                                                  content: Text(
                                                    widget.isEnglishMode
                                                        ? 'Copied to clipboard'
                                                        : l10n.copiedSuccess,
                                                  ),
                                                  behavior:
                                                      SnackBarBehavior.floating,
                                                ),
                                              );
                                            }
                                          },
                                          icon: Icon(
                                            LucideIcons.copy,
                                            size: 18,
                                            color: secondaryText,
                                          ),
                                        ),
                                        IconButton(
                                          tooltip: widget.isEnglishMode
                                              ? 'Favorite'
                                              : 'المفضلة',
                                          onPressed: () async {
                                            await widget.controller
                                                .toggleFavoriteDua(dua.id);
                                            if (widget.showFavoritesOnly) {
                                              await _loadDuas();
                                            }
                                          },
                                          icon: Icon(
                                            isFav
                                                ? LucideIcons.checkCircle2
                                                : LucideIcons.bookmark,
                                            size: 18,
                                            color: isFav
                                                ? accentColor
                                                : secondaryText,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ],
                                ),
                              );
                            },
                          ),
          ),
        );
      },
    );
  }
}
