import base64
import fnmatch
import json
import os
import subprocess
import sys
import tempfile

OWNER = "zero-one-loai"
REPO = "aneesi-app"
ROOT = r"D:\aneesi_app"
KEYSTORE_DIR = os.path.join(ROOT, "keystore_backup")


def curl_json(method: str, url: str, token: str, payload: dict | None = None) -> tuple[int, dict]:
    tmp_body = None
    try:
        cmd = [
            "curl.exe",
            "--http1.1",
            "-sS",
            "-X",
            method,
            "-H",
            f"Authorization: Bearer {token}",
            "-H",
            "Accept: application/vnd.github+json",
            "-H",
            "X-GitHub-Api-Version: 2022-11-28",
            "-H",
            "User-Agent: aneesi-ci-uploader",
            "-w",
            "\n%{http_code}",
        ]
        if payload is not None:
            fd, tmp_body = tempfile.mkstemp(suffix=".json")
            os.close(fd)
            with open(tmp_body, "w", encoding="utf-8") as f:
                json.dump(payload, f)
            cmd.extend(["-H", "Content-Type: application/json", "--data-binary", f"@{tmp_body}"])
        cmd.append(url)
        res = subprocess.run(cmd, capture_output=True, text=True, encoding="utf-8", errors="replace")
        if res.returncode != 0:
            raise RuntimeError(f"curl failed ({res.returncode}): {res.stderr}")
        out = res.stdout.rstrip("\r\n")
        if "\n" in out:
            body_str, code_str = out.rsplit("\n", 1)
        else:
            body_str, code_str = "", out
        code = int(code_str.strip())
        parsed = json.loads(body_str) if body_str.strip() else {}
        return code, parsed
    finally:
        if tmp_body and os.path.exists(tmp_body):
            os.remove(tmp_body)


def ensure_repo(token: str):
    code, data = curl_json("GET", f"https://api.github.com/repos/{OWNER}/{REPO}", token)
    if code == 200:
        print(f"Repo exists: {data.get('html_url')}")
        return
    if code != 404:
        raise RuntimeError(f"Unexpected GET repo status {code}: {data}")
    code2, data2 = curl_json(
        "POST",
        "https://api.github.com/user/repos",
        token,
        {
            "name": REPO,
            "description": "Aneesi Quran, Azkar & Prayer Times Android App by Zero_One Company",
            "private": False,
            "auto_init": True,
        },
    )
    if code2 not in (200, 201):
        raise RuntimeError(f"Failed to create repo ({code2}): {data2}")
    print(f"Created repo: {data2.get('html_url')}")


def upload_secrets(token: str):
    from nacl import encoding, public

    code, pk_data = curl_json(
        "GET", f"https://api.github.com/repos/{OWNER}/{REPO}/actions/secrets/public-key", token
    )
    if code != 200:
        raise RuntimeError(f"Failed to get repo public key ({code}): {pk_data}")
    key_id = pk_data["key_id"]
    pub_key = public.PublicKey(pk_data["key"].encode("utf-8"), encoding.Base64Encoder())
    sealed_box = public.SealedBox(pub_key)

    props = dict(
        line.strip().split("=", 1)
        for line in open(os.path.join(KEYSTORE_DIR, "key.properties"), encoding="utf-8")
        if "=" in line
    )
    b64_keystore = open(os.path.join(KEYSTORE_DIR, "aneesi-release.jks.b64"), encoding="utf-8").read().strip()

    secrets_map = {
        "ANDROID_KEYSTORE_BASE64": b64_keystore,
        "ANDROID_STORE_PASSWORD": props["storePassword"],
        "ANDROID_KEY_PASSWORD": props["keyPassword"],
        "ANDROID_KEY_ALIAS": props["keyAlias"],
    }

    for name, val in secrets_map.items():
        encrypted = base64.b64encode(sealed_box.encrypt(val.encode("utf-8"))).decode("ascii")
        sc, sdata = curl_json(
            "PUT",
            f"https://api.github.com/repos/{OWNER}/{REPO}/actions/secrets/{name}",
            token,
            {"encrypted_value": encrypted, "key_id": key_id},
        )
        if sc not in (201, 204):
            raise RuntimeError(f"Failed setting secret {name} ({sc}): {sdata}")
        print(f"Secret set: {name}")


