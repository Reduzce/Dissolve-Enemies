-- Options menu. Runs after lib/managers/menumanager, in the main menu and inside a level.

dofile(ModPath .. "config.lua")

if not DissolveEnemies or not DissolveEnemies.config then
	return -- enemymanager.lua reports the broken config
end

dofile(ModPath .. "lua/settings.lua")
dofile(ModPath .. "lua/look.lua")

local M = DissolveEnemies

local MENU_ID = "dissolve_enemies_options"
local EXTRAS_ID = "dissolve_enemies_extras"
local TYPES_ID = "dissolve_enemies_types"
local CHANNELS = { "red", "green", "blue" }

local TEXTS = {
	english = {
		title = "Dissolve Enemies",
		title_desc = "Style, colour and timing",
		enabled = "Enabled",
		enabled_desc = "Off: killed enemies stay as in the normal game",
		style = "Style",
		style_desc = "How killed enemies vanish. Cleanup: without any effect, best performance",
		style_orbs = "Orbs",
		style_soul = "Soul",
		style_beam = "Beam",
		style_black_hole = "Black hole",
		style_voxel = "Voxel",
		style_skeleton = "Skeleton",
		style_hologram = "Hologram",
		style_hitbox = "Hitbox",
		style_lightning = "Lightning",
		style_snap = "Dust",
		style_dna = "DNA",
		style_portal = "Portal",
		style_shockwave = "Shockwave",
		style_firework = "Firework",
		style_cleanup = "Cleanup",
		delay = "Delay in seconds",
		delay_desc = "Time between death and vanishing. 0 = instantly",
		limit = "Effects at the same time",
		limit_desc = "How many enemies can show their effect at once. The newest kill replaces the oldest effect. No limit can cost FPS",
		limit_none = "No limit",
		color = "Colour",
		color_desc = "Colour of the selected style. Every style remembers its own",
		core = "Core colour",
		core_desc = "Colour of the light inside the edge. Not for Voxel, Skeleton, Hologram and Hitbox",
		opacity = "Opacity",
		opacity_desc = "Of the selected style. Overlapping boxes and lights look stronger",
		extras = "Extras",
		extras_desc = "Random, rainbow, enemy types and headshots",
		reset = "Reset to default",
		reset_desc = "Resets all settings of this mod, including extras and enemy types",
		reset_question = "Reset all settings of Dissolve Enemies, including extras and enemy types? This cannot be undone.",
		reset_yes = "Reset",
		reset_no = "Cancel",
		random_style = "Random style",
		random_style_desc = "A different style for every kill",
		random_color = "Random colour",
		random_color_desc = "A different colour for every kill. Rainbow comes first",
		rainbow = "Rainbow",
		rainbow_desc = "The colour moves on with every kill",
		type_color = "Own look for enemy types",
		type_color_desc = "Special enemies get their own colour and style. Comes before rainbow and random",
		types = "Enemy types",
		types_desc = "Choose style and colours for Dozer, Taser, Cloaker, Medic, Shield and Sniper",
		type_select = "Enemy type",
		type_select_desc = "The settings below belong to this enemy type",
		type_tank = "Dozer",
		type_taser = "Taser",
		type_spooc = "Cloaker",
		type_medic = "Medic",
		type_shield = "Shield",
		type_sniper = "Sniper",
		type_style = "Style",
		type_style_desc = "Style for this enemy type. Normal: same as all other enemies",
		type = "Colour",
		type_desc = "Colour for this enemy type. Normal: same as all other enemies",
		type_core = "Core colour",
		type_core_desc = "Not for Voxel, Skeleton, Hologram and Hitbox. Normal: core colour of the main menu, if it suits the colour",
		type_own_opacity = "Own opacity",
		type_own_opacity_desc = "Off: this enemy type uses the opacity of its style",
		type_opacity = "Opacity",
		type_opacity_desc = "Only for this enemy type",
		normal = "Normal",
		headshot = "Headshot colour",
		headshot_desc = "Kills by a bullet to the head get their own colour. Comes before all other colours",
		headshot_color = "Colour for headshots",
		headshot_color_desc = "Only used while the headshot colour is on",
		channel_red = "Red",
		channel_green = "Green",
		channel_blue = "Blue",
		channel_desc = "Mix your own colour",
		violet = "Violet",
		blue = "Blue",
		cyan = "Cyan",
		green = "Green",
		yellow = "Gold",
		orange = "Orange",
		red = "Red",
		pink = "Pink",
		white = "White",
		custom = "Custom",
		same = "Same as colour"
	},
	german = {
		title = "Dissolve Enemies",
		title_desc = "Stil, Farbe und Zeitpunkt",
		enabled = "Aktiviert",
		enabled_desc = "Aus: getötete Gegner bleiben liegen wie im normalen Spiel",
		style = "Stil",
		style_desc = "Wie getötete Gegner verschwinden. Cleanup: ganz ohne Effekt, beste Performance",
		style_orbs = "Orbs",
		style_soul = "Seele",
		style_beam = "Beam",
		style_black_hole = "Schwarzes Loch",
		style_voxel = "Voxel",
		style_skeleton = "Skelett",
		style_hologram = "Hologramm",
		style_hitbox = "Hitbox",
		style_lightning = "Blitz",
		style_snap = "Dust",
		style_dna = "DNA",
		style_portal = "Portal",
		style_shockwave = "Schockwelle",
		style_firework = "Feuerwerk",
		style_cleanup = "Cleanup",
		delay = "Verzögerung in Sekunden",
		delay_desc = "Zeit zwischen Tod und Verschwinden. 0 = sofort",
		limit = "Effekte gleichzeitig",
		limit_desc = "Bei wie vielen Gegnern gleichzeitig ein Effekt läuft. Der neueste Kill löst den ältesten Effekt ab. Kein Limit kann FPS kosten",
		limit_none = "Kein Limit",
		color = "Farbe",
		color_desc = "Farbe des gewählten Stils. Jeder Stil merkt sich seine eigene",
		core = "Kernfarbe",
		core_desc = "Farbe des Lichts innerhalb des Rands. Nicht bei Voxel, Skelett, Hologramm und Hitbox",
		opacity = "Deckkraft",
		opacity_desc = "Vom gewählten Stil. Wo sich Boxen oder Lichter überlappen, wirkt es kräftiger",
		extras = "Extras",
		extras_desc = "Zufall, Regenbogen, Gegnertypen und Headshots",
		reset = "Auf Standard zurücksetzen",
		reset_desc = "Setzt alle Einstellungen dieses Mods zurück, auch Extras und Gegnertypen",
		reset_question = "Alle Einstellungen von Dissolve Enemies zurücksetzen, auch Extras und Gegnertypen? Das lässt sich nicht rückgängig machen.",
		reset_yes = "Zurücksetzen",
		reset_no = "Abbrechen",
		random_style = "Zufälliger Stil",
		random_style_desc = "Jeder Kill bekommt einen anderen Stil",
		random_color = "Zufällige Farbe",
		random_color_desc = "Jeder Kill bekommt eine andere Farbe. Regenbogen hat Vorrang",
		rainbow = "Regenbogen",
		rainbow_desc = "Die Farbe wandert mit jedem Kill weiter",
		type_color = "Eigener Look je Gegnertyp",
		type_color_desc = "Spezialgegner bekommen eine eigene Farbe und einen eigenen Stil. Hat Vorrang vor Regenbogen und Zufall",
		types = "Gegnertypen",
		types_desc = "Stil und Farben für Dozer, Taser, Cloaker, Medic, Shield und Sniper auswählen",
		type_select = "Gegnertyp",
		type_select_desc = "Die Einstellungen darunter gehören zu diesem Gegnertyp",
		type_tank = "Dozer",
		type_taser = "Taser",
		type_spooc = "Cloaker",
		type_medic = "Medic",
		type_shield = "Shield",
		type_sniper = "Sniper",
		type_style = "Stil",
		type_style_desc = "Stil für diesen Gegnertyp. Normal: wie bei allen anderen Gegnern",
		type = "Farbe",
		type_desc = "Farbe für diesen Gegnertyp. Normal: wie bei allen anderen Gegnern",
		type_core = "Kernfarbe",
		type_core_desc = "Nicht bei Voxel, Skelett, Hologramm und Hitbox. Normal: Kernfarbe aus dem Hauptmenü, falls sie zur Farbe passt",
		type_own_opacity = "Eigene Deckkraft",
		type_own_opacity_desc = "Aus: dieser Gegnertyp nutzt die Deckkraft seines Stils",
		type_opacity = "Deckkraft",
		type_opacity_desc = "Gilt nur für diesen Gegnertyp",
		normal = "Normal",
		headshot = "Headshot-Farbe",
		headshot_desc = "Tödliche Kopfschüsse bekommen eine eigene Farbe. Hat Vorrang vor allen anderen Farben",
		headshot_color = "Farbe für Headshots",
		headshot_color_desc = "Gilt nur, solange die Headshot-Farbe an ist",
		channel_red = "Rot",
		channel_green = "Grün",
		channel_blue = "Blau",
		channel_desc = "Eigene Farbe mischen",
		violet = "Violett",
		blue = "Blau",
		cyan = "Türkis",
		green = "Grün",
		yellow = "Gold",
		orange = "Orange",
		red = "Rot",
		pink = "Pink",
		white = "Weiß",
		custom = "Eigene",
		same = "Wie Farbe"
	}
}

