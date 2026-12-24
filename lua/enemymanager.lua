-- Runs after lib/managers/enemymanager has been loaded. ModPath is only valid while this file runs.

-- SuperBLT's dofile never returns values, so config.lua fills DissolveEnemies.config instead.
dofile(ModPath .. "config.lua")

if not DissolveEnemies or not DissolveEnemies.config then
	log("[DissolveEnemies] config.lua could not be loaded, mod stays inactive (see the error above)")

	return
end

dofile(ModPath .. "lua/settings.lua")
dofile(ModPath .. "lua/glow.lua")
dofile(ModPath .. "lua/look.lua")
dofile(ModPath .. "lua/shapes.lua")
dofile(ModPath .. "lua/shapes_animated.lua")
dofile(ModPath .. "lua/dissolve.lua")

-- Applied on first use, the managers do not exist yet.
DissolveEnemies.settings_changed = true

-- A failing hook would crash the game in the middle of processing a death.
local function on_death(_, dead_unit, damage_info)
	local success, message = pcall(DissolveEnemies.on_death, DissolveEnemies, dead_unit, damage_info)

	if not success then
		DissolveEnemies:log_once(tostring(message), "Error in death hook: " .. tostring(message))
	end
end

-- Runs on the host and on clients, for every cause of death.
Hooks:PostHook(EnemyManager, "on_enemy_died", "DissolveEnemies_on_enemy_died", on_death)

if DissolveEnemies.config.include_civilians then
	Hooks:PostHook(EnemyManager, "on_civilian_died", "DissolveEnemies_on_civilian_died", on_death)
end

Hooks:Add("GameSetupUpdate", "DissolveEnemies_update", function()
	local success, message = pcall(DissolveEnemies.update, DissolveEnemies)

	if not success then
		DissolveEnemies:log_once(tostring(message), "Error in update: " .. tostring(message))
	end
end)
