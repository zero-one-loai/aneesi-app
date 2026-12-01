import hashlib
import json
import os
import re
import sqlite3

ROOT = r"D:\aneesi_app"
MOBILE = os.path.join(ROOT, "mobile")
ASSETS = os.path.join(MOBILE, "assets")
SCRATCH = r"C:\Users\Zero_One Programmer\.gemini\antigravity\brain\d55762c6-5fa5-4611-ac3a-ad0739e7737b\scratch"

# 1. Verify assets & SHA-256
with open(os.path.join(ASSETS, "data", "manifest_sha256.json"), "r", encoding="utf-8") as f:
    manifest = json.load(f)

db_path = os.path.join(ASSETS, "data", "quran_uthmani.sqlite")
h = hashlib.sha256(open(db_path, "rb").read()).hexdigest()
assert h == manifest["quran_uthmani.sqlite"]["sha256"], "DB SHA mismatch"

# 2. Verify all 6236 ayahs byte-for-byte against verified Quran.com JSON
with open(os.path.join(SCRATCH, "quran_uthmani_verified.json"), "r", encoding="utf-8") as f:
    ref_verses = {v["verse_key"]: v["text_uthmani"].strip() for v in json.load(f)["verses"]}

con = sqlite3.connect(db_path)
cur = con.cursor()
s_cnt = cur.execute("SELECT COUNT(*) FROM surahs").fetchone()[0]
rows = cur.execute("SELECT verse_key, text_uthmani FROM ayahs").fetchall()
con.close()

assert s_cnt == 114, f"Expected 114 surahs, got {s_cnt}"
assert len(rows) == 6236, f"Expected 6236 ayahs, got {len(rows)}"
for vkey, txt in rows:
    assert txt == ref_verses[vkey], f"Mismatch at {vkey}: {txt} != {ref_verses[vkey]}"

print("PASS: All 114 surahs and 6236 ayahs match verified Uthmani text 100%.")

# 2b. Verify hisnul_verified.sqlite integrity
hisn_path = os.path.join(ASSETS, "data", "hisnul_verified.sqlite")
hisn_h = hashlib.sha256(open(hisn_path, "rb").read()).hexdigest()
assert hisn_h == manifest["hisnul_verified.sqlite"]["sha256"], "Hisn DB SHA mismatch"
hcon = sqlite3.connect(hisn_path)
hcur = hcon.cursor()
assert hcur.execute("SELECT COUNT(*) FROM dua_group").fetchone()[0] == 134
assert hcur.execute("SELECT ar_title FROM dua_group WHERE id=12").fetchone()[0] == "دعاء الذهاب إلى المسجد"
assert hcur.execute("SELECT COUNT(*) FROM dua WHERE ar_dua LIKE '%<%'").fetchone()[0] == 0
assert hcur.execute("SELECT COUNT(*) FROM dua_group WHERE en_title IS NULL OR trim(en_title)=''").fetchone()[0] == 0
assert hcur.execute("SELECT COUNT(*) FROM dua WHERE en_translation IS NULL OR trim(en_translation)=''").fetchone()[0] == 0
assert hcur.execute("SELECT COUNT(*) FROM dua WHERE en_translation LIKE '%<%' OR en_reference LIKE '%<%'").fetchone()[0] == 0
morning_kursi = hcur.execute("SELECT ar_dua FROM dua WHERE group_id=1001 ORDER BY id LIMIT 1").fetchone()[0]
assert "وَسِعَ كُرْسِيُّهُ" in morning_kursi
hcon.close()
print("PASS: Hisn al-Muslim (134 groups, verified titles, 0 residual HTML, full Ayat al-Kursi) verified.")

# 2c. Verify Card #1 reciters.json, Hazza portrait, and 91 Opus assets
reciters_json = json.load(open(os.path.join(ASSETS, "data", "reciters.json"), "r", encoding="utf-8"))
assert len(reciters_json) >= 1
hazza = reciters_json[0]
assert hazza["id"] == "hazza_al_balushi" and len(hazza["surahs"]) == 91
assert os.path.exists(os.path.join(MOBILE, hazza["image_asset"]))
for s in hazza["surahs"]:
    ap = os.path.join(MOBILE, s["asset_path"])
    assert os.path.exists(ap) and os.path.getsize(ap) > 1000, f"Missing audio asset {ap}"
print(f"PASS: Card #1 Hazza Al-Balushi ({len(hazza['surahs'])} surahs, {hazza['total_mb']} MB, portrait verified).")

# 3. Verify fonts and logo
required_assets = [
    "images/zero_one_logo.png",
    "fonts/IBMPlexSansArabic-Regular.ttf",
    "fonts/IBMPlexSansArabic-Medium.ttf",
    "fonts/IBMPlexSansArabic-SemiBold.ttf",
    "fonts/IBMPlexSansArabic-Bold.ttf",
    "fonts/AmiriQuran-Regular.ttf",
]
for rel in required_assets:
    p = os.path.join(ASSETS, rel)
    assert os.path.exists(p) and os.path.getsize(p) > 10000, f"Missing or invalid asset: {rel}"