local function text_id(name)
	return "dissolve_enemies_" .. name
end

Hooks:Add("LocalizationManagerPostInit", "DissolveEnemies_texts", function(localization)
	local german = SystemInfo:language():key() == Idstring("german"):key()
	local strings = {}

	for name, text in pairs(german and TEXTS.german or TEXTS.english) do
		strings[text_id(name)] = text
	end

	for _, limit in ipairs(M.limits) do
		strings[text_id("limit_" .. limit)] = tostring(limit)
	end

	localization:add_localized_strings(strings)
end)

local items = {}

local function limit_id()
	return tostring(M.config.max_active_dissolves or "none")
end

-- Enemy type that is being edited, an index of config.enemy_types.
local selected_type = 1

local function enemy_type()
	return M.config.enemy_types[selected_type]
end

local function type_style()
	return enemy_type().style or M.config.style
end

local function has_core(style_id)
	local style = M.config.styles[style_id]

	return style ~= nil and style.glow ~= nil
end

-- The colours the menu can edit. Each one has a list and three sliders, ids start with its name.
-- get: the colour to show, nil if there is none. is_used: whether it has an effect right now, otherwise it is locked.
-- special: additional choices that are no colour, by the value that is stored for them. stored: the current value.
local color_groups = {
	color = {
		get = function()
			return M:style_color()
		end,
		set = function(color)
			M.config.colors[M.config.style] = color
		end,
		is_used = function()
			return M:style_color() ~= nil
		end
	},
	core = {
		special = { { id = "same", value = false } },
		get = function()
			return M.config.core_color or M.config.colors.orbs
		end,
		set = function(color)
			M.config.core_color = color
		end,
		stored = function()
			return M.config.core_color
		end,
		is_used = function()
			return has_core(M.config.style)
		end
	},
	type = {
		special = { { id = "normal", value = false } },
		get = function()
			return enemy_type().color or M.config.colors[type_style()]
		end,
		set = function(color)
			enemy_type().color = color
		end,
		stored = function()
			return enemy_type().color
		end,
		is_used = function()
			return M.config.type_color and enemy_type().style ~= "cleanup"
		end
	},
	type_core = {
		special = { { id = "normal", value = false }, { id = "same", value = "same" } },
		get = function()
			local look = M:make_look(type_style(), enemy_type().color or nil, enemy_type())

			return look.core_color or look.color
		end,
		set = function(color)
			enemy_type().core_color = color
		end,
		stored = function()
			return enemy_type().core_color
		end,
		is_used = function()
			-- With a random style it is not known yet whether there will be a core.
			local is_random = M.config.random_style and not enemy_type().style

			return M.config.type_color and (is_random or has_core(type_style()))
		end
	}
}

