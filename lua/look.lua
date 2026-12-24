-- Decides which style and colour a killed enemy gets.
-- For the colour the first one that applies wins: headshot, enemy type, rainbow, random, colour of the style.
-- For the style: enemy type, random, selected style.

local M = DissolveEnemies

local RAINBOW_STEPS = 12

local function rainbow_color(index)
	local hue = (index % RAINBOW_STEPS) / RAINBOW_STEPS * 6
	local color = {}

	-- Every channel is the same curve, shifted by a third of the circle.
	for i, shift in ipairs({ 0, 4, 2 }) do
		local distance = math.abs((hue + shift) % 6 - 3)

		color[i] = math.floor(20 + 190 * math.min(math.max(distance - 1, 0), 1) + 0.5)
	end

	return color
end

local function is_gray(color)
	return color[1] == color[2] and color[2] == color[3]
end

-- A random entry, but never the same one twice in a row.
local function random_except(list, last)
	local index = math.random(#list)

	if list[index] == last and #list > 1 then
		index = index % #list + 1
	end

	return list[index]
end

-- override: colour that replaces the one of the style
-- enemy_type: entry of enemy_types, may bring its own core colour and opacity
function M:make_look(style_id, override, enemy_type)
	local config = self.config
	local type_core = enemy_type and enemy_type.core_color
	local core_color = type_core or config.core_color

	if core_color == "same" then
		core_color = false
	end

	-- A core in its own colour would drown the special one, only a white core stays. A core that was chosen for the
	-- enemy type belongs to its colour and only makes room for headshots.
	local is_chosen = type_core and override ~= config.headshot_color

	if override and core_color and not is_chosen and not is_gray(core_color) then
		core_color = false
	end

	return {
		style = config.styles[style_id],
		color = override or config.colors[style_id],
		core_color = core_color,
		opacity = enemy_type and enemy_type.opacity or config.opacity[style_id] or 1
	}
end

-- The entry of enemy_types for this unit, nil for normal enemies or when the extra is switched off.
function M:enemy_type(unit)
	local base = unit:base()

	if not self.config.type_color or not base or not base.has_tag then
		return nil
	end

	for _, entry in ipairs(self.config.enemy_types) do
		if base:has_tag(entry.tag) then
			return entry
		end
	end
end

function M:pick_color(enemy_type, damage_info)
	local config = self.config

	if config.headshot and damage_info.headshot then
		return config.headshot_color
	end

	if enemy_type and enemy_type.color then
		return enemy_type.color
	end

	if config.rainbow then
		self._rainbow_index = (self._rainbow_index or -1) + 1

		return rainbow_color(self._rainbow_index)
	end

	if config.random_color then
		self._last_color = random_except(self.colors, self._last_color)

		return self._last_color.rgb
	end
end

function M:pick_look(unit, damage_info)
	local enemy_type = self:enemy_type(unit)
	local style_id = self.config.style

	if enemy_type and enemy_type.style then
		style_id = enemy_type.style
	elseif self.config.random_style then
		style_id = random_except(self.random_styles, self._last_style)

		self._last_style = style_id
	end

	return self:make_look(style_id, self:pick_color(enemy_type, damage_info), enemy_type)
end

-- Every look the current settings can lead to, the most likely ones first. Their effects are loaded in advance.
function M:possible_looks()
	local config = self.config
	local styles = config.random_style and self.random_styles or { config.style }
	local colors, looks = {}, {}

	-- Without an override the style keeps its own colour.
	local function add(style_ids, override, enemy_type)
		for _, style_id in ipairs(style_ids) do
			table.insert(looks, self:make_look(style_id, override, enemy_type))
		end
	end

	if config.rainbow then
		for i = 0, RAINBOW_STEPS - 1 do
			table.insert(colors, rainbow_color(i))
		end
	elseif config.random_color then
		for _, color in ipairs(self.colors) do
			table.insert(colors, color.rgb)
		end
	end

	local function add_normal_colors(style_ids, enemy_type)
		add(style_ids, nil, enemy_type)

		for _, color in ipairs(colors) do
			add(style_ids, color, enemy_type)
		end
	end

	local function add_headshot(style_ids, enemy_type)
		if config.headshot then
			add(style_ids, config.headshot_color, enemy_type)
		end
	end

	add(styles)
	add_headshot(styles)

	for _, entry in ipairs(config.type_color and config.enemy_types or {}) do
		local type_styles = entry.style and { entry.style } or styles

		if entry.color then
			add(type_styles, entry.color, entry)
		else
			add_normal_colors(type_styles, entry)
		end

		add_headshot(type_styles, entry)
	end

	add_normal_colors(styles)

	return looks
end
