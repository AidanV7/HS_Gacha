extends RefCounted
## Helpers for building dialogue lines from a compact description.
##
## Speaker codes in a sequence string:
##   "1" = character on the RIGHT side
##   "2" = character on the LEFT side
## Spaces and commas in the sequence are ignored, so "2 1 1 2" works too.
##
## Two ways to describe a dialogue:
##   build(...)       a sequence string plus lists of texts and expressions
##   from_turns(...)  a list of [speaker, text, sprite] turns
##
## Example (7 lines, order 2 1 1 2 2 2 1):
##   DialogueBuilder.build("2112221", texts, expressions)
## texts and expressions are matched to the sequence by index.

const SIDE_BY_CODE := {"1": "right", "2": "left"}


## Returns an Array of line dictionaries for DialogueBox.start().
## Each line has "side", "text" and (if given) "expression".
static func build(
	sequence: String,
	texts: PackedStringArray,
	expressions: PackedStringArray = PackedStringArray()
) -> Array:
	var codes := sequence.replace(" ", "").replace(",", "")
	var lines: Array = []

	if codes.length() != texts.size():
		push_warning(
			"Dialogue: sequence has %d speakers but there are %d texts. Extra items are ignored."
			% [codes.length(), texts.size()]
		)

	var count := mini(codes.length(), texts.size())

	for i in count:
		var code: String = codes[i]

		if not SIDE_BY_CODE.has(code):
			push_warning("Dialogue: unknown speaker code '%s' at position %d (use 1 or 2)." % [code, i + 1])
			continue

		var line := {"side": SIDE_BY_CODE[code], "text": texts[i]}

		if i < expressions.size() and expressions[i] != "":
			line["expression"] = expressions[i]

		lines.append(line)

	return lines


## Converts "turns" into lines for DialogueBox.start(). Any order is allowed.
## A turn is either an Array  [speaker, text, sprite]
## or a Dictionary            {"speaker": 1 or 2, "text": String, "sprite": ...}
## where sprite is a Texture2D, or the NAME of an expression ("happy") that is
## looked up in the character's sprite Dictionary. Sprite is optional.
static func from_turns(turns: Array) -> Array:
	var lines: Array = []

	for i in turns.size():
		var turn: Variant = turns[i]
		var speaker: Variant = null
		var text := ""
		var sprite: Variant = null

		if turn is Array and turn.size() >= 2:
			speaker = turn[0]
			text = str(turn[1])
			sprite = turn[2] if turn.size() > 2 else null
		elif turn is Dictionary:
			speaker = turn.get("speaker", null)
			text = str(turn.get("text", ""))
			sprite = turn.get("sprite", null)
		else:
			push_warning("Dialogue: turn %d is not [speaker, text, sprite] or a Dictionary." % (i + 1))
			continue

		var code := str(speaker)

		if not SIDE_BY_CODE.has(code):
			push_warning("Dialogue: unknown speaker '%s' in turn %d (use 1 or 2)." % [code, i + 1])
			continue

		var line := {"side": SIDE_BY_CODE[code], "text": text}

		if sprite is Texture2D:
			line["sprite"] = sprite
		elif sprite is String and sprite != "":
			line["expression"] = sprite

		lines.append(line)

	return lines


## Cuts one frame out of a sprite sheet (default cell size 16x24).
static func cell(sheet: Texture2D, col: int, row: int, width: int = 16, height: int = 24) -> AtlasTexture:
	var atlas := AtlasTexture.new()
	atlas.atlas = sheet
	atlas.region = Rect2(col * width, row * height, width, height)
	return atlas
