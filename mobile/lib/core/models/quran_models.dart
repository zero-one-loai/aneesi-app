class Surah {
  final int id;
  final String nameAr;
  final String nameEn;
  final String nameComplex;
  final String meaningEn;
  final String revelationPlace;
  final int revelationOrder;
  final int versesCount;
  final bool bismillahPre;
  final int pageStart;
  final int pageEnd;
  final String searchTags;

  const Surah({
    required this.id,
    required this.nameAr,
    required this.nameEn,
    required this.nameComplex,
    required this.meaningEn,
    required this.revelationPlace,
    required this.revelationOrder,
    required this.versesCount,
    required this.bismillahPre,
    required this.pageStart,
    required this.pageEnd,
    required this.searchTags,
  });

  factory Surah.fromMap(Map<String, dynamic> map) {
    return Surah(
      id: map['id'] as int,
      nameAr: map['name_ar'] as String,
      nameEn: map['name_en'] as String,
      nameComplex: map['name_complex'] as String,
      meaningEn: map['meaning_en'] as String,
      revelationPlace: map['revelation_place'] as String,
      revelationOrder: map['revelation_order'] as int,
      versesCount: map['verses_count'] as int,
      bismillahPre: (map['bismillah_pre'] as int) == 1,
      pageStart: map['page_start'] as int,
      pageEnd: map['page_end'] as int,
      searchTags: (map['search_tags'] as String?) ?? '',
    );
  }

  bool get isMeccan => revelationPlace.toLowerCase() == 'makkah';
}

class Ayah {
  final int id;
  final int surahId;
  final int ayahNumber;
  final String verseKey;
  final String textUthmani;
  final int pageNumber;
  final int juzNumber;
  final int hizbQuarter;
  final int rukuNumber;
  final int manzilNumber;
  final bool isSajda;
  final String? sajdaType;

  const Ayah({
    required this.id,
    required this.surahId,
    required this.ayahNumber,
    required this.verseKey,
    required this.textUthmani,
    required this.pageNumber,
    required this.juzNumber,
    required this.hizbQuarter,
    required this.rukuNumber,
    required this.manzilNumber,
    required this.isSajda,
    this.sajdaType,
  });

  factory Ayah.fromMap(Map<String, dynamic> map) {
    return Ayah(
      id: map['id'] as int,
      surahId: map['surah_id'] as int,
      ayahNumber: map['ayah_number'] as int,
      verseKey: map['verse_key'] as String,
      textUthmani: map['text_uthmani'] as String,
      pageNumber: map['page_number'] as int,
      juzNumber: map['juz_number'] as int,
      hizbQuarter: map['hizb_quarter'] as int,
      rukuNumber: map['ruku_number'] as int,
      manzilNumber: map['manzil_number'] as int,
      isSajda: (map['is_sajda'] as int) == 1,
      sajdaType: map['sajda_type'] as String?,
    );
  }
}

class ReadingBookmark {
  final int surahId;
  final int ayahNumber;
  final String surahNameAr;
  final String surahNameEn;
  final DateTime updatedAt;

  const ReadingBookmark({
    required this.surahId,
    required this.ayahNumber,
    required this.surahNameAr,
    required this.surahNameEn,
    required this.updatedAt,
  });
}
