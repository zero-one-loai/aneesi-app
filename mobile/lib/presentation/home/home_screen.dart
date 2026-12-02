import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import '../../app/app_controller.dart';
import '../../core/constants/app_identity.dart';
import '../../core/utils/date_formatter.dart';
import '../azkar_reminder/azkar_reminder_screen.dart';
import '../hisn_muslim/hisn_muslim_screen.dart';
import '../offline_quran/mini_player_bar.dart';
import '../offline_quran/reciters_screen.dart';
import '../prayer_times/prayer_times_screen.dart';
import '../qibla/qibla_compass_screen.dart';
import '../quran_reader/surah_index_screen.dart';
import '../settings/settings_screen.dart';
import 'language_picker_sheet.dart';

class HomeScreen extends StatelessWidget {
  final AppController controller;

  const HomeScreen({super.key, required this.controller});

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: controller,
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
        final accentColor = isDark ? AppColors.darkAccent : AppColors.lightAccent;

        final now = DateTime.now();
        final hijriDate = DateFormatterHelper.formatHijri(
          now,
          isArabic: l10n.isArabic,
        );
        final gregorianDate = DateFormatterHelper.formatGregorian(
          now,
          controller.languageCode,
        );

        final menuItems = [
          _HomeMenuItem(
            number: 1,
            title: l10n.cardOfflineQuran,
            subtitle: l10n.cardOfflineQuranSub,
            icon: LucideIcons.headphones,
            isActive: true,
            onTap: () {
              Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => RecitersScreen(controller: controller),
                ),
              );
            },
          ),
          _HomeMenuItem(
            number: 2,
            title: l10n.cardReadQuran,
            subtitle: l10n.cardReadQuranSub,
            icon: LucideIcons.bookOpen,
            isActive: true,
            onTap: () {
              Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => SurahIndexScreen(controller: controller),
                ),
              );
            },
          ),
          _HomeMenuItem(
            number: 3,
            title: l10n.cardAzkarReminder,
            subtitle: l10n.cardAzkarReminderSub,
            icon: LucideIcons.bellRing,
            isActive: true,
            onTap: () {
              Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => AzkarReminderScreen(controller: controller),
                ),
              );
            },
          ),
          _HomeMenuItem(
            number: 4,
            title: l10n.cardPrayerTimes,
            subtitle: l10n.cardPrayerTimesSub,
            icon: LucideIcons.clock,
            isActive: true,
            onTap: () {
              Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => PrayerTimesScreen(controller: controller),
                ),
              );
            },
          ),
          _HomeMenuItem(
            number: 5,
            title: l10n.cardQibla,
            subtitle: l10n.cardQiblaSub,
            icon: LucideIcons.compass,
            isActive: true,
            onTap: () {
              Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => QiblaCompassScreen(controller: controller),
                ),
              );
            },
          ),
          _HomeMenuItem(
            number: 6,
            title: l10n.cardHisnAr,
            subtitle: l10n.cardHisnArSub,
            icon: LucideIcons.bookMarked,
            isActive: true,
            onTap: () {
              Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => HisnMuslimScreen(
                    controller: controller,
                    isEnglishMode: false,
                  ),
                ),
              );
            },
          ),
          _HomeMenuItem(
            number: 7,
            title: l10n.cardHisnEn,
            subtitle: l10n.cardHisnEnSub,
            icon: LucideIcons.languages,
            isActive: true,
            onTap: () {
              Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => HisnMuslimScreen(
                    controller: controller,
                    isEnglishMode: true,
                  ),
                ),
              );
            },
          ),
        ];

        return Scaffold(
          bottomNavigationBar: MiniPlayerBar(controller: controller),
          body: SafeArea(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(16, 14, 16, 28),
              children: [
                // Top Header: App Name + Language Switcher beside it + Settings button
                Row(
                  children: [
                    Text(
                      l10n.appTitle,
                      style: theme.textTheme.headlineSmall?.copyWith(
                        fontWeight: FontWeight.w700,
                        letterSpacing: -0.2,
                      ),
                    ),
                    const SizedBox(width: 10),
                    InkWell(
                      borderRadius: BorderRadius.circular(20),
                      onTap: () => showLanguagePickerSheet(context, controller),
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 6,
                        ),
                        decoration: BoxDecoration(
                          color: theme.colorScheme.surface,
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(color: borderColor, width: 1),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              LucideIcons.globe,
                              size: 15,
                              color: theme.colorScheme.primary,
                            ),
                            const SizedBox(width: 6),
                            Text(
                              l10n.language.nativeName,
                              style: theme.textTheme.labelMedium?.copyWith(
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            const SizedBox(width: 2),
                            Icon(
                              LucideIcons.chevronDown,
                              size: 14,
                              color: secondaryText,
                            ),
                          ],
                        ),
                      ),
                    ),
                    const Spacer(),
                    IconButton(
                      tooltip: l10n.settings,
                      onPressed: () {
                        Navigator.of(context).push(
                          MaterialPageRoute<void>(
                            builder: (_) =>
                                SettingsScreen(controller: controller),
                          ),
                        );
                      },
                      style: IconButton.styleFrom(
                        backgroundColor: theme.colorScheme.surface,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                          side: BorderSide(color: borderColor, width: 1),
                        ),
                      ),
                      icon: const Icon(LucideIcons.slidersHorizontal, size: 19),
                    ),
                  ],
                ),
                const SizedBox(height: 16),

                // Hijri & Gregorian Dates Banner
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: theme.colorScheme.surface,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: borderColor, width: 1),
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
                          LucideIcons.calendar,
                          size: 20,
                          color: theme.colorScheme.primary,
                        ),
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              hijriDate,
                              style: theme.textTheme.titleMedium?.copyWith(
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              gregorianDate,
                              style: theme.textTheme.bodySmall?.copyWith(
                                color: secondaryText,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 18),

                // 7 Ordered Feature Cards
                for (final item in menuItems) ...[
                  _MenuFeatureCard(
                    item: item,
                    borderColor: borderColor,
                    secondaryText: secondaryText,
                    softPrimary: softPrimary,
                    accentColor: accentColor,
                    badgeLabel: l10n.nextStageBadge,
                    isRtl: l10n.isRtl,
                  ),
                  const SizedBox(height: 10),
                ],
              ],
            ),
          ),
        );
      },
    );
  }
}

