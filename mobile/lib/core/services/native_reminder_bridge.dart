import 'dart:convert';
import 'package:flutter/services.dart';
import 'prayer_location_service.dart';

class ReminderPermissionsStatus {
  final bool overlayGranted;
  final bool notificationsGranted;
  final bool exactAlarmGranted;

  const ReminderPermissionsStatus({
    required this.overlayGranted,
    required this.notificationsGranted,
    required this.exactAlarmGranted,
  });

  bool get allGranted =>
      overlayGranted && notificationsGranted && exactAlarmGranted;
}

class NativeReminderBridge {
  NativeReminderBridge._();
  static final NativeReminderBridge instance = NativeReminderBridge._();

  static const MethodChannel _channel =
      MethodChannel('com.zeroone.aneesi/reminders');

  Future<ReminderPermissionsStatus> checkPermissions() async {
    try {
      final res =
          await _channel.invokeMapMethod<String, dynamic>('checkPermissions');
      return ReminderPermissionsStatus(
        overlayGranted: res?['overlayGranted'] == true,
        notificationsGranted: res?['notificationsGranted'] == true,
        exactAlarmGranted: res?['exactAlarmGranted'] == true,
      );
    } catch (_) {
      return const ReminderPermissionsStatus(
        overlayGranted: false,
        notificationsGranted: false,
        exactAlarmGranted: false,
      );
    }
  }

  Future<void> requestOverlayPermission() async {
    try {
      await _channel.invokeMethod('requestOverlayPermission');
    } catch (_) {}
  }

  Future<void> requestNotificationPermission() async {
    try {
      await _channel.invokeMethod('requestNotificationPermission');
    } catch (_) {}
  }

  Future<void> requestExactAlarmPermission() async {
    try {
      await _channel.invokeMethod('requestExactAlarmPermission');
    } catch (_) {}
  }

  Future<void> configureAzkarReminder({
    required bool enabled,
    required int intervalMinutes,
    required bool useArabic,
  }) async {
    try {
      final azkarJson =
          await rootBundle.loadString('assets/data/screen_azkar.json');
      await _channel.invokeMethod('configureAzkarReminder', {
        'enabled': enabled,
        'intervalMinutes': intervalMinutes,
        'azkarJson': azkarJson,
        'useArabic': useArabic,
      });
    } catch (_) {}
  }

  Future<void> configureQuietHours({
    required bool enabled,
    required int startHour,
    required int endHour,
  }) async {
    try {
      await _channel.invokeMethod('configureQuietHours', {
        'enabled': enabled,
        'startHour': startHour,
        'endHour': endHour,
      });
    } catch (_) {}
  }

  Future<void> configureSalawatReminder({
    required bool enabled,
    required int intervalMinutes,
    required bool muteAtNight,
  }) async {
    try {
      await _channel.invokeMethod('configureSalawatReminder', {
        'enabled': enabled,
        'intervalMinutes': intervalMinutes,
        'muteAtNight': muteAtNight,
      });
    } catch (_) {}
  }

  Future<void> previewSalawatSound() async {
    try {
      await _channel.invokeMethod('previewSalawatSound');
    } catch (_) {}
  }

  Future<bool> previewAzkarOverlay({
    required String text,
    required String source,
  }) async {
    try {
      final ok = await _channel.invokeMethod<bool>('previewAzkarOverlay', {
        'text': text,
        'source': source,
      });
      return ok ?? false;
    } catch (_) {
      return false;
    }
  }

  Future<void> scheduleAdhanAlarms({
    required bool enabled,
    required SavedPrayerLocation location,
    required bool useArabic,
  }) async {
    try {
      final upcoming = enabled
          ? PrayerLocationService.instance.computeUpcomingPrayers(location)
          : <ScheduledPrayerEntry>[];
      final prayersJson = jsonEncode(
        upcoming.map((e) => e.toNativeJson(useArabic: useArabic)).toList(),
      );
      await _channel.invokeMethod('scheduleAdhanAlarms', {
        'enabled': enabled,
        'locationLabel': useArabic ? location.nameAr : location.nameEn,
        'prayersJson': prayersJson,
      });
    } catch (_) {}
  }

  Future<void> previewAdhanAlarm({
    required String prayerName,
    required String locationLabel,
    bool isFajr = false,
  }) async {
    try {
      await _channel.invokeMethod('previewAdhanAlarm', {
        'prayerName': prayerName,
        'locationLabel': locationLabel,
        'isFajr': isFajr,
      });
    } catch (_) {}
  }
}
