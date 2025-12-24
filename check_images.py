import os
from PIL import Image

bad_files = []
for folder in [r"C:\Users\Hp\SolarSage-AI\data\clean", r"C:\Users\Hp\SolarSage-AI\data\dirty"]:
    for f in os.listdir(folder):
        path = os.path.join(folder, f)
        if not f.lower().endswith((".jpg", ".jpeg", ".png", ".bmp", ".gif")):
            continue
        try:
            with Image.open(path) as img:
                img.verify()
        except Exception as e:
            print("BAD:", path, e)
            bad_files.append(path)

print("Done. Bad files:", len(bad_files))
