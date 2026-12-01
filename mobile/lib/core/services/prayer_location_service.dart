import 'dart:convert';
import 'dart:math' as math;
import 'package:adhan/adhan.dart';
import 'package:flutter/services.dart';
import 'package:geolocator/geolocator.dart';

class SavedPrayerLocation {
  final String nameAr;
  final String nameEn;
  final double latitude;
  final double longitude;
  final String methodKey;

  const SavedPrayerLocation({
    required this.nameAr,
    required this.nameEn,
    required this.latitude,
    required this.longitude,
    required this.methodKey,
  });

  static const SavedPrayerLocation defaultSanaa = SavedPrayerLocation(
    nameAr: 'صنعاء، اليمن',
    nameEn: "Sana'a, Yemen",
    latitude: 15.3694,
    longitude: 44.1910,
    methodKey: 'umm_al_qura',
  );

  factory SavedPrayerLocation.fromJson(Map<String, dynamic> map) {
    return SavedPrayerLocation(
      nameAr: map['name_ar'] as String? ?? defaultSanaa.nameAr,
      nameEn: map['name_en'] as String? ?? defaultSanaa.nameEn,
      latitude: (map['lat'] as num?)?.toDouble() ?? defaultSanaa.latitude,
      longitude: (map['lng'] as num?)?.toDouble() ?? defaultSanaa.longitude,
      methodKey: map['method'] as String? ?? defaultSanaa.methodKey,
    );
  }

  Map<String, dynamic> toJson() => {
        'name_ar': nameAr,
        'name_en': nameEn,
        'lat': latitude,
        'lng': longitude,
        'method': methodKey,
      };
}

class ScheduledPrayerEntry {
  final String nameAr;
  final String nameEn;
  final DateTime time;
  final bool isFajr;

  const ScheduledPrayerEntry({
    required this.nameAr,
    required this.nameEn,
    required this.time,
    required this.isFajr,
  });

  Map<String, dynamic> toNativeJson({required bool useArabic}) => {
        'name': useArabic ? nameAr : nameEn,
        'triggerEpochMs': time.millisecondsSinceEpoch,
        'isFajr': isFajr,
      };
}

class DailyPrayerSchedule {
  final DateTime date;
  final DateTime fajr;
  final DateTime sunrise;
  final DateTime dhuhr;
  final DateTime asr;
  final DateTime maghrib;
  final DateTime isha;
  final DateTime middleOfNight;
  final DateTime lastThirdOfNight;
  final String methodKey;

  const DailyPrayerSchedule({
    required this.date,
    required this.fajr,
    required this.sunrise,
    required this.dhuhr,
    required this.asr,
    required this.maghrib,
    required this.isha,
    required this.middleOfNight,
    required this.lastThirdOfNight,
    required this.methodKey,
  });
}

class PrayerLocationService {
  PrayerLocationService._();
  static final PrayerLocationService instance = PrayerLocationService._();

  Future<List<SavedPrayerLocation>> loadOfflineCities() async {
    final raw = await rootBundle.loadString('assets/data/cities_offline.json');
    final list = (jsonDecode(raw) as List).cast<Map<String, dynamic>>();
    return list.map(SavedPrayerLocation.fromJson).toList();
  }

  CalculationParameters _paramsForKey(String key) {
    switch (key) {
      case 'egyptian':
        return CalculationMethod.egyptian.getParameters();
      case 'muslim_world_league':
        return CalculationMethod.muslim_world_league.getParameters();
      case 'dubai':
        return CalculationMethod.dubai.getParameters();
      case 'qatar':
        return CalculationMethod.qatar.getParameters();
      case 'kuwait':
        return CalculationMethod.kuwait.getParameters();
      case 'turkey':
        return CalculationMethod.turkey.getParameters();
      case 'singapore':
        return CalculationMethod.singapore.getParameters();
      case 'karachi':
        return CalculationMethod.karachi.getParameters();
      case 'north_america':
        return CalculationMethod.north_america.getParameters();
      case 'umm_al_qura':
      default:
        return CalculationMethod.umm_al_qura.getParameters();
    }
  }

