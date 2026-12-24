-- Styles that are drawn by the mod itself instead of being played as an effect:
-- hitbox, skeleton, hologram, voxel, beam and black_hole. The others are in shapes_animated.lua.
--
-- Every entry of M.shapes prepares a shape while the corpse is still readable and returns a function that draws
-- it. That function gets the seconds since the start and must not touch the unit, it may be deleted by then.

local M = DissolveEnemies

local FADE_TIME = 0.5

-- from, to: the two bones a part lies between.
-- width, depth: half extents in cm, sideways and front to back.
-- before, after: continue past the bones by this share of the distance between them, because the head and
-- forearm bones sit at the start of the body part and the legs would end at the ankle.
local PARTS = {
	{ from = "Neck", to = "Head", width = 10, depth = 12, after = 2 },
	{ from = "Spine1", to = "Neck", width = 21, depth = 14 },
	{ from = "Hips", to = "Spine1", width = 18, depth = 13, before = 0.3 },
	{ from = "LeftArm", to = "LeftForeArm", width = 7, depth = 7 },
	{ from = "LeftForeArm", to = "LeftForeArm", start = "LeftArm", width = 6, depth = 6, after = 1.2 },
	{ from = "RightArm", to = "RightForeArm", width = 7, depth = 7 },
	{ from = "RightForeArm", to = "RightForeArm", start = "RightArm", width = 6, depth = 6, after = 1.2 },
	{ from = "LeftUpLeg", to = "LeftLeg", width = 9, depth = 10 },
	{ from = "LeftLeg", to = "LeftFoot", width = 7, depth = 8, after = 0.2 },
	{ from = "RightUpLeg", to = "RightLeg", width = 9, depth = 10 },
	{ from = "RightLeg", to = "RightFoot", width = 7, depth = 8, after = 0.2 }
}

-- Lines of the "skeleton" style. extend: see silhouette_chains in config.lua
local SKELETON = {
	{ bones = { "Hips", "Spine", "Spine1", "Spine2", "Neck", "Head" }, extend = 1 },
	{ bones = { "Neck", "LeftArm", "LeftForeArm" }, extend = 0.9 },
	{ bones = { "Neck", "RightArm", "RightForeArm" }, extend = 0.9 },
	{ bones = { "Hips", "LeftUpLeg", "LeftLeg", "LeftFoot" } },
	{ bones = { "Hips", "RightUpLeg", "RightLeg", "RightFoot" } }
}

M._drawings = M._drawings or {}
M.shapes = {}

local function new_brush()
	return Draw:brush(Color(0, 1, 1, 1), "VertexColor")
end

-- "normal" ignores the alpha value and draws solid shapes. For transparency the game itself always uses
-- "opacity_add" (WeaponLaser, TripMineBase), which adds the colour to the picture.
local function set_paint(brush, color, alpha, shade)
	shade = (shade or 1) / 255

	brush:set_blend_mode(alpha < 1 and "opacity_add" or "normal")
	brush:set_color(Color(math.min(alpha, 1), color[1] * shade, color[2] * shade, color[3] * shade))
end

local function random_between(min, max)
	return min + (max - min) * math.random()
end

local function bone_position(unit, bone_name)
	local bone = unit:get_object(Idstring(bone_name))

	return bone and bone:position()
end

-- A box between two points. sideways is the direction its width should point to.
local function box_between(from, to, sideways, width, depth)
	local half_length = (to - from) * 0.5
	local direction = half_length:normalized()
	local front = direction:cross(sideways)

	-- The part itself points sideways (a stretched out arm), any other direction will do.
	if front:length() < 0.1 then
		front = direction:cross(math.abs(direction.z) < 0.9 and Vector3(0, 0, 1) or Vector3(1, 0, 0))
	end

	front = front:normalized()

	return {
		center = from + half_length,
		x = front:cross(direction):normalized() * width,
		y = front * depth,
		z = half_length
	}
end

