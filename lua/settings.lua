-- Settings that can be changed in the game: Options > Mod Options > Dissolve Enemies.
-- config.lua holds the defaults, the values from the menu are stored in mods/saves and win over them.

local M = DissolveEnemies

local SAVE_FILE = SavePath .. "dissolve_enemies.json"
local CONFIG_FILE = ModPath .. "config.lua"

M.MAX_DELAY = 5

-- Choices for the number of simultaneous effects, ascending. false stands for "no limit".
M.limits = { 1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 15, 20 }

-- Ready-made colours for the menu, in this order.
M.colors = {
	{ id = "violet", rgb = { 110, 45, 200 } },
	{ id = "blue", rgb = { 25, 70, 220 } },
	{ id = "cyan", rgb = { 15, 160, 200 } },
	{ id = "green", rgb = { 30, 190, 45 } },
	{ id = "yellow", rgb = { 200, 150, 15 } },
	{ id = "orange", rgb = { 215, 85, 10 } },
	{ id = "red", rgb = { 210, 20, 20 } },
	{ id = "pink", rgb = { 210, 35, 135 } },
	{ id = "white", rgb = { 150, 150, 150 } }
}

-- Styles offered in the menu, in this order.
M.menu_styles = { "orbs", "soul", "beam", "black_hole", "voxel", "skeleton", "hologram", "hitbox",
	"lightning", "snap", "dna", "portal", "shockwave", "firework", "cleanup" }

-- Styles the random style picks from, "cleanup" would look like a missing effect.
M.random_styles = { "orbs", "soul", "beam", "black_hole", "voxel", "skeleton", "hologram", "hitbox",
	"lightning", "snap", "dna", "portal", "shockwave", "firework" }

-- Extras that are simply on or off.
M.switches = { "random_style", "random_color", "rainbow", "type_color", "headshot" }

local MIN_OPACITY = 0.05
local DEFAULT_LIMIT = 8

-- Used for everything that is missing or damaged in config.lua.
local DEFAULT_COLORS = {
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
}
local DEFAULT_OPACITY = {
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
}
local DEFAULT_HEADSHOT_COLOR = { 200, 150, 15 }

-- Tags of the game. An enemy with several of them (a medic dozer) counts as the first one.
local DEFAULT_TYPE_COLORS = {
	{ tag = "tank", color = { 210, 20, 20 } },
	{ tag = "taser", color = { 25, 70, 220 } },
	{ tag = "spooc", color = { 30, 190, 45 } },
	{ tag = "medic", color = { 210, 35, 135 } },
	{ tag = "shield", color = { 215, 85, 10 } },
	{ tag = "sniper", color = { 15, 160, 200 } }
}

local WHITE = { 150, 150, 150 }

local function number_in_range(value, min, max, default)
	if type(value) ~= "number" or value ~= value then
		return default
	end

	return math.min(math.max(value, min), max)
end

local function valid_color(value, default)
	local color = {}

	for i = 1, 3 do
		local channel = type(value) == "table" and value[i] or nil

		color[i] = math.floor(number_in_range(channel, 0, 255, default[i]) + 0.5)
	end

	return color
end

-- Numbers between two choices become the lower one, so that the menu can always show the value.
local function valid_limit(value, default)
	if value == false then
		return false
	elseif type(value) ~= "number" or value ~= value then
		return default
	end

	local result = M.limits[1]

	for _, limit in ipairs(M.limits) do
		if limit <= value then
			result = limit
		end
	end

	return result
end

-- Returns the id of the ready-made colour with these values, or "custom".
function M:color_id(rgb)
	for _, color in ipairs(self.colors) do
		if color.rgb[1] == rgb[1] and color.rgb[2] == rgb[2] and color.rgb[3] == rgb[3] then
			return color.id
		end
	end

	return "custom"
end

-- Look of an enemy type, false stands for "same as for normal enemies" and is kept.
function M:valid_enemy_type(value, default)
	local result = {
		tag = default.tag,
		color = default.color,
		style = default.style,
		core_color = default.core_color or false,
		opacity = default.opacity or false
	}

	if type(value) ~= "table" then
		return result
	end

	if value.color == false then
		result.color = false
	elseif type(value.color) == "table" then
		result.color = valid_color(value.color, default.color or WHITE)
	end

	if value.style == false or type(value.style) == "string" and self.config.styles[value.style] then
		result.style = value.style
	end

	if value.core_color == false or value.core_color == "same" then
		result.core_color = value.core_color
	elseif type(value.core_color) == "table" then
		result.core_color = valid_color(value.core_color, WHITE)
	end

	if value.opacity == false then
		result.opacity = false
	elseif type(value.opacity) == "number" then
		result.opacity = number_in_range(value.opacity, MIN_OPACITY, 1, result.opacity)
	end

	return result
