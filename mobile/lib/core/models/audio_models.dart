class ReciterSurah {
  final int surahId;
  final String nameAr;
  final String nameEn;
  final int versesCount;
  final int durationSec;
  final int sizeBytes;
  final String assetPath;

  const ReciterSurah({
    required this.surahId,
    required this.nameAr,
    required this.nameEn,
    required this.versesCount,
    required this.durationSec,
    required this.sizeBytes,
    required this.assetPath,
  });

  factory ReciterSurah.fromJson(Map<String, dynamic> map) {
    return ReciterSurah(
      surahId: map['surah_id'] as int,
      nameAr: map['name_ar'] as String,
      nameEn: map['name_en'] as String,
      versesCount: map['verses_count'] as int,
      durationSec: map['duration_sec'] as int,
      sizeBytes: map['size_bytes'] as int,
      assetPath: map['asset_path'] as String,
    );
  }
}

class ReciterInfo {
  final String id;
  final String nameAr;
  final String nameEn;
  final String riwayaAr;
  final String riwayaEn;
  final String imageAsset;
  final int surahsCount;
  final double totalMb;
  final List<ReciterSurah> surahs;

  const ReciterInfo({
    required this.id,
    required this.nameAr,
    required this.nameEn,
    required this.riwayaAr,
    required this.riwayaEn,
    required this.imageAsset,
    required this.surahsCount,
    required this.totalMb,
    required this.surahs,
  });

  factory ReciterInfo.fromJson(Map<String, dynamic> map) {
    final list = (map['surahs'] as List)
        .cast<Map<String, dynamic>>()
        .map(ReciterSurah.fromJson)
        .toList();
    return ReciterInfo(
      id: map['id'] as String,
      nameAr: map['name_ar'] as String,
      nameEn: map['name_en'] as String,
      riwayaAr: map['riwaya_ar'] as String,
      riwayaEn: map['riwaya_en'] as String,
      imageAsset: map['image_asset'] as String,
      surahsCount: map['surahs_count'] as int,
      totalMb: (map['total_mb'] as num).toDouble(),
      surahs: list,
    );
  }
}

class CustomAudioPlaylist {
  final String id;
  final String reciterId;
  final String name;
  final List<int> surahIds;
  final DateTime createdAt;

  const CustomAudioPlaylist({
    required this.id,
    required this.reciterId,
    required this.name,
    required this.surahIds,
    required this.createdAt,
  });

  factory CustomAudioPlaylist.fromJson(Map<String, dynamic> map) {
    return CustomAudioPlaylist(
      id: map['id'] as String,
      reciterId: map['reciter_id'] as String,
      name: map['name'] as String,
      surahIds: (map['surah_ids'] as List).cast<int>(),
      createdAt: DateTime.tryParse(map['created_at'] as String? ?? '') ??
          DateTime.now(),
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'reciter_id': reciterId,
        'name': name,
        'surah_ids': surahIds,
        'created_at': createdAt.toIso8601String(),
      };
}

class LastAudioSession {
  final String reciterId;
  final int surahId;
  final int positionMs;

  const LastAudioSession({
    required this.reciterId,
    required this.surahId,
    required this.positionMs,
  });

  factory LastAudioSession.fromJson(Map<String, dynamic> map) {
    return LastAudioSession(
      reciterId: map['reciter_id'] as String,
      surahId: map['surah_id'] as int,
      positionMs: map['position_ms'] as int? ?? 0,
    );
  }

  Map<String, dynamic> toJson() => {
        'reciter_id': reciterId,
        'surah_id': surahId,
        'position_ms': positionMs,
      };
}