local function special_choice(group)
	for _, choice in ipairs(group.special or {}) do
		if group.stored() == choice.value then
			return choice.id
		end
	end
end

-- Shows the values of the selected style and enemy type and locks what is not used.
local function refresh_items()
	local config = M.config

	for name, group in pairs(color_groups) do
		local color = group.get()

		local choice = special_choice(group) or color and M:color_id(color)

		if choice then
			items[name]:set_value(choice)
		end

		items[name]:set_enabled(group.is_used())

		for i, channel in ipairs(CHANNELS) do
			local slider = items[name .. "_" .. channel]

			if color then
				slider:set_value(color[i])
			end

			slider:set_enabled(group.is_used())
		end
	end

	local opacity = config.opacity[config.style]

	if opacity then
		items.opacity:set_value(opacity * 100)
	end

	items.opacity:set_enabled(opacity ~= nil)

	items.type_select:set_enabled(config.type_color)
	items.type_style:set_value(enemy_type().style or "normal")
	items.type_style:set_enabled(config.type_color)

	local type_opacity = enemy_type().opacity
	local has_opacity = config.type_color and enemy_type().style ~= "cleanup"

	items.type_own_opacity:set_value(type_opacity and "on" or "off")
	items.type_own_opacity:set_enabled(has_opacity)
	items.type_opacity:set_value((type_opacity or config.opacity[type_style()] or 1) * 100)
	items.type_opacity:set_enabled(has_opacity and type_opacity ~= false)
