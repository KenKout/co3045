class_name PlayerLook
extends RefCounted
## A vendor's look, Stardew-style: face and hair from one Kenney Mini Character, clothes from
## another, and recolourable skin, hair, top, trousers and shoes. Stored in the profile and sent in
## the network roster as a small Dictionary of ints. CharacterModel.from_look() builds it.

## Models a player can pick a head (face + hairstyle) or an outfit from.
const MODELS := ["character-female-a", "character-female-b", "character-female-c", "character-female-d",
	"character-female-e", "character-female-f", "character-male-b", "character-male-c", "character-male-d",
	"character-male-e", "character-male-f"]
const SKIN := [Color("f6d2b4"), Color("eab890"), Color("d49a6e"), Color("b07850"), Color("8a5a3a"), Color("63402a")]
const HAIR := [Color("1f1a17"), Color("3b2a20"), Color("6b4a2f"), Color("8a3b23"), Color("c9a45c"), Color("9a9590"),
	Color("2e4a7d"), Color("d98a9c")]
const CLOTH := [Color("f2ead8"), Color("2b2b2b"), Color("7a5232"), Color("2e4a7d"), Color("4e7d3a"),
	Color("8e2b2b"), Color("d9a52b"), Color("d98a9c"), Color("2a9d8f"), Color("6c4c9a"), Color("6f8fb5"), Color("c8553d")]
const SLOTS := ["skin", "hair", "top", "bottom", "shoes"]
const PALETTES := {"skin": SKIN, "hair": HAIR, "top": CLOTH, "bottom": CLOTH, "shoes": CLOTH}
const SLOT_NAMES := {"head": "Khuôn mặt, kiểu tóc", "body": "Trang phục", "skin": "Màu da", "hair": "Màu tóc",
	"top": "Màu áo", "bottom": "Màu quần", "shoes": "Màu giày", "hat": "Màu nón"}
## Slot codes written into vertex COLOR.r for world/recolor.gdshader.
const CODE := {"keep": 0, "skin": 1, "hair": 2, "top": 3, "bottom": 4, "shoes": 5}

const DEFAULT := {"head": 2, "body": 2, "skin": 2, "hair": 1, "top": 0, "bottom": 1, "shoes": 2, "hat": 0}


## Fills missing keys and clamps every index, so a look from an old save or a peer is safe.
## An old profile only had {"char": <model>, "hat": i}; that model becomes head and body.
static func sanitize(v: Dictionary) -> Dictionary:
	var out := DEFAULT.duplicate()
	if v.has("char") and not v.has("head"):
		var k := MODELS.find(String(v["char"]))
		if k >= 0:
			out["head"] = k
			out["body"] = k
	for key in ["head", "body"]:
		out[key] = clampi(int(v.get(key, out[key])), 0, MODELS.size() - 1)
	for key in SLOTS:
		out[key] = clampi(int(v.get(key, out[key])), 0, PALETTES[key].size() - 1)
	out["hat"] = clampi(int(v.get("hat", 0)), -1, Profile.HAT_COLORS.size() - 1)  # -1: no hat
	return out


static func random(rng: RandomNumberGenerator) -> Dictionary:
	var v := {"head": rng.randi_range(0, MODELS.size() - 1), "body": rng.randi_range(0, MODELS.size() - 1)}
	for key in SLOTS:
		v[key] = rng.randi_range(0, PALETTES[key].size() - 1)
	return sanitize(v)


static func size_of(key: String) -> int:
	if key in ["head", "body"]:
		return MODELS.size()
	if key == "hat":
		return Profile.HAT_COLORS.size() + 1  # last option: no hat
	return PALETTES[key].size()


## Swatch colour of an option (for the wardrobe buttons); heads and bodies have none.
static func swatch(key: String, i: int) -> Color:
	if key == "hat":
		return Profile.HAT_COLORS[i] if i < Profile.HAT_COLORS.size() else Color(0, 0, 0, 0)
	return PALETTES[key][i] if PALETTES.has(key) else Color.WHITE


static func color_for(look: Dictionary, slot: String) -> Color:
	return PALETTES[slot][int(look[slot])]
