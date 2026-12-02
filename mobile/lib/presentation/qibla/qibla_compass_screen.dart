import 'dart:async';
import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import '../../app/app_controller.dart';
import '../../core/constants/app_identity.dart';
import '../../core/services/prayer_location_service.dart';

class QiblaCompassScreen extends StatefulWidget {
  final AppController controller;

  const QiblaCompassScreen({super.key, required this.controller});

  @override
  State<QiblaCompassScreen> createState() => _QiblaCompassScreenState();
}

class _QiblaCompassScreenState extends State<QiblaCompassScreen> {
  static const EventChannel _compassChannel =
      EventChannel('com.zeroone.aneesi/compass');

  final PrayerLocationService _service = PrayerLocationService.instance;
  StreamSubscription<dynamic>? _sub;

  bool _sensorAvailable = true;
  double _heading = 0.0;
  int _accuracy = 2;
  bool _wasAligned = false;
  bool _detectingGps = false;

  @override
  void initState() {
    super.initState();
    _sub = _compassChannel.receiveBroadcastStream().listen(
      (dynamic event) {
        if (!mounted || event is! Map) return;
        final available = event['available'] != false;
        final heading = (event['heading'] as num?)?.toDouble() ?? 0.0;
        final accuracy = (event['accuracy'] as num?)?.toInt() ?? 2;

        final qiblaBearing =
            _service.computeQiblaBearing(widget.controller.savedLocation);
        final diff = _shortestAngleDiff(heading, qiblaBearing).abs();
        final alignedNow = available && diff <= 3.0;

        if (alignedNow && !_wasAligned) {
          HapticFeedback.lightImpact();
        }
        _wasAligned = alignedNow;

        setState(() {
          _sensorAvailable = available;
          _heading = heading;
          _accuracy = accuracy;
        });
      },
      onError: (_) {
        if (!mounted) return;
        setState(() => _sensorAvailable = false);
      },
    );
  }

  @override
  void dispose() {
    _sub?.cancel();
    super.dispose();
  }

