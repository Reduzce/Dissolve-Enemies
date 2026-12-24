-- Core logic: queues dead units, hides them, plays the particles, deletes the corpse.
-- Everything here is local to this machine, nothing is sent over the network.

-- DissolveEnemies.config comes from config.lua, which is always loaded first.
local M = DissolveEnemies

local IDS_EFFECT = Idstring("effect")

-- The game waits at least one second before it disposes of a corpse (EnemyManager:chk_queue_disposal).
-- Deleting earlier could pull the unit away from death callbacks that are still pending.
local MIN_DELETE_DELAY = 1

-- Keeps a single body affordable no matter what config.lua says or how large the unit is.
local MIN_SILHOUETTE_SPACING = 5
local MAX_SILHOUETTE_POINTS = 60

M._records = M._records or {} -- unit key -> record of a corpse that is being processed
M._pending = M._pending or {} -- effects waiting to be spawned
M._live = M._live or {} -- spawned effects with their expiry time
M._active = M._active or {} -- enemies whose effect is still visible, the oldest one first
M._reported = M._reported or {}

function M:log(text)
	log("[DissolveEnemies] " .. tostring(text))
end

function M:debug(text)
	if self.config.debug then
		self:log(text)
	end
end

function M:log_once(key, text)
	if not self._reported[key] then
		self._reported[key] = true

		self:log(text)
	end
end

-- Applies the config on first use and again after every change in the options menu.
function M:apply_settings()
	if not self.settings_changed then
		return
	end

	self.settings_changed = false

	local config = self.config

	if not config.styles[config.style] then
		self:log("Unknown style '" .. tostring(config.style) .. "', corpses vanish without effects")

		config.style = "cleanup"
	end

	self:request_glows()
end

function M:time()
	return TimerManager:game():time()
end

-- Checked on every use because packages can be loaded while the level is running.
function M:is_effect_loaded(path)
	local ids = Idstring(path)
	local dyn_resource = managers.dyn_resource

	-- The effects of this mod are loaded through the dynamic resource package, not a level package.
	return PackageManager:has(IDS_EFFECT, ids)
		or dyn_resource and dyn_resource:is_resource_ready(IDS_EFFECT, ids, dyn_resource.DYN_RESOURCES_PACKAGE)
end

-- Returns the Idstring of an effect, or nil if the current level has not loaded it.
function M:loaded_effect(path)
	if not path then
		return nil
	end

	if self:is_effect_loaded(path) then
		return Idstring(path)
	end

	self:log_once(path, "Effect is not loaded in this level, skipping it: " .. path)

	return nil
end

function M:skip_reason(unit)
	local base = unit:base()

	if not base or not base.has_tag then
		return "no character base"
	end

	local config = self.config
	local name = tostring(base._tweak_table)

	if config.skip_names[name] then
		return "listed in skip_names"
	end

	if config.skip_bosses then
		local is_boss = name:find("boss", 1, true) or name:find("phalanx", 1, true) or name == "piggydozer"

		if is_boss or base:has_tag("eventboss") then
			return "boss"
		end
	end

	if config.skip_specials and base:has_tag("special") then
		return "special"
	end

	if config.skip_shields and base:has_tag("shield") then
		return "shield"
	end

	return nil
end

-- True while the corpse still matters to the game and must be left alone.
function M:is_corpse_needed(unit)
	-- Stealth: corpses are evidence, have pagers and can be bagged.
	-- The game itself only cleans up corpses once this returns true.
	if not managers.enemy:is_corpse_disposal_enabled() then
		return "corpse disposal is off (stealth)"
	end

	-- Still synchronised with the other players.
	if unit:id() ~= -1 then
		return "still attached to the network"
	end

	local corpse_data = managers.enemy:get_corpse_unit_data_from_key(unit:key())

	if not corpse_data then
		return "not managed as a corpse"
	elseif corpse_data.no_disposal then
		return "protected from disposal"
	end

	local interaction = unit:interaction()

	-- The game activates "corpse_dispose" on every dead enemy (CopBrain:_chk_enable_bodybag_interaction),
	-- but it can only be used during stealth, which is already ruled out above.
	if interaction and interaction.active and interaction:active() and interaction.tweak_data ~= "corpse_dispose" then
		return "has an active interaction: " .. tostring(interaction.tweak_data)
	end

	return nil
end

