import concurrent.futures
import json
import os
import re
import sqlite3
import urllib.request

QURAN_DB = r"D:\aneesi_app\mobile\assets\data\quran_uthmani.sqlite"
OUT_DIR = r"D:\aneesi_app\hazza_al_balushi_mp3"
os.makedirs(OUT_DIR, exist_ok=True)


def safe_filename(s: str) -> str:
    return re.sub(r'[<>:"/\\|?*]', "", s).strip()


def main():
    # Load Arabic & English surah names from our verified Quran DB
    con = sqlite3.connect(QURAN_DB)
    surah_names = {
        row[0]: (row[1], row[2])
        for row in con.execute("SELECT id, name_ar, name_en FROM surahs ORDER BY id").fetchall()
    }
    con.close()

    # Fetch official MP3Quran API entry for Hazza Al-Balushi
    req = urllib.request.Request(
        "https://www.mp3quran.net/api/v3/reciters?language=ar",
        headers={"User-Agent": "Mozilla/5.0"},
    )
    with urllib.request.urlopen(req, timeout=20) as r:
        data = json.loads(r.read().decode("utf-8"))

    hazza = next(rec for rec in data["reciters"] if "هزاع" in rec.get("name", ""))
    moshaf = hazza["moshaf"][0]
    server = moshaf["server"]
    surah_ids = sorted(int(x) for x in moshaf["surah_list"].split(",") if x.strip())

    def download_one(sid: int):
        name_ar, name_en = surah_names[sid]
        fname = safe_filename(f"{sid:03d} - {name_ar} - {name_en}.mp3")
        dst = os.path.join(OUT_DIR, fname)
        tmp = dst + ".part"
        url = f"{server}{sid:03d}.mp3"

        req_head = urllib.request.Request(url, method="HEAD", headers={"User-Agent": "Mozilla/5.0"})
        with urllib.request.urlopen(req_head, timeout=15) as hr:
            expected_len = int(hr.headers.get("Content-Length", 0))

        if os.path.exists(dst) and expected_len > 0 and os.path.getsize(dst) == expected_len:
            return sid, fname, expected_len, "cached"

        req_get = urllib.request.Request(url, headers={"User-Agent": "Mozilla/5.0"})
        with urllib.request.urlopen(req_get, timeout=120) as resp, open(tmp, "wb") as f:
            while True:
                chunk = resp.read(65536)
                if not chunk:
                    break
                f.write(chunk)

        actual_len = os.path.getsize(tmp)
        if expected_len > 0 and actual_len != expected_len:
            raise RuntimeError(f"Size mismatch for {sid:03d}: got {actual_len}, expected {expected_len}")
        if os.path.exists(dst):
            os.remove(dst)
        os.rename(tmp, dst)
        return sid, fname, actual_len, "downloaded"

    results = []
    with concurrent.futures.ThreadPoolExecutor(max_workers=8) as ex:
        futures = {ex.submit(download_one, sid): sid for sid in surah_ids}
        for fut in concurrent.futures.as_completed(futures):
            res = fut.result()
            results.append(res)

    results.sort(key=lambda x: x[0])
    total_mb = sum(r[2] for r in results) / (1024 * 1024)
    print(f"DONE: {len(results)}/{len(surah_ids)} MP3 files in {OUT_DIR}, total={total_mb:.2f} MB")
    print("First 3:", [r[1] for r in results[:3]])
    print("Last 3:", [r[1] for r in results[-3:]])


if __name__ == "__main__":
    main()