def should_ignore(rel_path: str) -> bool:
    rel_norm = rel_path.replace("\\", "/")
    ignored_prefixes = (
        ".git/",
        "keystore_backup/",
        "hazza_al_balushi_mp3/",
        "hazza_al_balushi_opus/",
        "fares_abbad_opus/",
        "المصحف فارس عباد/",
        "cloud_audio_out/",
        "build_audio/",
        "mobile/build/",
        "mobile/.dart_tool/",
        "mobile/android/.gradle/",
    )
    if any(rel_norm.startswith(p) for p in ignored_prefixes):
        return True
    ignored_exact = {
        "mobile/android/local.properties",
        "mobile/android/key.properties",
        "mobile/.flutter-plugins",
        "mobile/.flutter-plugins-dependencies",
    }
    if rel_norm in ignored_exact:
        return True
    for pat in ("*.jks", "*.keystore", "*.apk", "*.aab", "*.pyc"):
        if fnmatch.fnmatch(os.path.basename(rel_norm), pat):
            return True
    if "__pycache__/" in rel_norm or rel_norm.endswith("/__pycache__"):
        return True
    return False


def collect_files() -> list[tuple[str, str]]:
    out = []
    for dirpath, dirnames, filenames in os.walk(ROOT):
        rel_dir = os.path.relpath(dirpath, ROOT)
        rel_dir = "" if rel_dir == "." else rel_dir.replace("\\", "/")
        # Prune ignored directories early
        pruned = []
        for d in dirnames:
            cand = f"{rel_dir}/{d}/" if rel_dir else f"{d}/"
            if not should_ignore(cand):
                pruned.append(d)
        dirnames[:] = pruned
        for fn in filenames:
            rel_file = f"{rel_dir}/{fn}" if rel_dir else fn
            if not should_ignore(rel_file):
                out.append((rel_file, os.path.join(dirpath, fn)))
    out.sort(key=lambda x: x[0])
    return out


def push_tree(token: str, commit_message: str):
    files = collect_files()
    print(f"Collected {len(files)} files to push via GitHub Git Tree API.")

    # Get current main branch commit & base tree
    code, ref_data = curl_json("GET", f"https://api.github.com/repos/{OWNER}/{REPO}/git/ref/heads/main", token)
    if code != 200:
        raise RuntimeError(f"Failed getting heads/main ({code}): {ref_data}")
    parent_sha = ref_data["object"]["sha"]
    _, commit_data = curl_json("GET", f"https://api.github.com/repos/{OWNER}/{REPO}/git/commits/{parent_sha}", token)
    base_tree_sha = commit_data["tree"]["sha"]

    # Fetch existing tree recursively so unchanged blobs (like 91 .opus files!) aren't re-uploaded on rebuilds!
    _, existing_tree = curl_json(
        "GET", f"https://api.github.com/repos/{OWNER}/{REPO}/git/trees/{base_tree_sha}?recursive=1", token
    )
    existing_map = {
        item["path"]: (item["sha"], item["size"])
        for item in existing_tree.get("tree", [])
        if item.get("type") == "blob"
    }

    import hashlib

    tree_entries = []
    uploaded = 0
    reused = 0
    for idx, (rel_path, abs_path) in enumerate(files, 1):
        raw = open(abs_path, "rb").read()
        git_blob_header = f"blob {len(raw)}\0".encode("utf-8")
        local_git_sha = hashlib.sha1(git_blob_header + raw).hexdigest()

        if rel_path in existing_map and existing_map[rel_path][0] == local_git_sha:
            blob_sha = local_git_sha
            reused += 1
        else:
            b64 = base64.b64encode(raw).decode("ascii")
            bc, bdata = curl_json(
                "POST",
                f"https://api.github.com/repos/{OWNER}/{REPO}/git/blobs",
                token,
                {"content": b64, "encoding": "base64"},
            )
            if bc not in (200, 201):
                raise RuntimeError(f"Blob upload failed for {rel_path} ({bc}): {bdata}")
            blob_sha = bdata["sha"]
            uploaded += 1
            if uploaded % 10 == 0 or len(raw) > 500_000:
                print(f"  [{idx}/{len(files)}] Uploaded {rel_path} ({len(raw)/1024:.1f} KB)")

        mode = "100755" if rel_path.endswith(".sh") else "100644"
        tree_entries.append({"path": rel_path, "mode": mode, "type": "blob", "sha": blob_sha})

    print(f"Blobs ready: {uploaded} uploaded, {reused} reused unchanged.")
    tc, tdata = curl_json(
        "POST",
        f"https://api.github.com/repos/{OWNER}/{REPO}/git/trees",
        token,
        {"tree": tree_entries},
    )
    if tc not in (200, 201):
        raise RuntimeError(f"Tree creation failed ({tc}): {tdata}")

    cc, cdata = curl_json(
        "POST",
        f"https://api.github.com/repos/{OWNER}/{REPO}/git/commits",
        token,
        {"message": commit_message, "tree": tdata["sha"], "parents": [parent_sha]},
    )
    if cc not in (200, 201):
        raise RuntimeError(f"Commit creation failed ({cc}): {cdata}")

    uc, udata = curl_json(
        "PATCH",
        f"https://api.github.com/repos/{OWNER}/{REPO}/git/refs/heads/main",
        token,
        {"sha": cdata["sha"], "force": True},
    )
    if uc != 200:
        raise RuntimeError(f"Ref update failed ({uc}): {udata}")
    print(f"PUSHED COMMIT {cdata['sha'][:10]} to {OWNER}/{REPO} main.")


