import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import '../../app/app_controller.dart';
import '../../core/constants/app_identity.dart';
import '../../core/services/quran_audio_controller.dart';
import 'audio_player_screen.dart';

class MiniPlayerBar extends StatelessWidget {
  final AppController controller;

  const MiniPlayerBar({super.key, required this.controller});

  @override
  Widget build(BuildContext context) {
    final audio = QuranAudioController.instance;
    return AnimatedBuilder(
      animation: Listenable.merge([controller, audio]),
      builder: (context, _) {
        final surah = audio.currentSurah;
        final reciter = audio.activeReciter;
        if (surah == null || reciter == null) {
          return const SizedBox.shrink();
        }

        final l10n = controller.l10n;
        final theme = Theme.of(context);
        final isDark = theme.brightness == Brightness.dark;
        final secondaryText = isDark
            ? AppColors.darkTextSecondary
            : AppColors.lightTextSecondary;

        return SafeArea(
          top: false,
          child: Container(
            margin: const EdgeInsets.fromLTRB(12, 0, 12, 10),
            decoration: BoxDecoration(
              color: theme.colorScheme.surface,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(
                color: theme.colorScheme.primary.withValues(alpha: 0.35),
                width: 1.2,
              ),
            ),
            child: InkWell(
              borderRadius: BorderRadius.circular(14),
              onTap: () {
                Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => AudioPlayerScreen(controller: controller),
                  ),
                );
              },
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                child: Row(
                  children: [
                    ClipRRect(
                      borderRadius: BorderRadius.circular(10),
                      child: Image.asset(
                        reciter.imageAsset,
                        width: 42,
                        height: 42,
                        fit: BoxFit.cover,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            '${surah.nameAr} • ${surah.nameEn}',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: theme.textTheme.titleSmall?.copyWith(
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            l10n.isArabic ? reciter.nameAr : reciter.nameEn,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: secondaryText,
                            ),
                          ),
                        ],
                      ),
                    ),
                    if (audio.hasSleepTimer)
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 4),
                        child: Icon(
                          LucideIcons.timer,
                          size: 16,
                          color: theme.colorScheme.primary,
                        ),
                      ),
                    IconButton(
                      onPressed: audio.togglePlayPause,
                      visualDensity: VisualDensity.compact,
                      constraints: const BoxConstraints(
                        minWidth: 36,
                        minHeight: 36,
                      ),
                      padding: EdgeInsets.zero,
                      icon: Icon(
                        audio.isPlaying ? LucideIcons.pause : LucideIcons.play,
                        size: 20,
                        color: theme.colorScheme.primary,
                      ),
                    ),
                    IconButton(
                      onPressed: audio.skipNext,
                      visualDensity: VisualDensity.compact,
                      constraints: const BoxConstraints(
                        minWidth: 36,
                        minHeight: 36,
                      ),
                      padding: EdgeInsets.zero,
                      icon: Icon(
                        l10n.isRtl
                            ? LucideIcons.skipBack
                            : LucideIcons.skipForward,
                        size: 18,
                      ),
                    ),
                    IconButton(
                      tooltip: l10n.close,
                      onPressed: audio.stopAndClose,
                      visualDensity: VisualDensity.compact,
                      constraints: const BoxConstraints(
                        minWidth: 36,
                        minHeight: 36,
                      ),
                      padding: EdgeInsets.zero,
                      icon: Icon(
                        LucideIcons.x,
                        size: 18,
                        color: secondaryText,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}
