import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../app/app_controller.dart';
import '../../core/constants/app_identity.dart';
import '../home/language_picker_sheet.dart';

class SettingsScreen extends StatelessWidget {
  final AppController controller;

  const SettingsScreen({super.key, required this.controller});

  Future<void> _openExternalUrl(BuildContext context, String rawUrl) async {
    final uri = Uri.parse(rawUrl);
    final launched = await launchUrl(uri, mode: LaunchMode.externalApplication);
    if (!launched && context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(controller.l10n.loadError),
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }

  void _showPrivacyDialog(BuildContext context) {
    final l10n = controller.l10n;
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(l10n.privacyPolicy),
        content: Text(
          l10n.privacyBody,
          style: Theme.of(context).textTheme.bodyMedium?.copyWith(height: 1.65),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: Text(l10n.close),
          ),
        ],
      ),
    );
  }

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

        return Scaffold(
          appBar: AppBar(
            title: Text(
              l10n.settings,
              style: const TextStyle(fontWeight: FontWeight.w600),
            ),
          ),
          body: ListView(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 28),
            children: [
              // App preferences card
              Card(
                child: Column(
                  children: [
                    ListTile(
                      leading: Icon(
                        LucideIcons.globe,
                        size: 20,
                        color: theme.colorScheme.primary,
                      ),
                      title: Text(l10n.chooseLanguage),
                      subtitle: Text(
                        '${l10n.language.nativeName} (${l10n.language.englishName})',
                        style: TextStyle(color: secondaryText, fontSize: 13),
                      ),
                      trailing: Icon(
                        l10n.isRtl
                            ? LucideIcons.chevronLeft
                            : LucideIcons.chevronRight,
                        size: 18,
                        color: secondaryText,
                      ),
                      onTap: () => showLanguagePickerSheet(context, controller),
                    ),
                    Divider(color: borderColor, height: 1),
                    SwitchListTile(
                      secondary: Icon(
                        isDark ? LucideIcons.moon : LucideIcons.sun,
                        size: 20,
                        color: theme.colorScheme.primary,
                      ),
                      title: Text(l10n.darkMode),
                      value: controller.isDarkMode,
                      onChanged: controller.setDarkMode,
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 18),

              // Sadaqah Jariyah Dedication Card for Parents
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Container(
                            width: 38,
                            height: 38,
                            decoration: BoxDecoration(
                              color: isDark
                                  ? AppColors.darkPrimarySoft
                                  : AppColors.lightPrimarySoft,
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: Icon(
                              LucideIcons.heartHandshake,
                              size: 19,
                              color: theme.colorScheme.primary,
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Text(
                              l10n.dedicationTitle,
                              style: theme.textTheme.titleMedium?.copyWith(
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      Text(
                        l10n.dedicationBody,
                        style: theme.textTheme.bodyMedium?.copyWith(
                          height: 1.65,
                        ),
                      ),
                      const SizedBox(height: 12),
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 12,
                        ),
                        decoration: BoxDecoration(
                          color: isDark
                              ? AppColors.darkPrimarySoft
                              : AppColors.lightPrimarySoft,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                            color: theme.colorScheme.primary.withValues(
                              alpha: 0.22,
                            ),
                          ),
                        ),
                        child: Text(
                          l10n.dedicationDua,
                          textAlign: TextAlign.center,
                          style: theme.textTheme.bodyMedium?.copyWith(
                            fontFamily: l10n.isArabic ? 'AmiriQuran' : null,
                            fontWeight: FontWeight.w600,
                            height: 1.8,
                            color: theme.colorScheme.primary,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 18),

              // Official Zero_One Company Developer & Contact Card
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        l10n.developerTitle,
                        style: theme.textTheme.labelLarge?.copyWith(
                          color: secondaryText,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 14),
                      Row(
                        children: [
                          Container(
                            width: 56,
                            height: 56,
                            padding: const EdgeInsets.all(6),
                            decoration: BoxDecoration(
                              color: AppColors.lightSurface,
                              borderRadius: BorderRadius.circular(14),
                              border: Border.all(
                                color: borderColor,
                                width: 1,
                              ),
                            ),
                            child: ClipRRect(
                              borderRadius: BorderRadius.circular(8),
                              child: Image.asset(
                                AppIdentity.companyLogoAsset,
                                fit: BoxFit.contain,
                              ),
                            ),
                          ),
                          const SizedBox(width: 14),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  AppIdentity.companyName,
                                  style: theme.textTheme.titleMedium?.copyWith(
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  AppIdentity.companyTagline,
                                  style: theme.textTheme.bodySmall?.copyWith(
                                    color: secondaryText,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 16),
                      // 2x2 Contact Grid
                      Row(
                        children: [
                          Expanded(
                            child: _ContactTileButton(
                              icon: LucideIcons.messageCircle,
                              label: l10n.whatsapp,
                              borderColor: borderColor,
                              onTap: () => _openExternalUrl(
                                context,
                                AppIdentity.whatsappUrl,
                              ),
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: _ContactTileButton(
                              icon: LucideIcons.send,
                              label: l10n.telegram,
                              borderColor: borderColor,
                              onTap: () => _openExternalUrl(
                                context,
                                AppIdentity.telegramUrl,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      Row(
                        children: [
                          Expanded(
                            child: _ContactTileButton(
                              icon: LucideIcons.camera,
                              label: l10n.instagram,
                              borderColor: borderColor,
                              onTap: () => _openExternalUrl(
                                context,
                                AppIdentity.instagramUrl,
                              ),
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: _ContactTileButton(
                              icon: LucideIcons.mail,
                              label: l10n.email,
                              borderColor: borderColor,
                              onTap: () => _openExternalUrl(
                                context,
                                AppIdentity.emailUrl,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 14),
                      Divider(color: borderColor, height: 1),
                      const SizedBox(height: 6),
                      ListTile(
                        contentPadding: EdgeInsets.zero,
                        leading: Icon(
                          LucideIcons.shieldCheck,
                          size: 20,
                          color: theme.colorScheme.primary,
                        ),
                        title: Text(l10n.privacyPolicy),
                        trailing: Icon(
                          l10n.isRtl
                              ? LucideIcons.chevronLeft
                              : LucideIcons.chevronRight,
                          size: 18,
                          color: secondaryText,
                        ),
                        onTap: () => _showPrivacyDialog(context),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 24),
              Center(
                child: Text(
                  '${l10n.versionLabel} ${AppIdentity.appVersion}  •  ${AppIdentity.copyrightNotice(2026)}',
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: secondaryText,
                  ),
                  textAlign: TextAlign.center,
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _ContactTileButton extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color borderColor;
  final VoidCallback onTap;

  const _ContactTileButton({
    required this.icon,
    required this.label,
    required this.borderColor,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return InkWell(
      borderRadius: BorderRadius.circular(12),
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: borderColor, width: 1),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, size: 17, color: theme.colorScheme.primary),
            const SizedBox(width: 8),
            Flexible(
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.bodyMedium?.copyWith(
                  fontWeight: FontWeight.w500,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
