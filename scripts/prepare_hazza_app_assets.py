import concurrent.futures
import json
import os
import re
import sqlite3
import subprocess

SRC_DIR = r"D:\aneesi_app\hazza_al_balushi_opus"
OUT_AUDIO_DIR = r"D:\aneesi_app\mobile\assets\audio\hazza_al_balushi"
QURAN_DB = r"D:\aneesi_app\mobile\assets\data\quran_uthmani.sqlite"
RECITERS_JSON = r"D:\aneesi_app\mobile\assets\data\reciters.json"
BITRATE_KBPS = 16


def get_duration_sec(path: str) -> int:
    out = subprocess.check_output(
        [
            "ffprobe",
            "-v",
            "error",
            "-show_entries",
            "format=duration",
            "-of",
            "default=noprint_wrappers=1:nokey=1",
            path,
        ],
        text=True,
    ).strip()
    return int(round(float(out)))


def main():
    os.makedirs(OUT_AUDIO_DIR, exist_ok=True)
    con = sqlite3.connect(QURAN_DB)
    surah_meta = {
        row[0]: (row[1], row[2], row[3])
        for row in con.execute(
            "SELECT id, name_ar, name_en, verses_count FROM surahs ORDER BY id"
        ).fetchall()
    }
    con.close()

    tasks = []
    for fn in sorted(os.listdir(SRC_DIR)):
        if not fn.endswith(".opus"):
            continue
        m = re.match(r"^(\d{3})", fn)
        if not m:
            continue
        sid = int(m.group(1))
        src_p = os.path.join(SRC_DIR, fn)
        dst_fn = f"{sid:03d}.opus"
        dst_p = os.path.join(OUT_AUDIO_DIR, dst_fn)
        tasks.append((sid, src_p, dst_p, dst_fn))

    def convert_one(item):
        sid, src_p, dst_p, dst_fn = item
        subprocess.run(
            [
                "ffmpeg",
                "-y",
                "-i",
                src_p,
                "-ac",
                "1",
                "-c:a",
                "libopus",
                "-b:a",
                f"{BITRATE_KBPS}k",
                "-vbr",
                "on",
                "-compression_level",
                "10",
                "-application",
                "voip",
                dst_p,
            ],
            stdout=subprocess.DEVNULL,
            stderr=subprocess.DEVNULL,
            check=True,
        )
        dur = get_duration_sec(dst_p)
        sz = os.path.getsize(dst_p)
        name_ar, name_en, verses = surah_meta[sid]
        return {
            "surah_id": sid,
            "name_ar": name_ar,
            "name_en": name_en,
            "verses_count": verses,
            "duration_sec": dur,
            "size_bytes": sz,
            "asset_path": f"assets/audio/hazza_al_balushi/{dst_fn}",
        }

    surahs = []
    with concurrent.futures.ThreadPoolExecutor(max_workers=4) as ex:
        for res in ex.map(convert_one, tasks):
            surahs.append(res)

    surahs.sort(key=lambda x: x["surah_id"])
    total_mb = sum(s["size_bytes"] for s in surahs) / (1024 * 1024)

    reciters = [
        {
            "id": "hazza_al_balushi",
            "name_ar": "هزاع البلوشي",
            "name_en": "Hazza Al-Balushi",
            "riwaya_ar": "حفص عن عاصم",
            "riwaya_en": "Hafs 'an Asim",
            "image_asset": "assets/images/reciters/hazza_al_balushi.png",
            "surahs_count": len(surahs),
            "total_mb": round(total_mb, 2),
            "surahs": surahs,
        }
    ]

    with open(RECITERS_JSON, "w", encoding="utf-8") as f:
        json.dump(reciters, f, ensure_ascii=False, indent=2)

    print(f"DONE: {len(surahs)} Hazza surahs compressed to {BITRATE_KBPS}k Opus = {total_mb:.2f} MB")


if __name__ == "__main__":
    main()
