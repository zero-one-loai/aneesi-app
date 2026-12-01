import 'dart:convert';
import 'dart:io';
import 'package:crypto/crypto.dart';
import 'package:flutter/services.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:sqflite/sqflite.dart';
import '../models/hisn_models.dart';

class HisnSearchResult {
  final List<HisnGroup> matchingGroups;
  final List<HisnDua> matchingDuas;

  const HisnSearchResult({
    required this.matchingGroups,
    required this.matchingDuas,
  });
}

/// Read-only verified Hisn al-Muslim database service with SHA-256 verification.
class HisnDatabaseService {
  HisnDatabaseService._();
  static final HisnDatabaseService instance = HisnDatabaseService._();

  static const String _dbAssetPath = 'assets/data/hisnul_verified.sqlite';
  static const String _manifestAssetPath = 'assets/data/manifest_sha256.json';
  static const String _dbFileName = 'hisnul_verified_v1.sqlite';

  Database? _db;

  Future<Database> get database async {
    if (_db != null && _db!.isOpen) return _db!;
    _db = await _initDatabase();
    return _db!;
  }

  Future<Database> _initDatabase() async {
    final docsDir = await getApplicationDocumentsDirectory();
    final dbPath = p.join(docsDir.path, _dbFileName);

    final manifestStr = await rootBundle.loadString(_manifestAssetPath);
    final manifest = jsonDecode(manifestStr) as Map<String, dynamic>;
    final expectedSha =
        (manifest['hisnul_verified.sqlite'] as Map<String, dynamic>)['sha256']
            as String;

    final file = File(dbPath);
    bool needsCopy = !await file.exists();
    if (!needsCopy) {
      final existingBytes = await file.readAsBytes();
      final existingSha = sha256.convert(existingBytes).toString();
      if (existingSha != expectedSha) {
        needsCopy = true;
      }
    }

    if (needsCopy) {
      final byteData = await rootBundle.load(_dbAssetPath);
      final bytes = byteData.buffer.asUint8List(
        byteData.offsetInBytes,
        byteData.lengthInBytes,
      );
      final assetSha = sha256.convert(bytes).toString();
      if (assetSha != expectedSha) {
        throw StateError('Hisn al-Muslim database integrity check failed.');
      }
      await file.writeAsBytes(bytes, flush: true);
    }

    return openDatabase(dbPath, readOnly: true);
  }

  Future<List<HisnGroup>> getFeaturedGroups() async {
    final db = await database;
    final rows = await db.rawQuery('''
      SELECT g.*, COUNT(d.id) AS duas_count
      FROM dua_group g
      LEFT JOIN dua d ON d.group_id = g.id
      WHERE g.is_featured = 1
      GROUP BY g.id
      ORDER BY CASE g.featured_key
        WHEN 'morning' THEN 1
        WHEN 'evening' THEN 2
        WHEN 'sleep' THEN 3
        WHEN 'after_prayer' THEN 4
        ELSE 5
      END
    ''');
    return rows.map(HisnGroup.fromMap).toList();
  }

  Future<List<HisnGroup>> getAllChapters() async {
    final db = await database;
    final rows = await db.rawQuery('''
      SELECT g.*, COUNT(d.id) AS duas_count
      FROM dua_group g
      LEFT JOIN dua d ON d.group_id = g.id
      WHERE g.id <= 132
      GROUP BY g.id
      ORDER BY g.id ASC
    ''');
    return rows.map(HisnGroup.fromMap).toList();
  }

  Future<List<HisnDua>> getDuasByGroup(int groupId) async {
    final db = await database;
    final rows = await db.rawQuery('''
      SELECT d.*, g.ar_title AS group_title_ar, g.en_title AS group_title_en
      FROM dua d
      JOIN dua_group g ON g.id = d.group_id
      WHERE d.group_id = ?
      ORDER BY d.id ASC
    ''', [groupId]);
    return rows.map(HisnDua.fromMap).toList();
  }

  Future<List<HisnDua>> getDuasByIds(Set<int> ids) async {
    if (ids.isEmpty) return [];
    final db = await database;
    final placeholders = List.filled(ids.length, '?').join(',');
    final rows = await db.rawQuery('''
      SELECT d.*, g.ar_title AS group_title_ar, g.en_title AS group_title_en
      FROM dua d
      JOIN dua_group g ON g.id = d.group_id
      WHERE d.id IN ($placeholders)
      ORDER BY d.id ASC
    ''', ids.toList());
    return rows.map(HisnDua.fromMap).toList();
  }

  String _normalizeArabic(String input) {
    return input
        .replaceAll(RegExp(r'[\u064B-\u065F\u0670\u06D6-\u06ED]'), '')
        .replaceAll('أ', 'ا')
        .replaceAll('إ', 'ا')
        .replaceAll('آ', 'ا')
        .replaceAll('ٱ', 'ا')
        .replaceAll('ة', 'ه')
        .replaceAll('ى', 'ي')
        .trim()
        .toLowerCase();
  }

  Future<HisnSearchResult> searchAll(String query) async {
    final qRaw = query.trim().toLowerCase();
    final qNorm = _normalizeArabic(query);
    if (qRaw.isEmpty) {
      return const HisnSearchResult(matchingGroups: [], matchingDuas: []);
    }

    final db = await database;
    final groupRows = await db.rawQuery('''
      SELECT g.*, COUNT(d.id) AS duas_count
      FROM dua_group g
      LEFT JOIN dua d ON d.group_id = g.id
      GROUP BY g.id
      ORDER BY g.id ASC
    ''');
    final allGroups = groupRows.map(HisnGroup.fromMap).toList();
    final matchingGroups = allGroups.where((g) {
      return _normalizeArabic(g.arTitle).contains(qNorm) ||
          g.enTitle.toLowerCase().contains(qRaw) ||
          g.id.toString() == qRaw;
    }).toList();

    final duaRows = await db.rawQuery('''
      SELECT d.*, g.ar_title AS group_title_ar, g.en_title AS group_title_en
      FROM dua d
      JOIN dua_group g ON g.id = d.group_id
      WHERE d.group_id <= 132
      ORDER BY d.id ASC
    ''');
    final matchingDuas = duaRows
        .map(HisnDua.fromMap)
        .where((d) {
          return _normalizeArabic(d.arDua).contains(qNorm) ||
              d.enTranslation.toLowerCase().contains(qRaw);
        })
        .take(40)
        .toList();

    return HisnSearchResult(
      matchingGroups: matchingGroups,
      matchingDuas: matchingDuas,
    );
  }
}
