# Dialogue system

A dialogue is a list of turns between two characters. Turns can come in any order.

- Character 1 is on the right side, character 2 is on the left side.
- Every turn has a speaker (1 or 2), a text and a sprite.
- The text is typed out letter by letter. The speaker comes to the front, the other one goes back.
- E / Enter / click: finish the line, then go to the next line. ESC closes the dialogue.

## 1. Call a function

```gdscript
dialogue_box.play("Mira", "Player", [
    [2, "Hello!", player_happy],       # [speaker, text, sprite]
    [1, "Hi there.", mira_calm],
    [1, "Nice to meet you.", mira_happy],
    [2, "Same here.", player_calm],
])
```

`sprite` is a `Texture2D`. It can also be the name of an expression ("happy"). Then the
name is looked up in the sprite dictionaries given as the last two arguments of `play()`.
If a name is missing, the "default" sprite is used.

## 2. Write the order as a string

```gdscript
DialogueBuilder.build("2112221", texts, expressions)
```

`2112221` means: left, right, right, left, left, left, right. `texts` and `expressions`
(optional) are matched to it by position.

## 3. Set it up on an NPC (no code)

Add `scenes/npc.tscn` to a scene and fill in the Inspector: Speaker Sequence, Texts,
Expressions, Npc Expressions, Player Expressions.

## Files

| File | What it does |
| --- | --- |
| `scenes/dialogue_box.tscn`, `dialogue_box.gd` | The menu: portraits, text box, `play()` and `start()` |
| `dialogue_builder.gd` | `build()` and `from_turns()` turn your description into lines |
| `scripts/npc.gd` | NPC that stores its own dialogue |