  double _shortestAngleDiff(double a, double b) {
    return ((b - a + 540.0) % 360.0) - 180.0;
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

        final loc = widget.controller.savedLocation;
        final qiblaBearing = _service.computeQiblaBearing(loc);
        final distanceKm = _service.distanceToKaabaKm(loc).round();
        final angleDiff = _shortestAngleDiff(_heading, qiblaBearing);
        final isAligned = _sensorAvailable && angleDiff.abs() <= 3.0;

        return Scaffold(
          appBar: AppBar(
            title: Text(
              l10n.cardQibla,
              style: const TextStyle(fontWeight: FontWeight.w700),
            ),
          ),
          body: ListView(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 28),
            children: [
              // Location selector card
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(14),
                  child: Column(
                    children: [
                      Row(
                        children: [
                          Icon(
                            LucideIcons.mapPin,
                            size: 18,
                            color: theme.colorScheme.primary,
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              l10n.isArabic ? loc.nameAr : loc.nameEn,
                              style: theme.textTheme.titleSmall?.copyWith(
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                          Text(
                            '$distanceKm ${l10n.kmUnit}',
                            style: theme.textTheme.labelMedium?.copyWith(
                              color: secondaryText,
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
              const SizedBox(height: 18),

              // Alignment status banner
              Center(
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 220),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 9,
                  ),
                  decoration: BoxDecoration(
                    color: isAligned
                        ? AppColors.success.withValues(alpha: 0.14)
                        : theme.colorScheme.surface,
                    borderRadius: BorderRadius.circular(24),
                    border: Border.all(
                      color: isAligned ? AppColors.success : borderColor,
                      width: isAligned ? 1.4 : 1,
                    ),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        isAligned
                            ? LucideIcons.checkCircle2
                            : LucideIcons.compass,
                        size: 17,
                        color: isAligned
                            ? AppColors.success
                            : theme.colorScheme.primary,
                      ),
                      const SizedBox(width: 8),
                      Text(
                        !_sensorAvailable
                            ? l10n.compassUnavailable
                            : isAligned
                                ? l10n.qiblaAlignedMsg
                                : l10n.qiblaRotateHint,
                        style: theme.textTheme.labelLarge?.copyWith(
                          color: isAligned ? AppColors.success : null,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 20),

              // Compass Dial
              Center(
                child: SizedBox(
                  width: 290,
                  height: 290,
                  child: Stack(
                    alignment: Alignment.center,
                    children: [
                      // Fixed top phone-heading pointer
                      Positioned(
                        top: 2,
                        child: Container(
                          width: 4,
                          height: 16,
                          decoration: BoxDecoration(
                            color: isAligned ? AppColors.success : accentColor,
                            borderRadius: BorderRadius.circular(2),
                          ),
                        ),
                      ),
                      // Rotating compass dial (rotates opposite to device heading)
                      Transform.rotate(
                        angle: -_heading * (math.pi / 180.0),
                        child: CustomPaint(
                          size: const Size(276, 276),
                          painter: _CompassDialPainter(
                            qiblaBearingDeg: qiblaBearing,
                            isAligned: isAligned,
                            surfaceColor: theme.colorScheme.surface,
                            borderColor: borderColor,
                            primaryColor: theme.colorScheme.primary,
                            accentColor: accentColor,
                            textColor: theme.colorScheme.onSurface,
                            secondaryTextColor: secondaryText,
                          ),
                        ),
                      ),
                      // Center Qibla degree pill
                      Container(
                        width: 96,
                        height: 96,
                        decoration: BoxDecoration(
                          color: isAligned ? softPrimary : theme.colorScheme.surface,
                          shape: BoxShape.circle,
                          border: Border.all(
                            color: isAligned
                                ? AppColors.success
                                : borderColor,
                            width: isAligned ? 2 : 1,
                          ),
                        ),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Text(
                              '${qiblaBearing.round()}°',
                              style: theme.textTheme.headlineSmall?.copyWith(
                                fontWeight: FontWeight.w700,
                                color: isAligned
                                    ? AppColors.success
                                    : theme.colorScheme.primary,
                              ),
                            ),
                            Text(
                              l10n.qiblaAngleLabel,
                              style: theme.textTheme.labelSmall?.copyWith(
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
              const SizedBox(height: 20),

              // Live telemetry readouts
              Row(
                children: [
                  Expanded(
                    child: _StatCard(
                      label: l10n.qiblaAngleLabel,
                      value: '${qiblaBearing.toStringAsFixed(1)}°',
                      borderColor: borderColor,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: _StatCard(
                      label: l10n.deviceHeadingLabel,
                      value: _sensorAvailable
                          ? '${_heading.toStringAsFixed(0)}°'
                          : '--',
                      borderColor: borderColor,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),

              // Calibration guidance card
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: theme.colorScheme.surface,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(
                    color: _accuracy <= 1
                        ? AppColors.warning.withValues(alpha: 0.6)
                        : borderColor,
                  ),
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(
                      _accuracy <= 1
                          ? LucideIcons.alertTriangle
                          : LucideIcons.info,
                      size: 18,
                      color:
                          _accuracy <= 1 ? AppColors.warning : secondaryText,
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        l10n.qiblaCalibrationTip,
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: secondaryText,
                          height: 1.55,
                        ),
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

class _StatCard extends StatelessWidget {
  final String label;
  final String value;
  final Color borderColor;

  const _StatCard({
    required this.label,
    required this.value,
    required this.borderColor,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: borderColor),
      ),
      child: Column(
        children: [
          Text(
            label,
            style: theme.textTheme.labelMedium?.copyWith(
              color: theme.textTheme.bodySmall?.color?.withValues(alpha: 0.7),
            ),
          ),
          const SizedBox(height: 4),
          Text(
            value,
            style: theme.textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}

class _CompassDialPainter extends CustomPainter {
  final double qiblaBearingDeg;
  final bool isAligned;
  final Color surfaceColor;
  final Color borderColor;
  final Color primaryColor;
  final Color accentColor;
  final Color textColor;
  final Color secondaryTextColor;

  const _CompassDialPainter({
    required this.qiblaBearingDeg,
    required this.isAligned,
    required this.surfaceColor,
    required this.borderColor,
    required this.primaryColor,
    required this.accentColor,
    required this.textColor,
    required this.secondaryTextColor,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = size.width / 2 - 6;

    // Dial base circle
    final bgPaint = Paint()..color = surfaceColor;
    final ringPaint = Paint()
      ..color = isAligned ? AppColors.success : borderColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = isAligned ? 2.2 : 1.4;
    canvas.drawCircle(center, radius, bgPaint);
    canvas.drawCircle(center, radius, ringPaint);

    // Degree ticks
    for (var deg = 0; deg < 360; deg += 5) {
      final rad = (deg - 90) * math.pi / 180.0;
      final isMajor = deg % 30 == 0;
      final tickLen = isMajor ? 11.0 : 5.0;
      final p1 = Offset(
        center.dx + (radius - tickLen) * math.cos(rad),
        center.dy + (radius - tickLen) * math.sin(rad),
      );
      final p2 = Offset(
        center.dx + (radius - 2) * math.cos(rad),
        center.dy + (radius - 2) * math.sin(rad),
      );
      final tickPaint = Paint()
        ..color = isMajor ? secondaryTextColor : borderColor
        ..strokeWidth = isMajor ? 1.8 : 1.0;
      canvas.drawLine(p1, p2, tickPaint);
    }

    // Cardinal directions (N, E, S, W)
    const cardinals = {0: 'N', 90: 'E', 180: 'S', 270: 'W'};
    cardinals.forEach((deg, label) {
      final rad = (deg - 90) * math.pi / 180.0;
      final pos = Offset(
        center.dx + (radius - 24) * math.cos(rad),
        center.dy + (radius - 24) * math.sin(rad),
      );
      final tp = TextPainter(
        text: TextSpan(
          text: label,
          style: TextStyle(
            color: deg == 0 ? AppColors.error : secondaryTextColor,
            fontSize: 13,
            fontWeight: FontWeight.w700,
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      tp.paint(canvas, pos - Offset(tp.width / 2, tp.height / 2));
    });

    // Qibla direction arrow & Kaaba square marker on the dial
    final qRad = (qiblaBearingDeg - 90) * math.pi / 180.0;
    final lineEnd = Offset(
      center.dx + (radius - 42) * math.cos(qRad),
      center.dy + (radius - 42) * math.sin(qRad),
    );
    final qColor = isAligned ? AppColors.success : primaryColor;
    final arrowPaint = Paint()
      ..color = qColor
      ..strokeWidth = 3.0
      ..strokeCap = StrokeCap.round;
    canvas.drawLine(center, lineEnd, arrowPaint);

    // Kaaba miniature geometric marker at tip
    final kaabaCenter = Offset(
      center.dx + (radius - 36) * math.cos(qRad),
      center.dy + (radius - 36) * math.sin(qRad),
    );
    final kaabaRect = Rect.fromCenter(center: kaabaCenter, width: 16, height: 16);
    canvas.drawRRect(
      RRect.fromRectAndRadius(kaabaRect, const Radius.circular(3)),
      Paint()..color = qColor,
    );
    canvas.drawLine(
      Offset(kaabaRect.left + 2, kaabaRect.top + 5),
      Offset(kaabaRect.right - 2, kaabaRect.top + 5),
      Paint()
        ..color = accentColor
        ..strokeWidth = 2,
    );
  }

  @override
  bool shouldRepaint(covariant _CompassDialPainter oldDelegate) {
    return oldDelegate.qiblaBearingDeg != qiblaBearingDeg ||
        oldDelegate.isAligned != isAligned;
  }
}
