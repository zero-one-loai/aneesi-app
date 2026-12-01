import 'dart:convert';
import 'dart:io';
import 'package:crypto/crypto.dart';
import 'package:flutter/services.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:sqflite/sqflite.dart';
import '../models/quran_models.dart';

/// Read-only verified Quran database service with SHA-256 asset integrity verification.
class QuranDatabaseService {
  QuranDatabaseService._();
  static final QuranDatabaseService instance = QuranDatabaseService._();

  static const String _dbAssetPath = 'assets/data/quran_uthmani.sqlite';
  static const String _manifestAssetPath = 'assets/data/manifest_sha256.json';
  static const String _dbFileName = 'quran_uthmani_verified_v1.sqlite';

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
        (manifest['quran_uthmani.sqlite'] as Map<String, dynamic>)['sha256']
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
        throw StateError('Quran database integrity check failed.');
      }
      await file.writeAsBytes(bytes, flush: true);
    }

    return openDatabase(dbPath, readOnly: true);
  }

  Future<List<Surah>> getAllSurahs() async {
    final db = await database;
    final rows = await db.query('surahs', orderBy: 'id ASC');
    return rows.map(Surah.fromMap).toList();
  }

  Future<Surah?> getSurahById(int surahId) async {
    final db = await database;
    final rows = await db.query(
      'surahs',
      where: 'id = ?',
      whereArgs: [surahId],
      limit: 1,
    );
    if (rows.isEmpty) return null;
    return Surah.fromMap(rows.first);
  }

  Future<List<Ayah>> getAyahsBySurah(int surahId) async {
    final db = await database;
    final rows = await db.query(
      'ayahs',
      where: 'surah_id = ?',
      whereArgs: [surahId],
      orderBy: 'ayah_number ASC',
    );
    return rows.map(Ayah.fromMap).toList();
  }

  Future<List<Map<String, dynamic>>> getJuzDirectory() async {
    final raw = await rootBundle.loadString('assets/data/quran_meta.json');
    final decoded = jsonDecode(raw) as Map<String, dynamic>;
    return (decoded['juzs'] as List).cast<Map<String, dynamic>>();
  }
}
