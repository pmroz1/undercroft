class_name Depths
extends RefCounted

const ROOM_LENGTH := 14.0

# A room is one patrol. Enemy names refer to the definitions below.
const FLOORS := [
	{"name": "Krypty pokutników", "tint": "53cfca", "rooms": [["vigil"], ["vigil"]]},
	{"name": "Korytarze soli", "tint": "83bfff", "rooms": [["hound"], ["knight"], ["hound"]]},
	{
		"name": "Popielna kaplica",
		"tint": "ff8354",
		"rooms": [["knight"], ["hound", "vigil"], ["knight"]]
	},
	{
		"name": "Ogród cieni",
		"tint": "bc91fd",
		"rooms": [["hound", "hound"], ["warden"], ["knight", "vigil"]]
	},
	{
		"name": "Serce dzwonnicy",
		"tint": "ffc16a",
		"rooms": [["warden"], ["knight", "hound"], ["bell"]]
	},
]
const FOES := {
	"vigil":
	{
		"name": "Strażnik progu",
		"hp": 68,
		"power": 17,
		"size": 1.0,
		"tell": 0.91,
		"pace": 1.6,
		"color": "984234"
	},
	"hound":
	{
		"name": "Ogar mgły",
		"hp": 59,
		"power": 13,
		"size": 0.91,
		"tell": 0.60,
		"pace": 2.45,
		"color": "296159"
	},
	"knight":
	{
		"name": "Rycerz popiołu",
		"hp": 96,
		"power": 22,
		"size": 1.08,
		"tell": 0.84,
		"pace": 1.82,
		"color": "525780"
	},
	"warden":
	{
		"name": "Dozorca ciszy",
		"hp": 126,
		"power": 25,
		"size": 1.16,
		"tell": 0.73,
		"pace": 1.78,
		"color": "673e66"
	},
	"bell":
	{
		"name": "Ostatni dzwonnik",
		"hp": 284,
		"power": 31,
		"size": 1.36,
		"tell": 0.88,
		"pace": 1.75,
		"color": "9e3024"
	},
}


static func title(floor_id: int) -> String:
	return "Kamienna Przełęcz" if floor_id == 0 else FLOORS[floor_id - 1].name


static func count() -> int:
	return FLOORS.size()
