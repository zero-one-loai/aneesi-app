import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import '../../app/app_controller.dart';
import '../../core/constants/app_identity.dart';
import '../../core/models/audio_models.dart';
import '../../core/services/quran_audio_controller.dart';
import 'audio_player_screen.dart';
import 'mini_player_bar.dart';

class ReciterSurahsScreen extends StatefulWidget {
  final AppController controller;
  final ReciterInfo reciter;

  const ReciterSurahsScreen({
    super.key,
    required this.controller,
    required this.reciter,
  });

  @override
  State<ReciterSurahsScreen> createState() => _ReciterSurahsScreenState();
}

class _ReciterSurahsScreenState extends State<ReciterSurahsScreen> {
  final TextEditingController _searchCtrl = TextEditingController();
  String _query = '';
  bool _selectionMode = false;
  final Set<int> _selectedIds = {};

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  String _normalizeArabic(String input) {
    return input
        .replaceAll(RegExp(r'[\u064B-\u065F\u0670\u06D6-\u06ED]'), '')
        .replaceAll('أ', 'ا')
        .replaceAll('إ', 'ا')
        .replaceAll('آ', 'ا')
        .replaceAll('ة', 'ه')
        .replaceAll('ى', 'ي')
        .trim()
        .toLowerCase();
  }

  List<ReciterSurah> get _filteredSurahs {
    if (_query.trim().isEmpty) return widget.reciter.surahs;
    final qRaw = _query.trim().toLowerCase();
    final qNorm = _normalizeArabic(_query);
    return widget.reciter.surahs.where((s) {
      return s.surahId.toString() == qRaw ||
          _normalizeArabic(s.nameAr).contains(qNorm) ||
          s.nameEn.toLowerCase().contains(qRaw);
    }).toList();
  }

  String _fmtDuration(int secs) {
    final m = (secs ~/ 60).toString().padLeft(2, '0');
    final s = (secs % 60).toString().padLeft(2, '0');
    return '$m:$s';
  }

  void _toggleSelection(int surahId) {
    setState(() {
      if (_selectedIds.contains(surahId)) {
        _selectedIds.remove(surahId);
        if (_selectedIds.isEmpty) _selectionMode = false;
      } else {
        _selectedIds.add(surahId);
      }
    });
  }

