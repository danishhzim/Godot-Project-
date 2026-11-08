import os
from PIL import Image

artifact_dir = "C:/Users/danis/.gemini/antigravity/brain/f7e0f765-6640-491e-8cf6-9c7c6ce36c59"
os.makedirs(os.path.join(artifact_dir, "facing_test"), exist_ok=True)

im_mw = Image.open('scratch_mw0.png')
im_mw.save(os.path.join(artifact_dir, "facing_test", "male_orig.png"))
im_mw.transpose(Image.FLIP_LEFT_RIGHT).save(os.path.join(artifact_dir, "facing_test", "male_flipped.png"))

im_fw = Image.open('scratch_fw0.png')
im_fw.save(os.path.join(artifact_dir, "facing_test", "female_orig.png"))
im_fw.transpose(Image.FLIP_LEFT_RIGHT).save(os.path.join(artifact_dir, "facing_test", "female_flipped.png"))

html = f"""<!DOCTYPE html>
<html>
<body style="background:#222; color:#fff; font-family:sans-serif; text-align:center;">
<h2>Facing Comparison</h2>
<div style="display:flex; justify-content:center; gap:30px;">
  <div>
    <h3>Male Original</h3>
    <img src="facing_test/male_orig.png" style="height:250px;">
  </div>
  <div>
    <h3>Male Flipped L-R</h3>
    <img src="facing_test/male_flipped.png" style="height:250px;">
  </div>
  <div>
    <h3>Female Original</h3>
    <img src="facing_test/female_orig.png" style="height:250px;">
  </div>
  <div>
    <h3>Female Flipped L-R</h3>
    <img src="facing_test/female_flipped.png" style="height:250px;">
  </div>
</div>
</body>
</html>
"""

with open(os.path.join(artifact_dir, "facing_comparison.html"), "w", encoding="utf-8") as f:
    f.write(html)
print("Saved facing comparison!")