class _HomeMenuItem {
  final int number;
  final String title;
  final String subtitle;
  final IconData icon;
  final bool isActive;
  final VoidCallback onTap;

  const _HomeMenuItem({
    required this.number,
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.isActive,
    required this.onTap,
  });
}

class _MenuFeatureCard extends StatelessWidget {
  final _HomeMenuItem item;
  final Color borderColor;
  final Color secondaryText;
  final Color softPrimary;
  final Color accentColor;
  final String badgeLabel;
  final bool isRtl;

  const _MenuFeatureCard({
    required this.item,
    required this.borderColor,
    required this.secondaryText,
    required this.softPrimary,
    required this.accentColor,
    required this.badgeLabel,
    required this.isRtl,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return Opacity(
      opacity: item.isActive ? 1.0 : 0.72,
      child: Material(
        color: theme.colorScheme.surface,
        borderRadius: BorderRadius.circular(14),
        child: InkWell(
          borderRadius: BorderRadius.circular(14),
          onTap: item.onTap,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(14),
              border: Border.all(
                color: item.isActive
                    ? theme.colorScheme.primary.withValues(alpha: 0.35)
                    : borderColor,
                width: item.isActive ? 1.2 : 1,
              ),
            ),
            child: Row(
              children: [
                Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    color: item.isActive
                        ? softPrimary
                        : (isDark
                            ? AppColors.darkSurfaceMuted
                            : AppColors.lightSurfaceMuted),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(
                    item.icon,
                    size: 21,
                    color: item.isActive
                        ? theme.colorScheme.primary
                        : secondaryText,
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              item.title,
                              style: theme.textTheme.titleSmall?.copyWith(
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                          if (!item.isActive)
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 3,
                              ),
                              decoration: BoxDecoration(
                                color: accentColor.withValues(alpha: 0.12),
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: Text(
                                badgeLabel,
                                style: theme.textTheme.labelSmall?.copyWith(
                                  color: accentColor,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                        ],
                      ),
                      const SizedBox(height: 3),
                      Text(
                        item.subtitle,
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: secondaryText,
                          height: 1.4,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                Icon(
                  isRtl ? LucideIcons.chevronLeft : LucideIcons.chevronRight,
                  size: 18,
                  color: item.isActive
                      ? theme.colorScheme.primary
                      : secondaryText,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
