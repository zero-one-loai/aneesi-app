import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import '../../app/app_controller.dart';
import '../../core/constants/app_identity.dart';
import '../../core/models/audio_models.dart';
import '../../core/services/quran_audio_controller.dart';
import 'audio_player_screen.dart';
import 'mini_player_bar.dart';
import 'reciter_surahs_screen.dart';

class RecitersScreen extends StatelessWidget {
  final AppController controller;

  const RecitersScreen({super.key, required this.controller});

  Future<void> _playPlaylist(
    BuildContext context,
    CustomAudioPlaylist playlist,
    List<ReciterInfo> reciters,
  ) async {
    final reciter = reciters.firstWhere(
      (r) => r.id == playlist.reciterId,
      orElse: () => reciters.first,
    );
    final surahs = reciter.surahs
        .where((s) => playlist.surahIds.contains(s.surahId))
        .toList();
    if (surahs.isEmpty) return;

    await QuranAudioController.instance.playQueue(
      reciter: reciter,
      surahs: surahs,
      startIndex: 0,
      playlistName: playlist.name,
    );
    if (context.mounted) {
      Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (_) => AudioPlayerScreen(controller: controller),
        ),
      );
    }
  }

  Future<void> _resumeLastSession(
    BuildContext context,
    LastAudioSession session,
    List<ReciterInfo> reciters,
  ) async {
    final reciter = reciters.firstWhere(
      (r) => r.id == session.reciterId,
      orElse: () => reciters.first,
    );
    final idx = reciter.surahs.indexWhere((s) => s.surahId == session.surahId);
    await QuranAudioController.instance.playQueue(
      reciter: reciter,
      surahs: reciter.surahs,
      startIndex: idx >= 0 ? idx : 0,
      initialPosition: Duration(milliseconds: session.positionMs),
    );
    if (context.mounted) {
      Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (_) => AudioPlayerScreen(controller: controller),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final audio = QuranAudioController.instance;
    return AnimatedBuilder(
      animation: Listenable.merge([controller, audio]),
      builder: (context, _) {
        final l10n = controller.l10n;
        final theme = Theme.of(context);
        final isDark = theme.brightness == Brightness.dark;
        final borderColor = isDark ? AppColors.darkBorder : AppColors.lightBorder;
        final secondaryText = isDark
            ? AppColors.darkTextSecondary
            : AppColors.lightTextSecondary;
        final softPrimary =
            isDark ? AppColors.darkPrimarySoft : AppColors.lightPrimarySoft;

        final reciters = audio.reciters;
        final playlists = controller.customPlaylists;
        final lastSession = controller.lastAudioSession;

        return Scaffold(
          appBar: AppBar(
            title: Text(
              l10n.cardOfflineQuran,
              style: const TextStyle(fontWeight: FontWeight.w700),
            ),
          ),
          body: Column(
            children: [
              Expanded(
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
                  children: [
                    if (lastSession != null && reciters.isNotEmpty) ...[
                      Builder(
                        builder: (ctx) {
                          final rec = reciters.firstWhere(
                            (r) => r.id == lastSession.reciterId,
                            orElse: () => reciters.first,
                          );
                          final s = rec.surahs.firstWhere(
                            (e) => e.surahId == lastSession.surahId,
                            orElse: () => rec.surahs.first,
                          );
                          return InkWell(
                            borderRadius: BorderRadius.circular(14),
                            onTap: () => _resumeLastSession(
                              context,
                              lastSession,
                              reciters,
                            ),
                            child: Container(
                              padding: const EdgeInsets.all(14),
                              decoration: BoxDecoration(
                                color: softPrimary,
                                borderRadius: BorderRadius.circular(14),
                                border: Border.all(
                                  color: theme.colorScheme.primary
                                      .withValues(alpha: 0.25),
                                ),
                              ),
                              child: Row(
                                children: [
                                  Icon(
                                    LucideIcons.playCircle,
                                    size: 22,
                                    color: theme.colorScheme.primary,
                                  ),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          l10n.resumeListeningTitle,
                                          style: theme.textTheme.labelMedium
                                              ?.copyWith(
                                            color: theme.colorScheme.primary,
                                            fontWeight: FontWeight.w700,
                                          ),
                                        ),
                                        const SizedBox(height: 2),
                                        Text(
                                          '${s.nameAr} • ${l10n.isArabic ? rec.nameAr : rec.nameEn}',
                                          style: theme.textTheme.bodyMedium
                                              ?.copyWith(
                                            fontWeight: FontWeight.w600,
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
                                    color: theme.colorScheme.primary,
                                  ),
                                ],
                              ),
                            ),
                          );
                        },
                      ),
                      const SizedBox(height: 18),
                    ],

                    Text(
                      l10n.recitersSectionTitle,
                      style: theme.textTheme.labelLarge?.copyWith(
                        color: secondaryText,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 10),
                    for (final reciter in reciters) ...[
                      Material(
                        color: theme.colorScheme.surface,
                        borderRadius: BorderRadius.circular(14),
                        child: InkWell(
                          borderRadius: BorderRadius.circular(14),
                          onTap: () {
                            Navigator.of(context).push(
                              MaterialPageRoute<void>(
                                builder: (_) => ReciterSurahsScreen(
                                  controller: controller,
                                  reciter: reciter,
                                ),
                              ),
                            );
                          },
                          child: Container(
                            padding: const EdgeInsets.all(14),
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(14),
                              border: Border.all(color: borderColor, width: 1),
                            ),
                            child: Row(
                              children: [
                                ClipRRect(
                                  borderRadius: BorderRadius.circular(14),
                                  child: Image.asset(
                                    reciter.imageAsset,
                                    width: 66,
                                    height: 66,
                                    fit: BoxFit.cover,
                                  ),
                                ),
                                const SizedBox(width: 14),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        l10n.isArabic
                                            ? reciter.nameAr
                                            : reciter.nameEn,
                                        style: theme.textTheme.titleMedium
                                            ?.copyWith(
                                          fontWeight: FontWeight.w700,
                                        ),
                                      ),
                                      const SizedBox(height: 3),
                                      Text(
                                        l10n.isArabic
                                            ? reciter.riwayaAr
                                            : reciter.riwayaEn,
                                        style: theme.textTheme.bodySmall
                                            ?.copyWith(color: secondaryText),
                                      ),
                                      const SizedBox(height: 4),
                                      Text(
                                        '${reciter.surahsCount} ${l10n.surahsAvailableSuffix}  •  100% Offline',
                                        style: theme.textTheme.labelMedium
                                            ?.copyWith(
                                          color: theme.colorScheme.primary,
                                          fontWeight: FontWeight.w600,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                Icon(
                                  l10n.isRtl
                                      ? LucideIcons.chevronLeft
                                      : LucideIcons.chevronRight,
                                  size: 19,
                                  color: secondaryText,
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 10),
                    ],
                    const SizedBox(height: 12),

                    // Custom Favorite Playlists Section
                    Text(
                      l10n.favoritePlaylistsTitle,
                      style: theme.textTheme.labelLarge?.copyWith(
                        color: secondaryText,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 10),
                    if (playlists.isEmpty)
                      Container(
                        padding: const EdgeInsets.all(18),
                        decoration: BoxDecoration(
                          color: theme.colorScheme.surface,
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(color: borderColor),
                        ),
                        child: Text(
                          l10n.emptyPlaylistsHint,
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: secondaryText,
                            height: 1.55,
                          ),
                        ),
                      )
                    else
                      for (final pl in playlists) ...[
                        Material(
                          color: theme.colorScheme.surface,
                          borderRadius: BorderRadius.circular(14),
                          child: InkWell(
                            borderRadius: BorderRadius.circular(14),
                            onTap: () =>
                                _playPlaylist(context, pl, reciters),
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 14,
                                vertical: 12,
                              ),
                              decoration: BoxDecoration(
                                borderRadius: BorderRadius.circular(14),
                                border: Border.all(color: borderColor),
                              ),
                              child: Row(
                                children: [
                                  Container(
                                    width: 42,
                                    height: 42,
                                    decoration: BoxDecoration(
                                      color: softPrimary,
                                      borderRadius: BorderRadius.circular(11),
                                    ),
                                    child: Icon(
                                      LucideIcons.listMusic,
                                      size: 20,
                                      color: theme.colorScheme.primary,
                                    ),
                                  ),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          pl.name,
                                          style: theme.textTheme.titleSmall
                                              ?.copyWith(
                                            fontWeight: FontWeight.w700,
                                          ),
                                        ),
                                        const SizedBox(height: 2),
                                        Text(
                                          '${pl.surahIds.length} ${l10n.surahsAvailableSuffix}',
                                          style: theme.textTheme.bodySmall
                                              ?.copyWith(color: secondaryText),
                                        ),
                                      ],
                                    ),
                                  ),
                                  IconButton(
                                    onPressed: () =>
                                        controller.deleteAudioPlaylist(pl.id),
                                    icon: Icon(
                                      LucideIcons.trash2,
                                      size: 18,
                                      color: secondaryText,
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
                ),
              ),
              MiniPlayerBar(controller: controller),
            ],
          ),
        );
      },
    );
  }
}