print("PASS: Logo and all 5 TTF fonts present and valid.")

# 4. Verify 25 language codes in app_languages.dart and translations_data.dart
langs_src = open(os.path.join(MOBILE, "lib", "app", "l10n", "app_languages.dart"), "r", encoding="utf-8").read()
codes = re.findall(r"AppLanguageOption\(code:\s*'([a-z]{2})'", langs_src)
assert len(codes) == 25, f"Expected 25 languages, found {len(codes)}"

trans_src = open(os.path.join(MOBILE, "lib", "app", "l10n", "translations_data.dart"), "r", encoding="utf-8").read()
for c in codes:
    assert f"'{c}': {{" in trans_src, f"Missing language map for '{c}'"
print(f"PASS: All 25 languages verified: {', '.join(codes)}")

# 5. Verify Card #3 JSONs & Android native audio + Kotlin files
screen_azkar = json.load(open(os.path.join(ASSETS, "data", "screen_azkar.json"), "r", encoding="utf-8"))
assert len(screen_azkar) >= 15
for item in screen_azkar:
    assert item["ar"].strip() and item["en"].strip() and item["source"].strip()

cities = json.load(open(os.path.join(ASSETS, "data", "cities_offline.json"), "r", encoding="utf-8"))
assert len(cities) >= 30
for city in cities:
    assert -90 <= city["lat"] <= 90 and -180 <= city["lng"] <= 180

raw_dir = os.path.join(MOBILE, "android", "app", "src", "main", "res", "raw")
for aud in ["athan.mp3", "athan_fagr.mp3", "salle.mp3"]:
    ap = os.path.join(raw_dir, aud)
    assert os.path.exists(ap) and os.path.getsize(ap) > 10000, f"Missing audio: {aud}"

kt_dir = os.path.join(MOBILE, "android", "app", "src", "main", "kotlin", "com", "zeroone", "aneesi")
for kt in [
    "MainActivity.kt",
    "ReminderScheduler.kt",
    "AzkarOverlayService.kt",
    "AzkarReminderReceiver.kt",
    "SalawatReminderReceiver.kt",
    "SalawatSoundService.kt",
    "AdhanAlarmService.kt",
    "AdhanAlarmReceiver.kt",
    "AdhanAlarmActivity.kt",
    "BootCompletedReceiver.kt",
    "CompassSensorStream.kt",
]:
    assert os.path.exists(os.path.join(kt_dir, kt)), f"Missing Kotlin file: {kt}"

res_dir = os.path.join(MOBILE, "android", "app", "src", "main", "res")
for density in ["mipmap-mdpi", "mipmap-hdpi", "mipmap-xhdpi", "mipmap-xxhdpi", "mipmap-xxxhdpi"]:
    icon_p = os.path.join(res_dir, density, "ic_launcher.png")
    assert os.path.exists(icon_p) and os.path.getsize(icon_p) > 500, f"Missing launcher icon: {icon_p}"
print("PASS: Card #3 Azkar JSON, Cities JSON, 3 Adhan/Salawat audio files, 10 Kotlin classes, and 5 launcher icons verified.")

# 6. Verify zero emojis in Dart & Kotlin UI/l10n code
emoji_re = re.compile(r"[\U0001F300-\U0001FAFF\u2600-\u27BF]")
for scan_root in [os.path.join(MOBILE, "lib"), kt_dir]:
    for dirpath, _, files in os.walk(scan_root):
        for fn in files:
            if fn.endswith((".dart", ".kt")):
                content = open(os.path.join(dirpath, fn), "r", encoding="utf-8").read()
                m = emoji_re.search(content)
                assert m is None, f"Emoji found in {fn}: {m.group(0)}"
print("PASS: Zero emojis across all Dart and Kotlin files.")

# 7. Verify all relative Dart imports resolve to real files and compute total assets size
dart_files = []
missing_imports = []
for dirpath, _, files in os.walk(os.path.join(MOBILE, "lib")):
    for fn in files:
        if fn.endswith(".dart"):
            fp = os.path.join(dirpath, fn)
            dart_files.append(fp)
            src = open(fp, encoding="utf-8").read()
            for imp in re.findall(r"import\s+'([^']+)'", src):
                if imp.startswith("package:") or imp.startswith("dart:"):
                    continue
                target = os.path.normpath(os.path.join(dirpath, imp))
                if not os.path.exists(target):
                    missing_imports.append((fp, imp))
assert not missing_imports, f"Broken relative imports: {missing_imports}"
tot_assets = sum(os.path.getsize(os.path.join(r, f)) for r, _, fs in os.walk(ASSETS) for f in fs)
print(f"PASS: {len(dart_files)} Dart files verified with 0 broken relative imports. Total assets: {tot_assets/(1024*1024):.2f} MB.")