  /// Computes full daily schedule (including Sunrise and Sunnah night times).
  DailyPrayerSchedule computeScheduleForDate(
    SavedPrayerLocation location,
    DateTime date,
  ) {
    final coords = Coordinates(location.latitude, location.longitude);
    final params = _paramsForKey(location.methodKey);
    final dc = DateComponents(date.year, date.month, date.day);
    final pt = PrayerTimes(coords, dc, params);
    final sunnah = SunnahTimes(pt);
    return DailyPrayerSchedule(
      date: date,
      fajr: pt.fajr,
      sunrise: pt.sunrise,
      dhuhr: pt.dhuhr,
      asr: pt.asr,
      maghrib: pt.maghrib,
      isha: pt.isha,
      middleOfNight: sunnah.middleOfTheNight,
      lastThirdOfNight: sunnah.lastThirdOfTheNight,
      methodKey: location.methodKey,
    );
  }

  /// Computes today's and tomorrow's 5 Adhan times locally using astronomical coordinates.
  List<ScheduledPrayerEntry> computeUpcomingPrayers(
    SavedPrayerLocation location, {
    int daysAhead = 2,
  }) {
    final coords = Coordinates(location.latitude, location.longitude);
    final params = _paramsForKey(location.methodKey);
    final now = DateTime.now();
    final entries = <ScheduledPrayerEntry>[];

    for (var offset = 0; offset < daysAhead; offset++) {
      final date = now.add(Duration(days: offset));
      final dc = DateComponents(date.year, date.month, date.day);
      final pt = PrayerTimes(coords, dc, params);

      final dayPrayers = [
        ScheduledPrayerEntry(nameAr: 'الفجر', nameEn: 'Fajr', time: pt.fajr, isFajr: true),
        ScheduledPrayerEntry(nameAr: 'الظهر', nameEn: 'Dhuhr', time: pt.dhuhr, isFajr: false),
        ScheduledPrayerEntry(nameAr: 'العصر', nameEn: 'Asr', time: pt.asr, isFajr: false),
        ScheduledPrayerEntry(nameAr: 'المغرب', nameEn: 'Maghrib', time: pt.maghrib, isFajr: false),
        ScheduledPrayerEntry(nameAr: 'العشاء', nameEn: 'Isha', time: pt.isha, isFajr: false),
      ];

      for (final p in dayPrayers) {
        if (p.time.isAfter(now)) {
          entries.add(p);
        }
      }
    }

    return entries;
  }

  /// Exact true-North Qibla bearing in degrees (0..360) for a given location.
  double computeQiblaBearing(SavedPrayerLocation location) {
    final qibla = Qibla(Coordinates(location.latitude, location.longitude));
    return qibla.direction;
  }

  /// Great-circle distance in kilometers to the Holy Kaaba in Makkah.
  double distanceToKaabaKm(SavedPrayerLocation location) {
    const kaabaLat = 21.422487;
    const kaabaLng = 39.826206;
    const earthRadiusKm = 6371.0;

    final dLat = _degToRad(kaabaLat - location.latitude);
    final dLng = _degToRad(kaabaLng - location.longitude);
    final lat1 = _degToRad(location.latitude);
    final lat2 = _degToRad(kaabaLat);

    final a = math.sin(dLat / 2) * math.sin(dLat / 2) +
        math.cos(lat1) *
            math.cos(lat2) *
            math.sin(dLng / 2) *
            math.sin(dLng / 2);
    final c = 2 * math.atan2(math.sqrt(a), math.sqrt(1 - a));
    return earthRadiusKm * c;
  }

  double _degToRad(double deg) => deg * (math.pi / 180.0);

  Future<SavedPrayerLocation?> detectCurrentGpsLocation() async {
    final serviceEnabled = await Geolocator.isLocationServiceEnabled();
    if (!serviceEnabled) return null;

    var permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
    }
    if (permission == LocationPermission.denied ||
        permission == LocationPermission.deniedForever) {
      return null;
    }

    final pos = await Geolocator.getCurrentPosition(
      locationSettings: const LocationSettings(
        accuracy: LocationAccuracy.low,
        timeLimit: Duration(seconds: 12),
      ),
    );

    final latStr = pos.latitude.toStringAsFixed(2);
    final lngStr = pos.longitude.toStringAsFixed(2);
    return SavedPrayerLocation(
      nameAr: 'الموقع الحالي ($latStr, $lngStr)',
      nameEn: 'Current Location ($latStr, $lngStr)',
      latitude: pos.latitude,
      longitude: pos.longitude,
      methodKey: 'umm_al_qura',
    );
  }
}