end

-- Items that never change on their own, only a reset has to update them.
local function reset_all()
	M:reset_settings()

	local config = M.config

	selected_type = 1

	items.enabled:set_value(config.enabled and "on" or "off")
	items.style:set_value(config.style)
	items.delay:set_value(config.hide_delay)
	items.limit:set_value(limit_id())
	items.headshot_color:set_value(M:color_id(config.headshot_color))
	items.type_select:set_value(enemy_type().tag)

	for _, switch in ipairs(M.switches) do
		items[switch]:set_value(config[switch] and "on" or "off")
	end

	refresh_items()
end

local function set_color(name, color)
	color_groups[name].set(color)

	refresh_items()
end

local function choose_color(name, choice)
	if not color_groups[name].is_used() then
		return
	end

	for _, special in ipairs(color_groups[name].special or {}) do
		if special.id == choice then
			set_color(name, special.value)
		end
	end

	for _, color in ipairs(M.colors) do
		if color.id == choice then
			set_color(name, { color.rgb[1], color.rgb[2], color.rgb[3] })
		end
	end
end

local function mix_color(name)
	if not color_groups[name].is_used() then
		return
	end

	local color = {}

	for i, channel in ipairs(CHANNELS) do
		color[i] = math.floor(items[name .. "_" .. channel]:value() + 0.5)
	end

	set_color(name, color)
end

function MenuCallbackHandler:dissolve_enemies_enabled(item)
	M.config.enabled = item:value() == "on"
end

function MenuCallbackHandler:dissolve_enemies_style(item)
	M.config.style = item:value()

	refresh_items()
end

function MenuCallbackHandler:dissolve_enemies_delay(item)
	-- Dragging the slider with the mouse gives values between the steps.
	M.config.hide_delay = math.floor(item:value() * 10 + 0.5) / 10
end

function MenuCallbackHandler:dissolve_enemies_limit(item)
	M.config.max_active_dissolves = tonumber(item:value()) or false -- "none" is no number
end

