import 'package:flutter/material.dart';
import 'package:just_audio/just_audio.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import '../../app/app_controller.dart';
import '../../core/constants/app_identity.dart';
import '../../core/services/quran_audio_controller.dart';

class AudioPlayerScreen extends StatelessWidget {
  final AppController controller;

  const AudioPlayerScreen({super.key, required this.controller});

  String _formatDuration(Duration d) {
    final totalSecs = d.inSeconds.clamp(0, 86400);
    final hrs = totalSecs ~/ 3600;
    final mins = (totalSecs % 3600) ~/ 60;
    final secs = totalSecs % 60;
    if (hrs > 0) {
      return '$hrs:${mins.toString().padLeft(2, '0')}:${secs.toString().padLeft(2, '0')}';
    }
    return '${mins.toString().padLeft(2, '0')}:${secs.toString().padLeft(2, '0')}';
  }

  void _showSleepTimerSheet(BuildContext context) {
    final audio = QuranAudioController.instance;
    final l10n = controller.l10n;
    final options = [5, 10, 15, 30, 45, 60];

    showModalBottomSheet<void>(
      context: context,
      backgroundColor: Theme.of(context).colorScheme.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                l10n.sleepTimerTitle,
                style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
              ),
              const SizedBox(height: 14),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final mins in options)
                    ActionChip(
                      label: Text(l10n.isArabic ? '$mins دقيقة' : '$mins min'),
                      onPressed: () {
                        audio.startSleepTimer(Duration(minutes: mins));
                        Navigator.of(ctx).pop();
                      },
                    ),
                  ActionChip(
                    avatar: const Icon(LucideIcons.disc, size: 16),
                    label: Text(l10n.stopAfterSurahLabel),
                    onPressed: () {
                      audio.enableStopAfterCurrentSurah();
                      Navigator.of(ctx).pop();
                    },
                  ),
                ],
              ),
              if (audio.hasSleepTimer) ...[
                const SizedBox(height: 14),
                OutlinedButton.icon(
                  onPressed: () {
                    audio.cancelSleepTimer();
                    Navigator.of(ctx).pop();
                  },
                  icon: const Icon(LucideIcons.x, size: 16),
                  label: Text(l10n.cancelSleepTimerLabel),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  void _showSpeedSheet(BuildContext context) {
    final audio = QuranAudioController.instance;
    final l10n = controller.l10n;
    const speeds = [0.75, 1.0, 1.25, 1.5];

    showModalBottomSheet<void>(
      context: context,
      backgroundColor: Theme.of(context).colorScheme.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                l10n.playbackSpeedTitle,
                style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
              ),
              const SizedBox(height: 12),
              Wrap(
                spacing: 10,
                children: speeds.map((sp) {
                  final selected = (audio.speed - sp).abs() < 0.01;
                  return ChoiceChip(
                    label: Text('${sp}x'),
                    selected: selected,
                    onSelected: (_) {
                      audio.setSpeed(sp);
                      Navigator.of(ctx).pop();
                    },
                  );
                }).toList(),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _showQueueSheet(BuildContext context) {
    final audio = QuranAudioController.instance;
    final l10n = controller.l10n;

    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Theme.of(context).colorScheme.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => DraggableScrollableSheet(
        initialChildSize: 0.65,
        minChildSize: 0.4,
        maxChildSize: 0.9,
        expand: false,
        builder: (_, scrollCtrl) => Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 10),
              child: Row(
                children: [
                  const Icon(LucideIcons.listMusic, size: 19),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      '${l10n.upNextQueueTitle} (${audio.queue.length})',
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                    ),
                  ),
                ],
              ),
            ),
            Expanded(
              child: ListView.builder(
                controller: scrollCtrl,
                itemCount: audio.queue.length,
                itemBuilder: (_, idx) {
                  final s = audio.queue[idx];
                  final isCurrent = idx == audio.currentIndex;
                  return ListTile(
                    leading: CircleAvatar(
                      radius: 16,
                      backgroundColor: isCurrent
                          ? Theme.of(context).colorScheme.primary
                          : Theme.of(context).dividerColor,
                      child: Text(
                        '${s.surahId}',
                        style: TextStyle(
                          fontSize: 12,
                          color: isCurrent ? Colors.white : null,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    title: Text(
                      '${s.nameAr} • ${s.nameEn}',
                      style: TextStyle(
                        fontWeight:
                            isCurrent ? FontWeight.w700 : FontWeight.w500,
                        color: isCurrent
                            ? Theme.of(context).colorScheme.primary
                            : null,
                      ),
                    ),
                    trailing: Text(
                      _formatDuration(Duration(seconds: s.durationSec)),
                      style: const TextStyle(fontSize: 12),
                    ),
                    onTap: () {
                      audio.jumpToQueueIndex(idx);
                      Navigator.of(ctx).pop();
                    },
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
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

        final reciter = audio.activeReciter;
        final surah = audio.currentSurah;

        if (reciter == null || surah == null) {
          return Scaffold(
            appBar: AppBar(title: Text(l10n.cardOfflineQuran)),
            body: Center(child: Text(l10n.noAudioSelected)),
          );
        }

        final maxMs = audio.duration.inMilliseconds > 0
            ? audio.duration.inMilliseconds.toDouble()
            : (surah.durationSec * 1000).toDouble().clamp(1.0, 99999999.0);
        final currentMs =
            audio.position.inMilliseconds.toDouble().clamp(0.0, maxMs);

        IconData repeatIcon = LucideIcons.repeat;
        if (audio.loopMode == LoopMode.one) {
          repeatIcon = LucideIcons.repeat1;
        }

        return Scaffold(
          appBar: AppBar(
            title: Text(
              audio.activePlaylistName ??
                  (l10n.isArabic ? reciter.nameAr : reciter.nameEn),
              style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600),
            ),
            actions: [
              IconButton(
                tooltip: l10n.upNextQueueTitle,
                onPressed: () => _showQueueSheet(context),
                icon: const Icon(LucideIcons.listMusic, size: 20),
              ),
              IconButton(
                tooltip: l10n.close,
                onPressed: () async {
                  await audio.stopAndClose();
                  if (context.mounted) {
                    Navigator.of(context).maybePop();
                  }
                },
                icon: const Icon(LucideIcons.x, size: 20),
              ),
            ],
          ),
          body: SafeArea(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(22, 12, 22, 24),
              child: Column(
                children: [
                  const Spacer(),
                  // Reciter portrait frame
                  Container(
                    width: 210,
                    height: 210,
                    padding: const EdgeInsets.all(6),
                    decoration: BoxDecoration(
                      color: theme.colorScheme.surface,
                      borderRadius: BorderRadius.circular(28),
                      border: Border.all(color: borderColor, width: 1.2),
                    ),
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(22),
                      child: Image.asset(
                        reciter.imageAsset,
                        fit: BoxFit.cover,
                      ),
                    ),
                  ),
                  const SizedBox(height: 24),

                  // Surah Title
                  Text(
                    'سورة ${surah.nameAr}',
                    style: theme.textTheme.headlineSmall?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 4),
                  Text(
                    '${surah.nameEn}  •  ${l10n.isArabic ? reciter.nameAr : reciter.nameEn}',
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: secondaryText,
                    ),
                    textAlign: TextAlign.center,
                  ),

                  // Active Sleep Timer Badge
                  if (audio.hasSleepTimer) ...[
                    const SizedBox(height: 12),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 6,
                      ),
                      decoration: BoxDecoration(
                        color: softPrimary,
                        borderRadius: BorderRadius.circular(18),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            LucideIcons.timer,
                            size: 15,
                            color: theme.colorScheme.primary,
                          ),
                          const SizedBox(width: 6),
                          Text(
                            audio.stopAfterCurrentSurah
                                ? l10n.stopAfterSurahLabel
                                : '${l10n.sleepTimerActive}: ${_formatDuration(audio.sleepRemaining ?? Duration.zero)}',
                            style: theme.textTheme.labelMedium?.copyWith(
                              color: theme.colorScheme.primary,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],

                  const Spacer(),

                  // Seek Slider & Times
                  Slider(
                    value: currentMs,
                    min: 0.0,
                    max: maxMs,
                    onChanged: (val) {
                      audio.seekTo(Duration(milliseconds: val.round()));
                    },
                  ),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          _formatDuration(audio.position),
                          style: theme.textTheme.labelMedium?.copyWith(
                            color: secondaryText,
                          ),
                        ),
                        Text(
                          _formatDuration(
                            audio.duration.inSeconds > 0
                                ? audio.duration
                                : Duration(seconds: surah.durationSec),
                          ),
                          style: theme.textTheme.labelMedium?.copyWith(
                            color: secondaryText,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 18),

                  // Main Transport Controls
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                    children: [
                      IconButton(
                        iconSize: 28,
                        onPressed: audio.skipPrevious,
                        icon: Icon(
                          l10n.isRtl
                              ? LucideIcons.skipForward
                              : LucideIcons.skipBack,
                        ),
                      ),
                      GestureDetector(
                        onTap: audio.togglePlayPause,
                        child: Container(
                          width: 70,
                          height: 70,
                          decoration: BoxDecoration(
                            color: theme.colorScheme.primary,
                            shape: BoxShape.circle,
                          ),
                          child: Icon(
                            audio.isPlaying
                                ? LucideIcons.pause
                                : LucideIcons.play,
                            color: Colors.white,
                            size: 30,
                          ),
                        ),
                      ),
                      IconButton(
                        iconSize: 28,
                        onPressed: audio.skipNext,
                        icon: Icon(
                          l10n.isRtl
                              ? LucideIcons.skipBack
                              : LucideIcons.skipForward,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 22),

                  // Secondary Smart Controls Row
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 8,
                    ),
                    decoration: BoxDecoration(
                      color: theme.colorScheme.surface,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: borderColor),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceAround,
                      children: [
                        IconButton(
                          tooltip: l10n.repeatModeTitle,
                          onPressed: audio.cycleRepeatMode,
                          icon: Icon(
                            repeatIcon,
                            size: 20,
                            color: audio.loopMode != LoopMode.off
                                ? theme.colorScheme.primary
                                : secondaryText,
                          ),
                        ),
                        TextButton(
                          onPressed: () => _showSpeedSheet(context),
                          child: Text(
                            '${audio.speed}x',
                            style: TextStyle(
                              fontWeight: FontWeight.w700,
                              color: audio.speed != 1.0
                                  ? theme.colorScheme.primary
                                  : secondaryText,
                            ),
                          ),
                        ),
                        IconButton(
                          tooltip: l10n.sleepTimerTitle,
                          onPressed: () => _showSleepTimerSheet(context),
                          icon: Icon(
                            LucideIcons.timer,
                            size: 20,
                            color: audio.hasSleepTimer
                                ? theme.colorScheme.primary
                                : secondaryText,
                          ),
                        ),
                        IconButton(
                          tooltip: l10n.upNextQueueTitle,
                          onPressed: () => _showQueueSheet(context),
                          icon: Icon(
                            LucideIcons.listOrdered,
                            size: 20,
                            color: secondaryText,
                          ),
                        ),
                      ],
                    ),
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
