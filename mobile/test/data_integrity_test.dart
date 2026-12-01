import 'dart:convert';
import 'dart:io';
import 'package:crypto/crypto.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('Verified Quran SQLite and metadata match SHA-256 manifest', () async {
    final manifestFile = File('assets/data/manifest_sha256.json');
    expect(manifestFile.existsSync(), isTrue);

    final manifest =
        jsonDecode(await manifestFile.readAsString()) as Map<String, dynamic>;

    final dbFile = File('assets/data/quran_uthmani.sqlite');
    expect(dbFile.existsSync(), isTrue);

    final dbSha = sha256.convert(await dbFile.readAsBytes()).toString();
    expect(dbSha, manifest['quran_uthmani.sqlite']['sha256']);
    expect(manifest['quran_uthmani.sqlite']['surahs'], 114);
    expect(manifest['quran_uthmani.sqlite']['ayahs'], 6236);

    final hisnFile = File('assets/data/hisnul_verified.sqlite');
    expect(hisnFile.existsSync(), isTrue);
    final hisnSha = sha256.convert(await hisnFile.readAsBytes()).toString();
    expect(hisnSha, manifest['hisnul_verified.sqlite']['sha256']);
    expect(manifest['hisnul_verified.sqlite']['groups'], 134);
  });
}
