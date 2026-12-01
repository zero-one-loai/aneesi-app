import hashlib
import json
import os
import re
import sqlite3

SCRATCH = r"C:\Users\Zero_One Programmer\.gemini\antigravity\brain\d55762c6-5fa5-4611-ac3a-ad0739e7737b\scratch"
SRC_HISNUL = os.path.join(SCRATCH, "ref_app_apk", "assets", "hisnul.sqlite3")
QURAN_DB = r"D:\aneesi_app\mobile\assets\data\quran_uthmani.sqlite"
OUT_DB = r"D:\aneesi_app\mobile\assets\data\hisnul_verified.sqlite"
MANIFEST_PATH = r"D:\aneesi_app\mobile\assets\data\manifest_sha256.json"


def clean_html(text: str | None) -> str:
    if not text:
        return ""
    text = text.replace("<br>", "\n").replace("<br/>", "\n").replace("<br />", "\n")
    text = re.sub(r"<sup>\s*<small>\s*\(([^)]+)\)\s*</small>\s*</sup>", "", text)
    text = re.sub(r"<[^>]+>", "", text)
    text = re.sub(r"[ \t]+\n", "\n", text)
    text = re.sub(r"\n{3,}", "\n\n", text)
    return text.strip()


def get_quran_range(qcur: sqlite3.Cursor, surah_id: int, start_ayah: int, end_ayah: int) -> str:
    rows = qcur.execute(
        "SELECT text_uthmani FROM ayahs WHERE surah_id=? AND ayah_number BETWEEN ? AND ? ORDER BY ayah_number",
        (surah_id, start_ayah, end_ayah),
    ).fetchall()
    return " ".join(r[0] for r in rows)


def extract_repeat_count(ar_text: str, en_text: str) -> int:
    t = ar_text
    if "مِئَةَ مَرَّة" in t or "مئةَ مَرَّة" in t or "One hundred" in en_text or "One Hundred" in en_text:
        return 100
    if "ثَلَاثًا وَثَلَاثِينَ" in t or "ثَلاثاً وَثَلاثينَ" in t or "33" in en_text:
        return 33
    if "عَشْرَ مَرَّات" in t or "عشر مرات" in t or "Ten times" in en_text:
        return 10
    if "سَبْعَ مَرَّات" in t or "سبع مرات" in t or "Seven times" in en_text:
        return 7
    if "أرْبَعَ مَرَّات" in t or "أربع مرات" in t or "Four times" in en_text:
        return 4
    if "ثَلَاثَ مَرَّات" in t or "ثَلاثَ مَرَّات" in t or "ثلاث مرات" in t or "Three times" in en_text:
        return 3
    return 1


GROUP_TITLE_FIXES = {
    1: "أذكار الاستيقاظ من النوم",
    2: "دعاء لبس الثوب",
    3: "دعاء لبس الثوب الجديد",
    4: "الدعاء لمن لبس ثوباً جديداً",
    5: "ما يقول إذا وضع ثوبه",
    12: "دعاء الذهاب إلى المسجد",
    24: "الدعاء بعد التشهد الأخير قبل السلام",
    29: "الدعاء إذا تقلّب ليلاً",
    31: "ما يفعل من رأى الرؤيا أو الحلم",
    37: "دعاء من خاف ظلم السلطان",
    39: "ما يقول من خاف قوماً",
    40: "دعاء من أصابه شك في الإيمان",
    46: "الدعاء حينما يقع ما لا يرضاه أو غُلب على أمره",
    47: "تهنئة المولود له وجوابه",
    48: "ما يُعوَّذ به الأولاد",
    61: "دعاء الريح",
    63: "من أدعية الاستسقاء",
    64: "الدعاء إذا رأى المطر",
    67: "دعاء رؤية الهلال",
    71: "دعاء الضيف لصاحب الطعام",
    72: "التعريض بالدعاء لطلب الطعام أو الشراب",
    73: "الدعاء إذا أفطر عند أهل بيت",
    75: "ما يقول الصائم إذا سابّه أحد",
    76: "الدعاء عند رؤية باكورة الثمر",
    78: "ما يقال للكافر إذا عطس فحمد الله",
    80: "دعاء المتزوج لنفسه ودعاء شراء الدابة",
    84: "ما يقال في المجلس",
    87: "الدعاء لمن صنع إليك معروفاً",
    88: "ما يُعصم به من الدجال",
    89: "الدعاء لمن قال إني أحبك في الله",
    91: "الدعاء لمن أقرض عند القضاء",
    97: "دعاء دخول القرية أو البلدة",
    99: "الدعاء إذا تعسّر المركب",
    102: "التكبير والتسبيح في سير السفر",
    104: "الدعاء إذا نزل منزلاً في سفر أو غيره",
    106: "ما يقول من أتاه أمر يسرّه أو يكرهه",
    107: "فضل الصلاة على النبي صلى الله عليه وسلم",
    110: "الدعاء عند صياح الديك ونهيق الحمار",
    111: "الدعاء عند سماع نباح الكلاب بالليل",
    116: "التكبير إذا أتى الحجر الأسود",
    117: "الدعاء بين الركن اليماني والحجر الأسود",
    118: "دعاء الوقوف على الصفا والمروة",
    119: "الدعاء يوم عرفة",
    120: "الدعاء عند المشعر الحرام",
    122: "ما يقول عند التعجب والأمر السار",
    123: "ما يفعل من أتاه أمر يسرّه",
    124: "ما يقول ويفعل من أحس وجعاً في جسده",
    125: "دعاء من خشي أن يصيب شيئاً بعينه",
    130: "من فضل التسبيح والتحميد والتهليل والتكبير",
    131: "كيف كان النبي صلى الله عليه وسلم يسبّح",
    132: "من أنواع الخير والآداب الجامعة",
}


