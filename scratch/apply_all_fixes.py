import os
import shutil
import numpy as np
from PIL import Image
from collections import deque
from scipy.ndimage import binary_dilation, label

design_dir = r'C:\Users\danis\OneDrive\Desktop\FYP\All the Prompts\Design\Character Design'
project_root = r'C:\Users\danis\OneDrive\Documents\Godot project\fyp-project'

splits_4 = [(0, 380), (380, 700), (700, 1020), (1020, 1376)]

def defringe_image(im):
    arr = np.array(im.convert('RGBA')).copy()
    for it in range(5):
        alpha = arr[:, :, 3]
        bg = (alpha == 0)
        border = (alpha > 0) & binary_dilation(bg)
        r = arr[:, :, 0].astype(int)
        g = arr[:, :, 1].astype(int)
        b = arr[:, :, 2].astype(int)
        diff = np.maximum(np.maximum(np.abs(r - g), np.abs(g - b)), np.abs(r - b))
        brightness = (r + g + b) / 3.0
        
        is_fringe = border & (((brightness > 120) & (diff < 30)) | ((r > 160) & (g > 160) & (b > 160)))
        is_outline = (r < 70) & (g < 70) & (b < 70)
        is_fringe = is_fringe & (~is_outline)
        
        if not np.any(is_fringe):
            break
        arr[is_fringe, 3] = 0
    return Image.fromarray(arr)


def clean_walk_south_cell(cell_arr):
    h, w, _ = cell_arr.shape
    r = cell_arr[:, :, 0].astype(int)
    g = cell_arr[:, :, 1].astype(int)
    b = cell_arr[:, :, 2].astype(int)
    diff = np.maximum(np.maximum(np.abs(r - g), np.abs(g - b)), np.abs(r - b))
    
    outline = (r < 60) & (g < 60) & (b < 60)
    impassable = binary_dilation(outline, iterations=2)
    candidate_bg = (((diff < 18) & (r > 65)) | ((r > 190) & (g > 190) & (b > 190))) & (~impassable)
    
    visited = np.zeros((h, w), dtype=bool)
    q = deque()
    for x in range(w):
        if candidate_bg[0, x]: q.append((0, x)); visited[0, x] = True
        if candidate_bg[h-1, x]: q.append((h-1, x)); visited[h-1, x] = True
    for y in range(h):
        if candidate_bg[y, 0]: q.append((y, 0)); visited[y, 0] = True
        if candidate_bg[y, w-1]: q.append((y, w-1)); visited[y, w-1] = True
        
    while q:
        cy, cx = q.popleft()
        for dy, dx in [(-1, 0), (1, 0), (0, -1), (0, 1)]:
            ny, nx = cy + dy, cx + dx
            if 0 <= ny < h and 0 <= nx < w:
                if not visited[ny, nx] and candidate_bg[ny, nx]:
                    visited[ny, nx] = True
                    q.append((ny, nx))
                    
    halo = binary_dilation(visited, iterations=1) & (diff < 20) & (r > 65) & (~outline)
    visited |= halo
    
    char_mask = ~visited
    # CRITICAL FIX: The character boots end at y=154. Row 1 hair/head bleeds at y >= 174.
    # Truncate at y >= 155 to prevent any yellow/dark blob below feet!
    char_mask[155:, :] = False
    char_mask[:5, :] = False
    char_mask[:, :5] = False
    char_mask[:, -5:] = False
    
    labeled, num_features = label(char_mask)
    sizes = np.bincount(labeled.ravel())
    for fid in range(1, len(sizes)):
        if sizes[fid] < 80:
            char_mask[labeled == fid] = False
            
    rgba = np.zeros((h, w, 4), dtype=np.uint8)
    rgba[:, :, :3] = cell_arr
    rgba[:, :, 3] = np.where(char_mask, 255, 0).astype(np.uint8)
    return rgba


