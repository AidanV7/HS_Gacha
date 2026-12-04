Put Timon's spritesheets here. The game picks them up by file name:

  imp.png          (Imp)
  archer_kind.png  (Archer-kind)   [archer.png also works]
  crawler.png      (Crawler)
  lusus_brute.png  (Lusus Brute)   [lusus.png also works]
  player.png       (player)

Default layout: one row per animation, in this order:
  row 1 idle, row 2 move, row 3 attack, row 4 hit, (row 5 death, optional)
Frames are squares: frame width = frame height = sheet height / number of rows.
Empty frames at the end of a row are skipped automatically.

Different layout? Add a line to OVERRIDES in scripts/battle/sprite_loader.gd, e.g.
  "imp": {"rows": ["idle", "move", "attack", "hit", "death"], "frame_w": 96, "frame_h": 96, "fps": 10, "height": 72},
(height = how tall it looks on screen in pixels)

No file = the old drawn circle is used, nothing breaks.
