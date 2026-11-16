# Gacha pull

Gamzee (NPC in the home base) opens `scenes/gacha_pull.tscn` when the player presses E next to him.

## How it works

1. A gif is shown but not played. One button at the bottom center: "Pull for 1 Loss of Self-Respect".
2. The button plays the gif once, until its end.
3. The rewards screen shows 10 items, one after another (button "continue" or E / Enter goes on).
   - Fenestrated Wall (20% for each item): plays `placeholder_character_pull`, then shows
     `placeholder_character_screen.png`.
   - Any other item: shows the item card (`placeholder_item_card.png`).
4. After the last item the game returns to the home base.

Settings are in `scripts/gacha_pull.gd` (Inspector of the `GachaPull` node): `wall_chance`,
`pull_count`, `home_scene_path`.

## Files

| File | What it is |
| --- | --- |
| `scenes/gacha_pull.tscn`, `scripts/gacha_pull.gd` | The scene and its logic |
| `gacha/placeholder_pull.tres` | Gif shown first (SpriteFrames made from `source/placeholder_pull.gif`) |
| `gacha/placeholder_character_pull.tres` | Gif for a Fenestrated Wall |
| `gacha/placeholder_character_screen.png` | Screen after a Fenestrated Wall |
| `gacha/placeholder_item_card.png` | Screen picture for other items |
| `gacha/source/*.gif` | The original gifs |

## Replacing a gif

Godot cannot play .gif files, so a gif has to be converted first (needs Python and Pillow).
In the project folder run:

```
pip install pillow
python gacha/tools/gif_to_spriteframes.py path/to/new.gif placeholder_character_pull
```

This overwrites the folder `gacha/placeholder_character_pull/` (frames) and the `.tres`, so nothing else has
to change. Use another name as the last argument to keep the old one, then change the path
in `scripts/gacha_pull.gd`.