function MenuCallbackHandler:dissolve_enemies_opacity(item)
	if M.config.opacity[M.config.style] then
		M.config.opacity[M.config.style] = math.floor(item:value() + 0.5) / 100
	end
end

function MenuCallbackHandler:dissolve_enemies_color(item)
	choose_color("color", item:value())
end

function MenuCallbackHandler:dissolve_enemies_color_channel(item)
	mix_color("color")
end

function MenuCallbackHandler:dissolve_enemies_core(item)
	choose_color("core", item:value())
end

function MenuCallbackHandler:dissolve_enemies_core_channel(item)
	mix_color("core")
end

function MenuCallbackHandler:dissolve_enemies_switch(item)
	local switch = item:name():gsub("^dissolve_enemies_", "")

	M.config[switch] = item:value() == "on"

	refresh_items()
end

function MenuCallbackHandler:dissolve_enemies_type_select(item)
	for i, entry in ipairs(M.config.enemy_types) do
		if entry.tag == item:value() then
			selected_type = i
		end
	end

	refresh_items()
end

function MenuCallbackHandler:dissolve_enemies_type_style(item)
	enemy_type().style = item:value() ~= "normal" and item:value()

	refresh_items()
end

function MenuCallbackHandler:dissolve_enemies_type(item)
	choose_color("type", item:value())
end

function MenuCallbackHandler:dissolve_enemies_type_channel(item)
	mix_color("type")
end

function MenuCallbackHandler:dissolve_enemies_type_core(item)
	choose_color("type_core", item:value())
end

function MenuCallbackHandler:dissolve_enemies_type_core_channel(item)
	mix_color("type_core")
end

function MenuCallbackHandler:dissolve_enemies_type_own_opacity(item)
	enemy_type().opacity = item:value() == "on" and (M.config.opacity[type_style()] or 1)

	refresh_items()
end

function MenuCallbackHandler:dissolve_enemies_type_opacity(item)
	if enemy_type().opacity then
		enemy_type().opacity = math.floor(item:value() + 0.5) / 100
	end
end

function MenuCallbackHandler:dissolve_enemies_headshot_color(item)
	for _, color in ipairs(M.colors) do
		if color.id == item:value() then
			M.config.headshot_color = { color.rgb[1], color.rgb[2], color.rgb[3] }
		end
	end
end

function MenuCallbackHandler:dissolve_enemies_reset()
	local function text(name)
		return managers.localization:text(text_id(name))
	end

	QuickMenu:new(text("reset"), text("reset_question"), {
		{ text = text("reset_yes"), callback = reset_all },
		{ text = text("reset_no"), is_cancel_button = true, is_focused_button = true }
	}, true)
end

function MenuCallbackHandler:dissolve_enemies_closed()
	M:save_settings()

	-- Inside a level the next kill already uses the new settings.
	M.settings_changed = true
end

local function add_opacity_slider(menu_id, name, priority)
	items[name] = MenuHelper:AddSlider({
		menu_id = menu_id,
		id = "dissolve_enemies_" .. name,
		title = text_id(name),
		desc = text_id(name .. "_desc"),
		callback = "dissolve_enemies_" .. name,
		value = 100,
		min = 5,
		max = 100,
		step = 5,
		show_value = true,
		display_precision = 0,
		is_percentage = true,
		priority = priority
	})
end

local function add_divider(menu_id, priority)
	MenuHelper:AddDivider({
		menu_id = menu_id,
		id = "dissolve_enemies_divider_" .. priority,
		size = 16,
		priority = priority
	})
end

