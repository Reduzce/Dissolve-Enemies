-- Colours of the effects that ship with this mod (assets/body_*.effect).
-- The engine cannot tint an effect while it plays, so every colour is its own effect file. It is written from
-- the shipped one the first time the colour is used and loaded the same way SuperBLT loads mod assets.
--
-- glow: the body lights up and falls apart     soul: the body rises as a whole
-- hold: the body only glows until it is killed  sparks: a point of light flies up     burst: a flash
-- sink: the body falls, faster and faster

local M = DissolveEnemies

local ASSET_PATH = ModPath .. "assets/"
local DB_PATH = "effects/dissolve_enemies/"
local LOADS_PER_FRAME = 2

M._requested_glows = M._requested_glows or {}
M._glow_queue = {}

local function mix_with_white(color, amount)
	local result = {}

	for i = 1, 3 do
		result[i] = color[i] + (255 - color[i]) * amount
	end

	return result
end

local function scale(color, factor)
	return { color[1] * factor, color[2] * factor, color[3] * factor }
end

-- The same hue at full brightness.
local function brightened(color)
	return scale(color, 255 / math.max(color[1], color[2], color[3], 1))
end

local function is_white(color)
	return color[1] > 0 and color[1] == color[2] and color[2] == color[3]
end

-- Values for the color_keys of each atom, in the order of the file. Keys that fade to black stay as they are.
-- core_color is false when the core has the colour of the edge.
function M:glow_palette(color, core_color)
	local full = brightened(color)

	if core_color and is_white(core_color) then
		local accent = mix_with_white(full, 0.3)
		local core = mix_with_white(full, 0.9)

		return {
			halo = { color, color },
			core = { core, core, accent },
			motes = { mix_with_white(full, 0.65), accent }
		}
	end

	-- Dozens of lights overlap and add up. They must stay dim, or every colour would end up white again.
	if not core_color then
		return {
			halo = { scale(color, 0.3), scale(color, 0.3) },
			core = { scale(full, 0.22), scale(full, 0.3), full },
			motes = { full, full }
		}
	end

	-- Two different colours would mix, so inside the body the one of the edge is even weaker. The orbs start in
	-- the colour of the core and change to that of the edge while they drift apart.
	local core = brightened(core_color)

	return {
		halo = { scale(color, 0.14), scale(color, 0.14) },
		core = { scale(core, 0.22), scale(core, 0.3), core },
		motes = { scale(core, 0.4), full }
	}
end

-- The light is added to the picture, so opacity means less light. The exponent makes up for the many lights that
-- overlap, otherwise half the opacity would look almost the same.
function M:colored_effect(template, color, core_color, opacity)
	local palette = self:glow_palette(color, core_color)
	local light = opacity ^ 1.5

	return (template:gsub('(<atom name="(%w+)".-</atom>)', function(atom, name)
		local colors = palette[name]

		if not colors then
			return atom
		end

		return (atom:gsub("<color_keys.-</color_keys>", function(keys)
			local index = 0

			return (keys:gsub('v="([^"]*)"', function(value)
				if value == "0 0 0" then
					return nil
				end

				index = math.min(index + 1, #colors)

				return string.format('v="%d %d %d"', unpack(scale(colors[index], light)))
			end))
		end))
	end))
end

local function color_code(color)
	return string.format("%02x%02x%02x", color[1], color[2], color[3])
end

-- Empty for the colours that the shipped files have themselves.
function M:glow_suffix(look)
	local color, core_color, opacity = look.color, look.core_color, look.opacity
	local has_white_core = core_color and is_white(core_color)

	if has_white_core and opacity == 1 and self:color_id(color) == "violet" then
		return ""
	end

	local suffix = "_" .. color_code(color)

	if not core_color then
		suffix = suffix .. "_solid"
	elseif not has_white_core then
		suffix = suffix .. "_" .. color_code(core_color)
	end

	if opacity < 1 then
		suffix = suffix .. "_" .. math.floor(opacity * 100 + 0.5)
	end

	return suffix
end

function M:write_glow(name, file_path, look)
	local file = io.open(ASSET_PATH .. name .. ".effect", "r")

	if not file then
		return false
	end

	local template = file:read("*all")

	file:close()

	file = io.open(file_path, "w")

	if not file then
		return false
	end

	file:write(self:colored_effect(template, look.color, look.core_color, look.opacity))
	file:close()

	return true
end

-- Creates the effect in the colours of this look and starts to load it.
function M:request_glow(name, look)
	local suffix = self:glow_suffix(look)
	local db_path = DB_PATH .. name .. suffix

	if suffix == "" or self._requested_glows[db_path] then
		return
	end

	-- Also set on failure, the message once per file is enough.
	self._requested_glows[db_path] = true

	local file_path = ASSET_PATH .. name .. suffix .. ".effect"

	if not self:write_glow(name, file_path, look) then
		self:log_once(file_path, "Could not write " .. file_path .. ", using violet instead")

		return
	end

	local ids_type, ids_path = Idstring("effect"), Idstring(db_path)
	local dyn_resource = managers.dyn_resource

	blt.ignoretweak(ids_path, ids_type)
	BLT.AssetManager:CreateEntry(ids_path, ids_type, file_path)
	dyn_resource:load(ids_type, ids_path, dyn_resource.DYN_RESOURCES_PACKAGE, function() end)
end

-- The first look is needed most and loaded at once. The others follow over the next frames, with all extras
-- switched on there are dozens of them.
function M:request_glows()
	self._glow_queue = {}

	-- Many looks share the same file, every one of them is only needed once.
	local queued = {}

	for i, look in ipairs(self:possible_looks()) do
		local glow = look.style and look.style.glow or {}
		local suffix = #glow > 0 and self:glow_suffix(look)

		for _, variant in ipairs(glow) do
			local name = "body_" .. variant

			if i == 1 then
				self:request_glow(name, look)
			elseif not queued[name .. suffix] then
				table.insert(self._glow_queue, { name, look })
			end

			queued[name .. suffix] = true
		end
	end
end

function M:load_queued_glows()
	for _ = 1, math.min(LOADS_PER_FRAME, #self._glow_queue) do
		local entry = table.remove(self._glow_queue, 1)

		self:request_glow(entry[1], entry[2])
	end
end

-- Path of an effect in the colours of this look, or the violet one while it is still being loaded.
function M:glow_effect(variant, look)
	local name = "body_" .. variant
	local path = DB_PATH .. name .. self:glow_suffix(look)

	if self:is_effect_loaded(path) then
		return path
	end

	self:request_glow(name, look)

	return DB_PATH .. name
end