-- One box for every body part, built from the skeleton. Their thickness is an estimate. The collision bodies of the
-- unit are no alternative, in the game only the head and one large box around the torso showed up.
function M:body_boxes(unit)
	local boxes = {}
	local left, right = bone_position(unit, "LeftArm"), bone_position(unit, "RightArm")
	local sideways = left and right and mvector3.distance(left, right) > 1 and (right - left):normalized() or Vector3(1, 0, 0)

	for _, part in ipairs(PARTS) do
		-- With start the part lies behind its bone, in the direction it is reached from.
		local start = bone_position(unit, part.start or part.from)
		local from, to = bone_position(unit, part.from), bone_position(unit, part.to)

		if start and from and to and mvector3.distance(start, to) > 1 then
			local segment = to - start

			from = from - segment * (part.before or 0)
			to = to + segment * (part.after or 0)

			table.insert(boxes, box_between(from, to, sideways, part.width, part.depth))
		end
	end

	-- Models without the expected bones.
	if #boxes == 0 then
		local oobb = unit:oobb()

		table.insert(boxes, { center = oobb:center(), x = oobb:x(), y = oobb:y(), z = oobb:z() })
	end

	self:log_once("body boxes", "Body: " .. #boxes .. " of " .. #PARTS .. " parts found")

	return boxes
end

function M.shapes.hitbox(self, unit, look)
	local boxes = self:body_boxes(unit)
	local brush = new_brush()

	return function(age, fade)
		set_paint(brush, look.color, look.opacity * fade)

		for _, box in ipairs(boxes) do
			brush:box(box.center, box.x, box.y, box.z)
		end
	end
end

function M.shapes.skeleton(self, unit, look)
	local lines, joints = {}, {}

	for _, chain in ipairs(SKELETON) do
		local previous, before_previous

		for _, bone_name in ipairs(chain.bones) do
			local position = bone_position(unit, bone_name)

			if position then
				-- Cylinders need a length.
				if previous and mvector3.distance(previous, position) > 1 then
					table.insert(lines, { previous, position })
				end

				table.insert(joints, position)

				before_previous, previous = previous, position
			end
		end

		if chain.extend and before_previous and mvector3.distance(before_previous, previous) > 1 then
			local tip = previous + (previous - before_previous) * chain.extend

			table.insert(lines, { previous, tip })
			table.insert(joints, tip)
		end
	end

	if #lines == 0 then
		return self.shapes.hitbox(self, unit, look)
	end

	local core, glow = new_brush(), new_brush()

	return function(age, fade)
		local alpha = look.opacity * fade

		set_paint(core, look.color, alpha)
		set_paint(glow, look.color, alpha * 0.25)

		for _, line in ipairs(lines) do
			core:cylinder(line[1], line[2], 0.8)
			glow:cylinder(line[1], line[2], 2.4)
		end

		for _, joint in ipairs(joints) do
			core:sphere(joint, 2.2)
		end
	end
end

local SLICE_DISTANCE = 6
local MAX_SLICES = 80

function M.shapes.hologram(self, unit, look, duration)
	local slices = {}
	local lowest, highest = math.huge, -math.huge

	for _, box in ipairs(self:body_boxes(unit)) do
		local length = box.z:length() * 2
		local count = math.max(math.floor(length / SLICE_DISTANCE), 1)
		local thickness = box.z * (1 / length)

		for i = 1, count do
			if #slices < MAX_SLICES then
				local center = box.center + box.z * ((i - 0.5) / count * 2 - 1)

				lowest, highest = math.min(lowest, center.z), math.max(highest, center.z)

				table.insert(slices, { center = center, x = box.x, y = box.y, z = thickness })
			end
		end
	end

	local dim, bright = new_brush(), new_brush()

	return function(age, fade)
		-- Drops out for single frames.
		if math.random() < 0.05 then
			return
		end

		local alpha = math.min(look.opacity * random_between(0.55, 1), 0.98)

		set_paint(dim, look.color, alpha * 0.6)
		set_paint(bright, look.color, alpha)

		-- A brighter band climbs up the body, and now and then a part of the picture jumps sideways.
		local height = highest - lowest
		local band = lowest + height * (age / 0.8 % 1)
		local glitch = math.random() < 0.1 and lowest + height * math.random()
		local jump = glitch and Vector3(random_between(-9, 9), random_between(-9, 9), 0)

		for _, slice in ipairs(slices) do
			-- At the end more and more lines are missing.
			if fade >= 1 or math.random() < fade then
				local z = slice.center.z
				local center = glitch and math.abs(z - glitch) < 12 and slice.center + jump or slice.center

				local brush = math.abs(z - band) < 10 and bright or dim

				brush:box(center, slice.x, slice.y, slice.z)
			end
		end
	end
end

local VOXEL_SIZE = 13 -- edge length in cm
local VOXEL_HOLD = 0.15 -- seconds until the body bursts
local VOXEL_GRAVITY = 700 -- in cm/s²
local VOXEL_SHADES = { 1, 0.72, 0.48 } -- without light and shadow cubes of one colour would look like a single blob
local MAX_VOXELS = 90

function M.shapes.voxel(self, unit, look)
	local half = VOXEL_SIZE * 0.46
	local ground = unit:position().z + half
	local middle = unit:oobb():center()
	local groups = {}

	for i, shade in ipairs(VOXEL_SHADES) do
		groups[i] = { brush = new_brush(), shade = shade, spin = random_between(150, 260), cubes = {} }
	end

	local count = 0

	for _, box in ipairs(self:body_boxes(unit)) do
		local cells = {}

		for _, axis in ipairs({ "x", "y", "z" }) do
			cells[axis] = math.max(math.floor(box[axis]:length() * 2 / VOXEL_SIZE + 0.5), 1)
		end

		local axes = { x = box.x:normalized() * half, y = box.y:normalized() * half, z = box.z:normalized() * half }

		for ix = 1, cells.x do
			for iy = 1, cells.y do
				for iz = 1, cells.z do
					if count < MAX_VOXELS then
						local start = box.center + box.x * ((ix - 0.5) / cells.x * 2 - 1) + box.y * ((iy - 0.5) / cells.y * 2 - 1)
							+ box.z * ((iz - 0.5) / cells.z * 2 - 1)
						local outwards = Vector3(start.x - middle.x, start.y - middle.y, 0)
						local speed = random_between(1.5, 4)
						local velocity = Vector3(
							outwards.x * speed + random_between(-35, 35),
							outwards.y * speed + random_between(-35, 35),
							random_between(40, 230)
						)

						-- Falling is a formula, so nothing has to be simulated and the landing is known in advance.
						local drop = math.max(velocity.z * velocity.z + 2 * VOXEL_GRAVITY * (start.z - ground), 0)

						table.insert(groups[count % #groups + 1].cubes, {
							start = start,
							velocity = velocity,
							axes = axes,
							land_t = (velocity.z + math.sqrt(drop)) / VOXEL_GRAVITY
						})

						count = count + 1
					end
				end
			end
		end
	end

	return function(age, fade)
		-- The cubes shrink instead of becoming transparent.
		local size = half * fade
		local fly_t = age - VOXEL_HOLD
		local rest_x, rest_y, rest_z = Vector3(size, 0, 0), Vector3(0, size, 0), Vector3(0, 0, size)

		for _, group in ipairs(groups) do
			set_paint(group.brush, look.color, look.opacity, group.shade)

			local rotation = Rotation(age * group.spin, age * group.spin * 0.7, 0)
			local spin_x, spin_y, spin_z = rotation:x() * size, rotation:y() * size, rotation:z() * size

			for _, cube in ipairs(group.cubes) do
				if fly_t <= 0 then
					group.brush:box(cube.start, cube.axes.x, cube.axes.y, cube.axes.z)
				else
					local cube_t = math.min(fly_t, cube.land_t)
					local fall = Vector3(0, 0, 0.5 * VOXEL_GRAVITY * cube_t * cube_t)
					local position = cube.start + cube.velocity * cube_t - fall

					if fly_t < cube.land_t then
						group.brush:box(position, spin_x, spin_y, spin_z)
					else
						group.brush:box(position, rest_x, rest_y, rest_z)
					end
				end
			end
		end
	end
end

local RING_SEGMENTS = 28
local ring_directions

-- A ring from short tubes, because a flat cylinder would be a filled disc.
local function draw_ring(core, glow, center, radius, core_radius, glow_radius)
	if not ring_directions then
		ring_directions = {}

		for i = 1, RING_SEGMENTS do
			ring_directions[i] = Rotation(i / RING_SEGMENTS * 360, 0, 0):y()
		end
	end

	local previous = center + ring_directions[RING_SEGMENTS] * radius

	for _, direction in ipairs(ring_directions) do
		local position = center + direction * radius

		core:cylinder(previous, position, core_radius)
		glow:cylinder(previous, position, glow_radius)

		previous = position
	end
end

-- For shapes_animated.lua
M.draw_tools = {
	new_brush = new_brush,
	set_paint = set_paint,
	random_between = random_between,
	draw_ring = draw_ring
}

-- The body glows and a ring of light climbs up. Where it passes, the light turns into rising sparks.
function M.shapes.beam(self, unit, look, duration, t)
	local positions = self:silhouette_positions(unit)
	local hold, sparks = self:glow_effect("hold", look), self:glow_effect("sparks", look)
	local lowest, highest = math.huge, -math.huge
	local middle = unit:oobb():center()
	local radius = 25

	for _, position in ipairs(positions) do
		lowest, highest = math.min(lowest, position.z), math.max(highest, position.z)
		radius = math.max(radius, Vector3(position.x - middle.x, position.y - middle.y, 0):length() + 12)
	end

	local height = math.max(highest - lowest, 1)

	for _, position in ipairs(positions) do
		local passed = 0.1 + (duration - 0.1) * (position.z - lowest) / height

		self:queue_effect(hold, position, t, passed)
		self:queue_effect(sparks, position, t + passed, 1.2)
	end

	local core, glow = new_brush(), new_brush()

	return function(age)
		local z = lowest + height * math.max(age - 0.1, 0) / (duration - 0.1)

		set_paint(core, look.color, math.min(look.opacity * 0.95, 0.98))
		set_paint(glow, look.color, math.min(look.opacity * 0.25, 0.98))

		draw_ring(core, glow, Vector3(middle.x, middle.y, z), radius, 1, 3)
	end
end

-- Streaks of light spiral into a black ball in the middle of the body, then it bursts.
function M.shapes.black_hole(self, unit, look, duration, t)
	local positions = self:silhouette_positions(unit)
	local hold, burst = self:glow_effect("hold", look), self:glow_effect("burst", look)
	local middle = Vector3(0, 0, 0)

	for _, position in ipairs(positions) do
		middle = middle + position * (1 / #positions)

		self:queue_effect(hold, position, t, 0.15)
	end

	self:queue_effect(burst, middle, t + duration, 1.5)

	local offsets = {}

	for i, position in ipairs(positions) do
		local offset = position - middle

		table.insert(offsets, offset)

		-- A few more streaks beside the skeleton, so that it looks like a body and not like a stick figure.
		if i % 2 == 0 then
			table.insert(offsets, offset + Vector3(random_between(-9, 9), random_between(-9, 9), random_between(-9, 9)))
		end
	end

	local streaks, rim, ball = new_brush(), new_brush(), new_brush()

	-- All streaks turn by the same angle, so two rotations per frame are enough for all of them.
	local function spiral(age)
		local progress = math.min(math.max(age / duration, 0), 1) ^ 2
		local rotation = Rotation(progress * 300, 0, 0)
		local x, y, scale = rotation:x(), rotation:y(), 1 - progress

		return function(offset)
			return middle + (x * offset.x + y * offset.y + Vector3(0, 0, offset.z)) * scale
		end
	end

	return function(age)
		local head, tail = spiral(age), spiral(age - 0.12)
		local size = 3 + 11 * age / duration

		set_paint(streaks, look.color, math.min(look.opacity * 0.9, 0.98))
		set_paint(rim, look.color, math.min(look.opacity * 0.4, 0.98))
		set_paint(ball, { 0, 0, 0 }, 1)

		for _, offset in ipairs(offsets) do
			local from, to = head(offset), tail(offset)

			-- Cylinders need a length, at the start nothing moves yet.
			if mvector3.distance(from, to) < 2 then
				to = from + Vector3(0, 0, 2)
			end

			streaks:cylinder(from, to, 1.6)
		end

		ball:sphere(middle, size)
		rim:sphere(middle, size + 2.5)
	end
end

function M:add_drawing(unit, look, t)
	local duration = look.style.duration

	table.insert(self._drawings, {
		owner = self._owner,
		draw = self.shapes[look.style.shape](self, unit, look, duration, t),
		start_t = t,
		end_t = t + duration
	})
end

-- Brushes only draw for a single frame, so this runs in every update.
function M:draw_all(t)
	for i = #self._drawings, 1, -1 do
		local drawing = self._drawings[i]
		local time_left = drawing.end_t - t
		local finished = time_left <= 0

		if not finished then
			local success, message = pcall(drawing.draw, t - drawing.start_t, math.min(time_left / FADE_TIME, 1))

			if not success then
				self:log_once(tostring(message), "Error while drawing: " .. tostring(message))
			end

			finished = not success
		end

		if finished then
			table.remove(self._drawings, i)
		end
	end
end
