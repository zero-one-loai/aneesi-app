import concurrent.futures
import os
import re
import sqlite3
import subprocess

SRC_DIR = r"D:\aneesi_app\المصحف فارس عباد"
OUT_DIR = r"D:\aneesi_app\fares_abbad_opus"
QURAN_DB = r"D:\aneesi_app\mobile\assets\data\quran_uthmani.sqlite"
BITRATE_KBPS = 24


def safe_filename(s: str) -> str:
    return re.sub(r'[<>:"/\\|?*]', "", s).strip()


def main():
    os.makedirs(OUT_DIR, exist_ok=True)
    con = sqlite3.connect(QURAN_DB)
    surah_names = {
        row[0]: (row[1], row[2])
        for row in con.execute("SELECT id, name_ar, name_en FROM surahs ORDER BY id").fetchall()
    }
    con.close()

    tasks = []
    for fn in sorted(os.listdir(SRC_DIR)):
        if not fn.lower().endswith((".mp3", ".m4a", ".wav", ".ogg", ".opus")):
            continue
        m = re.match(r"^(\d{1,3})", fn)
        if not m:
            continue
        sid = int(m.group(1))
        name_ar, name_en = surah_names[sid]
        out_name = safe_filename(f"{sid:03d} - {name_ar} - {name_en}.opus")
        tasks.append((sid, os.path.join(SRC_DIR, fn), os.path.join(OUT_DIR, out_name)))

    def convert_one(item):
        sid, src_p, dst_p = item
        orig_b = os.path.getsize(src_p)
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
                "-application",
                "audio",
                dst_p,
            ],
            stdout=subprocess.DEVNULL,
            stderr=subprocess.DEVNULL,
            check=True,
        )
        return sid, orig_b, os.path.getsize(dst_p)

    results = []
    with concurrent.futures.ThreadPoolExecutor(max_workers=4) as ex:
        for res in ex.map(convert_one, tasks):
            results.append(res)

    orig_mb = sum(r[1] for r in results) / (1024 * 1024)
    opus_mb = sum(r[2] for r in results) / (1024 * 1024)
    print(f"DONE: {len(results)}/114 surahs compressed to {OUT_DIR}")
    print(f"Original MP3 (32k): {orig_mb:.2f} MB -> Opus ({BITRATE_KBPS}k): {opus_mb:.2f} MB")


if __name__ == "__main__":
    main()