-- Called right after the game has registered a death.
function M:on_death(unit, damage_info)
	if not alive(unit) then
		return
	end

	if not self.config.enabled then
		return
	end

	self:apply_settings()

	-- Corpses received while joining a running game carry no result: not a fresh kill.
	if not damage_info or not damage_info.result then
		return
	end

	local key = unit:key()

	if self._records[key] then
		return
	end

	local reason = self:skip_reason(unit) or self:is_corpse_needed(unit)

	if reason then
		local text = "Skipped " .. tostring(unit:base() and unit:base()._tweak_table) .. ": " .. reason

		-- Every reason shows up once per level even without debug, so a silent mod can be diagnosed.
		if self.config.debug then
			self:log(text)
		else
			self:log_once(reason, text)
		end

		return
	end

	local t = self:time()
	local hide_t = t + math.max(self.config.hide_delay, 0)
	local look = self:pick_look(unit, damage_info)
	local delete_delay = look.style.delete_delay or self.config.delete_delay

	self._records[key] = {
		unit = unit,
		look = look,
		hide_t = hide_t,
		delete_t = math.max(hide_t + delete_delay, t + MIN_DELETE_DELAY)
	}
end

function M:hide(unit)
	local base = unit:base()

	-- Also hides the weapon, the shield on the arm and headwear, and survives the switch to ragdoll.
	if base and base.set_force_invisible then
		base:set_force_invisible(true)
	else
		unit:set_visible(false)
	end
end

function M:bone_positions(unit, bone_names)
	local positions = {}

	for _, bone_name in ipairs(bone_names or {}) do
		local bone = unit:get_object(Idstring(bone_name))

		if bone then
			table.insert(positions, bone:position())
		end
	end

	-- Models without the expected bones: fall back to the centre of the bounding box.
	if #positions == 0 then
		table.insert(positions, unit:oobb():center())
	end

	return positions
end