def clean_battle_idle_cell(cell_arr):
    h, w, _ = cell_arr.shape
    r = cell_arr[:, :, 0].astype(int)
    g = cell_arr[:, :, 1].astype(int)
    b = cell_arr[:, :, 2].astype(int)
    diff = np.maximum(np.maximum(np.abs(r - g), np.abs(g - b)), np.abs(r - b))
    
    outline = (r < 60) & (g < 60) & (b < 60)
    impassable = binary_dilation(outline, iterations=2)
    candidate_bg = (((diff < 18) & (r > 65)) | ((r > 190) & (g > 190) & (b > 190))) & (~impassable)
    
    visited = np.zeros((h, w), dtype=bool)
    q = deque()
    for x in range(w):
        if candidate_bg[0, x]: q.append((0, x)); visited[0, x] = True
        if candidate_bg[h-1, x]: q.append((h-1, x)); visited[h-1, x] = True
    for y in range(h):
        if candidate_bg[y, 0]: q.append((y, 0)); visited[y, 0] = True
        if candidate_bg[y, w-1]: q.append((y, w-1)); visited[y, w-1] = True
        
    while q:
        cy, cx = q.popleft()
        for dy, dx in [(-1, 0), (1, 0), (0, -1), (0, 1)]:
            ny, nx = cy + dy, cx + dx
            if 0 <= ny < h and 0 <= nx < w:
                if not visited[ny, nx] and candidate_bg[ny, nx]:
                    visited[ny, nx] = True
                    q.append((ny, nx))
                    
    halo = binary_dilation(visited, iterations=1) & (diff < 20) & (r > 65) & (~outline)
    visited |= halo
    
    char_mask = ~visited
    char_mask[:100, :] = False
    char_mask[580:, :] = False
    char_mask[:, :15] = False
    char_mask[:, -15:] = False
    
    labeled, num_features = label(char_mask)
    sizes = np.bincount(labeled.ravel())
    for fid in range(1, len(sizes)):
        if sizes[fid] < 80:
            char_mask[labeled == fid] = False
            
    rgba = np.zeros((h, w, 4), dtype=np.uint8)
    rgba[:, :, :3] = cell_arr
    rgba[:, :, 3] = np.where(char_mask, 255, 0).astype(np.uint8)
    return rgba


def process_walk_south(gender, source_sheet):
    p = os.path.join(design_dir, source_sheet)
    im = Image.open(p).convert('RGB')
    arr = np.array(im)
    r0 = arr[0:192, 0:640]
    sections = [(0, 160), (160, 320), (320, 480), (480, 640)]
    
    raw_crops = []
    max_h = 0
    for i, (x0, x1) in enumerate(sections):
        cleaned = clean_walk_south_cell(r0[:, x0:x1])
        alpha = cleaned[:, :, 3]
        ys, xs = np.where(alpha > 0)
        crop = Image.fromarray(cleaned[ys.min():ys.max()+1, xs.min():xs.max()+1])
        raw_crops.append(crop)
        if crop.size[1] > max_h:
            max_h = crop.size[1]
            
    # Standard height 110, baseline Y=130
    scale_factor = 110.0 / float(max_h)
    out_dir = os.path.join(project_root, 'assets', 'characters', gender, 'walk_south')
    os.makedirs(out_dir, exist_ok=True)
    
    # Remove existing files
    for f in os.listdir(out_dir):
        if f.endswith('.png'):
            os.remove(os.path.join(out_dir, f))
            
    for i, crop in enumerate(raw_crops):
        nw = max(1, int(round(crop.size[0] * scale_factor)))
        nh = max(1, int(round(crop.size[1] * scale_factor)))
        resized = crop.resize((nw, nh), Image.Resampling.LANCZOS)
        res_arr = np.array(resized)
        res_arr[:, :, 3] = np.where(res_arr[:, :, 3] > 60, 255, 0).astype(np.uint8)
        defringed = defringe_image(Image.fromarray(res_arr))
        
        canvas = Image.new('RGBA', (144, 144), (0, 0, 0, 0))
        pos_x = (144 - defringed.size[0]) // 2
        pos_y = 130 - defringed.size[1]
        canvas.paste(defringed, (pos_x, pos_y), defringed)
        target = os.path.join(out_dir, f'walk_south_{i}.png')
        canvas.save(target)
        print(f'Saved {gender} walk_south_{i}.png ({defringed.size[0]}x{defringed.size[1]}) pos_y={pos_y}')


