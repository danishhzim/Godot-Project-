import os
import numpy as np
from PIL import Image

SRC_DIR = r"C:\Users\danis\OneDrive\Desktop\FYP\All the Prompts\Design\slashAnimation"
OUT_DIR = "assets/vfx/slashes"
os.makedirs(OUT_DIR, exist_ok=True)


def remove_green_screen(im: Image.Image, remove_cyan_artifacts: bool = False, preserve_emerald: bool = False) -> Image.Image:
    arr = np.array(im.convert("RGBA")).astype(np.float32)
    r, g, b = arr[:, :, 0], arr[:, :, 1], arr[:, :, 2]
    max_rb = np.maximum(r, b)
    green_excess = g - max_rb

    if preserve_emerald:
        # Background in gruntSlash.jpg is pure chartreuse-green ~ [29, 227, 7] (very low B, low R, high G).
        # The emerald/teal 3-claw slashes have either higher B (teal/cyan-green), higher R (white-green core), or lower G (dark green outline).
        bg_r, bg_g, bg_b = float(arr[10, 10, 0]), float(arr[10, 10, 1]), float(arr[10, 10, 2])
        color_dist = np.sqrt((r - bg_r) ** 2 + (g - bg_g) ** 2 + (b - bg_b) ** 2)
        is_bg = (color_dist < 44.0) | ((g > 200.0) & (b < 38.0) & (r < 62.0))
        arr[is_bg, 3] = 0.0
        soft_edge = (~is_bg) & (color_dist < 58.0) & (b < 48.0)
        arr[soft_edge, 3] = 150.0
        return Image.fromarray(arr.astype(np.uint8))

    # Main green background
    is_bg = (green_excess > 24.0) & (g > 75.0)
    if remove_cyan_artifacts:
        # In knightPierce.jpg, filter out any residual green/cyan claw remnants below the red-black spear
        is_cyan_remnant = (g > r + 12.0) | ((b > r + 20.0) & (g > 90.0))
        is_bg = is_bg | is_cyan_remnant

    arr[is_bg, 3] = 0.0

    # Fringe de-spill
    fringe = (~is_bg) & (green_excess > 6.0)
    arr[fringe, 1] = np.minimum(arr[fringe, 1], max_rb[fringe] + 2.0)
    strong_fringe = (~is_bg) & (green_excess > 18.0)
    arr[strong_fringe, 3] = 140.0

    return Image.fromarray(arr.astype(np.uint8))


def find_5_frame_splits(alpha: np.ndarray) -> list[tuple[int, int]]:
    """Finds 4 minimum-density vertical valleys near 1/5, 2/5, 3/5, 4/5 of width so wide slashes never clip."""
    h, w = alpha.shape
    col_sum = (alpha > 10).sum(axis=0)
    splits = [0]
    for k in range(1, 5):
        nominal = int(round(w * k / 5.0))
        search_half = int(w * 0.065)
        lo = max(splits[-1] + 80, nominal - search_half)
        hi = min(w - 80, nominal + search_half)
        # Smooth column sum slightly to find the cleanest gap
        window = col_sum[lo:hi]
        best_offset = int(np.argmin(window))
        splits.append(lo + best_offset)
    splits.append(w)
    return [(splits[i], splits[i + 1]) for i in range(5)]


def process_slash_image(src_name: str, out_name: str, fw: int = 128, fh: int = 128, pad: int = 8) -> Image.Image:
    src_path = os.path.join(SRC_DIR, src_name)
    im = Image.open(src_path)
    clean = remove_green_screen(
        im,
        remove_cyan_artifacts=("knightPierce" in src_name),
        preserve_emerald=("gruntSlash" in src_name),
    )
    arr = np.array(clean)
    alpha = arr[:, :, 3]

    # Overall vertical bounding box
    fg_y, fg_x = np.where(alpha > 10)
    min_y, max_y = int(fg_y.min()), int(fg_y.max())
    bh = max(1, max_y - min_y + 1)
    cy = (min_y + max_y) / 2.0

    col_ranges = find_5_frame_splits(alpha)
    cells = []
    max_bw = 1
    for x0, x1 in col_ranges:
        sub_alpha = alpha[min_y:max_y + 1, x0:x1]
        sy, sx = np.where(sub_alpha > 10)
        if len(sx) > 0:
            fx0 = x0 + int(sx.min())
            fx1 = x0 + int(sx.max())
            bw = max(1, fx1 - fx0 + 1)
            max_bw = max(max_bw, bw)
            fcx = (fx0 + fx1) / 2.0
        else:
            fcx = (x0 + x1) / 2.0
            bw = x1 - x0
        cells.append((fcx, bw))

    # Common scale across all 5 frames so animation progression maintains true relative size
    avail_w = fw - 2 * pad
    avail_h = fh - 2 * pad
    scale = min(avail_w / float(max_bw), avail_h / float(bh))

    sheet = Image.new("RGBA", (fw * 5, fh), (0, 0, 0, 0))
    for i, ((x0, x1), (fcx, _)) in enumerate(zip(col_ranges, cells)):
        # Crop cell to its column range and collective vertical span
        cell_crop = clean.crop((x0, min_y, x1, max_y + 1))
        # Center the foreground horizontally inside a max_bw virtual box
        cw, ch = cell_crop.size
        nw = max(1, int(round(cw * scale)))
        nh = max(1, int(round(ch * scale)))
        resized = cell_crop.resize((nw, nh), Image.Resampling.BILINEAR)

        # Align the frame's visual center (fcx) to the center of the 128x128 frame
        fcx_in_crop = (fcx - x0) * scale
        ox = int(round(i * fw + (fw / 2.0) - fcx_in_crop))
        oy = (fh - nh) // 2

        # Paste via temporary frame canvas so no pixels spill into neighboring frames
        frame_canvas = Image.new("RGBA", (fw, fh), (0, 0, 0, 0))
        frame_canvas.paste(resized, (ox - i * fw, oy), resized)
        sheet.paste(frame_canvas, (i * fw, 0), frame_canvas)

    out_path = os.path.join(OUT_DIR, out_name)
    sheet.save(out_path)
    print(f"Saved {out_path}: {sheet.size} (max_bw={max_bw}, bh={bh}, splits={col_ranges})")
    return sheet


def main():
    specs = [
        ("playerSlash.jpg", "player_slash_sheet.png"),
        ("gruntSlash.jpg", "grunt_claw_slash_sheet.png"),
        ("knightPierce.jpg", "knight_pierce_sheet.png"),
        ("pumpkinSlash.jpg", "pumpkin_slash_sheet.png"),
        ("mummySlash.jpg", "mummy_slash_sheet.png"),
        ("darkKnightSlash.jpg", "dark_knight_fire_slash_sheet.png"),
    ]

    preview = Image.new("RGBA", (700, len(specs) * 144 + 24), (24, 28, 36, 255))
    y_off = 16
    for src_name, out_name in specs:
        sheet = process_slash_image(src_name, out_name)
        panel = Image.new("RGBA", (sheet.width + 12, sheet.height + 12), (36, 42, 54, 255))
        preview.paste(panel, (24, y_off - 6))
        preview.paste(sheet, (30, y_off), sheet)
        y_off += 144

    preview_path = r"C:\Users\danis\.gemini\antigravity\brain\f7e0f765-6640-491e-8cf6-9c7c6ce36c59\cleaned_slash_sheets_preview.png"
    preview.save(preview_path)
    print(f"Saved preview to {preview_path}")


if __name__ == "__main__":
    main()
