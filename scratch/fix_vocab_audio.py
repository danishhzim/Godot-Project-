import asyncio
import csv
import os
import edge_tts

CSV_PATH = "data/vocabulary_latest.csv"
AUDIO_DIR = "VocabAudio/Godot_Audio"

UPDATES = {
    "vocab_009": {"Pinyin": "duì bu qǐ"},
    "vocab_052": {"Mandarin": "漂亮", "Pinyin": "piào liang"},
    "vocab_053": {"Mandarin": "帅气", "Pinyin": "shuài qì"},
    "vocab_067": {"Mandarin": "三月", "Pinyin": "Sān yuè"},
    "vocab_069": {"Mandarin": "五月", "Pinyin": "Wǔyuè"},
    "vocab_079": {"Pinyin": "kuàijì"},
    "vocab_112": {"Mandarin": "周一", "Pinyin": "Zhōuyī"},
    "vocab_113": {"Mandarin": "周二", "Pinyin": "Zhōu'èr", "English": "Tuesday"},
    "vocab_114": {"Mandarin": "周三", "Pinyin": "Zhōusān"},
    "vocab_115": {"Mandarin": "周四", "Pinyin": "Zhōusì"},
    "vocab_116": {"Mandarin": "周五", "Pinyin": "Zhōuwǔ"},
    "vocab_117": {"Mandarin": "周六", "Pinyin": "Zhōuliù"},
    "vocab_118": {"Mandarin": "周日", "Pinyin": "Zhōurì"},
}

REGEN_IDS = [
    "vocab_009",
    "vocab_052",
    "vocab_053",
    "vocab_067",
    "vocab_069",
    "vocab_079",
    "vocab_116",
    "vocab_117",
    "vocab_118",
]

async def main():
    with open(CSV_PATH, "r", encoding="utf-8-sig", newline="") as f:
        reader = csv.DictReader(f)
        fieldnames = reader.fieldnames
        rows = list(reader)

    regen_map = {}
    for row in rows:
        uid = row["UniqueID"].strip()
        if uid in UPDATES:
            for k, v in UPDATES[uid].items():
                row[k] = v
        if uid in REGEN_IDS:
            regen_map[uid] = row["Mandarin"].strip()

    with open(CSV_PATH, "w", encoding="utf-8", newline="") as f:
        writer = csv.DictWriter(f, fieldnames=fieldnames)
        writer.writeheader()
        writer.writerows(rows)

    print("Updated CSV rows:", len(UPDATES))

    for uid, text in regen_map.items():
        out_path = os.path.join(AUDIO_DIR, f"{uid}.mp3")
        print(f"Generating {uid}.mp3 -> {text}")
        comm = edge_tts.Communicate(text, "zh-CN-XiaoxiaoNeural")
        await comm.save(out_path)

    print("Audio regeneration complete!")

if __name__ == "__main__":
    asyncio.run(main())