  Future<void> _playSelectedOnly() async {
    final list = widget.reciter.surahs
        .where((s) => _selectedIds.contains(s.surahId))
        .toList();
    if (list.isEmpty) return;
    setState(() {
      _selectionMode = false;
      _selectedIds.clear();
    });
    await QuranAudioController.instance.playQueue(
      reciter: widget.reciter,
      surahs: list,
      startIndex: 0,
      playlistName: widget.controller.l10n.selectedSurahsLabel,
    );
    if (mounted) {
      Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (_) => AudioPlayerScreen(controller: widget.controller),
        ),
      );
    }
  }

  Future<void> _saveAsFavoritePlaylist() async {
    if (_selectedIds.isEmpty) return;
    final l10n = widget.controller.l10n;
    final nameCtrl = TextEditingController();

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(l10n.namePlaylistTitle),
        content: TextField(
          controller: nameCtrl,
          autofocus: true,
          decoration: InputDecoration(hintText: l10n.namePlaylistHint),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: Text(l10n.close),
          ),
          FilledButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            child: Text(l10n.saveLabel),
          ),
        ],
      ),
    );

    if (confirmed == true && nameCtrl.text.trim().isNotEmpty) {
      await widget.controller.createAudioPlaylist(
        reciterId: widget.reciter.id,
        name: nameCtrl.text.trim(),
        surahIds: _selectedIds.toList(),
      );
      if (!mounted) return;
      setState(() {
        _selectionMode = false;
        _selectedIds.clear();
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(l10n.playlistSavedMsg),
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final audio = QuranAudioController.instance;
    return AnimatedBuilder(
      animation: Listenable.merge([widget.controller, audio]),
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

        final items = _filteredSurahs;

        return Scaffold(
          appBar: AppBar(
            title: Text(
              _selectionMode
                  ? '${_selectedIds.length} ${l10n.selectedCountSuffix}'
                  : (l10n.isArabic
                      ? widget.reciter.nameAr
                      : widget.reciter.nameEn),
              style: const TextStyle(fontWeight: FontWeight.w700),
            ),
            actions: [
              if (_selectionMode)
                IconButton(
                  tooltip: l10n.close,
                  onPressed: () {
                    setState(() {
                      _selectionMode = false;
                      _selectedIds.clear();
                    });
                  },
                  icon: const Icon(LucideIcons.x, size: 20),
                )
              else
                TextButton.icon(
                  onPressed: () {
                    setState(() {
                      _selectionMode = true;
                      _selectedIds.clear();
                    });
                  },
                  icon: const Icon(LucideIcons.listPlus, size: 18),
                  label: Text(l10n.addFavoritesBtn),
                ),
            ],
          ),
          body: Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 6, 16, 10),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    TextField(
                      controller: _searchCtrl,
                      onChanged: (v) => setState(() => _query = v),
                      decoration: InputDecoration(
                        hintText: l10n.searchSurahHint,
                        prefixIcon: const Icon(LucideIcons.search, size: 18),
                        suffixIcon: _query.isNotEmpty
                            ? IconButton(
                                icon: const Icon(LucideIcons.x, size: 18),
                                onPressed: () {
                                  _searchCtrl.clear();
                                  setState(() => _query = '');
                                },
                              )
                            : null,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      _selectionMode
                          ? l10n.selectSurahsInstruction
                          : l10n.longPressSelectTip,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: secondaryText,
                      ),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: ListView.separated(
                  padding: const EdgeInsets.fromLTRB(16, 2, 16, 20),
                  itemCount: items.length,
                  separatorBuilder: (_, __) => const SizedBox(height: 8),
                  itemBuilder: (context, idx) {
                    final s = items[idx];
                    final isCurrent =
                        audio.activeReciter?.id == widget.reciter.id &&
                            audio.currentSurah?.surahId == s.surahId;
                    final isChecked = _selectedIds.contains(s.surahId);

                    return Material(
                      color: isCurrent ? softPrimary : theme.colorScheme.surface,
                      borderRadius: BorderRadius.circular(14),
                      child: InkWell(
                        borderRadius: BorderRadius.circular(14),
                        onLongPress: () {
                          setState(() {
                            _selectionMode = true;
                            _selectedIds.add(s.surahId);
                          });
                        },
                        onTap: () async {
                          if (_selectionMode) {
                            _toggleSelection(s.surahId);
                            return;
                          }
                          final startIdx = widget.reciter.surahs.indexWhere(
                            (e) => e.surahId == s.surahId,
                          );
                          await audio.playQueue(
                            reciter: widget.reciter,
                            surahs: widget.reciter.surahs,
                            startIndex: startIdx >= 0 ? startIdx : 0,
                          );
                          if (context.mounted) {
                            Navigator.of(context).push(
                              MaterialPageRoute<void>(
                                builder: (_) => AudioPlayerScreen(
                                  controller: widget.controller,
                                ),
                              ),
                            );
                          }
                        },
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 12,
                          ),
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(
                              color: isChecked || isCurrent
                                  ? theme.colorScheme.primary
                                  : borderColor,
                              width: isChecked || isCurrent ? 1.3 : 1,
                            ),
                          ),
                          child: Row(
                            children: [
                              if (_selectionMode)
                                Checkbox(
                                  value: isChecked,
                                  onChanged: (_) => _toggleSelection(s.surahId),
                                )
                              else
                                Container(
                                  width: 38,
                                  height: 38,
                                  alignment: Alignment.center,
                                  decoration: BoxDecoration(
                                    color: isCurrent
                                        ? theme.colorScheme.primary
                                        : softPrimary,
                                    borderRadius: BorderRadius.circular(10),
                                  ),
                                  child: Text(
                                    '${s.surahId}',
                                    style: theme.textTheme.titleSmall?.copyWith(
                                      color: isCurrent
                                          ? Colors.white
                                          : theme.colorScheme.primary,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      '${s.nameAr}  •  ${s.nameEn}',
                                      style: theme.textTheme.titleSmall
                                          ?.copyWith(
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                    const SizedBox(height: 2),
                                    Text(
                                      '${s.versesCount} ${l10n.ayahsCountLabel}  •  ${_fmtDuration(s.durationSec)}',
                                      style: theme.textTheme.bodySmall
                                          ?.copyWith(color: secondaryText),
                                    ),
                                  ],
                                ),
                              ),
                              if (!_selectionMode)
                                Icon(
                                  isCurrent && audio.isPlaying
                                      ? LucideIcons.volume2
                                      : LucideIcons.playCircle,
                                  size: 21,
                                  color: theme.colorScheme.primary,
                                ),
                            ],
                          ),
                        ),
                      ),
                    );
                  },
                ),
              ),
              if (_selectionMode && _selectedIds.isNotEmpty)
                SafeArea(
                  top: false,
                  child: Container(
                    padding: const EdgeInsets.fromLTRB(16, 10, 16, 14),
                    decoration: BoxDecoration(
                      color: theme.colorScheme.surface,
                      border: Border(top: BorderSide(color: borderColor)),
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: FilledButton.icon(
                            onPressed: _playSelectedOnly,
                            icon: const Icon(LucideIcons.play, size: 17),
                            label: Text(l10n.playSelectedOnlyBtn),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: OutlinedButton.icon(
                            onPressed: _saveAsFavoritePlaylist,
                            icon: const Icon(LucideIcons.bookmarkPlus, size: 17),
                            label: Text(l10n.savePlaylistBtn),
                          ),
                        ),
                      ],
                    ),
                  ),
                )
              else
                MiniPlayerBar(controller: widget.controller),
            ],
          ),
        );
      },
    );
  }
}
