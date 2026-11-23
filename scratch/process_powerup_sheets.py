import os
import numpy as np
from PIL import Image

SRC_DIR = r"C:\Users\danis\OneDrive\Desktop\FYP\All the Prompts\Design\Update Effect,Animation and sound\powerAnimation"
OUT_DIR = "assets/vfx/powerups"
os.makedirs(OUT_DIR, exist_ok=True)


def remove_green_screen(im: Image.Image) -> Image.Image:
    arr = np.array(im.convert("RGBA")).astype(np.float32)
    r, g, b = arr[:, :, 0], arr[:, :, 1], arr[:, :, 2]
    max_rb = np.maximum(r, b)
    green_excess = g - max_rb

    # Main green background
    is_bg = (green_excess > 32.0) & (g > 90.0)
    arr[is_bg, 3] = 0.0

    # Soft anti-alias / JPEG compression fringe de-spill
    fringe = (~is_bg) & (green_excess > 8.0) & (g > 70.0)
    arr[fringe, 1] = np.minimum(arr[fringe, 1], max_rb[fringe] + 4.0)
    # Slightly reduce alpha on very green-tinted outer fringe pixels
    strong_fringe = (~is_bg) & (green_excess > 22.0) & (g > 90.0)
    arr[strong_fringe, 3] = 140.0

    return Image.fromarray(arr.astype(np.uint8))


def build_horizontal_sheet(cells: list[Image.Image], frame_w: int, frame_h: int) -> Image.Image:
    n = len(cells)
    sheet = Image.new("RGBA", (frame_w * n, frame_h), (0, 0, 0, 0))
    for i, cell in enumerate(cells):
        clean = remove_green_screen(cell)
        # Keep relative position inside the cell if it's a motion/impact sheet,
        # or resize proportionally to fit frame_w x frame_h cleanly.
        cw, ch = clean.size
        scale = min(frame_w / cw, frame_h / ch)
        nw, nh = max(1, int(round(cw * scale))), max(1, int(round(ch * scale)))
        resized = clean.resize((nw, nh), Image.Resampling.NEAREST)
        ox = i * frame_w + (frame_w - nw) // 2
        oy = (frame_h - nh) // 2
        sheet.paste(resized, (ox, oy), resized)
    return sheet


def slice_cols(im: Image.Image, n_cols: int, y0: int = 0, y1: int = None) -> list[Image.Image]:
    w, h = im.size
    if y1 is None:
        y1 = h
    cw = w / n_cols
    return [im.crop((int(round(i * cw)), y0, int(round((i + 1) * cw)), y1)) for i in range(n_cols)]


def main():
    specs = [
        # (src_file, out_file, mode, frame_w, frame_h)
        ("erasureAnimation.jpg", "erasure_hand_sheet.png", ("1row", 6), 128, 128),
        ("secondWindAnimation.jpg", "second_wind_aura_sheet.png", ("1row", 6), 128, 128),
        ("doubleScoreAnimations.jpg", "double_score_fx_sheet.png", ("1row", 6), 128, 128),
        ("frenzyAnimation.jpg", "frenzy_fire_sheet.png", ("2x4", 8), 128, 128),
        ("theTruthAnimation.jpg", "truth_thunder_sheet.png", ("1row", 6), 128, 256),
        ("oaaShieldAnimation.jpg", "holy_shield_intact_sheet.png", ("1row", 4), 128, 128),
        ("oaaBrokenShieldAnimation.jpg", "holy_shield_break_sheet.png", ("1row", 4), 128, 128),
        ("supersaiyanAuraAnimation.jpg", "saiyan_aura_sheet.png", ("bottom_row", 6, 440), 128, 128),
        ("supersaiyanHitAnimation.jpg", "saiyan_hit_sheet.png", ("1row", 6), 128, 128),
        ("Gloved_hand_swiping_pixel_art_20dae6b1_2K.jpg", "revert_rewind_sheet.png", ("row2_of_2", 6, 460, 960), 128, 128),
    ]

    for src_name, out_name, mode, fw, fh in specs:
        src_path = os.path.join(SRC_DIR, src_name)
        im = Image.open(src_path)
        w, h = im.size

        if mode[0] == "1row":
            cells = slice_cols(im, mode[1])
        elif mode[0] == "2x4":
            mid_y = h // 2
            cells = slice_cols(im, 4, 0, mid_y) + slice_cols(im, 4, mid_y, h)
        elif mode[0] == "bottom_row":
            cells = slice_cols(im, mode[1], mode[2], h)
        elif mode[0] == "row2_of_2":
            cells = slice_cols(im, mode[1], mode[2], mode[3])
        else:
            cells = []

        sheet = build_horizontal_sheet(cells, fw, fh)
        out_path = os.path.join(OUT_DIR, out_name)
        sheet.save(out_path)
        print(f"Saved {out_path} -> size={sheet.size}, frames={len(cells)} ({fw}x{fh} each)")


if __name__ == "__main__":
    main()
