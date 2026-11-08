import os
import shutil
import numpy as np
from PIL import Image
from scipy.ndimage import binary_dilation

project_root = r'C:\Users\danis\OneDrive\Documents\Godot project\fyp-project'
backup_dir = r'C:\Users\danis\.gemini\antigravity\brain\f7e0f765-6640-491e-8cf6-9c7c6ce36c59\assets\characters'
design_dir = r'C:\Users\danis\OneDrive\Desktop\FYP\All the Prompts\Design\Character Design'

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
        
        # Fringe criteria:
        # border pixel with high brightness (>120) and neutral color (diff < 30)
        # OR very bright (r>160 and g>160 and b>160)
        is_fringe = border & (((brightness > 120) & (diff < 30)) | ((r > 160) & (g > 160) & (b > 160)))
        # Preserve intentional dark pixel-art outline
        is_outline = (r < 70) & (g < 70) & (b < 70)
        is_fringe = is_fringe & (~is_outline)
        
        if not np.any(is_fringe):
            break
        arr[is_fringe, 3] = 0
    return Image.fromarray(arr)


def process_gender(gender):
    char_dir = os.path.join(project_root, 'assets', 'characters', gender)
    idle_dir = os.path.join(char_dir, 'idle')
    campfire_idle_dir = os.path.join(char_dir, 'campfire_idle')
    os.makedirs(campfire_idle_dir, exist_ok=True)
    
    # 1. Move the current campfire idle frames (the front-facing stance) to campfire_idle/
    for i in range(4):
        src_f = os.path.join(idle_dir, f'idle_{i}.png')
        dst_f = os.path.join(campfire_idle_dir, f'campfire_idle_{i}.png')
        if os.path.exists(src_f):
            shutil.copy2(src_f, dst_f)
            print(f'Copied {gender} campfire idle frame {i} -> {dst_f}')
            
    # Remove all files in idle_dir to prepare for restored battle idle frames
    for f in os.listdir(idle_dir):
        fp = os.path.join(idle_dir, f)
        if os.path.isfile(fp):
            os.remove(fp)
            
    # 2. Restore and defringe the original battle idle frames
    src_battle_idle = os.path.join(backup_dir, gender, 'idle')
    battle_files = sorted([f for f in os.listdir(src_battle_idle) if f.endswith('.png')])
    for f in battle_files:
        src_path = os.path.join(src_battle_idle, f)
        dst_path = os.path.join(idle_dir, f)
        raw_im = Image.open(src_path)
        clean_im = defringe_image(raw_im)
        clean_im.save(dst_path)
        print(f'Restored & defringed battle idle frame: {dst_path}')
        
    # 3. Create spritesheets
    # spritesheet_idle.png (Battle idle)
    b_count = len(battle_files)
    b_sheet = Image.new('RGBA', (b_count * 144, 144), (0, 0, 0, 0))
    for i, f in enumerate(battle_files):
        im = Image.open(os.path.join(idle_dir, f))
        b_sheet.paste(im, (i * 144, 0), im)
    b_sheet.save(os.path.join(char_dir, 'spritesheet_idle.png'))
    print(f'Saved battle spritesheet_idle.png ({b_sheet.size})')
    
    # spritesheet_campfire_idle.png
    c_sheet = Image.new('RGBA', (4 * 144, 144), (0, 0, 0, 0))
    for i in range(4):
        im = Image.open(os.path.join(campfire_idle_dir, f'campfire_idle_{i}.png'))
        c_sheet.paste(im, (i * 144, 0), im)
    c_sheet.save(os.path.join(char_dir, 'spritesheet_campfire_idle.png'))
    print(f'Saved spritesheet_campfire_idle.png ({c_sheet.size})')
    
    # Update master sheet:
    # Row 0: Battle idle (5 or 6 frames)
    # Row 1: Campfire idle (4 frames)
    # Row 2: Walk south (4 frames)
    # Row 3: Walk side (4 frames)
    # Row 4: Walk north (4 frames)
    # Row 5: Attack (5 frames)
    # Row 6: Hit (3 frames)
    max_cols = max(b_count, 5)
    full_sheet = Image.new('RGBA', (max_cols * 144, 7 * 144), (0, 0, 0, 0))
    # Row 0: battle idle
    for i, f in enumerate(battle_files):
        im = Image.open(os.path.join(idle_dir, f))
        full_sheet.paste(im, (i * 144, 0), im)
    # Row 1: campfire idle
    for i in range(4):
        im = Image.open(os.path.join(campfire_idle_dir, f'campfire_idle_{i}.png'))
        full_sheet.paste(im, (i * 144, 1 * 144), im)
    # Row 2: walk south
    for i in range(4):
        im = Image.open(os.path.join(char_dir, 'walk_south', f'walk_south_{i}.png'))
        full_sheet.paste(im, (i * 144, 2 * 144), im)
    # Row 3: walk side
    for i in range(4):
        im = Image.open(os.path.join(char_dir, 'walk_side', f'walk_side_{i}.png'))
        full_sheet.paste(im, (i * 144, 3 * 144), im)
    # Row 4: walk north
    for i in range(4):
        im = Image.open(os.path.join(char_dir, 'walk_north', f'walk_north_{i}.png'))
        full_sheet.paste(im, (i * 144, 4 * 144), im)
    # Row 5: attack
    for i in range(5):
        im = Image.open(os.path.join(char_dir, 'attack', f'attack_{i}.png'))
        full_sheet.paste(im, (i * 144, 5 * 144), im)
    # Row 6: hit
    for i in range(3):
        im = Image.open(os.path.join(char_dir, 'hit', f'hit_{i}.png'))
        full_sheet.paste(im, (i * 144, 6 * 144), im)
        
    master_target = os.path.join(char_dir, f'{gender}_master_sheet.png')
    full_sheet.save(master_target)
    # Also export to Design dir
    full_sheet.save(os.path.join(design_dir, f'MandarinConquest_{gender.capitalize()}_Spritesheet.png'))
    full_sheet.save(os.path.join(design_dir, f'{gender}_master_sheet.png'))
    print(f'Exported {master_target} and design copies ({full_sheet.size})')
    
    # 4. Generate the SpriteFrames resource
    write_sprite_frames_tres(gender, battle_files)


