-- More styles that are drawn by the mod itself: lightning, snap, dna, portal, shockwave and firework.
-- Same rules as in shapes.lua: everything is read from the unit in advance, the returned function only draws.

local M = DissolveEnemies

local new_brush, set_paint = M.draw_tools.new_brush, M.draw_tools.set_paint
local random_between, draw_ring = M.draw_tools.random_between, M.draw_tools.draw_ring

local function clamped(value)
	return math.min(math.max(value, 0), 1)
end

-- A bright line with a soft one around it, the drawn counterpart to the lights.
local function new_line(look)
	return { core = new_brush(), glow = new_brush(), look = look }
end

local function set_line(line, color, strength)
	local alpha = line.look.opacity * strength

	set_paint(line.core, color, math.min(alpha * 0.95, 0.98))
	set_paint(line.glow, color, math.min(alpha * 0.25, 0.98))
end

local function draw_line(line, from, to, radius)
	-- Cylinders need a length.
	if mvector3.distance(from, to) > 0.5 then
		line.core:cylinder(from, to, radius)
		line.glow:cylinder(from, to, radius * 3)
	end
end

-- Lights of the body and what is known about their extent.
local function read_body(self, unit)
	local positions = self:silhouette_positions(unit)
	local lowest, highest = math.huge, -math.huge
	local middle = Vector3(0, 0, 0)

	for _, position in ipairs(positions) do
		lowest, highest = math.min(lowest, position.z), math.max(highest, position.z)
		middle = middle + position * (1 / #positions)
	end

	local radius = 25

	for _, position in ipairs(positions) do
		radius = math.max(radius, Vector3(position.x - middle.x, position.y - middle.y, 0):length() + 12)
	end

	return {
		positions = positions,
		middle = middle,
		lowest = lowest,
		height = math.max(highest - lowest, 1),
		radius = radius,
		ground = math.min(unit:position().z, lowest)
	}
end

local BOLT_HEIGHT = 450
local BOLT_TIME = 0.35
local BOLT_STEPS = 12
local BOLT_CHANGES = 0.05 -- seconds until the lightning takes a new path
local ARCS = 7

local function random_offset(size)
	return Vector3(random_between(-size, size), random_between(-size, size), random_between(-size, size))
end

-- Points of a jagged line.
local function jagged_path(from, to, steps, size)
	local path = { from }

	for i = 1, steps - 1 do
		path[i + 1] = from + (to - from) * (i / steps) + random_offset(size)
	end

	path[steps + 1] = to

	return path
end

-- A bolt strikes from above, small ones leap out of the glowing body, then it turns into sparks.
function M.shapes.lightning(self, unit, look, duration, t)
	local body = read_body(self, unit)
	local positions = body.positions
	local hold, sparks = self:glow_effect("hold", look), self:glow_effect("sparks", look)
	local head = positions[1]

	for _, position in ipairs(positions) do
		if position.z > head.z then
			head = position
		end

		self:queue_effect(hold, position, t, duration)
		self:queue_effect(sparks, position, t + duration, 1.2)
	end

	self:queue_effect(self:glow_effect("burst", look), head, t, 1.5)

	local sky = head + Vector3(random_between(-90, 90), random_between(-90, 90), BOLT_HEIGHT)
	local line = new_line(look)
	local paths, next_change = {}, 0

	return function(age)
		if age >= next_change then
			next_change = age + BOLT_CHANGES
			paths = {}

			if age < BOLT_TIME then
				local bolt = jagged_path(sky, head, BOLT_STEPS, 20)
				local fork = bolt[math.random(3, 8)]

				table.insert(paths, { points = bolt, radius = 2.2 })
				table.insert(paths, {
					points = jagged_path(fork, fork + Vector3(random_between(-110, 110), random_between(-110, 110), -110), 5, 12),
					radius = 1
				})
			end

			for _ = 1, ARCS do
				-- Away from the body, in front of its light they would not be visible.
				local from = positions[math.random(#positions)]
				local outwards = Rotation(random_between(0, 360), 0, 0):y() * random_between(50, 95)

				table.insert(paths, {
					points = jagged_path(from, from + outwards + Vector3(0, 0, random_between(-35, 45)), 5, 9),
					radius = 0.8
				})
			end
		end

		set_line(line, look.color, random_between(0.6, 1))

		for _, path in ipairs(paths) do
			for i = 2, #path.points do
				draw_line(line, path.points[i - 1], path.points[i], path.radius)
			end
		end
	end
end

local SNAP_SWEEP = 1.1 -- seconds until the whole body is gone
local FLAKES_PER_LIGHT = 3
local MAX_FLAKES = 140

-- Horizontal direction across the view, so that the wind is always seen from the side.
local function wind_direction(position)
	local camera_position = managers.viewport:get_current_camera_position()
	local view = camera_position and position - camera_position or Vector3(0, 1, 0)
	local wind = Vector3(view.y, -view.x, 0)

	if wind:length() < 1 then
		wind = Vector3(1, 0, 0)
	end

	return wind:normalized() * (math.random() < 0.5 and 1 or -1)
end

-- The body crumbles from one side to the other and the wind carries the flakes away.
function M.shapes.snap(self, unit, look, duration, t)
	local body = read_body(self, unit)
	local hold = self:glow_effect("hold", look)
	local wind = wind_direction(body.middle)
	local first, last = math.huge, -math.huge
	local along = {}

	for i, position in ipairs(body.positions) do
		local offset = position - body.middle

		along[i] = offset.x * wind.x + offset.y * wind.y
		first, last = math.min(first, along[i]), math.max(last, along[i])
	end

	local groups = {}

	for i, shade in ipairs({ 1, 0.6 }) do
		groups[i] = { brush = new_brush(), shade = shade, spin = random_between(200, 400), flakes = {} }
	end

	local count = 0

	for i, position in ipairs(body.positions) do
		-- The side the wind blows to goes first, otherwise the flakes would fly through the rest of the body.
		local start_t = 0.15 + SNAP_SWEEP * (last - along[i]) / math.max(last - first, 1) + random_between(0, 0.12)

		self:queue_effect(hold, position, t, start_t)

		for _ = 1, FLAKES_PER_LIGHT do
			if count < MAX_FLAKES then
				count = count + 1

				table.insert(groups[count % #groups + 1].flakes, {
					start = position + random_offset(9),
					start_t = start_t - 0.05,
					life = math.min(random_between(0.8, 1.3), duration - start_t),
					velocity = wind * random_between(40, 110) + Vector3(0, 0, random_between(10, 70)),
					gust = wind * random_between(60, 130) + Vector3(0, 0, random_between(-20, 45)),
					size = random_between(1.5, 4)
				})
			end
		end
	end

	return function(age)
		for _, group in ipairs(groups) do
			set_paint(group.brush, look.color, math.min(look.opacity * 0.9, 0.98), group.shade)

			local rotation = Rotation(age * group.spin, age * group.spin * 0.7, 0)
			local x, y, z = rotation:x(), rotation:y(), rotation:z()

			for _, flake in ipairs(group.flakes) do
				local flake_t = age - flake.start_t

				if flake_t > 0 and flake_t < flake.life then
					local size = flake.size * (1 - (flake_t / flake.life) ^ 2)
					local position = flake.start + flake.velocity * flake_t + flake.gust * (flake_t * flake_t)

					group.brush:box(position, x * size, y * size, z * (size * 0.4))
				end
			end
		end
	end
end

local DNA_RADIUS = 24
local DNA_STEPS = 24
local DNA_TURN = 26 -- degrees from one step to the next
local DNA_GROW_TIME = 0.7

-- A double helix grows out of the glowing body, turns and fades while it rises.
function M.shapes.dna(self, unit, look, duration, t)
	local body = read_body(self, unit)
	local hold = self:glow_effect("hold", look)
	local height = math.max(body.height, 120) + 15
	local foot = Vector3(body.middle.x, body.middle.y, body.lowest)
	local steps = {}

	for _, position in ipairs(body.positions) do
		self:queue_effect(hold, position, t, 0.1 + DNA_GROW_TIME * (position.z - body.lowest) / height)
	end

	for i = 0, DNA_STEPS do
		steps[i + 1] = { direction = Rotation(i * DNA_TURN, 0, 0):y(), z = height * i / DNA_STEPS }
	end

	local first, second, rungs = new_line(look), new_line(look), new_brush()

	return function(age, fade)
		local grown = height * clamped((age - 0.1) / DNA_GROW_TIME)
		local rise = 70 * (1 - fade) ^ 2
		local rotation = Rotation(age * 150, 0, 0)
		local x, y = rotation:x() * DNA_RADIUS, rotation:y() * DNA_RADIUS
		local previous_left, previous_right

		set_line(first, look.color, fade)
		set_line(second, look.core_color or look.color, fade)
		set_paint(rungs, look.color, math.min(look.opacity * 0.45 * fade, 0.98))

		for i, step in ipairs(steps) do
			if step.z > grown then
				break
			end

			local axis = foot + Vector3(0, 0, step.z + rise)
			local offset = x * step.direction.x + y * step.direction.y
			local left, right = axis + offset, axis - offset

			if previous_left then
				draw_line(first, previous_left, left, 1.3)
				draw_line(second, previous_right, right, 1.3)
			end

			if i % 2 == 0 then
				rungs:cylinder(left, right, 0.7)
				first.core:sphere(left, 2.4)
				second.core:sphere(right, 2.4)
			end

			previous_left, previous_right = left, right
		end
	end
end

-- Movement of assets/body_sink.effect: it speeds up evenly to SINK_SPEED within SINK_TIME.
local SINK_SPEED = 300
local SINK_TIME = 1.4
local PORTAL_OPENS = 0.25
local PORTAL_CLOSES = 0.35
local PORTAL_SPIRALS = 3

-- A portal opens on the ground and swallows the body.
function M.shapes.portal(self, unit, look, duration, t)
	local body = read_body(self, unit)
	local sink = self:glow_effect("sink", look)
	local center = Vector3(body.middle.x, body.middle.y, body.ground + 2)

	for _, position in ipairs(body.positions) do
		-- Every light ends when it reaches the ground, so none of them shows up on the floor below.
		local reach_t = math.sqrt(2 * SINK_TIME * math.max(position.z - center.z, 0) / SINK_SPEED)

		self:queue_effect(sink, position, t, math.max(math.min(reach_t, SINK_TIME), 0.1))
	end

	local line, hole = new_line(look), new_brush()

	return function(age)
		local open = math.min(clamped(age / PORTAL_OPENS), clamped((duration - age) / PORTAL_CLOSES))
		local radius = (body.radius + 10) * open

		if radius < 1 then
			return
		end

		set_paint(hole, { 0, 0, 0 }, 1)
		hole:cylinder(center - Vector3(0, 0, 1), center, radius)

		set_line(line, look.color, 1)
		draw_ring(line.core, line.glow, center, radius, 1.6, 6)

		-- Arms that spiral into the hole.
		for arm = 1, PORTAL_SPIRALS do
			local previous

			for step = 0, 6 do
				local angle = arm / PORTAL_SPIRALS * 360 + step * 28 - age * 260
				local point = center + Vector3(0, 0, 1) + Rotation(angle, 0, 0):y() * (radius * (1 - step / 7))

				if previous then
					draw_line(line, previous, point, 0.6)
				end

				previous = point
			end
		end
	end
end

local WAVE_RADIUS = 280
local WAVE_FLASH = 0.15 -- seconds until the body bursts
local WAVES = { { delay = 0, size = 1, height = 4 }, { delay = 0.14, size = 0.7, height = 4 } }

-- The body flashes, bursts into sparks and rings race over the ground.
function M.shapes.shockwave(self, unit, look, duration, t)
	local body = read_body(self, unit)
	local hold, sparks, burst = self:glow_effect("hold", look), self:glow_effect("sparks", look), self:glow_effect("burst", look)
	local center = Vector3(body.middle.x, body.middle.y, body.ground)

	for _, position in ipairs(body.positions) do
		self:queue_effect(hold, position, t, WAVE_FLASH)
		self:queue_effect(sparks, position, t + WAVE_FLASH, 1.2)
	end

	self:queue_effect(burst, body.middle, t + WAVE_FLASH, 1.5)

	local lines = {}

	for i = 1, #WAVES do
		lines[i] = new_line(look)
	end

	return function(age)
		for i, wave in ipairs(WAVES) do
			local progress = (age - WAVE_FLASH - wave.delay) / (duration - WAVE_FLASH - wave.delay)

			if progress > 0 and progress < 1 then
				-- Fast at first, then slower.
				local radius = 10 + WAVE_RADIUS * wave.size * (1 - (1 - progress) ^ 3)
				local strength = (1 - progress) * wave.size

				set_line(lines[i], look.color, strength)
				draw_ring(lines[i].core, lines[i].glow, center + Vector3(0, 0, wave.height), radius, 0.5 + 2 * strength, 1.5 + 7 * strength)
			end
		end
	end
end

local ROCKET_HEIGHT = 300
local ROCKET_START = 0.25
local ROCKET_TIME = 0.75
local STARS = 48
local STAR_DRAG = 2.4
local STAR_GRAVITY = 65 -- in cm/s²

-- Free space above a position, so that the rocket does not explode behind the ceiling.
local function free_height(position, height)
	local ray = World:raycast("ray", position, position + Vector3(0, 0, height + 40), "slot_mask", managers.slot:get_mask("world_geometry"))

	return ray and math.max(ray.distance - 40, 0) or height
end

-- The body shrinks into a ball that shoots up and explodes into coloured stars.
function M.shapes.firework(self, unit, look, duration, t)
	local body = read_body(self, unit)
	local hold, burst = self:glow_effect("hold", look), self:glow_effect("burst", look)
	local height = free_height(body.middle, ROCKET_HEIGHT)
	local top = body.middle + Vector3(0, 0, height)
	local explode_t = ROCKET_START + ROCKET_TIME

	for _, position in ipairs(body.positions) do
		-- The parts furthest from the middle disappear first.
		local distance = mvector3.distance(position, body.middle) / math.max(body.height, 1)

		self:queue_effect(hold, position, t, ROCKET_START * (1.2 - clamped(distance)))
	end

	self:queue_effect(burst, body.middle, t + ROCKET_START, 1.5)
	self:queue_effect(burst, top, t + explode_t, 1.5)

	-- Every other star has the colour of the kill, the rest is mixed.
	local groups = { { line = new_line(look), color = look.color, stars = {} } }

	for i = 2, 4 do
		groups[i] = { line = new_line(look), color = self.colors[math.random(#self.colors)].rgb, stars = {} }
	end

	for i = 1, STARS do
		local group = i % 2 == 0 and groups[1] or groups[math.random(2, #groups)]

		-- Evenly spread over a sphere.
		local up = 1 - 2 * (i - 0.5) / STARS
		local direction = Rotation(i * 137.5, 0, 0):y() * math.sqrt(1 - up * up) + Vector3(0, 0, up)

		table.insert(group.stars, direction * random_between(260, 380))
	end

	local rocket = new_line(look)

	local function rocket_position(rocket_t)
		return body.middle + Vector3(0, 0, height * (1 - (1 - clamped(rocket_t / ROCKET_TIME)) ^ 2))
	end

	local function star_position(velocity, star_t)
		star_t = math.max(star_t, 0)

		return top + velocity * ((1 - math.exp(-STAR_DRAG * star_t)) / STAR_DRAG) - Vector3(0, 0, STAR_GRAVITY * star_t * star_t)
	end

	return function(age, fade)
		local rocket_t = age - ROCKET_START

		if rocket_t > 0 and age < explode_t then
			local position = rocket_position(rocket_t)

			set_line(rocket, look.color, 1)
			rocket.core:sphere(position, 4)
			rocket.glow:sphere(position, 9)

			draw_line(rocket, rocket_position(rocket_t - 0.12), position, 1.6)
		end

		local star_t = age - explode_t

		if star_t <= 0 then
			return
		end

		for _, group in ipairs(groups) do
			set_line(group.line, group.color, fade)

			for _, velocity in ipairs(group.stars) do
				draw_line(group.line, star_position(velocity, star_t - 0.15), star_position(velocity, star_t), 0.3 + 0.7 * fade)
			end
		end
	end
end