local function add_color_group(menu_id, name, priority)
	local group = color_groups[name]
	local ids, texts = {}, {}

	local function add_choice(id)
		table.insert(ids, id)
		table.insert(texts, text_id(id))
	end

	for _, special in ipairs(group.special or {}) do
		add_choice(special.id)
	end

	for _, color in ipairs(M.colors) do
		add_choice(color.id)
	end

	add_choice("custom")

	items[name] = MenuHelper:AddMultipleChoice({
		menu_id = menu_id,
		id = "dissolve_enemies_" .. name,
		title = text_id(name),
		desc = text_id(name .. "_desc"),
		callback = "dissolve_enemies_" .. name,
		items = texts,
		item_values = ids,
		priority = priority
	})

	for i, channel in ipairs(CHANNELS) do
		items[name .. "_" .. channel] = MenuHelper:AddSlider({
			menu_id = menu_id,
			id = "dissolve_enemies_" .. name .. "_" .. channel,
			title = text_id("channel_" .. channel),
			desc = text_id("channel_desc"),
			callback = "dissolve_enemies_" .. name .. "_channel",
			value = 0,
			min = 0,
			max = 255,
			step = 5,
			show_value = true,
			display_precision = 0,
			priority = priority - i
		})
	end
end

Hooks:Add("MenuManagerSetupCustomMenus", "DissolveEnemies_setup_menu", function()
	MenuHelper:NewMenu(MENU_ID)
	MenuHelper:NewMenu(EXTRAS_ID)
	MenuHelper:NewMenu(TYPES_ID)
end)

