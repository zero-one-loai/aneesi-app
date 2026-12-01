class HisnGroup {
  final int id;
  final String arTitle;
  final String enTitle;
  final bool isFeatured;
  final String? featuredKey;
  final int duasCount;

  const HisnGroup({
    required this.id,
    required this.arTitle,
    required this.enTitle,
    required this.isFeatured,
    this.featuredKey,
    this.duasCount = 0,
  });

  factory HisnGroup.fromMap(Map<String, dynamic> map) {
    return HisnGroup(
      id: map['id'] as int,
      arTitle: map['ar_title'] as String,
      enTitle: map['en_title'] as String,
      isFeatured: (map['is_featured'] as int? ?? 0) == 1,
      featuredKey: map['featured_key'] as String?,
      duasCount: (map['duas_count'] as int?) ?? 0,
    );
  }
}

class HisnDua {
  final int id;
  final int groupId;
  final String arDua;
  final String arReference;
  final String enTranslation;
  final String enReference;
  final int repeatCount;
  final String? groupTitleAr;
  final String? groupTitleEn;

  const HisnDua({
    required this.id,
    required this.groupId,
    required this.arDua,
    required this.arReference,
    required this.enTranslation,
    required this.enReference,
    required this.repeatCount,
    this.groupTitleAr,
    this.groupTitleEn,
  });

  factory HisnDua.fromMap(Map<String, dynamic> map) {
    return HisnDua(
      id: map['id'] as int,
      groupId: map['group_id'] as int,
      arDua: map['ar_dua'] as String,
      arReference: (map['ar_reference'] as String?) ?? '',
      enTranslation: (map['en_translation'] as String?) ?? '',
      enReference: (map['en_reference'] as String?) ?? '',
      repeatCount: (map['repeat_count'] as int?) ?? 1,
      groupTitleAr: map['group_title_ar'] as String?,
      groupTitleEn: map['group_title_en'] as String?,
    );
  }
}
