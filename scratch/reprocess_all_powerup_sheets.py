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
    is_bg = (green_excess > 28.0) & (g > 80.0)
    arr[is_bg, 3] = 0.0

    # Fringe de-spill
    fringe = (~is_bg) & (green_excess > 8.0)
    arr[fringe, 1] = np.minimum(arr[fringe, 1], max_rb[fringe] + 4.0)
    strong_fringe = (~is_bg) & (green_excess > 22.0)
    arr[strong_fringe, 3] = 160.0

    return Image.fromarray(arr.astype(np.uint8))


def slice_cols(im: Image.Image, n_cols: int, y0: int = 0, y1: int = None) -> list[Image.Image]:
    w, h = im.size
    if y1 is None:
        y1 = h
    cropped = im.crop((0, y0, w, y1))
    cw, ch = cropped.size
    col_w = cw // n_cols
    return [cropped.crop((i * col_w, 0, (i + 1) * col_w, ch)) for i in range(n_cols)]


def process_sheet(cells: list[Image.Image], fw: int, fh: int, pad: int = 8) -> Image.Image:
    cleaned = [remove_green_screen(c) for c in cells]
    # Collective bounding box across all frames
    min_x, min_y, max_x, max_y = 99999, 99999, -1, -1
    for c in cleaned:
        arr = np.array(c)
        fg_y, fg_x = np.where(arr[:, :, 3] > 0)
        if len(fg_y) > 0:
            min_x = min(min_x, int(fg_x.min()))
            max_x = max(max_x, int(fg_x.max()))
            min_y = min(min_y, int(fg_y.min()))
            max_y = max(max_y, int(fg_y.max()))

    bw = max(1, max_x - min_x + 1)
    bh = max(1, max_y - min_y + 1)

    cx = (min_x + max_x) / 2.0
    cy = (min_y + max_y) / 2.0

    avail_w = fw - 2 * pad
    avail_h = fh - 2 * pad
    scale = min(avail_w / bw, avail_h / bh)

    n = len(cells)
    sheet = Image.new("RGBA", (fw * n, fh), (0, 0, 0, 0))
    for i, c in enumerate(cleaned):
        crop_box = (int(cx - bw / 2), int(cy - bh / 2), int(cx + bw / 2), int(cy + bh / 2))
        cropped = c.crop(crop_box)
        nw, nh = max(1, int(round(bw * scale))), max(1, int(round(bh * scale)))
        resized = cropped.resize((nw, nh), Image.Resampling.BILINEAR)
        ox = i * fw + (fw - nw) // 2
        oy = (fh - nh) // 2
        sheet.paste(resized, (ox, oy), resized)
    return sheet


def main():
    specs = [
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

    generated = {}
    for src_name, out_name, mode, fw, fh in specs:
        src_path = os.path.join(SRC_DIR, src_name)
        im = Image.open(src_path)
        w, h = im.size

        if mode[0] == "1row":
            raw_cells = slice_cols(im, mode[1])
        elif mode[0] == "2x4":
            mid_y = h // 2
            raw_cells = slice_cols(im, 4, 0, mid_y) + slice_cols(im, 4, mid_y, h)
        elif mode[0] == "bottom_row":
            raw_cells = slice_cols(im, mode[1], mode[2], h)
        elif mode[0] == "row2_of_2":
            raw_cells = slice_cols(im, mode[1], mode[2], mode[3])
        else:
            raw_cells = []

        sheet = process_sheet(raw_cells, fw, fh, pad=8)
        out_path = os.path.join(OUT_DIR, out_name)
        sheet.save(out_path)
        generated[out_name] = sheet
        print(f"Reprocessed {out_name} -> {sheet.size} ({len(raw_cells)} frames of {fw}x{fh})")

    # Generate preview canvas
    canvas_w = 1100
    canvas_h = len(specs) * 140 + 40
    preview = Image.new("RGBA", (canvas_w, canvas_h), (25, 28, 36, 255))

    y_offset = 20
    for src_name, out_name, mode, fw, fh in specs:
        sheet = generated[out_name]
        # Dark panel backing for sheet
        panel = Image.new("RGBA", (sheet.width + 10, sheet.height + 10), (35, 40, 52, 255))
        preview.paste(panel, (20, y_offset - 5))
        preview.paste(sheet, (25, y_offset), sheet)
        y_offset += max(fh, 128) + 16

    preview_path = r"C:\Users\danis\.gemini\antigravity\brain\f7e0f765-6640-491e-8cf6-9c7c6ce36c59\cleaned_powerup_sheets_preview.png"
    preview.save(preview_path)
    print(f"Preview saved to {preview_path}")


if __name__ == "__main__":
    main()
