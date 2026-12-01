import argparse
import concurrent.futures
import hashlib
import json
import os
import re
import sqlite3
import subprocess
import urllib.request
import zipfile


def safe_filename(s: str) -> str:
    return re.sub(r'[<>:"/\\|?*]', "", s).strip()


def sha256_file(path: str) -> str:
    h = hashlib.sha256()
    with open(path, "rb") as f:
        for chunk in iter(lambda: f.read(65536), b""):
            h.update(chunk)
    return h.hexdigest()


def load_surah_names(quran_db_path: str) -> dict[int, tuple[str, str]]:
    if os.path.exists(quran_db_path):
        con = sqlite3.connect(quran_db_path)
        rows = con.execute("SELECT id, name_ar, name_en FROM surahs ORDER BY id").fetchall()
        con.close()
        return {r[0]: (r[1], r[2]) for r in rows}
    req = urllib.request.Request(
        "https://api.quran.com/api/v4/chapters?language=en",
        headers={"User-Agent": "Mozilla/5.0"},
    )
    with urllib.request.urlopen(req, timeout=20) as r:
        chapters = json.loads(r.read().decode("utf-8"))["chapters"]
    return {int(c["id"]): (c["name_arabic"], c["name_simple"]) for c in chapters}


def main():
    parser = argparse.ArgumentParser(description="Download and compress a reciter Mushaf to Opus.")
    parser.add_argument("--reciter-id", type=int, default=231, help="MP3Quran reciter ID (231 = Hazza Al-Balushi)")
    parser.add_argument("--slug", type=str, default="hazza_al_balushi", help="Output folder/archive slug")
    parser.add_argument("--bitrate", type=int, default=24, help="Opus bitrate in kbps (24 recommended)")
    parser.add_argument("--out-root", type=str, default="build_audio", help="Output root directory")
    parser.add_argument("--quran-db", type=str, default="mobile/assets/data/quran_uthmani.sqlite")
    args = parser.parse_args()

    surah_names = load_surah_names(args.quran_db)

    req = urllib.request.Request(
        "https://www.mp3quran.net/api/v3/reciters?language=ar",
        headers={"User-Agent": "Mozilla/5.0"},
    )
    with urllib.request.urlopen(req, timeout=20) as r:
        reciters = json.loads(r.read().decode("utf-8"))["reciters"]

    reciter = next((r for r in reciters if int(r["id"]) == args.reciter_id), None)
    if not reciter:
        raise SystemExit(f"Reciter ID {args.reciter_id} not found in MP3Quran API.")

    moshaf = reciter["moshaf"][0]
    server = moshaf["server"]
    surah_ids = sorted(int(x) for x in moshaf["surah_list"].split(",") if x.strip())

    raw_dir = os.path.join(args.out_root, f"{args.slug}_mp3_tmp")
    opus_dir = os.path.join(args.out_root, f"{args.slug}_opus")
    os.makedirs(raw_dir, exist_ok=True)
    os.makedirs(opus_dir, exist_ok=True)

    def process_surah(sid: int):
        name_ar, name_en = surah_names[sid]
        base_name = safe_filename(f"{sid:03d} - {name_ar} - {name_en}")
        mp3_path = os.path.join(raw_dir, f"{sid:03d}.mp3")
        opus_filename = f"{base_name}.opus"
        opus_path = os.path.join(opus_dir, opus_filename)

        url = f"{server}{sid:03d}.mp3"
        req_get = urllib.request.Request(url, headers={"User-Agent": "Mozilla/5.0"})
        with urllib.request.urlopen(req_get, timeout=180) as resp, open(mp3_path, "wb") as f:
            while True:
                chunk = resp.read(65536)
                if not chunk:
                    break
                f.write(chunk)

        orig_bytes = os.path.getsize(mp3_path)

        subprocess.run(
            [
                "ffmpeg",
                "-y",
                "-i",
                mp3_path,
                "-ac",
                "1",
                "-c:a",
                "libopus",
                "-b:a",
                f"{args.bitrate}k",
                "-vbr",
                "on",
                "-application",
                "audio",
                opus_path,
            ],
            stdout=subprocess.DEVNULL,
            stderr=subprocess.DEVNULL,
            check=True,
        )

        # Remove temp MP3 immediately to keep disk footprint tiny
        os.remove(mp3_path)
        comp_bytes = os.path.getsize(opus_path)
        return {
            "surah_id": sid,
            "name_ar": name_ar,
            "name_en": name_en,
            "file": opus_filename,
            "original_mp3_bytes": orig_bytes,
            "opus_bytes": comp_bytes,
            "sha256": sha256_file(opus_path),
        }

    entries = []
    with concurrent.futures.ThreadPoolExecutor(max_workers=6) as ex:
        futures = [ex.submit(process_surah, sid) for sid in surah_ids]
        for fut in concurrent.futures.as_completed(futures):
            entries.append(fut.result())

    entries.sort(key=lambda e: e["surah_id"])
    total_orig_mb = sum(e["original_mp3_bytes"] for e in entries) / (1024 * 1024)
    total_opus_mb = sum(e["opus_bytes"] for e in entries) / (1024 * 1024)

    manifest = {
        "reciter_id": args.reciter_id,
        "reciter_name_ar": reciter["name"],
        "slug": args.slug,
        "codec": "opus",
        "bitrate_kbps": args.bitrate,
        "channels": 1,
        "surahs_count": len(entries),
        "total_original_mb": round(total_orig_mb, 2),
        "total_opus_mb": round(total_opus_mb, 2),
        "surahs": entries,
    }

    manifest_path = os.path.join(opus_dir, "manifest.json")
    with open(manifest_path, "w", encoding="utf-8") as f:
        json.dump(manifest, f, ensure_ascii=False, indent=2)

    zip_path = os.path.join(args.out_root, f"{args.slug}_opus_{args.bitrate}k.zip")
    with zipfile.ZipFile(zip_path, "w", compression=zipfile.ZIP_STORED) as z:
        z.write(manifest_path, "manifest.json")
        for e in entries:
            z.write(os.path.join(opus_dir, e["file"]), e["file"])

    print(
        f"COMPLETED {args.slug}: {len(entries)} surahs | "
        f"Original={total_orig_mb:.2f} MB -> Opus={total_opus_mb:.2f} MB | Zip={zip_path}"
    )


if __name__ == "__main__":
    main()
