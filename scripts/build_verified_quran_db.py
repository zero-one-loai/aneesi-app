import json
import os
import hashlib
import shutil
import sqlite3
import urllib.request

PROJECT_ROOT = r"D:\aneesi_app"
MOBILE_ASSETS = os.path.join(PROJECT_ROOT, "mobile", "assets")
DATA_DIR = os.path.join(MOBILE_ASSETS, "data")
FONTS_DIR = os.path.join(MOBILE_ASSETS, "fonts")
IMAGES_DIR = os.path.join(MOBILE_ASSETS, "images")
SCRIPTS_DIR = os.path.join(PROJECT_ROOT, "scripts")
SCRATCH = r"C:\Users\Zero_One Programmer\.gemini\antigravity\brain\d55762c6-5fa5-4611-ac3a-ad0739e7737b\scratch"

for d in [DATA_DIR, FONTS_DIR, IMAGES_DIR, SCRIPTS_DIR]:
    os.makedirs(d, exist_ok=True)

# 1. Copy official Zero_One Company logo
logo_src = r"C:\Users\Zero_One Programmer\.gemini\antigravity\brain\d55762c6-5fa5-4611-ac3a-ad0739e7737b\.user_uploaded\media_1795830603474_270ea41c.png"
logo_dst = os.path.join(IMAGES_DIR, "zero_one_logo.png")
shutil.copy2(logo_src, logo_dst)
print("Copied logo:", os.path.getsize(logo_dst), "bytes")

# 2. Fetch page/juz/sajda metadata from alquran.cloud (quran-uthmani) to cross-verify against Quran.com API
alq_path = os.path.join(SCRATCH, "alquran_uthmani.json")
if not os.path.exists(alq_path):
    req = urllib.request.Request("https://api.alquran.cloud/v1/quran/quran-uthmani", headers={"User-Agent": "Mozilla/5.0"})
    with urllib.request.urlopen(req, timeout=25) as r:
        with open(alq_path, "wb") as f:
            f.write(r.read())
print("alquran.cloud payload size:", os.path.getsize(alq_path))

with open(alq_path, "r", encoding="utf-8") as f:
    alq_data = json.load(f)["data"]["surahs"]

with open(os.path.join(SCRATCH, "quran_uthmani_verified.json"), "r", encoding="utf-8") as f:
    qcom_verses = json.load(f)["verses"]

with open(os.path.join(SCRATCH, "quran_chapters_verified.json"), "r", encoding="utf-8") as f:
    qcom_chapters = json.load(f)

with open(os.path.join(SCRATCH, "ref_app_apk", "assets", "quran_meta.json"), "r", encoding="utf-8") as f:
    ref_meta = json.load(f)

# Verify counts strictly
assert len(alq_data) == 114, f"Expected 114 surahs, got {len(alq_data)}"
assert len(qcom_chapters) == 114, f"Expected 114 chapters, got {len(qcom_chapters)}"
assert len(qcom_verses) == 6236, f"Expected 6236 verses, got {len(qcom_verses)}"
alq_total_ayahs = sum(len(s["ayahs"]) for s in alq_data)
assert alq_total_ayahs == 6236, f"Expected 6236 alq ayahs, got {alq_total_ayahs}"

# Build lookup from qcom_verses (King Fahd / Quran.com verified Uthmani text)
qcom_map = {}
for v in qcom_verses:
    qcom_map[v["verse_key"]] = v["text_uthmani"].strip()

# Build lookup from ref_meta for extra language names (ar, en, ur, hi) & search tags
ref_sura_map = {int(s["index"]): s for s in ref_meta["suras"]}
qcom_chap_map = {int(c["id"]): c for c in qcom_chapters}

# Verify differences between APK script_uthmani.json and qcom_map (excluding leading spaces)
with open(os.path.join(SCRATCH, "ref_app_apk", "assets", "scripts", "script_uthmani.json"), "r", encoding="utf-8") as f:
    apk_uth = json.load(f)["suras"]

