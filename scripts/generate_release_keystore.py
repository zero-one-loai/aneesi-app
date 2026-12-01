import base64
import os
import secrets
import subprocess

KEYTOOL = r"C:\Program Files\Java\jdk-12.0.1\bin\keytool.exe"
BACKUP_DIR = r"D:\aneesi_app\keystore_backup"
os.makedirs(BACKUP_DIR, exist_ok=True)

jks_path = os.path.join(BACKUP_DIR, "aneesi-release.jks")
props_path = os.path.join(BACKUP_DIR, "key.properties")
b64_path = os.path.join(BACKUP_DIR, "aneesi-release.jks.b64")

if not os.path.exists(jks_path):
    store_pw = secrets.token_urlsafe(18)
    key_pw = store_pw
    alias = "aneesi_release"
    subprocess.run(
        [
            KEYTOOL,
            "-genkeypair",
            "-v",
            "-keystore",
            jks_path,
            "-keyalg",
            "RSA",
            "-keysize",
            "2048",
            "-validity",
            "10000",
            "-alias",
            alias,
            "-storepass",
            store_pw,
            "-keypass",
            key_pw,
            "-dname",
            "CN=Zero_One Company, OU=Software & AI Solutions, O=Zero_One Company, L=Sanaa, C=YE",
        ],
        check=True,
    )
    with open(props_path, "w", encoding="utf-8") as f:
        f.write(
            f"storePassword={store_pw}\n"
            f"keyPassword={key_pw}\n"
            f"keyAlias={alias}\n"
            f"storeFile=aneesi-release.jks\n"
        )
    b64 = base64.b64encode(open(jks_path, "rb").read()).decode("ascii")
    with open(b64_path, "w", encoding="utf-8") as f:
        f.write(b64)
    print("Generated new Release keystore at", jks_path)
else:
    print("Existing Release keystore preserved at", jks_path)

# Verify keystore
props = dict(
    line.strip().split("=", 1)
    for line in open(props_path, encoding="utf-8")
    if "=" in line
)
out = subprocess.check_output(
    [KEYTOOL, "-list", "-v", "-keystore", jks_path, "-storepass", props["storePassword"]],
    text=True,
)
for line in out.splitlines():
    if any(k in line for k in ["Alias name:", "Owner:", "Valid from:", "SHA256:"]):
        print(" ", line.strip())