def process_battle_idle(gender, source_sheet):
    p = os.path.join(design_dir, source_sheet)
    im = Image.open(p).convert('RGB')
    arr = np.array(im)
    
    raw_crops = []
    max_h = 0
    for i, (x0, x1) in enumerate(splits_4):
        cleaned = clean_battle_idle_cell(arr[:, x0:x1])
        alpha = cleaned[:, :, 3]
        ys, xs = np.where(alpha > 0)
        crop = Image.fromarray(cleaned[ys.min():ys.max()+1, xs.min():xs.max()+1])
        raw_crops.append(crop)
        if crop.size[1] > max_h:
            max_h = crop.size[1]
            
    scale_factor = 110.0 / float(max_h)
    out_dir = os.path.join(project_root, 'assets', 'characters', gender, 'idle')
    os.makedirs(out_dir, exist_ok=True)
    
    # Remove existing files in idle directory
    for f in os.listdir(out_dir):
        if f.endswith('.png'):
            os.remove(os.path.join(out_dir, f))
            
    for i, crop in enumerate(raw_crops):
        nw = max(1, int(round(crop.size[0] * scale_factor)))
        nh = max(1, int(round(crop.size[1] * scale_factor)))
        resized = crop.resize((nw, nh), Image.Resampling.LANCZOS)
        res_arr = np.array(resized)
        res_arr[:, :, 3] = np.where(res_arr[:, :, 3] > 60, 255, 0).astype(np.uint8)
        defringed = defringe_image(Image.fromarray(res_arr))
        
        canvas = Image.new('RGBA', (144, 144), (0, 0, 0, 0))
        pos_x = (144 - defringed.size[0]) // 2
        pos_y = 130 - defringed.size[1]
        canvas.paste(defringed, (pos_x, pos_y), defringed)
        target = os.path.join(out_dir, f'idle_{i}.png')
        canvas.save(target)
        print(f'Saved {gender} battle idle_{i}.png ({defringed.size[0]}x{defringed.size[1]}) pos_y={pos_y}')


def write_tres(gender):
    tres_path = os.path.join(project_root, f'assets/characters/{gender}/{gender}_frames.tres')
    
    ext_resources = []
    # 1. Battle idle (4 frames)
    b_ids = []
    for i in range(4):
        rid = f"ext_battle_idle_{i}"
        ext_resources.append(f'[ext_resource type="Texture2D" path="res://assets/characters/{gender}/idle/idle_{i}.png" id="{rid}"]')
        b_ids.append(rid)
        
    # 2. Campfire idle (4 frames)
    c_ids = []
    for i in range(4):
        rid = f"ext_campfire_idle_{i}"
        ext_resources.append(f'[ext_resource type="Texture2D" path="res://assets/characters/{gender}/campfire_idle/campfire_idle_{i}.png" id="{rid}"]')
        c_ids.append(rid)
        
    # 3. Walk south (4 frames)
    ws_ids = []
    for i in range(4):
        rid = f"ext_ws_{i}"
        ext_resources.append(f'[ext_resource type="Texture2D" path="res://assets/characters/{gender}/walk_south/walk_south_{i}.png" id="{rid}"]')
        ws_ids.append(rid)
        
    # 4. Walk side (4 frames)
    wside_ids = []
    for i in range(4):
        rid = f"ext_wside_{i}"
        ext_resources.append(f'[ext_resource type="Texture2D" path="res://assets/characters/{gender}/walk_side/walk_side_{i}.png" id="{rid}"]')
        wside_ids.append(rid)
        
    # 5. Walk north (4 frames)
    wn_ids = []
    for i in range(4):
        rid = f"ext_wn_{i}"
        ext_resources.append(f'[ext_resource type="Texture2D" path="res://assets/characters/{gender}/walk_north/walk_north_{i}.png" id="{rid}"]')
        wn_ids.append(rid)
        
    # 6. Attack (5 frames)
    at_ids = []
    for i in range(5):
        rid = f"ext_at_{i}"
        ext_resources.append(f'[ext_resource type="Texture2D" path="res://assets/characters/{gender}/attack/attack_{i}.png" id="{rid}"]')
        at_ids.append(rid)
        
    # 7. Hit (3 frames)
    hit_ids = []
    for i in range(3):
        rid = f"ext_hit_{i}"
        ext_resources.append(f'[ext_resource type="Texture2D" path="res://assets/characters/{gender}/hit/hit_{i}.png" id="{rid}"]')
        hit_ids.append(rid)
        
    def anim_block(name, id_list, speed=6.0, loop=True):
        f_lines = ',\n'.join([f'\t\t{{"duration": 1.0, "texture": ExtResource("{eid}")}}' for eid in id_list])
        l_str = "true" if loop else "false"
        return f'''\t{{\n\t\t"frames": [\n{f_lines}\n\t\t],\n\t\t"loop": {l_str},\n\t\t"name": &"{name}",\n\t\t"speed": {speed}\n\t}}'''
        
    anims = [
        anim_block("idle", b_ids, speed=5.0, loop=True),
        anim_block("campfire_idle", c_ids, speed=4.0, loop=True),
        anim_block("walk_south", ws_ids, speed=6.0, loop=True),
        anim_block("walk_side", wside_ids, speed=6.0, loop=True),
        anim_block("walk_north", wn_ids, speed=6.0, loop=True),
        anim_block("walk", ws_ids, speed=6.0, loop=True),
        anim_block("attack", at_ids, speed=6.0, loop=False),
        anim_block("hit", hit_ids, speed=5.0, loop=False)
    ]
    
    content = f'''[gd_resource type="SpriteFrames" format=3]

{chr(10).join(ext_resources)}

[resource]
animations = [
{',\n'.join(anims)}
]
'''
    with open(tres_path, 'w', encoding='utf-8') as f:
        f.write(content)
    print(f'Wrote {tres_path}')


