import 'dart:async';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import '../../app/app_controller.dart';
import '../../core/constants/app_identity.dart';
import '../../core/services/prayer_location_service.dart';
import '../../core/utils/date_formatter.dart';

class PrayerTimesScreen extends StatefulWidget {
  final AppController controller;

  const PrayerTimesScreen({super.key, required this.controller});

  @override
  State<PrayerTimesScreen> createState() => _PrayerTimesScreenState();
}

class _PrayerTimesScreenState extends State<PrayerTimesScreen> {
  final PrayerLocationService _service = PrayerLocationService.instance;

  DateTime _selectedDate = DateTime.now();
  DateTime _now = DateTime.now();
  Timer? _ticker;
  bool _detectingGps = false;

  @override
  void initState() {
    super.initState();
    _ticker = Timer.periodic(const Duration(seconds: 1), (_) {
      if (!mounted) return;
      setState(() => _now = DateTime.now());
    });
  }

  @override
  void dispose() {
    _ticker?.cancel();
    super.dispose();
  }

  bool get _isToday {
    final t = DateTime.now();
    return _selectedDate.year == t.year &&
        _selectedDate.month == t.month &&
        _selectedDate.day == t.day;
  }

  Future<void> _detectGps() async {
    setState(() => _detectingGps = true);
    final detected = await _service.detectCurrentGpsLocation();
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
    final cities = await _service.loadOfflineCities();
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

  Future<void> _pickCalculationMethod() async {
    final l10n = widget.controller.l10n;
    final current = widget.controller.savedLocation;
    final methods = <MapEntry<String, String>>[
      MapEntry('umm_al_qura', l10n.isArabic ? 'تقويم أم القرى (مكة المكرمة)' : 'Umm al-Qura (Makkah)'),
      MapEntry('muslim_world_league', l10n.isArabic ? 'رابطة العالم الإسلامي' : 'Muslim World League'),
      MapEntry('egyptian', l10n.isArabic ? 'الهيئة المصرية العامة للمساحة' : 'Egyptian General Authority'),
      MapEntry('dubai', l10n.isArabic ? 'الإمارات (دبي)' : 'Dubai'),
      MapEntry('qatar', l10n.isArabic ? 'قطر' : 'Qatar'),
      MapEntry('kuwait', l10n.isArabic ? 'الكويت' : 'Kuwait'),
      MapEntry('turkey', l10n.isArabic ? 'تركيا (ديانت)' : 'Turkey (Diyanet)'),
      MapEntry('karachi', l10n.isArabic ? 'كراتشي' : 'Karachi'),
      MapEntry('singapore', l10n.isArabic ? 'سنغافورة / ماليزيا / إندونيسيا' : 'Singapore / SE Asia'),
      MapEntry('north_america', l10n.isArabic ? 'أمريكا الشمالية (ISNA)' : 'North America (ISNA)'),
    ];

    await showModalBottomSheet<void>(
      context: context,
      backgroundColor: Theme.of(context).colorScheme.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => ListView.separated(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
        itemCount: methods.length,
        separatorBuilder: (_, __) => const SizedBox(height: 6),
        itemBuilder: (_, idx) {
          final m = methods[idx];
          final selected = m.key == current.methodKey;
          return ListTile(
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
              side: BorderSide(
                color: selected
                    ? Theme.of(context).colorScheme.primary
                    : Theme.of(context).dividerColor,
              ),
            ),
            title: Text(m.value),
            trailing: selected
                ? Icon(
                    LucideIcons.check,
                    size: 18,
                    color: Theme.of(context).colorScheme.primary,
                  )
                : null,
            onTap: () async {
              await widget.controller.updateSavedLocation(
                SavedPrayerLocation(
                  nameAr: current.nameAr,
                  nameEn: current.nameEn,
                  latitude: current.latitude,
                  longitude: current.longitude,
                  methodKey: m.key,
                ),
              );
              if (ctx.mounted) Navigator.of(ctx).pop();
            },
          );
        },
      ),
    );
  }

