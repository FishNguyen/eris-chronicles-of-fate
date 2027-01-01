#!/usr/bin/env python3
"""Apply the reviewed Godot 4.3 Android fixes to the ERIS repository."""
from pathlib import Path
import sys

ROOT = Path(__file__).resolve().parent
PROJECT = ROOT / "ERIS_Chronicles_of_Fate_Godot"
GAME = PROJECT / "scripts" / "game.gd"
GODOT_PROJECT = PROJECT / "project.godot"
PRESETS = PROJECT / "export_presets.cfg"

for p in (GAME, GODOT_PROJECT, PRESETS):
    if not p.is_file():
        sys.exit(f"ERROR: Missing expected file: {p.relative_to(ROOT)}\nRun this script from the extracted repository root.")

# 1) Fix inferred types in the exact live game.gd source reviewed from main.
lines = GAME.read_text(encoding="utf-8").splitlines()
inside_input = False
cleaned = []
removed_stray_event = 0
for line in lines:
    if line.startswith("func _input("):
        inside_input = True
    elif line.startswith("func ") and inside_input:
        inside_input = False
    if not inside_input and "event.keycode" in line:
        removed_stray_event += 1
        continue
    cleaned.append(line)
text = "\n".join(cleaned) + "\n"

replacements = {
    "var damage := hero_attack + skill_levels[\"Strike\"] * 12 + rng.randi_range(0, 8)":
    "var damage: int = hero_attack + int(skill_levels[\"Strike\"]) * 12 + rng.randi_range(0, 8)",
    "var rarity := RARITIES[rng.randi_range(0, 2)]":
    "var rarity: String = str(RARITIES[rng.randi_range(0, 2)])",
    'var item_id := ["mana_crystal", "rusted_sword", "emerald_gem"][rng.randi_range(0, 2)]':
    'var item_id: String = str(["mana_crystal", "rusted_sword", "emerald_gem"][rng.randi_range(0, 2)])',
    "var k := event.keycode":
    "var k: int = event.keycode",
}
for old, new in replacements.items():
    if old in text:
        text = text.replace(old, new, 1)
    elif new not in text:
        sys.exit(f"ERROR: Could not find expected GDScript declaration: {old}")
GAME.write_text(text, encoding="utf-8", newline="\n")

# 2) Android export requires ETC2/ASTC texture import enabled.
text = GODOT_PROJECT.read_text(encoding="utf-8")
setting = "textures/vram_compression/import_etc2_astc=true"
if setting not in text:
    marker = "[rendering]\n"
    if marker not in text:
        sys.exit("ERROR: [rendering] section not found in project.godot")
    text = text.replace(marker, marker + setting + "\n", 1)
GODOT_PROJECT.write_text(text, encoding="utf-8", newline="\n")

# 3) The barichello/godot-ci:4.3 image creates /root/debug.keystore (not ~/.android/debug.keystore).
text = PRESETS.read_text(encoding="utf-8")
text = text.replace('/root/.android/debug.keystore', '/root/debug.keystore')
PRESETS.write_text(text, encoding="utf-8", newline="\n")

print("ERIS Android fixes applied:")
print("- game.gd: explicit int/String annotations; stray event.keycode outside _input removed:", removed_stray_event)
print("- project.godot: Android ETC2/ASTC texture import enabled")
print("- export_presets.cfg: debug keystore path corrected to /root/debug.keystore")
print("- Replace .github/workflows/android-apk.yml with the workflow in this fix kit")