-- Evenly spaced points along the skeleton, dense enough for the lights to merge into a body.
function M:silhouette_positions(unit)
	local positions = {}
	local spacing = math.max(self.config.silhouette_spacing, MIN_SILHOUETTE_SPACING)

	local function add(position)
		-- Chains share bones and the pelvis bones are close together, so skip near duplicates.
		for _, other in ipairs(positions) do
			if mvector3.distance(other, position) < spacing * 0.5 then
				return
			end
		end

		if #positions < MAX_SILHOUETTE_POINTS then
			table.insert(positions, position)
		end
	end

	for _, chain in ipairs(self.config.silhouette_chains) do
		local points = {}

		for _, bone_name in ipairs(chain.bones) do
			local bone = unit:get_object(Idstring(bone_name))

			if bone then
				table.insert(points, bone:position())
			end
		end

		if chain.extend and #points > 1 then
			local last = points[#points]

			table.insert(points, last + (last - points[#points - 1]) * chain.extend)
		end

		if points[1] then
			add(points[1])
		end

		for i = 2, #points do
			local from = points[i - 1]
			local offset = points[i] - from
			local steps = math.min(math.max(math.ceil(mvector3.distance(from, points[i]) / spacing), 1), MAX_SILHOUETTE_POINTS)

			for step = 1, steps do
				add(from + offset * (step / steps))
			end
		end
	end

	if #positions == 0 then
		table.insert(positions, unit:oobb():center())
	end

	return positions
end

function M:is_in_effect_range(position)
	local camera_position = managers.viewport:get_current_camera_position()

	if not camera_position then
		return false
	end

	return mvector3.distance(camera_position, position) <= self.config.max_effect_distance
end

-- lifetime: seconds after which the effect is removed, effect_lifetime of config.lua if left out
function M:queue_effect(path, position, t, lifetime)
	table.insert(self._pending, {
		owner = self._owner,
		path = path,
		position = position,
		t = t,
		lifetime = lifetime
	})
end

-- Styles that only consist of effects.
function M:queue_particles(unit, look, t)
	local config = self.config
	local style = look.style

	for _, variant in ipairs(style.glow or {}) do
		local effect = self:glow_effect(variant, look)

		if self:loaded_effect(effect) then
			for _, position in ipairs(self:silhouette_positions(unit)) do
				self:queue_effect(effect, position, t)
			end
		end
	end

	if self:loaded_effect(style.body) then
		for _, position in ipairs(self:bone_positions(unit, style.body_bones)) do
			self:queue_effect(style.body, position, t)
		end
	end

	if self:loaded_effect(style.rise) then
		local steps = math.max(math.floor(config.rise_steps), 1)
		local rise_positions = self:bone_positions(unit, config.rise_bones)

		for step = 1, steps do
			local progress = steps == 1 and 0 or (step - 1) / (steps - 1)
			local offset = Vector3(0, 0, config.rise_height * progress)

			-- Fewer starting points the higher it gets, so the cloud thins out.
			local count = math.max(math.ceil(#rise_positions * (1 - progress)), 1)

			for i = 1, count do
				self:queue_effect(style.rise, rise_positions[i] + offset, t + config.rise_duration * progress)
			end
		end
	end
end

-- Removes everything that belongs to one enemy: what is planned, what is playing and what is drawn.
function M:stop_effect(owner)
	local waiting = {}

	for _, entry in ipairs(self._pending) do
		if entry.owner ~= owner then
			table.insert(waiting, entry)
		end
	end

	self._pending = waiting

	for i = #self._live, 1, -1 do
		local effect = self._live[i]

		if effect.owner == owner then
			if effect.id then
				World:effect_manager():kill(effect.id)
			end

			table.remove(self._live, i)
		end
	end

	for i = #self._drawings, 1, -1 do
		if self._drawings[i].owner == owner then
			table.remove(self._drawings, i)
		end
	end
end

-- Stops the oldest effects until there is room for one more, so that the newest kill always gets its effect.
function M:make_room(t)
	for i = #self._active, 1, -1 do
		if self._active[i].end_t <= t then
			table.remove(self._active, i)
		end
	end

	local limit = self.config.max_active_dissolves

	while limit and #self._active > 0 and #self._active >= limit do
		self:stop_effect(table.remove(self._active, 1))
	end
end

function M:play_effect(unit, look, t)
	local style = look.style
	local first = #self._pending + 1
	local owner = { end_t = t }

	-- Marks everything that is queued or drawn from here on.
	self._owner = owner

	if style.shape then
		self:add_drawing(unit, look, t)

		owner.end_t = t + style.duration
	else
		self:queue_particles(unit, look, t)
	end

	for i = first, #self._pending do
		local entry = self._pending[i]

		owner.end_t = math.max(owner.end_t, entry.t + (entry.lifetime or style.duration or self.config.effect_lifetime))
	end

	-- A kill without any effect must not stop the one of another enemy.
	if owner.end_t > t then
		self:make_room(t)

		table.insert(self._active, owner)
	end
end

function M:start_dissolve(record, t)
	local unit = record.unit

	-- Everything is read before the corpse is hidden, hidden units may stop animating their bones.
	if self:is_in_effect_range(unit:oobb():center()) then
		self:play_effect(unit, record.look, t)
	end

	record.hidden = true

	self:hide(unit)
	self:log_once("first dissolve", "First enemy dissolved in this level, the mod is working")
	self:debug("Dissolving " .. tostring(unit:base() and unit:base()._tweak_table))
end

-- Same call the game uses in EnemyManager:_upd_corpse_disposal. The destroy listener
-- (EnemyManager:on_enemy_destroyed) then updates the corpse counter by itself.
function M:delete(unit)
	local reason = self:is_corpse_needed(unit)

	if reason then
		self:debug("Left hidden corpse to the game: " .. reason)

		return
	end

	unit:base():set_slot(unit, 0)
end

-- Returns true when the record is finished.
function M:update_record(record, t)
	if not alive(record.unit) then
		return true
	end

	if not record.hidden then
		if not self.config.enabled then
			return true -- switched off during the delay
		end

		if t < record.hide_t then
			return false
		end

		if self:is_corpse_needed(record.unit) then
			return true
		end

		self:start_dissolve(record, t)

		return false
	end

	if t < record.delete_t then
		return false
	end

	self:delete(record.unit)

	return true
end

function M:update_records(t)
	local finished = {}

	for key, record in pairs(self._records) do
		-- One broken unit must neither crash the game nor block the queue.
		local success, result = pcall(self.update_record, self, record, t)

		if not success then
			self:log_once(tostring(result), "Error while dissolving: " .. tostring(result))
		end

		if not success or result then
			table.insert(finished, key)
		end
	end

	for _, key in ipairs(finished) do
		self._records[key] = nil
	end
end

function M:spawn_pending(t)
	local waiting = {}
	local spawned = 0

	for _, entry in ipairs(self._pending) do
		if t < entry.t or spawned >= self.config.max_effects_per_frame then
			table.insert(waiting, entry)
		else
			local ids = self:loaded_effect(entry.path)

			if ids then
				spawned = spawned + 1

				table.insert(self._live, {
					owner = entry.owner,
					id = World:effect_manager():spawn({
						effect = ids,
						position = entry.position,
						normal = math.UP
					}),
					end_t = entry.t + (entry.lifetime or self.config.effect_lifetime),
					cut_off = entry.lifetime ~= nil
				})
			end
		end
	end

	self._pending = waiting
end

-- Most effects end on their own, but looping ones (gold, electric) would stay forever and the "hold" glow has to
-- vanish at an exact moment.
function M:expire_effects(t)
	for i = #self._live, 1, -1 do
		local effect = self._live[i]

		if effect.end_t <= t then
			if effect.id and effect.cut_off then
				World:effect_manager():kill(effect.id)
			elseif effect.id then
				World:effect_manager():fade_kill(effect.id)
			end

			table.remove(self._live, i)
		end
	end
end

function M:update()
	self:apply_settings()
	self:load_queued_glows()

	if not next(self._records) and #self._pending == 0 and #self._live == 0 and #self._drawings == 0 then
		return
	end

	local t = self:time()

	self:update_records(t)
	self:expire_effects(t)
	self:spawn_pending(t)
	self:draw_all(t)
end
