import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import '../../app/app_controller.dart';
import '../../core/constants/app_identity.dart';
import '../../core/services/native_reminder_bridge.dart';
import '../../core/services/prayer_location_service.dart';

class AzkarReminderScreen extends StatefulWidget {
  final AppController controller;

  const AzkarReminderScreen({super.key, required this.controller});

  @override
  State<AzkarReminderScreen> createState() => _AzkarReminderScreenState();
}

class _AzkarReminderScreenState extends State<AzkarReminderScreen>
    with WidgetsBindingObserver {
  final NativeReminderBridge _bridge = NativeReminderBridge.instance;
  final PrayerLocationService _locationService = PrayerLocationService.instance;

  ReminderPermissionsStatus _perms = const ReminderPermissionsStatus(
    overlayGranted: false,
    notificationsGranted: true,
    exactAlarmGranted: true,
  );
  bool _detectingGps = false;

  static const List<int> _intervals = [5, 10, 20, 30, 60];
  static const List<int> _salawatIntervals = [15, 30, 60, 120];

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _refreshPermissions();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _refreshPermissions();
    }
  }

  Future<void> _refreshPermissions() async {
    final status = await _bridge.checkPermissions();
    if (!mounted) return;
    setState(() => _perms = status);
  }

  Future<void> _toggleAzkar(bool value) async {
    if (value && !_perms.overlayGranted) {
      _showOverlayPermissionDialog();
      return;
    }
    await widget.controller.setAzkarReminder(enabled: value);
  }

  void _showOverlayPermissionDialog() {
    final l10n = widget.controller.l10n;
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(l10n.overlayPermTitle),
        content: Text(
          l10n.overlayPermDesc,
          style: Theme.of(context).textTheme.bodyMedium?.copyWith(height: 1.6),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: Text(l10n.close),
          ),
          FilledButton(
            onPressed: () async {
              Navigator.of(ctx).pop();
              await _bridge.requestOverlayPermission();
            },
            child: Text(l10n.grantPermission),
          ),
        ],
      ),
    );
  }

  Future<void> _previewAzkarBanner() async {
    final l10n = widget.controller.l10n;
    if (!_perms.overlayGranted) {
      _showOverlayPermissionDialog();
      return;
    }
    final raw = await rootBundle.loadString('assets/data/screen_azkar.json');
    final list = (jsonDecode(raw) as List).cast<Map<String, dynamic>>();
    final first = list.first;
    final text = l10n.isRtl
        ? (first['ar'] as String)
        : (first['en'] as String? ?? first['ar'] as String);
    final source = first['source'] as String? ?? '';

    final shown = await _bridge.previewAzkarOverlay(text: text, source: source);
    if (!shown && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(l10n.overlayPermDesc),
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }

  Future<void> _detectGps() async {
    setState(() => _detectingGps = true);
    final detected = await _locationService.detectCurrentGpsLocation();
    if (!mounted) return;
    setState(() => _detectingGps = false);

    final l10n = widget.controller.l10n;
    if (detected == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(l10n.gpsUnavailableMsg),
          behavior: SnackBarBehavior.floating,
        ),
      );
      return;
    }
    await widget.controller.updateSavedLocation(detected);
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(l10n.locationUpdatedMsg),
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }

  Future<void> _pickCity() async {
    final cities = await _locationService.loadOfflineCities();
    if (!mounted) return;
    final l10n = widget.controller.l10n;
    String query = '';

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Theme.of(context).colorScheme.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) {
        return StatefulBuilder(
          builder: (context, setSheetState) {
            final filtered = cities.where((c) {
              if (query.trim().isEmpty) return true;
              final q = query.trim().toLowerCase();
              return c.nameAr.toLowerCase().contains(q) ||
                  c.nameEn.toLowerCase().contains(q);
            }).toList();

            return DraggableScrollableSheet(
              initialChildSize: 0.72,
              minChildSize: 0.45,
              maxChildSize: 0.9,
              expand: false,
              builder: (_, scrollCtrl) => Column(
                children: [
                  const SizedBox(height: 12),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 20),
                    child: TextField(
                      onChanged: (v) => setSheetState(() => query = v),
                      decoration: InputDecoration(
                        hintText: l10n.searchCityHint,
                        prefixIcon: const Icon(LucideIcons.search, size: 18),
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  Expanded(
                    child: ListView.separated(
                      controller: scrollCtrl,
                      padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
                      itemCount: filtered.length,
                      separatorBuilder: (_, __) => const SizedBox(height: 8),
                      itemBuilder: (_, idx) {
                        final city = filtered[idx];
                        return ListTile(
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                            side: BorderSide(
                              color: Theme.of(context).dividerColor,
                            ),
                          ),
                          leading: Icon(
                            LucideIcons.mapPin,
                            size: 18,
                            color: Theme.of(context).colorScheme.primary,
                          ),
                          title: Text(l10n.isArabic ? city.nameAr : city.nameEn),
                          subtitle: Text(
                            l10n.isArabic ? city.nameEn : city.nameAr,
                            style: const TextStyle(fontSize: 12),
                          ),
                          onTap: () async {
                            await widget.controller.updateSavedLocation(city);
                            if (ctx.mounted) Navigator.of(ctx).pop();
                          },
                        );
                      },
                    ),
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }

  String _intervalLabel(int mins, bool isArabic) {
    if (mins == 60) {
      return isArabic ? 'ساعة واحدة' : '1 Hour';
    }
    if (mins == 120) {
      return isArabic ? 'ساعتان' : '2 Hours';
    }
    return isArabic ? '$mins دقيقة' : '$mins min';
  }

  String _formatHourLabel(int hour24, bool isArabic) {
    final dt = DateTime(2026, 1, 1, hour24);
    return DateFormat.jm(isArabic ? 'ar' : 'en').format(dt);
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

        final loc = widget.controller.savedLocation;
        final upcoming = _locationService
            .computeUpcomingPrayers(loc, daysAhead: 2)
            .take(5)
            .toList();

        return Scaffold(
          appBar: AppBar(
            title: Text(
              l10n.cardAzkarReminder,
              style: const TextStyle(fontWeight: FontWeight.w700),
            ),
          ),
          body: ListView(
            padding: const EdgeInsets.fromLTRB(16, 10, 16, 28),
            children: [
              // 1. Overlay Permission Card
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
                              color: _perms.overlayGranted
                                  ? AppColors.success.withValues(alpha: 0.12)
                                  : AppColors.warning.withValues(alpha: 0.14),
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: Icon(
                              _perms.overlayGranted
                                  ? LucideIcons.shieldCheck
                                  : LucideIcons.shieldAlert,
                              size: 19,
                              color: _perms.overlayGranted
                                  ? AppColors.success
                                  : AppColors.warning,
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  l10n.overlayPermTitle,
                                  style: theme.textTheme.titleSmall?.copyWith(
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  _perms.overlayGranted
                                      ? l10n.permissionGranted
                                      : l10n.permissionRequired,
                                  style: theme.textTheme.labelMedium?.copyWith(
                                    color: _perms.overlayGranted
                                        ? AppColors.success
                                        : AppColors.warning,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      Text(
                        l10n.overlayPermDesc,
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: secondaryText,
                          height: 1.55,
                        ),
                      ),
                      if (!_perms.overlayGranted ||
                          !_perms.notificationsGranted ||
                          !_perms.exactAlarmGranted) ...[
                        const SizedBox(height: 12),
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: [
                            if (!_perms.overlayGranted)
                              FilledButton.icon(
                                onPressed: _bridge.requestOverlayPermission,
                                icon: const Icon(LucideIcons.layers, size: 16),
                                label: Text(l10n.grantPermission),
                              ),
                            if (!_perms.notificationsGranted)
                              OutlinedButton.icon(
                                onPressed: _bridge.requestNotificationPermission,
                                icon: const Icon(LucideIcons.bell, size: 16),
                                label: Text(l10n.allowNotifications),
                              ),
                            if (!_perms.exactAlarmGranted)
                              OutlinedButton.icon(
                                onPressed: _bridge.requestExactAlarmPermission,
                                icon: const Icon(LucideIcons.alarmClock, size: 16),
                                label: Text(l10n.allowExactAlarms),
                              ),
                          ],
                        ),
                      ],
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 14),

              // 2. Automatic On-Screen Azkar Reminder Card
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      SwitchListTile(
                        contentPadding: EdgeInsets.zero,
                        secondary: Container(
                          width: 40,
                          height: 40,
                          decoration: BoxDecoration(
                            color: softPrimary,
                            borderRadius: BorderRadius.circular(11),
                          ),
                          child: Icon(
                            LucideIcons.sparkles,
                            size: 19,
                            color: theme.colorScheme.primary,
                          ),
                        ),
                        title: Text(
                          l10n.enableAzkarTitle,
                          style: theme.textTheme.titleSmall?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        subtitle: Text(
                          l10n.enableAzkarSubtitle,
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: secondaryText,
                          ),
                        ),
                        value: widget.controller.azkarEnabled,
                        onChanged: _toggleAzkar,
                      ),
                      const SizedBox(height: 12),
                      Divider(color: borderColor, height: 1),
                      const SizedBox(height: 14),
                      Text(
                        l10n.intervalLabel,
                        style: theme.textTheme.labelLarge?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 10),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: _intervals.map((mins) {
                          final selected =
                              widget.controller.azkarIntervalMinutes == mins;
                          return ChoiceChip(
                            label: Text(_intervalLabel(mins, l10n.isArabic)),
                            selected: selected,
                            onSelected: (_) => widget.controller.setAzkarReminder(
                              enabled: widget.controller.azkarEnabled,
                              intervalMinutes: mins,
                            ),
                          );
                        }).toList(),
                      ),
                      const SizedBox(height: 14),
                      SizedBox(
                        width: double.infinity,
                        child: OutlinedButton.icon(
                          onPressed: _previewAzkarBanner,
                          icon: const Icon(LucideIcons.eye, size: 17),
                          label: Text(l10n.previewAzkarBtn),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 14),

              // 2b. Night Quiet Hours Card
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      SwitchListTile(
                        contentPadding: EdgeInsets.zero,
                        secondary: Container(
                          width: 40,
                          height: 40,
                          decoration: BoxDecoration(
                            color: softPrimary,
                            borderRadius: BorderRadius.circular(11),
                          ),
                          child: Icon(
                            LucideIcons.moonStar,
                            size: 19,
                            color: theme.colorScheme.primary,
                          ),
                        ),
                        title: Text(
                          l10n.quietHoursTitle,
                          style: theme.textTheme.titleSmall?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        subtitle: Text(
                          l10n.quietHoursSubtitle,
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: secondaryText,
                          ),
                        ),
                        value: widget.controller.quietHoursEnabled,
                        onChanged: (v) =>
                            widget.controller.setQuietHours(enabled: v),
                      ),
                      if (widget.controller.quietHoursEnabled) ...[
                        const SizedBox(height: 10),
                        Divider(color: borderColor, height: 1),
                        const SizedBox(height: 12),
                        Row(
                          children: [
                            Expanded(
                              child: DropdownButtonFormField<int>(
                                initialValue: widget.controller.quietStartHour,
                                decoration: InputDecoration(
                                  labelText: l10n.quietFromLabel,
                                ),
                                items: List.generate(
                                  24,
                                  (h) => DropdownMenuItem(
                                    value: h,
                                    child: Text(
                                      _formatHourLabel(h, l10n.isArabic),
                                    ),
                                  ),
                                ),
                                onChanged: (h) {
                                  if (h != null) {
                                    widget.controller
                                        .setQuietHours(startHour: h);
                                  }
                                },
                              ),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: DropdownButtonFormField<int>(
                                initialValue: widget.controller.quietEndHour,
                                decoration: InputDecoration(
                                  labelText: l10n.quietToLabel,
                                ),
                                items: List.generate(
                                  24,
                                  (h) => DropdownMenuItem(
                                    value: h,
                                    child: Text(
                                      _formatHourLabel(h, l10n.isArabic),
                                    ),
                                  ),
                                ),
                                onChanged: (h) {
                                  if (h != null) {
                                    widget.controller.setQuietHours(endHour: h);
                                  }
                                },
                              ),
                            ),
                          ],
                        ),
                      ],
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 14),

              // 2c. Independent Salawat Audio Reminder Card
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      SwitchListTile(
                        contentPadding: EdgeInsets.zero,
                        secondary: Container(
                          width: 40,
                          height: 40,
                          decoration: BoxDecoration(
                            color: softPrimary,
                            borderRadius: BorderRadius.circular(11),
                          ),
                          child: Icon(
                            LucideIcons.volume2,
                            size: 19,
                            color: theme.colorScheme.primary,
                          ),
                        ),
                        title: Text(
                          l10n.salawatTitle,
                          style: theme.textTheme.titleSmall?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        subtitle: Text(
                          l10n.salawatSubtitle,
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: secondaryText,
                          ),
                        ),
                        value: widget.controller.salawatEnabled,
                        onChanged: (v) =>
                            widget.controller.setSalawatReminder(enabled: v),
                      ),
                      const SizedBox(height: 10),
                      Divider(color: borderColor, height: 1),
                      const SizedBox(height: 12),
                      Text(
                        l10n.salawatIntervalLabel,
                        style: theme.textTheme.labelLarge?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 10),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: _salawatIntervals.map((mins) {
                          final selected =
                              widget.controller.salawatIntervalMinutes == mins;
                          return ChoiceChip(
                            label: Text(_intervalLabel(mins, l10n.isArabic)),
                            selected: selected,
                            onSelected: (_) =>
                                widget.controller.setSalawatReminder(
                              intervalMinutes: mins,
                            ),
                          );
                        }).toList(),
                      ),
                      const SizedBox(height: 12),
                      SwitchListTile(
                        contentPadding: EdgeInsets.zero,
                        title: Text(
                          l10n.salawatMuteNightTitle,
                          style: theme.textTheme.bodyMedium?.copyWith(
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        subtitle: Text(
                          l10n.salawatMuteNightSub,
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: secondaryText,
                          ),
                        ),
                        value: widget.controller.salawatMuteAtNight,
                        onChanged: (v) =>
                            widget.controller.setSalawatReminder(
                          muteAtNight: v,
                        ),
                      ),
                      const SizedBox(height: 10),
                      SizedBox(
                        width: double.infinity,
                        child: OutlinedButton.icon(
                          onPressed: _bridge.previewSalawatSound,
                          icon: const Icon(LucideIcons.volume2, size: 17),
                          label: Text(l10n.previewSalawatBtn),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 14),

              // 3. Adhan Sound Alarm Card
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      SwitchListTile(
                        contentPadding: EdgeInsets.zero,
                        secondary: Container(
                          width: 40,
                          height: 40,
                          decoration: BoxDecoration(
                            color: softPrimary,
                            borderRadius: BorderRadius.circular(11),
                          ),
                          child: Icon(
                            LucideIcons.volume2,
                            size: 19,
                            color: theme.colorScheme.primary,
                          ),
                        ),
                        title: Text(
                          l10n.enableAdhanTitle,
                          style: theme.textTheme.titleSmall?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        subtitle: Text(
                          l10n.enableAdhanSubtitle,
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: secondaryText,
                          ),
                        ),
                        value: widget.controller.adhanEnabled,
                        onChanged: widget.controller.setAdhanEnabled,
                      ),
                      const SizedBox(height: 10),
                      Divider(color: borderColor, height: 1),
                      const SizedBox(height: 12),

                      // Saved Location Banner
                      Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: isDark
                              ? AppColors.darkSurfaceMuted
                              : AppColors.lightSurfaceMuted,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Icon(
                                  LucideIcons.mapPin,
                                  size: 17,
                                  color: theme.colorScheme.primary,
                                ),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: Text(
                                    l10n.isArabic ? loc.nameAr : loc.nameEn,
                                    style: theme.textTheme.bodyMedium?.copyWith(
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 10),
                            Row(
                              children: [
                                Expanded(
                                  child: OutlinedButton.icon(
                                    onPressed: _detectingGps ? null : _detectGps,
                                    icon: _detectingGps
                                        ? const SizedBox(
                                            width: 14,
                                            height: 14,
                                            child: CircularProgressIndicator(
                                              strokeWidth: 2,
                                            ),
                                          )
                                        : const Icon(
                                            LucideIcons.locateFixed,
                                            size: 15,
                                          ),
                                    label: Text(l10n.detectGpsBtn),
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: OutlinedButton.icon(
                                    onPressed: _pickCity,
                                    icon: const Icon(
                                      LucideIcons.building2,
                                      size: 15,
                                    ),
                                    label: Text(l10n.chooseCityBtn),
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 14),
                      Text(
                        l10n.upcomingPrayersLabel,
                        style: theme.textTheme.labelLarge?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 8),
                      for (final p in upcoming)
                        Padding(
                          padding: const EdgeInsets.symmetric(vertical: 5),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(
                                l10n.isArabic ? p.nameAr : p.nameEn,
                                style: theme.textTheme.bodyMedium?.copyWith(
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              Text(
                                DateFormat.jm(
                                  l10n.isArabic ? 'ar' : 'en',
                                ).format(p.time),
                                style: theme.textTheme.bodyMedium?.copyWith(
                                  color: theme.colorScheme.primary,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ],
                          ),
                        ),
                      const SizedBox(height: 12),
                      SizedBox(
                        width: double.infinity,
                        child: OutlinedButton.icon(
                          onPressed: () {
                            final first = upcoming.isNotEmpty
                                ? upcoming.first
                                : null;
                            _bridge.previewAdhanAlarm(
                              prayerName: first != null
                                  ? (l10n.isArabic
                                      ? first.nameAr
                                      : first.nameEn)
                                  : (l10n.isArabic ? 'الظهر' : 'Dhuhr'),
                              locationLabel:
                                  l10n.isArabic ? loc.nameAr : loc.nameEn,
                              isFajr: first?.isFajr ?? false,
                            );
                          },
                          icon: const Icon(LucideIcons.alarmClock, size: 17),
                          label: Text(l10n.previewAdhanBtn),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}