def write_sprite_frames_tres(gender, battle_files):
    tres_path = os.path.join(project_root, f'assets/characters/{gender}/{gender}_frames.tres')
    
    ext_resources = []
    # 1. Battle idle frames
    battle_ext_ids = []
    for i, f in enumerate(battle_files):
        res_id = f"ext_battle_idle_{i}"
        ext_resources.append(f'[ext_resource type="Texture2D" path="res://assets/characters/{gender}/idle/{f}" id="{res_id}"]')
        battle_ext_ids.append(res_id)
        
    # 2. Campfire idle frames
    campfire_ext_ids = []
    for i in range(4):
        res_id = f"ext_campfire_idle_{i}"
        ext_resources.append(f'[ext_resource type="Texture2D" path="res://assets/characters/{gender}/campfire_idle/campfire_idle_{i}.png" id="{res_id}"]')
        campfire_ext_ids.append(res_id)
        
    # 3. Walk south
    ws_ids = []
    for i in range(4):
        res_id = f"ext_ws_{i}"
        ext_resources.append(f'[ext_resource type="Texture2D" path="res://assets/characters/{gender}/walk_south/walk_south_{i}.png" id="{res_id}"]')
        ws_ids.append(res_id)
        
    # 4. Walk side
    wside_ids = []
    for i in range(4):
        res_id = f"ext_wside_{i}"
        ext_resources.append(f'[ext_resource type="Texture2D" path="res://assets/characters/{gender}/walk_side/walk_side_{i}.png" id="{res_id}"]')
        wside_ids.append(res_id)
        
    # 5. Walk north
    wn_ids = []
    for i in range(4):
        res_id = f"ext_wn_{i}"
        ext_resources.append(f'[ext_resource type="Texture2D" path="res://assets/characters/{gender}/walk_north/walk_north_{i}.png" id="{res_id}"]')
        wn_ids.append(res_id)
        
    # 6. Attack
    at_ids = []
    for i in range(5):
        res_id = f"ext_at_{i}"
        ext_resources.append(f'[ext_resource type="Texture2D" path="res://assets/characters/{gender}/attack/attack_{i}.png" id="{res_id}"]')
        at_ids.append(res_id)
        
    # 7. Hit
    hit_ids = []
    for i in range(3):
        res_id = f"ext_hit_{i}"
        ext_resources.append(f'[ext_resource type="Texture2D" path="res://assets/characters/{gender}/hit/hit_{i}.png" id="{res_id}"]')
        hit_ids.append(res_id)
        
    def format_anim(name, ext_ids, speed=6.0, loop=True):
        frames_str = ',\n'.join([f'\t\t{{"duration": 1.0, "texture": ExtResource("{eid}")}}' for eid in ext_ids])
        loop_str = "true" if loop else "false"
        return f'''\t{{\n\t\t"frames": [\n{frames_str}\n\t\t],\n\t\t"loop": {loop_str},\n\t\t"name": &"{name}",\n\t\t"speed": {speed}\n\t}}'''
        
    anims = [
        format_anim("idle", battle_ext_ids, speed=5.0, loop=True),
        format_anim("campfire_idle", campfire_ext_ids, speed=4.0, loop=True),
        format_anim("walk_south", ws_ids, speed=6.0, loop=True),
        format_anim("walk_side", wside_ids, speed=6.0, loop=True),
        format_anim("walk_north", wn_ids, speed=6.0, loop=True),
        format_anim("walk", ws_ids, speed=6.0, loop=True),
        format_anim("attack", at_ids, speed=6.0, loop=False),
        format_anim("hit", hit_ids, speed=5.0, loop=False)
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


if __name__ == '__main__':
    for g in ['male', 'female']:
        print(f'\n================ Restoring {g} ================')
        process_gender(g)
    print('\nRestoration completed successfully!')