end

function M:load_enemy_types(saved_types)
	local config = self.config
	local config_types = {}

	for _, entry in ipairs(type(config.enemy_types) == "table" and config.enemy_types or {}) do
		if type(entry) == "table" and entry.tag then
			config_types[entry.tag] = entry
		end
	end

	saved_types = type(saved_types) == "table" and saved_types or {}
	config.enemy_types = {}

	for i, default in ipairs(DEFAULT_TYPE_COLORS) do
		local entry = self:valid_enemy_type(config_types[default.tag], { tag = default.tag, color = default.color, style = false })

		config.enemy_types[i] = self:valid_enemy_type(saved_types[default.tag], entry)
	end
end

-- The colour of the selected style, nil for styles without one.
function M:style_color()
	return self.config.colors[self.config.style]
end

-- ignore_saved: only use the values of config.lua
function M:load_settings(ignore_saved)
	local config = self.config
	local saved
	local file = not ignore_saved and io.open(SAVE_FILE, "r")

	if file then
		saved = json.decode(file:read("*all"))

		file:close()
	end

	if type(saved) ~= "table" then
		saved = {}
	end

	-- Version 1.1.0 stored a single colour, that was the one of the orbs.
	local saved_colors = type(saved.colors) == "table" and saved.colors or { orbs = saved.color }
	local config_colors = type(config.colors) == "table" and config.colors or {}

	config.colors = {}

	for style, default in pairs(DEFAULT_COLORS) do
		config.colors[style] = valid_color(saved_colors[style], valid_color(config_colors[style], default))
	end

	local saved_opacity = type(saved.opacity) == "table" and saved.opacity or {}
	local config_opacity = type(config.opacity) == "table" and config.opacity or {}

	config.opacity = {}

	for style, default in pairs(DEFAULT_OPACITY) do
		default = number_in_range(config_opacity[style], MIN_OPACITY, 1, default)
		config.opacity[style] = number_in_range(saved_opacity[style], MIN_OPACITY, 1, default)
	end

	for _, style in ipairs(self.menu_styles) do
		if saved.style == style then
			config.style = style
		end
	end

	if type(saved.enabled) == "boolean" then
		config.enabled = saved.enabled
	end

	for _, switch in ipairs(self.switches) do
		if type(saved[switch]) == "boolean" then
			config[switch] = saved[switch]
		end
	end

	config.headshot_color = valid_color(saved.headshot_color, valid_color(config.headshot_color, DEFAULT_HEADSHOT_COLOR))

	self:load_enemy_types(saved.enemy_types)

	config.hide_delay = number_in_range(saved.hide_delay, 0, self.MAX_DELAY, math.max(config.hide_delay, 0))

	config.max_active_dissolves = valid_limit(saved.max_active_dissolves, valid_limit(config.max_active_dissolves, DEFAULT_LIMIT))

	local core_color = saved.core_color

	-- Versions before 1.3.0 only knew a white core or none.
	if core_color == nil and saved.white_core == false then
		core_color = false
	end

	if core_color == nil then
		core_color = config.core_color
	end

	config.core_color = core_color and valid_color(core_color, WHITE)
end

function M:save_settings()
	local config = self.config
	local values = {
		enabled = config.enabled,
		style = config.style,
		colors = config.colors,
		opacity = config.opacity,
		core_color = config.core_color,
		hide_delay = config.hide_delay,
		max_active_dissolves = config.max_active_dissolves,
		headshot_color = config.headshot_color,
		enemy_types = {}
	}

	for _, entry in ipairs(config.enemy_types) do
		values.enemy_types[entry.tag] = {
			color = entry.color,
			style = entry.style,
			core_color = entry.core_color,
			opacity = entry.opacity
		}
	end

	for _, switch in ipairs(self.switches) do
		values[switch] = config[switch]
	end

	local file = io.open(SAVE_FILE, "w")

	if not file then
		log("[DissolveEnemies] Could not write " .. SAVE_FILE)

		return
	end

	file:write(json.encode(values))
	file:close()
end

-- Back to the values of config.lua.
function M:reset_settings()
	dofile(CONFIG_FILE)

	self:load_settings(true)
	self:save_settings()

	-- Inside a level the next kill already uses them.
	self.settings_changed = true
end

M:load_settings()