Hooks:Add("MenuManagerPopulateCustomMenus", "DissolveEnemies_populate_menu", function()
	local config = M.config
	local style_texts = {}

	for _, style in ipairs(M.menu_styles) do
		table.insert(style_texts, text_id("style_" .. style))
	end

	items.enabled = MenuHelper:AddToggle({
		menu_id = MENU_ID,
		id = "dissolve_enemies_enabled",
		title = text_id("enabled"),
		desc = text_id("enabled_desc"),
		callback = "dissolve_enemies_enabled",
		value = config.enabled,
		priority = 21
	})
	items.style = MenuHelper:AddMultipleChoice({
		menu_id = MENU_ID,
		id = "dissolve_enemies_style",
		title = text_id("style"),
		desc = text_id("style_desc"),
		callback = "dissolve_enemies_style",
		items = style_texts,
		item_values = M.menu_styles,
		value = config.style,
		priority = 20
	})
	items.delay = MenuHelper:AddSlider({
		menu_id = MENU_ID,
		id = "dissolve_enemies_delay",
		title = text_id("delay"),
		desc = text_id("delay_desc"),
		callback = "dissolve_enemies_delay",
		value = config.hide_delay,
		min = 0,
		max = M.MAX_DELAY,
		step = 0.1,
		show_value = true,
		display_precision = 1,
		priority = 19
	})

	local limit_ids, limit_texts = {}, {}

	for _, limit in ipairs(M.limits) do
		table.insert(limit_ids, tostring(limit))
		table.insert(limit_texts, text_id("limit_" .. limit))
	end

	table.insert(limit_ids, "none")
	table.insert(limit_texts, text_id("limit_none"))

	items.limit = MenuHelper:AddMultipleChoice({
		menu_id = MENU_ID,
		id = "dissolve_enemies_limit",
		title = text_id("limit"),
		desc = text_id("limit_desc"),
		callback = "dissolve_enemies_limit",
		items = limit_texts,
		item_values = limit_ids,
		value = limit_id(),
		priority = 18
	})

	add_opacity_slider(MENU_ID, "opacity", 17)
	add_divider(MENU_ID, 16)
	add_color_group(MENU_ID, "color", 15)
	add_divider(MENU_ID, 11)
	add_color_group(MENU_ID, "core", 10)
	add_divider(MENU_ID, 6)

	MenuHelper:AddButton({
		menu_id = MENU_ID,
		id = "dissolve_enemies_open_extras",
		title = text_id("extras"),
		desc = text_id("extras_desc"),
		next_node = EXTRAS_ID,
		priority = 5
	})

	add_divider(MENU_ID, 4)

	MenuHelper:AddButton({
		menu_id = MENU_ID,
		id = "dissolve_enemies_reset",
		title = text_id("reset"),
		desc = text_id("reset_desc"),
		callback = "dissolve_enemies_reset",
		priority = 3
	})

	for i, switch in ipairs(M.switches) do
		items[switch] = MenuHelper:AddToggle({
			menu_id = EXTRAS_ID,
			id = text_id(switch),
			title = text_id(switch),
			desc = text_id(switch .. "_desc"),
			callback = "dissolve_enemies_switch",
			value = config[switch],
			priority = (10 - i) * 10
		})
	end

	MenuHelper:AddButton({
		menu_id = EXTRAS_ID,
		id = "dissolve_enemies_open_types",
		title = text_id("types"),
		desc = text_id("types_desc"),
		next_node = TYPES_ID,
		priority = 55 -- right below its switch
	})

	local color_ids, color_texts = {}, {}

	for _, color in ipairs(M.colors) do
		table.insert(color_ids, color.id)
		table.insert(color_texts, text_id(color.id))
	end

	items.headshot_color = MenuHelper:AddMultipleChoice({
		menu_id = EXTRAS_ID,
		id = "dissolve_enemies_headshot_color",
		title = text_id("headshot_color"),
		desc = text_id("headshot_color_desc"),
		callback = "dissolve_enemies_headshot_color",
		items = color_texts,
		item_values = color_ids,
		value = M:color_id(config.headshot_color),
		priority = 1
	})

	local type_ids, type_texts = {}, {}

	for i, entry in ipairs(config.enemy_types) do
		type_ids[i], type_texts[i] = entry.tag, text_id("type_" .. entry.tag)
	end

	items.type_select = MenuHelper:AddMultipleChoice({
		menu_id = TYPES_ID,
		id = "dissolve_enemies_type_select",
		title = text_id("type_select"),
		desc = text_id("type_select_desc"),
		callback = "dissolve_enemies_type_select",
		items = type_texts,
		item_values = type_ids,
		value = enemy_type().tag,
		priority = 20
	})

	local type_style_ids, type_style_texts = { "normal" }, { text_id("normal") }

	for i, style in ipairs(M.menu_styles) do
		table.insert(type_style_ids, style)
		table.insert(type_style_texts, style_texts[i])
	end

	items.type_style = MenuHelper:AddMultipleChoice({
		menu_id = TYPES_ID,
		id = "dissolve_enemies_type_style",
		title = text_id("type_style"),
		desc = text_id("type_style_desc"),
		callback = "dissolve_enemies_type_style",
		items = type_style_texts,
		item_values = type_style_ids,
		priority = 19
	})

	items.type_own_opacity = MenuHelper:AddToggle({
		menu_id = TYPES_ID,
		id = "dissolve_enemies_type_own_opacity",
		title = text_id("type_own_opacity"),
		desc = text_id("type_own_opacity_desc"),
		callback = "dissolve_enemies_type_own_opacity",
		value = false,
		priority = 18
	})

	add_opacity_slider(TYPES_ID, "type_opacity", 17)
	add_divider(TYPES_ID, 16)
	add_color_group(TYPES_ID, "type", 15)
	add_divider(TYPES_ID, 11)
	add_color_group(TYPES_ID, "type_core", 10)
	refresh_items()
end)

Hooks:Add("MenuManagerBuildCustomMenus", "DissolveEnemies_build_menu", function(_, nodes)
	if not nodes.blt_options then
		return
	end

	nodes[MENU_ID] = MenuHelper:BuildMenu(MENU_ID, { back_callback = "dissolve_enemies_closed" })
	nodes[EXTRAS_ID] = MenuHelper:BuildMenu(EXTRAS_ID, { back_callback = "dissolve_enemies_closed" })
	nodes[TYPES_ID] = MenuHelper:BuildMenu(TYPES_ID, { back_callback = "dissolve_enemies_closed" })

	MenuHelper:AddMenuItem(nodes.blt_options, MENU_ID, text_id("title"), text_id("title_desc"))
end)
