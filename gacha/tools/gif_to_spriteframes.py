"""Converts an animated GIF into files Godot can play.

Godot cannot play GIF files, so this script makes:
  gacha/<name>/frame_000.png, ...   one PNG per frame
  gacha/<name>.tres                 a SpriteFrames resource that uses the frames
                                    (one animation called "default", it does not loop)

Usage (needs Pillow: pip install pillow), run from the project root:
  python gacha/tools/gif_to_spriteframes.py path/to/my.gif my_name

Then use res://gacha/my_name.tres as a SpriteFrames resource.
"""
import sys
from pathlib import Path

from PIL import Image, ImageSequence


def convert(gif_path: Path, name: str, out_dir: Path) -> None:
    gif = Image.open(gif_path)
    frames = []
    durations = []
    for frame in ImageSequence.Iterator(gif):
        frames.append(frame.convert("RGBA"))
        durations.append(max(frame.info.get("duration", 100), 10) / 1000.0)

    width, height = frames[0].size
    frames_dir = out_dir / name
    frames_dir.mkdir(parents=True, exist_ok=True)

    # One small PNG per frame (big sprite sheets can fail to import in Godot).
    lines = [
        f'[gd_resource type="SpriteFrames" load_steps={len(frames) + 1} format=3]',
        "",
    ]
    for i, frame in enumerate(frames):
        frame.save(frames_dir / f"frame_{i:03d}.png")
        lines.append(
            f'[ext_resource type="Texture2D" path="res://gacha/{name}/frame_{i:03d}.png" id="{i + 1}_frame"]'
        )

    lines += ["", "[resource]", "animations = [{", '"frames": [']
    entries = []
    for i, duration in enumerate(durations):
        entries.append(
            "{\n"
            f'"duration": {duration},\n'
            f'"texture": ExtResource("{i + 1}_frame")\n'
            "}"
        )
    lines.append(", ".join(entries))
    lines += ["],", '"loop": false,', '"name": &"default",', '"speed": 1.0', "}]", ""]
    (out_dir / f"{name}.tres").write_text("\n".join(lines), encoding="utf-8")
    print(f"{name}: {len(frames)} frames, {sum(durations):.2f} s, frame size {width}x{height}")


if __name__ == "__main__":
    if len(sys.argv) != 3:
        sys.exit(__doc__)
    root = Path(__file__).resolve().parent.parent
    convert(Path(sys.argv[1]), sys.argv[2], root)