def rebuild_sheets(gender):
    char_dir = os.path.join(project_root, 'assets', 'characters', gender)
    
    # 1. spritesheet_idle.png (Battle idle)
    b_sheet = Image.new('RGBA', (4 * 144, 144), (0, 0, 0, 0))
    for i in range(4):
        im = Image.open(os.path.join(char_dir, 'idle', f'idle_{i}.png'))
        b_sheet.paste(im, (i * 144, 0), im)
    b_sheet.save(os.path.join(char_dir, 'spritesheet_idle.png'))
    
    # 2. spritesheet_campfire_idle.png
    c_sheet = Image.new('RGBA', (4 * 144, 144), (0, 0, 0, 0))
    for i in range(4):
        im = Image.open(os.path.join(char_dir, 'campfire_idle', f'campfire_idle_{i}.png'))
        c_sheet.paste(im, (i * 144, 0), im)
    c_sheet.save(os.path.join(char_dir, 'spritesheet_campfire_idle.png'))
    
    # 3. spritesheet_walk_south.png
    ws_sheet = Image.new('RGBA', (4 * 144, 144), (0, 0, 0, 0))
    for i in range(4):
        im = Image.open(os.path.join(char_dir, 'walk_south', f'walk_south_{i}.png'))
        ws_sheet.paste(im, (i * 144, 0), im)
    ws_sheet.save(os.path.join(char_dir, 'spritesheet_walk_south.png'))
    ws_sheet.save(os.path.join(char_dir, 'spritesheet_walk.png'))
    
    # 4. Master sheet (7 rows x 5 cols)
    # Row 0: Battle idle (4 frames)
    # Row 1: Campfire idle (4 frames)
    # Row 2: Walk south (4 frames)
    # Row 3: Walk side (4 frames)
    # Row 4: Walk north (4 frames)
    # Row 5: Attack (5 frames)
    # Row 6: Hit (3 frames)
    full_sheet = Image.new('RGBA', (5 * 144, 7 * 144), (0, 0, 0, 0))
    for i in range(4):
        im = Image.open(os.path.join(char_dir, 'idle', f'idle_{i}.png'))
        full_sheet.paste(im, (i * 144, 0), im)
    for i in range(4):
        im = Image.open(os.path.join(char_dir, 'campfire_idle', f'campfire_idle_{i}.png'))
        full_sheet.paste(im, (i * 144, 144), im)
    for i in range(4):
        im = Image.open(os.path.join(char_dir, 'walk_south', f'walk_south_{i}.png'))
        full_sheet.paste(im, (i * 144, 2 * 144), im)
    for i in range(4):
        im = Image.open(os.path.join(char_dir, 'walk_side', f'walk_side_{i}.png'))
        full_sheet.paste(im, (i * 144, 3 * 144), im)
    for i in range(4):
        im = Image.open(os.path.join(char_dir, 'walk_north', f'walk_north_{i}.png'))
        full_sheet.paste(im, (i * 144, 4 * 144), im)
    for i in range(5):
        im = Image.open(os.path.join(char_dir, 'attack', f'attack_{i}.png'))
        full_sheet.paste(im, (i * 144, 5 * 144), im)
    for i in range(3):
        im = Image.open(os.path.join(char_dir, 'hit', f'hit_{i}.png'))
        full_sheet.paste(im, (i * 144, 6 * 144), im)
        
    master_path = os.path.join(char_dir, f'{gender}_master_sheet.png')
    full_sheet.save(master_path)
    full_sheet.save(os.path.join(design_dir, f'MandarinConquest_{gender.capitalize()}_Spritesheet.png'))
    full_sheet.save(os.path.join(design_dir, f'{gender}_master_sheet.png'))
    print(f'Saved {master_path} and exported to Design folder')


if __name__ == '__main__':
    # 1. Male
    print('\n================ Processing MALE ================')
    process_walk_south('male', 'newMaleAnimation.jpg')
    process_battle_idle('male', 'maleWaking.jpg')
    write_tres('male')
    rebuild_sheets('male')
    
    # 2. Female
    print('\n================ Processing FEMALE ================')
    process_walk_south('female', 'newFemaleAnimation.jpg')
    process_battle_idle('female', 'newFemaleIdling.jpg')
    write_tres('female')
    rebuild_sheets('female')
    
    print('\nAll fixes applied successfully!')