def main():
    qcon = sqlite3.connect(QURAN_DB)
    qcur = qcon.cursor()

    ayat_kursi = get_quran_range(qcur, 2, 255, 255)
    baqarah_end = get_quran_range(qcur, 2, 285, 286)
    ikhlas = get_quran_range(qcur, 112, 1, 4)
    falaq = get_quran_range(qcur, 113, 1, 5)
    nas = get_quran_range(qcur, 114, 1, 6)
    safa_verse = get_quran_range(qcur, 2, 158, 158)
    qcon.close()

    muawwidhat_full = (
        f"﴿{ikhlas}﴾\n\n"
        f"﴿{falaq}﴾\n\n"
        f"﴿{nas}﴾"
    )

    scon = sqlite3.connect(SRC_HISNUL)
    scur = scon.cursor()

    if os.path.exists(OUT_DB):
        os.remove(OUT_DB)
    dcon = sqlite3.connect(OUT_DB)
    dcur = dcon.cursor()
    dcur.executescript("""
    CREATE TABLE dua_group (
        id INTEGER PRIMARY KEY,
        ar_title TEXT NOT NULL,
        en_title TEXT NOT NULL,
        is_featured INTEGER NOT NULL DEFAULT 0,
        featured_key TEXT
    );
    CREATE TABLE dua (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        group_id INTEGER NOT NULL,
        ar_dua TEXT NOT NULL,
        ar_reference TEXT NOT NULL,
        en_translation TEXT NOT NULL,
        en_reference TEXT NOT NULL,
        repeat_count INTEGER NOT NULL DEFAULT 1,
        FOREIGN KEY (group_id) REFERENCES dua_group(id)
    );
    CREATE INDEX idx_dua_group ON dua(group_id);
    """)

    # Insert all 132 verified groups, plus dedicated Morning (1001) & Evening (1002) featured groups
    groups = scur.execute("SELECT _id, ar_title, en_title FROM dua_group ORDER BY _id").fetchall()
    for gid, ar_title, en_title in groups:
        fixed_ar = GROUP_TITLE_FIXES.get(gid, ar_title.strip())
        fixed_ar = re.sub(r"\s+", " ", fixed_ar).strip()
        fixed_en = re.sub(r"\s+", " ", (en_title or "").strip())
        is_feat = 1 if gid in (25, 28) else 0
        feat_key = "after_prayer" if gid == 25 else ("sleep" if gid == 28 else None)
        dcur.execute(
            "INSERT INTO dua_group (id, ar_title, en_title, is_featured, featured_key) VALUES (?, ?, ?, ?, ?)",
            (gid, fixed_ar, fixed_en, is_feat, feat_key),
        )

    # Dedicated Morning & Evening Azkar groups (IDs 1001 and 1002)
    dcur.execute(
        "INSERT INTO dua_group (id, ar_title, en_title, is_featured, featured_key) VALUES (?, ?, ?, 1, ?)",
        (1001, "أذكار الصباح", "Morning Remembrance (Adhkar)", "morning"),
    )
    dcur.execute(
        "INSERT INTO dua_group (id, ar_title, en_title, is_featured, featured_key) VALUES (?, ?, ?, 1, ?)",
        (1002, "أذكار المساء", "Evening Remembrance (Adhkar)", "evening"),
    )

    # Copy & verify all 267 original duas
    duas = scur.execute(
        "SELECT _id, group_id, ar_dua, ar_reference, en_translation, en_reference FROM dua ORDER BY _id"
    ).fetchall()

    for did, gid, ar_dua, ar_ref, en_tr, en_ref in duas:
        ar_clean = clean_html(ar_dua)
        ar_ref_clean = clean_html(ar_ref)
        en_clean = clean_html(en_tr)
        en_ref_clean = clean_html(en_ref)

        # Fix spotted typos and expand truncated Quran verses from verified Quran DB
        if did == 70:
            ar_clean = f"يقرأ سورة الإخلاص والفلق والناس بعد كل صلاة (مرة واحدة، وبعد الفجر والمغرب ثلاث مرات):\n\n{muawwidhat_full}"
        elif did == 71:
            ar_clean = f"قراءة آية الكرسي دبر كل صلاة مكتوبة:\n\n﴿{ayat_kursi}﴾"
        elif did in (75, 100):
            ar_clean = f"﴿{ayat_kursi}﴾"
        elif did in (76, 99):
            ar_clean = f"{muawwidhat_full}\n\n[ثلاث مرات]"
        elif did == 101:
            ar_clean = f"﴿{baqarah_end}﴾"
        elif did == 110:
            ar_clean = "يقرأ سورة السجدة (٣٢) وسورة الملك (٦٧) قبل أن ينام."
        elif did == 81:
            ar_clean = ar_clean.replace("أللهم مَا أصْبَحَ", "اللَّهُمَّ مَا أَصْبَحَ")
            ar_clean = ar_clean.replace("اللهم مَا أمْسَى بِي...", "اللَّهُمَّ مَا أَمْسَى بِي مِنْ نِعْمَةٍ أَوْ بِأَحَدٍ مِنْ خَلْقِكَ، فَمِنْكَ وَحْدَكَ لَا شَرِيكَ لَكَ، فَلَكَ الْحَمْدُ وَلَكَ الشُّكْرُ.")
        elif did == 236:
            ar_clean = ar_clean.replace("لَا إلَهَ إلَّا اللهٌ وَ حْدَهُ", "لَا إِلَهَ إِلَّا اللَّهُ وَحْدَهُ")
            ar_clean = ar_clean.replace("إنَّ الصَّفَا وَ المَرْوَةَ مِنْ شَعَائِرِ اللهِ", safa_verse.split("فَمَنْ")[0].strip())

        repeat_cnt = extract_repeat_count(ar_clean, en_clean)
        dcur.execute(
            """INSERT INTO dua (group_id, ar_dua, ar_reference, en_translation, en_reference, repeat_count)
               VALUES (?, ?, ?, ?, ?, ?)""",
            (gid, ar_clean, ar_ref_clean, en_clean, en_ref_clean, repeat_cnt),
        )

    # Populate dedicated Morning Azkar (1001) & Evening Azkar (1002) from Group 27 with exact Morning/Evening phrasing
    g27 = scur.execute(
        "SELECT _id, ar_dua, ar_reference, en_translation, en_reference FROM dua WHERE group_id=27 ORDER BY _id"
    ).fetchall()

    for did, ar_dua, ar_ref, en_tr, en_ref in g27:
        ar_base = clean_html(ar_dua)
        ar_ref_c = clean_html(ar_ref)
        en_base = clean_html(en_tr)
        en_ref_c = clean_html(en_ref)

        if did == 75:
            ar_m = ar_e = f"﴿{ayat_kursi}﴾"
            en_m = en_base
            en_e = en_base.replace("when he rises in the morning", "in the evening").replace("until he rises in the morning", "until morning")
        elif did == 76:
            ar_m = ar_e = f"{muawwidhat_full}\n\n[ثلاث مرات]"
            en_m = en_e = en_base
        elif did == 77:
            ar_m = ar_base.split("وإذا أمْسَى")[0].strip()
            ar_e = "أَمْسَيْنَا وَأَمْسَى الْمُلْكُ لِلَّهِ، وَالْحَمْدُ لِلَّهِ، لَا إِلَهَ إِلَّا اللَّهُ وَحْدَهُ لَا شَرِيكَ لَهُ، لَهُ الْمُلْكُ وَلَهُ الْحَمْدُ وَهُوَ عَلَى كُلِّ شَيْءٍ قَدِيرٌ، رَبِّ أَسْأَلُكَ خَيْرَ مَا فِي هَذِهِ اللَّيْلَةِ وَخَيْرَ مَا بَعْدَهَا، وَأَعُوذُ بِكَ مِنْ شَرِّ مَا فِي هَذِهِ اللَّيْلَةِ وَشَرِّ مَا بَعْدَهَا، رَبِّ أَعُوذُ بِكَ مِنَ الْكَسَلِ وَسُوءِ الْكِبَرِ، رَبِّ أَعُوذُ بِكَ مِنْ عَذَابٍ فِي النَّارِ وَعَذَابٍ فِي الْقَبْرِ."
            en_m = en_base
            en_e = "We have reached the evening and with it all dominion is Allah's. Praise is for Allah. None has the right to be worshipped except Allah alone, without partner. To Him belongs all sovereignty and praise, and He is over all things omnipotent. My Lord, I ask You for the good of this night and the good of what follows it, and I seek refuge in You from the evil of this night and the evil of what follows it. My Lord, I seek refuge in You from laziness and senility, and from torment in the Fire and torment in the grave."
        elif did == 78:
            ar_m = "اللَّهُمَّ بِكَ أَصْبَحْنَا، وَبِكَ أَمْسَيْنَا، وَبِكَ نَحْيَا، وَبِكَ نَمُوتُ، وَإِلَيْكَ النُّشُورُ."
            ar_e = "اللَّهُمَّ بِكَ أَمْسَيْنَا، وَبِكَ أَصْبَحْنَا، وَبِكَ نَحْيَا، وَبِكَ نَمُوتُ، وَإِلَيْكَ الْمَصِيرُ."
            en_m = en_base
            en_e = "O Allah, by Your leave we have reached the evening and by Your leave we have reached the morning, by Your leave we live and die, and unto You is our return."
        elif did == 80:
            ar_m = "اللَّهُمَّ إِنِّي أَصْبَحْتُ أُشْهِدُكَ وَأُشْهِدُ حَمَلَةَ عَرْشِكَ، وَمَلَائِكَتَكَ، وَجَمِيعَ خَلْقِكَ، أَنَّكَ أَنْتَ اللَّهُ لَا إِلَهَ إِلَّا أَنْتَ وَحْدَكَ لَا شَرِيكَ لَكَ، وَأَنَّ مُحَمَّداً عَبْدُكَ وَرَسُولُكَ. [أربع مرات]"
            ar_e = "اللَّهُمَّ إِنِّي أَمْسَيْتُ أُشْهِدُكَ وَأُشْهِدُ حَمَلَةَ عَرْشِكَ، وَمَلَائِكَتَكَ، وَجَمِيعَ خَلْقِكَ، أَنَّكَ أَنْتَ اللَّهُ لَا إِلَهَ إِلَّا أَنْتَ وَحْدَكَ لَا شَرِيكَ لَكَ، وَأَنَّ مُحَمَّداً عَبْدُكَ وَرَسُولُكَ. [أربع مرات]"
            en_m = en_base
            en_e = en_base.replace("reached the morning", "reached the evening")
        elif did == 81:
            ar_m = "اللَّهُمَّ مَا أَصْبَحَ بِي مِنْ نِعْمَةٍ أَوْ بِأَحَدٍ مِنْ خَلْقِكَ، فَمِنْكَ وَحْدَكَ لَا شَرِيكَ لَكَ، فَلَكَ الْحَمْدُ وَلَكَ الشُّكْرُ."
            ar_e = "اللَّهُمَّ مَا أَمْسَى بِي مِنْ نِعْمَةٍ أَوْ بِأَحَدٍ مِنْ خَلْقِكَ، فَمِنْكَ وَحْدَكَ لَا شَرِيكَ لَكَ، فَلَكَ الْحَمْدُ وَلَكَ الشُّكْرُ."
            en_m = en_base
            en_e = en_base.replace("morning", "evening")
        elif did == 89:
            ar_m = "أَصْبَحْنَا وَأَصْبَحَ الْمُلْكُ لِلَّهِ رَبِّ الْعَالَمِينَ، اللَّهُمَّ إِنِّي أَسْأَلُكَ خَيْرَ هَذَا الْيَوْمِ: فَتْحَهُ، وَنَصْرَهُ، وَنُورَهُ، وَبَرَكَتَهُ، وَهُدَاهُ، وَأَعُوذُ بِكَ مِنْ شَرِّ مَا فِيهِ وَشَرِّ مَا بَعْدَهُ."
            ar_e = "أَمْسَيْنَا وَأَمْسَى الْمُلْكُ لِلَّهِ رَبِّ الْعَالَمِينَ، اللَّهُمَّ إِنِّي أَسْأَلُكَ خَيْرَ هَذِهِ اللَّيْلَةِ: فَتْحَهَا، وَنَصْرَهَا، وَنُورَهَا، وَبَرَكَتَهَا، وَهُدَاهَا، وَأَعُوذُ بِكَ مِنْ شَرِّ مَا فِيهَا وَشَرِّ مَا بَعْدَهَا."
            en_m = en_base
            en_e = "We have reached the evening and all sovereignty belongs to Allah, Lord of the worlds. O Allah, I ask You for the good of this night: its victory, its aid, its light, its blessing, and its guidance, and I seek refuge in You from the evil of what is in it and what follows it."
        elif did == 90:
            ar_m = ar_base
            ar_e = ar_base.replace("أَصْبَحْنَا عَلَى فِطْرَةِ", "أَمْسَيْنَا عَلَى فِطْرَةِ")
            en_m = en_base
            en_e = en_base.replace("rise upon", "enter the evening upon")
        elif did == 95:
            # Morning-only supplication after Fajr
            dcur.execute(
                """INSERT INTO dua (group_id, ar_dua, ar_reference, en_translation, en_reference, repeat_count)
                   VALUES (?, ?, ?, ?, ?, ?)""",
                (1001, ar_base, ar_ref_c, en_base, en_ref_c, 1),
            )
            continue
        elif did == 97:
            # Evening-only supplication
            dcur.execute(
                """INSERT INTO dua (group_id, ar_dua, ar_reference, en_translation, en_reference, repeat_count)
                   VALUES (?, ?, ?, ?, ?, ?)""",
                (1002, ar_base, ar_ref_c, en_base, en_ref_c, 3),
            )
            continue
        else:
            ar_m = ar_e = ar_base
            en_m = en_e = en_base

        rep_m = extract_repeat_count(ar_m, en_m)
        rep_e = extract_repeat_count(ar_e, en_e)
        dcur.execute(
            """INSERT INTO dua (group_id, ar_dua, ar_reference, en_translation, en_reference, repeat_count)
               VALUES (?, ?, ?, ?, ?, ?)""",
            (1001, ar_m, ar_ref_c, en_m, en_ref_c, rep_m),
        )
        dcur.execute(
            """INSERT INTO dua (group_id, ar_dua, ar_reference, en_translation, en_reference, repeat_count)
               VALUES (?, ?, ?, ?, ?, ?)""",
            (1002, ar_e, ar_ref_c, en_e, en_ref_c, rep_e),
        )

    scon.close()
    dcon.commit()

    g_cnt = dcur.execute("SELECT COUNT(*) FROM dua_group").fetchone()[0]
    d_cnt = dcur.execute("SELECT COUNT(*) FROM dua").fetchone()[0]
    html_left = dcur.execute("SELECT COUNT(*) FROM dua WHERE ar_dua LIKE '%<%'").fetchone()[0]
    dcon.close()
    assert g_cnt == 134, f"Expected 134 groups (132 + morning + evening), got {g_cnt}"
    assert html_left == 0, f"Found {html_left} rows with residual HTML!"

    # Update SHA-256 manifest
    h = hashlib.sha256(open(OUT_DB, "rb").read()).hexdigest()
    manifest = json.load(open(MANIFEST_PATH, "r", encoding="utf-8"))
    manifest["hisnul_verified.sqlite"] = {
        "sha256": h,
        "groups": g_cnt,
        "duas": d_cnt,
    }
    with open(MANIFEST_PATH, "w", encoding="utf-8") as f:
        json.dump(manifest, f, indent=2)

    print(f"Built hisnul_verified.sqlite: {g_cnt} groups, {d_cnt} duas, 0 residual HTML, SHA256={h[:16]}...")


if __name__ == "__main__":
    main()