non_ws_diffs = []
for s in apk_uth:
    for a in s["ayas"]:
        key = f"{s['index']}:{a['index']}"
        if a["text"].strip() != qcom_map[key]:
            non_ws_diffs.append((key, a["text"].strip(), qcom_map[key]))
print("Non-whitespace differences between APK and Quran.com:", len(non_ws_diffs))
for d in non_ws_diffs:
    print("  DIFF:", d)

# Build SQLite database: quran_uthmani.sqlite
db_path = os.path.join(DATA_DIR, "quran_uthmani.sqlite")
if os.path.exists(db_path):
    os.remove(db_path)

con = sqlite3.connect(db_path)
cur = con.cursor()
cur.executescript("""
CREATE TABLE surahs (
    id INTEGER PRIMARY KEY,
    name_ar TEXT NOT NULL,
    name_en TEXT NOT NULL,
    name_complex TEXT NOT NULL,
    meaning_en TEXT NOT NULL,
    revelation_place TEXT NOT NULL,
    revelation_order INTEGER NOT NULL,
    verses_count INTEGER NOT NULL,
    bismillah_pre INTEGER NOT NULL,
    page_start INTEGER NOT NULL,
    page_end INTEGER NOT NULL,
    search_tags TEXT NOT NULL
);

CREATE TABLE ayahs (
    id INTEGER PRIMARY KEY AUTOINCREMENT,
    surah_id INTEGER NOT NULL,
    ayah_number INTEGER NOT NULL,
    verse_key TEXT NOT NULL UNIQUE,
    text_uthmani TEXT NOT NULL,
    page_number INTEGER NOT NULL,
    juz_number INTEGER NOT NULL,
    hizb_quarter INTEGER NOT NULL,
    ruku_number INTEGER NOT NULL,
    manzil_number INTEGER NOT NULL,
    is_sajda INTEGER NOT NULL DEFAULT 0,
    sajda_type TEXT,
    FOREIGN KEY (surah_id) REFERENCES surahs(id)
);

CREATE INDEX idx_ayahs_surah ON ayahs(surah_id, ayah_number);
CREATE INDEX idx_ayahs_page ON ayahs(page_number);
CREATE INDEX idx_ayahs_juz ON ayahs(juz_number);
""")

for s_id in range(1, 115):
    qc = qcom_chap_map[s_id]
    rs = ref_sura_map[s_id]
    pages = qc["pages"]
    cur.execute(
        """INSERT INTO surahs (id, name_ar, name_en, name_complex, meaning_en, revelation_place,
           revelation_order, verses_count, bismillah_pre, page_start, page_end, search_tags)
           VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)""",
        (
            s_id,
            qc["name_arabic"],
            qc["name_simple"],
            qc["name_complex"],
            qc["translated_name"]["name"],
            qc["revelation_place"],
            qc["revelation_order"],
            qc["verses_count"],
            1 if qc["bismillah_pre"] else 0,
            pages[0],
            pages[1],
            rs.get("tags", ""),
        ),
    )

# Insert ayahs using Quran.com verified Uthmani text + alquran.cloud page/juz/sajda metadata
for s_obj in alq_data:
    s_num = int(s_obj["number"])
    for ay in s_obj["ayahs"]:
        a_num = int(ay["numberInSurah"])
        vkey = f"{s_num}:{a_num}"
        text_uth = qcom_map[vkey]
        assert len(text_uth) > 0, f"Empty verse {vkey}"
        sajda_val = ay.get("sajda")
        is_sajda = 1 if sajda_val else 0
        sajda_type = None
        if isinstance(sajda_val, dict):
            sajda_type = "obligatory" if sajda_val.get("obligatory") else "recommended"
        cur.execute(
            """INSERT INTO ayahs (surah_id, ayah_number, verse_key, text_uthmani,
               page_number, juz_number, hizb_quarter, ruku_number, manzil_number, is_sajda, sajda_type)
               VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)""",
            (
                s_num,
                a_num,
                vkey,
                text_uth,
                int(ay["page"]),
                int(ay["juz"]),
                int(ay["hizbQuarter"]),
                int(ay["ruku"]),
                int(ay["manzil"]),
                is_sajda,
                sajda_type,
            ),
        )