def get_latest_run(token: str) -> dict:
    code, data = curl_json(
        "GET", f"https://api.github.com/repos/{OWNER}/{REPO}/actions/runs?per_page=5", token
    )
    if code != 200:
        raise RuntimeError(f"Failed listing runs ({code}): {data}")
    runs = data.get("workflow_runs", [])
    return runs[0] if runs else {}


def download_run_logs(token: str, run_id: int, out_zip: str):
    cmd = [
        "curl.exe",
        "--http1.1",
        "-sSL",
        "-H",
        f"Authorization: Bearer {token}",
        "-H",
        "Accept: application/vnd.github+json",
        "-H",
        "User-Agent: aneesi-ci-uploader",
        "-o",
        out_zip,
        f"https://api.github.com/repos/{OWNER}/{REPO}/actions/runs/{run_id}/logs",
    ]
    subprocess.run(cmd, check=True)


def download_apk_artifact(token: str, run_id: int, out_apk_path: str):
    import zipfile

    code, data = curl_json(
        "GET", f"https://api.github.com/repos/{OWNER}/{REPO}/actions/runs/{run_id}/artifacts", token
    )
    if code != 200:
        raise RuntimeError(f"Failed listing artifacts ({code}): {data}")
    artifacts = data.get("artifacts", [])
    art = next((a for a in artifacts if "apk" in a["name"].lower()), None)
    if not art:
        raise RuntimeError(f"No APK artifact found in run {run_id}: {artifacts}")

    tmp_zip = out_apk_path + ".artifact.zip"
    cmd = [
        "curl.exe",
        "--http1.1",
        "-sSL",
        "-H",
        f"Authorization: Bearer {token}",
        "-H",
        "Accept: application/vnd.github+json",
        "-H",
        "User-Agent: aneesi-ci-uploader",
        "-o",
        tmp_zip,
        art["archive_download_url"],
    ]
    subprocess.run(cmd, check=True)
    with zipfile.ZipFile(tmp_zip, "r") as z:
        apk_entry = next(n for n in z.namelist() if n.endswith(".apk"))
        with z.open(apk_entry) as src, open(out_apk_path, "wb") as dst:
            dst.write(src.read())
    os.remove(tmp_zip)
    print(f"Downloaded signed APK: {out_apk_path} ({os.path.getsize(out_apk_path)/(1024*1024):.2f} MB)")


if __name__ == "__main__":
    action = sys.argv[1]
    token = os.environ.get("GITHUB_TOKEN", "").strip()
    if not token:
        raise SystemExit("GITHUB_TOKEN environment variable is required.")
    if action == "setup_and_push":
        ensure_repo(token)
        upload_secrets(token)
        msg = sys.argv[2] if len(sys.argv) > 2 else "Initial Aneesi release build & CI"
        push_tree(token, msg)
    elif action == "push":
        msg = sys.argv[2] if len(sys.argv) > 2 else "Fix CI build"
        push_tree(token, msg)
    elif action == "status":
        r = get_latest_run(token)
        print(json.dumps({
            "id": r.get("id"),
            "status": r.get("status"),
            "conclusion": r.get("conclusion"),
            "html_url": r.get("html_url"),
            "head_sha": r.get("head_sha"),
        }, indent=2))
    elif action == "logs":
        rid = int(sys.argv[2])
        out_z = sys.argv[3]
        download_run_logs(token, rid, out_z)
        print("Saved logs zip:", out_z)
    elif action == "download_apk":
        rid = int(sys.argv[2])
        out_a = sys.argv[3] if len(sys.argv) > 3 else os.path.join(ROOT, "aneesi-release-signed.apk")
        download_apk_artifact(token, rid, out_a)