  String _formatCountdown(Duration d) {
    final totalSecs = d.inSeconds.clamp(0, 86400 * 2);
    final hrs = (totalSecs ~/ 3600).toString().padLeft(2, '0');
    final mins = ((totalSecs % 3600) ~/ 60).toString().padLeft(2, '0');
    final secs = (totalSecs % 60).toString().padLeft(2, '0');
    return '$hrs:$mins:$secs';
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
        final schedule = _service.computeScheduleForDate(loc, _selectedDate);

        final hijriDate = DateFormatterHelper.formatHijri(
          _selectedDate,
          isArabic: l10n.isArabic,
        );
        final gregorianDate = DateFormatterHelper.formatGregorian(
          _selectedDate,
          widget.controller.languageCode,
        );

        final rows = <_PrayerRowData>[
          _PrayerRowData(
            keyName: 'fajr',
            title: l10n.prayerFajr,
            time: schedule.fajr,
            icon: LucideIcons.sunrise,
          ),
          _PrayerRowData(
            keyName: 'sunrise',
            title: l10n.prayerSunrise,
            time: schedule.sunrise,
            icon: LucideIcons.sunDim,
          ),
          _PrayerRowData(
            keyName: 'dhuhr',
            title: l10n.prayerDhuhr,
            time: schedule.dhuhr,
            icon: LucideIcons.sun,
          ),
          _PrayerRowData(
            keyName: 'asr',
            title: l10n.prayerAsr,
            time: schedule.asr,
            icon: LucideIcons.cloudSun,
          ),
          _PrayerRowData(
            keyName: 'maghrib',
            title: l10n.prayerMaghrib,
            time: schedule.maghrib,
            icon: LucideIcons.sunset,
          ),
          _PrayerRowData(
            keyName: 'isha',
            title: l10n.prayerIsha,
            time: schedule.isha,
            icon: LucideIcons.moon,
          ),
        ];

        // Find next upcoming prayer relative to current time
        _PrayerRowData? nextPrayer;
        if (_isToday) {
          for (final r in rows) {
            if (r.keyName == 'sunrise') continue;
            if (r.time.isAfter(_now)) {
              nextPrayer = r;
              break;
            }
          }
          if (nextPrayer == null) {
            final tomorrow = _service.computeScheduleForDate(
              loc,
              _now.add(const Duration(days: 1)),
            );
            nextPrayer = _PrayerRowData(
              keyName: 'fajr_tomorrow',
              title: l10n.prayerFajr,
              time: tomorrow.fajr,
              icon: LucideIcons.sunrise,
            );
          }
        }

        return Scaffold(
          appBar: AppBar(
            title: Text(
              l10n.cardPrayerTimes,
              style: const TextStyle(fontWeight: FontWeight.w700),
            ),
            actions: [
              IconButton(
                tooltip: l10n.calcMethodLabel,
                onPressed: _pickCalculationMethod,
                icon: const Icon(LucideIcons.slidersHorizontal, size: 19),
              ),
            ],
          ),
          body: ListView(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 28),
            children: [
              // 1. Current Location Card at the very top
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Container(
                            width: 40,
                            height: 40,
                            decoration: BoxDecoration(
                              color: softPrimary,
                              borderRadius: BorderRadius.circular(11),
                            ),
                            child: Icon(
                              LucideIcons.mapPin,
                              size: 20,
                              color: theme.colorScheme.primary,
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  l10n.currentLocationLabel,
                                  style: theme.textTheme.labelMedium?.copyWith(
                                    color: secondaryText,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  l10n.isArabic ? loc.nameAr : loc.nameEn,
                                  style: theme.textTheme.titleMedium?.copyWith(
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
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
                                  : const Icon(LucideIcons.locateFixed, size: 15),
                              label: Text(l10n.detectGpsBtn),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: OutlinedButton.icon(
                              onPressed: _pickCity,
                              icon: const Icon(LucideIcons.building2, size: 15),
                              label: Text(l10n.chooseCityBtn),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 12),

              // 2. Current Date Card directly below Location
              Card(
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 10,
                  ),
                  child: Row(
                    children: [
                      IconButton(
                        onPressed: () {
                          setState(() {
                            _selectedDate = _selectedDate.subtract(
                              const Duration(days: 1),
                            );
                          });
                        },
                        icon: Icon(
                          l10n.isRtl
                              ? LucideIcons.chevronRight
                              : LucideIcons.chevronLeft,
                          size: 19,
                        ),
                      ),
                      Expanded(
                        child: InkWell(
                          borderRadius: BorderRadius.circular(10),
                          onTap: () =>
                              setState(() => _selectedDate = DateTime.now()),
                          child: Padding(
                            padding: const EdgeInsets.symmetric(vertical: 4),
                            child: Column(
                              children: [
                                Text(
                                  hijriDate,
                                  style: theme.textTheme.titleSmall?.copyWith(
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
                        ),
                      ),
                      IconButton(
                        onPressed: () {
                          setState(() {
                            _selectedDate = _selectedDate.add(
                              const Duration(days: 1),
                            );
                          });
                        },
                        icon: Icon(
                          l10n.isRtl
                              ? LucideIcons.chevronLeft
                              : LucideIcons.chevronRight,
                          size: 19,
                        ),
                      ),
                    ],
                  ),
                ),
              ),

              // 3. Live Next Prayer Countdown
              if (nextPrayer != null) ...[
                const SizedBox(height: 12),
                Container(
                  padding: const EdgeInsets.all(16),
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
                        LucideIcons.hourglass,
                        size: 20,
                        color: theme.colorScheme.primary,
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          '${l10n.nextPrayerLabel}: ${nextPrayer.title}',
                          style: theme.textTheme.titleSmall?.copyWith(
                            fontWeight: FontWeight.w700,
                            color: theme.colorScheme.primary,
                          ),
                        ),
                      ),
                      Text(
                        _formatCountdown(nextPrayer.time.difference(_now)),
                        style: theme.textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w700,
                          color: theme.colorScheme.primary,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
              const SizedBox(height: 14),

              // 4. Prayer Times List
              for (final row in rows) ...[
                _PrayerTimeTile(
                  row: row,
                  isHighlighted: _isToday && nextPrayer?.keyName == row.keyName,
                  isArabic: l10n.isArabic,
                  borderColor: borderColor,
                  softPrimary: softPrimary,
                  secondaryText: secondaryText,
                ),
                const SizedBox(height: 8),
              ],

              // 5. Calm Qiyam Row: Islamic Midnight & Last Third of the Night
              const SizedBox(height: 6),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 12,
                ),
                decoration: BoxDecoration(
                  color: theme.colorScheme.surface,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: borderColor, width: 1),
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: _NightTimeMiniItem(
                        icon: LucideIcons.moonStar,
                        label: l10n.nightMiddleLabel,
                        timeText: DateFormat.jm(
                          l10n.isArabic ? 'ar' : 'en',
                        ).format(schedule.middleOfNight),
                        secondaryText: secondaryText,
                      ),
                    ),
                    Container(
                      width: 1,
                      height: 32,
                      color: borderColor,
                      margin: const EdgeInsets.symmetric(horizontal: 12),
                    ),
                    Expanded(
                      child: _NightTimeMiniItem(
                        icon: LucideIcons.sparkles,
                        label: l10n.nightLastThirdLabel,
                        timeText: DateFormat.jm(
                          l10n.isArabic ? 'ar' : 'en',
                        ).format(schedule.lastThirdOfNight),
                        secondaryText: secondaryText,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _PrayerRowData {
  final String keyName;
  final String title;
  final DateTime time;
  final IconData icon;

  const _PrayerRowData({
    required this.keyName,
    required this.title,
    required this.time,
    required this.icon,
  });
}

class _PrayerTimeTile extends StatelessWidget {
  final _PrayerRowData row;
  final bool isHighlighted;
  final bool isArabic;
  final Color borderColor;
  final Color softPrimary;
  final Color secondaryText;

  const _PrayerTimeTile({
    required this.row,
    required this.isHighlighted,
    required this.isArabic,
    required this.borderColor,
    required this.softPrimary,
    required this.secondaryText,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final formatted = DateFormat.jm(isArabic ? 'ar' : 'en').format(row.time);

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      decoration: BoxDecoration(
        color: isHighlighted ? softPrimary : theme.colorScheme.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: isHighlighted
              ? theme.colorScheme.primary.withValues(alpha: 0.45)
              : borderColor,
          width: isHighlighted ? 1.3 : 1,
        ),
      ),
      child: Row(
        children: [
          Icon(
            row.icon,
            size: 20,
            color: isHighlighted ? theme.colorScheme.primary : secondaryText,
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Text(
              row.title,
              style: theme.textTheme.titleSmall?.copyWith(
                fontWeight: FontWeight.w700,
                color: isHighlighted ? theme.colorScheme.primary : null,
              ),
            ),
          ),
          Text(
            formatted,
            style: theme.textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.w700,
              color: isHighlighted ? theme.colorScheme.primary : null,
            ),
          ),
        ],
      ),
    );
  }
}

class _NightTimeMiniItem extends StatelessWidget {
  final IconData icon;
  final String label;
  final String timeText;
  final Color secondaryText;

  const _NightTimeMiniItem({
    required this.icon,
    required this.label,
    required this.timeText,
    required this.secondaryText,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Icon(icon, size: 14, color: secondaryText),
            const SizedBox(width: 6),
            Expanded(
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.labelSmall?.copyWith(
                  color: secondaryText,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 4),
        Text(
          timeText,
          style: theme.textTheme.titleSmall?.copyWith(
            fontWeight: FontWeight.w700,
          ),
        ),
      ],
    );
  }
}