con.commit()

# Strict post-insert verification
cnt_s = cur.execute("SELECT COUNT(*) FROM surahs").fetchone()[0]
cnt_a = cur.execute("SELECT COUNT(*) FROM ayahs").fetchone()[0]
cnt_sajda = cur.execute("SELECT COUNT(*) FROM ayahs WHERE is_sajda=1").fetchone()[0]
f1 = cur.execute("SELECT text_uthmani FROM ayahs WHERE verse_key='1:1'").fetchone()[0]
con.close()

assert cnt_s == 114
assert cnt_a == 6236
print(f"SQLite built & verified: {cnt_s} surahs, {cnt_a} ayahs, {cnt_sajda} sajdas")
print("Verified 1:1:", f1)

# Export clean quran_meta.json (juzs, sajdas) for fast index lookups
meta_out = {
    "juzs": ref_meta["juzs"],
    "sajdas": ref_meta["sajdas"],
    "total_surahs": 114,
    "total_ayahs": 6236,
    "total_pages": 604,
}
meta_path = os.path.join(DATA_DIR, "quran_meta.json")
with open(meta_path, "w", encoding="utf-8") as f:
    json.dump(meta_out, f, ensure_ascii=False, indent=2)

# Download open-source fonts: IBM Plex Sans Arabic + Amiri Quran
font_urls = {
    "IBMPlexSansArabic-Regular.ttf": "https://github.com/IBM/plex/raw/master/packages/plex-sans-arabic/fonts/complete/ttf/IBMPlexSansArabic-Regular.ttf",
    "IBMPlexSansArabic-Medium.ttf": "https://github.com/IBM/plex/raw/master/packages/plex-sans-arabic/fonts/complete/ttf/IBMPlexSansArabic-Medium.ttf",
    "IBMPlexSansArabic-SemiBold.ttf": "https://github.com/IBM/plex/raw/master/packages/plex-sans-arabic/fonts/complete/ttf/IBMPlexSansArabic-SemiBold.ttf",
    "IBMPlexSansArabic-Bold.ttf": "https://github.com/IBM/plex/raw/master/packages/plex-sans-arabic/fonts/complete/ttf/IBMPlexSansArabic-Bold.ttf",
    "AmiriQuran-Regular.ttf": "https://github.com/google/fonts/raw/main/ofl/amiriquran/AmiriQuran-Regular.ttf",
}
for fname, url in font_urls.items():
    fpath = os.path.join(FONTS_DIR, fname)
    if not os.path.exists(fpath) or os.path.getsize(fpath) < 10000:
        try:
            req = urllib.request.Request(url, headers={"User-Agent": "Mozilla/5.0"})
            with urllib.request.urlopen(req, timeout=20) as r:
                data = r.read()
                with open(fpath, "wb") as f:
                    f.write(data)
            print(f"Downloaded font {fname}: {len(data)} bytes")
        except Exception as e:
            print(f"Font download warning {fname}: {e}")

# Write SHA-256 manifest
def sha256_file(p):
    h = hashlib.sha256()
    with open(p, "rb") as f:
        for chunk in iter(lambda: f.read(65536), b""):
            h.update(chunk)
    return h.hexdigest()

manifest = {
    "quran_uthmani.sqlite": {
        "sha256": sha256_file(db_path),
        "surahs": 114,
        "ayahs": 6236,
    },
    "quran_meta.json": {
        "sha256": sha256_file(meta_path),
    },
}
with open(os.path.join(DATA_DIR, "manifest_sha256.json"), "w", encoding="utf-8") as f:
    json.dump(manifest, f, indent=2)
print("Manifest written:", manifest)
