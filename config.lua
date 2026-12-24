-- Dissolve Enemies: settings.
-- Changes take effect the next time a level is loaded.
--
-- Most of them can also be changed in the game (Options > Mod Options > Dissolve Enemies). Once saved there, the
-- values from the menu win over the ones in this file.

DissolveEnemies = DissolveEnemies or {}

DissolveEnemies.config = {
	-- Master switch. false = the mod does nothing at all.
	enabled = true,

	-- Writes details to mods/logs/<date>_log.txt (every dissolved or skipped corpse and why).
	debug = false,

	-- What happens to a killed enemy, see "styles" below.
	-- "orbs": the whole body turns into light that falls apart into small orbs
	-- "soul": the glowing body rises as a whole and fades
	-- "beam": a ring of light climbs up the body and turns it into sparks
	-- "black_hole": streaks of light spiral into a black ball that bursts
	-- "voxel": the body bursts into cubes that fall to the ground
	-- "skeleton": glowing lines and joints
	-- "hologram": flickering scan lines
	-- "hitbox": a box for every body part stays visible for a moment
	-- "lightning": a bolt strikes the body, it glows and bursts into sparks
	-- "snap": the body crumbles from one side to the other and is carried away by the wind
	-- "dna": a turning double helix grows out of the body
	-- "portal": a portal opens on the ground and swallows the body
	-- "shockwave": the body bursts and rings race over the ground
	-- "firework": a ball of light shoots up and explodes into coloured stars
	-- "cleanup": the corpse just vanishes, best performance
	-- Only available in this file: "ember", "ash", "electric" and "gold" (effects of the game).
	style = "orbs",

	-- Timing in seconds.
	hide_delay = 0.1, -- from death until the corpse dissolves, 0 = instantly, at most 5
	delete_delay = 2, -- from then until the invisible corpse is deleted (never earlier than 1 s after death)

	-- Colour of each style: red, green, blue from 0 to 255
	colors = {
		orbs = { 110, 45, 200 },
		soul = { 15, 160, 200 },
		beam = { 25, 70, 220 },
		black_hole = { 110, 45, 200 },
		voxel = { 215, 85, 10 },
		skeleton = { 30, 190, 45 },
		hologram = { 15, 160, 200 },
		hitbox = { 210, 20, 20 },
		lightning = { 25, 70, 220 },
		snap = { 215, 85, 10 },
		dna = { 30, 190, 45 },
		portal = { 110, 45, 200 },
		shockwave = { 200, 150, 15 },
		firework = { 210, 35, 135 }
	},

	-- Opacity of each style from 0.05 to 1. Overlapping lights and boxes look stronger.
	-- "hitbox" and "voxel": 1 = solid, anything below = see-through
	opacity = {
		orbs = 1,
		soul = 1,
		beam = 1,
		black_hole = 1,
		voxel = 1,
		skeleton = 0.9,
		hologram = 0.6,
		hitbox = 0.4,
		lightning = 1,
		snap = 1,
		dna = 1,
		portal = 1,
		shockwave = 1,
		firework = 1
	},

	-- Extras, each can be switched on by itself. If several decide on the colour, the first one wins:
	-- headshot, enemy type, rainbow, random colour, colour of the style.
	-- The style of an enemy type also comes before the random one.
	random_style = false, -- a different style for every kill (never "cleanup")
	random_color = false, -- a different colour for every kill
	rainbow = false, -- the colour moves on with every kill
	type_color = false, -- own colour and style for special enemies, see enemy_types
	headshot = false, -- own colour for headshots (bullets, not melee)
	headshot_color = { 200, 150, 15 },

	-- The first tag an enemy has decides. Everyone else keeps the normal look.
	-- false: same as for normal enemies. Also possible for each of them:
	-- core_color = { 200, 150, 15 } or "same" (same colour as the edge), opacity = 0.05 to 1
	enemy_types = {
		{ tag = "tank", color = { 210, 20, 20 }, style = false }, -- Bulldozer
		{ tag = "taser", color = { 25, 70, 220 }, style = false },
		{ tag = "spooc", color = { 30, 190, 45 }, style = false }, -- Cloaker
		{ tag = "medic", color = { 210, 35, 135 }, style = false },
		{ tag = "shield", color = { 215, 85, 10 }, style = false },
		{ tag = "sniper", color = { 15, 160, 200 }, style = false }
	},

	-- Every style except "voxel", "skeleton", "hologram" and "hitbox"
	core_color = { 150, 150, 150 }, -- body inside the coloured edge, equal values = white, false = same colour as the edge

	-- Distance between two points of light in the silhouette, in cm. Smaller = denser and more expensive.
	silhouette_spacing = 14,

	-- "ember", "ash", "electric" and "gold": the particles climb from the body into the air in several bursts.
	rise_height = 140, -- in cm, on top of the body
	rise_duration = 0.8, -- in seconds
	rise_steps = 4, -- number of bursts

	-- Performance limits.
	-- How many enemies can show their effect at the same time: 1 to 10, 15, 20 or false = no limit.
	-- With one more kill the oldest effect stops and the new one plays. One enemy consists of up to 60 lights.
	max_active_dissolves = 8,
	max_effects_per_frame = 60, -- one whole body; anything beyond that moves to the next frame
	max_effect_distance = 6000, -- in cm; no particles further away from the camera than this
	effect_lifetime = 2.5, -- in seconds; every effect is faded out after this time at the latest

	-- Who is affected.
	include_civilians = false,
	skip_shields = false,
	skip_specials = false, -- everything the game tags as "special" (Dozer, Taser, Cloaker, Medic, ...)
	skip_bosses = true, -- bosses, Captain Winters and event bosses keep their normal corpse

	-- Additional exclusions by internal name (unit:base()._tweak_table), e.g. { tank = true }
	skip_names = {},

	-- glow: light of this mod, played on a dense row of points along the whole skeleton (see silhouette_chains)
	-- shape: drawn by lua/shapes.lua and lua/shapes_animated.lua for duration seconds. Boxes, lines and cubes fade during the last half second.
	-- Without a shape, duration is only the time the effect counts for max_active_dissolves.
	-- body: played once on the listed bones when the corpse vanishes
	-- rise: played in every rising burst
	--
	-- The lights ship with this mod (assets/body_<name>.effect, loaded by supermod.xml). Their sizes and timing are
	-- the size_keys and t values in those files. Every other colour is generated from them.
	-- A style with a shape lists the lights it uses under glow as well, so that they are loaded in advance.
	-- The other paths exist in PAYDAY 2/assets/hashlist and are used by the game's own Lua code.
	-- An effect that is not loaded in the current level is skipped and never spawned.
	styles = {
		orbs = {
			glow = { "glow" },
			duration = 1.9
		},
		soul = {
			glow = { "soul" },
			duration = 2.4
		},
		beam = {
			shape = "beam",
			glow = { "hold", "sparks" },
			duration = 1.2
		},
		black_hole = {
			shape = "black_hole",
			glow = { "hold", "burst" },
			duration = 1.1
		},
		voxel = {
			shape = "voxel",
			duration = 2.2
		},
		skeleton = {
			shape = "skeleton",
			duration = 2
		},
		hologram = {
			shape = "hologram",
			duration = 2
		},
		hitbox = {
			shape = "hitbox",
			duration = 2
		},
		lightning = {
			shape = "lightning",
			glow = { "hold", "sparks", "burst" },
			duration = 0.8
		},
		snap = {
			shape = "snap",
			glow = { "hold" },
			duration = 2.4
		},
		dna = {
			shape = "dna",
			glow = { "hold" },
			duration = 2.4
		},
		portal = {
			shape = "portal",
			glow = { "sink" },
			duration = 1.9
		},
		shockwave = {
			shape = "shockwave",
			glow = { "hold", "sparks", "burst" },
			duration = 1
		},
		firework = {
			shape = "firework",
			glow = { "hold", "burst" },
			duration = 2.3
		},
		ember = {
			body = "effects/payday2/particles/explosions/burnpuff",
			body_bones = { "Spine" },
			rise = "effects/payday2/particles/impacts/sparks/dragons_breath_hit_effect"
		},
		ash = {
			body = "effects/payday2/particles/explosions/burnpuff",
			body_bones = { "Spine" },
			rise = "effects/payday2/particles/explosions/burnpuff"
		},
		electric = {
			body = "effects/payday2/particles/explosions/burnpuff",
			body_bones = { "Spine" },
			rise = "effects/payday2/particles/character/taser_hittarget"
		},
		gold = {
			body = "effects/payday2/particles/explosions/burnpuff",
			body_bones = { "Spine" },
			rise = "effects/payday2/particles/explosions/sparkle_enemies"
		},
		cleanup = {
			delete_delay = 0 -- nothing to wait for, delete the corpse as early as possible
		}
	},

	-- Bones used as starting points for the rising bursts.
	rise_bones = { "Spine", "LeftArm", "RightArm", "LeftLeg", "RightLeg" },

	-- Rows of bones that are filled with light. extend continues past the last bone by this share of
	-- the last segment, because head and forearm bones sit at the start of the body part.
	silhouette_chains = {
		{ bones = { "Hips", "Spine", "Spine1", "Spine2", "Neck", "Head" }, extend = 1 },
		{ bones = { "Spine2", "LeftArm", "LeftForeArm" }, extend = 0.9 },
		{ bones = { "Spine2", "RightArm", "RightForeArm" }, extend = 0.9 },
		{ bones = { "Hips", "LeftUpLeg", "LeftLeg", "LeftFoot" } },
		{ bones = { "Hips", "RightUpLeg", "RightLeg", "RightFoot" } },
		-- Sides of the torso
		{ bones = { "LeftArm", "LeftUpLeg" } },
		{ bones = { "RightArm", "RightUpLeg" } }
	}
}
