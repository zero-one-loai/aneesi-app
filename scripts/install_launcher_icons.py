import os
from PIL import Image

src = r"C:\Users\Zero_One Programmer\.gemini\antigravity\brain\d55762c6-5fa5-4611-ac3a-ad0739e7737b\aneesi_icon_companion_fixed.png"
master_dst = r"D:\aneesi_app\mobile\assets\images\aneesi_icon_master.png"
res_dir = r"D:\aneesi_app\mobile\android\app\src\main\res"

img = Image.open(src).convert("RGBA")
master = img.resize((1024, 1024), Image.Resampling.LANCZOS)
master.save(master_dst, "PNG")

densities = {
    "mipmap-mdpi": 48,
    "mipmap-hdpi": 72,
    "mipmap-xhdpi": 96,
    "mipmap-xxhdpi": 144,
    "mipmap-xxxhdpi": 192,
}
for folder, size in densities.items():
    out_dir = os.path.join(res_dir, folder)
    os.makedirs(out_dir, exist_ok=True)
    out_path = os.path.join(out_dir, "ic_launcher.png")
    resized = master.resize((size, size), Image.Resampling.LANCZOS)
    resized.save(out_path, "PNG")
print("Installed approved companion icon across master & all 5 Android mipmaps.")
