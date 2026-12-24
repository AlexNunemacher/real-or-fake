--[[
	REAL OR FAKE - the small movements of the items: hands tick, wheels turn, heads tilt, lights pulse.
	Used by the client script ItemIdle (in the game) and by Studio/Tools/ItemLab.luau (to look at a moment of the movement while building).

	An item is a Model with an invisible part "Root" (PrimaryPart). Everything is placed relative to Root, so game code can move an item
	with item:PivotTo(...) or shrink it with item:ScaleTo(...) at any time.
	A moving piece is a child Model with the attribute Idle. Its pivot is the joint. Pieces can sit inside each other (hand on an arm).

	Idle = one or more moves, separated by ";". Times are seconds for one loop.
		turn AXIS DEGREES TIME [WAVE] [PHASE]     swings around the joint
		slide AXIS STUDS TIME [WAVE] [PHASE]      moves along an axis (ItemKit turns design units into studs)
		spin AXIS TIME                            keeps turning, one round in TIME (below 0 = the other way)
		tick AXIS STEPS TIME                      turns in STEPS jumps, one round in TIME (below 0 = the other way)
		glow LOW TIME [WAVE] [PHASE]              the piece gets darker down to LOW (0..1) and bright again. Above 1 = a short flash, for example 1.3
		frame NUMBER COUNT TIME                   only visible in picture NUMBER of COUNT, the whole film lasts TIME
	AXIS   x, y, z of the joint, or three numbers like 1,0.5,0
	WAVE   sine   there and back, both ways (normal)
	       up     only one way: from rest to the full value and back
	       pulse  one short move, then a long rest
	       hold   goes there, stays a while, comes back, rests
	       shake  a few quick wiggles, then a rest
	PHASE  0..1, where in the loop it starts
]]
local Motion = {}
local sin, cos, pi, rad, abs = math.sin, math.cos, math.pi, math.rad, math.abs
local AXES = { x = Vector3.xAxis, y = Vector3.yAxis, z = Vector3.zAxis }

local function smooth(k) return k * k * (3 - 2 * k) end
local WAVES = {
	sine = function(k) return sin(2 * pi * k) end,
	up = function(k) return (1 - cos(2 * pi * k)) / 2 end,
	pulse = function(k) return k < 0.3 and sin(pi * k / 0.3) ^ 2 or 0 end,
	hold = function(k) return k < 0.15 and smooth(k / 0.15) or k < 0.55 and 1 or k < 0.7 and smooth((0.7 - k) / 0.15) or 0 end,
	shake = function(k) return k < 0.4 and sin(2 * pi * 3 * k / 0.4) * (1 - k / 0.4) or 0 end,
}
Motion.WAVES = WAVES

local parsed = {}
function Motion.parse(text)
	if parsed[text] then return parsed[text] end
	local list = {}
	for _, one in string.split(text, ";") do
		local w = string.split((string.gsub(string.gsub(one, "^%s+", ""), "%s+", " ")), " ")
		if w[#w] == "" then table.remove(w) end
		if #w > 0 then
			local m = { kind = w[1] }
			local function axis(s)
				if AXES[s] then return AXES[s] end
				local x, y, z = string.match(s or "", "^([%-%d%.]+),([%-%d%.]+),([%-%d%.]+)$")
				assert(x, "unknown axis in '" .. text .. "'")
				return Vector3.new(tonumber(x) :: number, tonumber(y) :: number, tonumber(z) :: number).Unit
			end
			local function wave(i) m.wave = assert(WAVES[w[i] or "sine"], "unknown wave in '" .. text .. "'"); m.phase = tonumber(w[i + 1]) or 0 end
			if m.kind == "turn" then m.axis, m.by, m.time = axis(w[2]), rad(tonumber(w[3]) :: number), tonumber(w[4]); wave(5)
			elseif m.kind == "slide" then m.axis, m.by, m.time = axis(w[2]), tonumber(w[3]), tonumber(w[4]); wave(5)
			elseif m.kind == "spin" then m.axis, m.time = axis(w[2]), tonumber(w[3])
			elseif m.kind == "tick" then m.axis, m.steps, m.time = axis(w[2]), tonumber(w[3]), tonumber(w[4])
			elseif m.kind == "glow" then m.low, m.time = tonumber(w[2]), tonumber(w[3]); wave(4)
			elseif m.kind == "frame" then m.nr, m.count, m.time = tonumber(w[2]), tonumber(w[3]), tonumber(w[4])
			else error("unknown move '" .. tostring(w[1]) .. "' in '" .. text .. "'") end
			assert(m.time and m.time ~= 0, "a time is missing in '" .. text .. "'")
			table.insert(list, m)
		end
	end
	parsed[text] = list
	return list
end

-- where the piece is at time t, relative to its rest place
local function offset(moves, t, scale)
	local cf = CFrame.identity
	for _, m in moves do
		if m.kind == "turn" then cf *= CFrame.fromAxisAngle(m.axis, m.by * m.wave((t / m.time + m.phase) % 1))
		elseif m.kind == "slide" then cf *= CFrame.new(m.axis * (m.by * scale * m.wave((t / m.time + m.phase) % 1)))
		elseif m.kind == "spin" then cf *= CFrame.fromAxisAngle(m.axis, 2 * pi * ((t / m.time) % 1))
		elseif m.kind == "tick" then cf *= CFrame.fromAxisAngle(m.axis, 2 * pi / m.steps * math.floor((t / m.time % 1) * m.steps))
		end
	end
	return cf
end

-- reads an item once. Call it while the item is at rest
function Motion.rig(model)
	local root = model.PrimaryPart
	if not root then return nil end
	local r = { model = model, root = root, limbs = {}, base = model:GetScale(), parts = 0 }
	local function walk(m, up, upCF, limb)
		for _, c in m:GetChildren() do
			if c:IsA("Model") then
				local idle = c:GetAttribute("Idle")
				if idle then
					local joint = c:GetPivot()
					local l = { model = c, up = up, rel = upCF:ToObjectSpace(joint), joint = joint, moves = Motion.parse(idle), parts = {}, off = {}, shine = {}, now = nil }
					for _, q in l.moves do
						if q.kind == "glow" then l.glow = q elseif q.kind == "frame" then l.frame = q else l.moving = true end
					end
					table.insert(r.limbs, l)
					walk(c, #r.limbs, joint, l)
				else
					walk(c, up, upCF, limb)
				end
			elseif c:IsA("BasePart") then
				if limb then
					table.insert(limb.parts, c)
					table.insert(limb.off, limb.joint:ToObjectSpace(c.CFrame))
					limb.shine[c] = { c.Color, c:GetAttribute("Seen") or c.Transparency } -- Seen: a picture of a film that is hidden now
					r.parts += 1
				end
				walk(c, up, upCF, limb)
			end
		end
	end
	walk(model, 0, root.CFrame, nil)
	return r
end

-- puts all moving pieces where they are at time t. parts, places: lists for workspace:BulkMoveTo
function Motion.pose(r, t, parts, places)
	local scale = r.model:GetScale() / r.base
	local all = r.root.CFrame
	for _, l in r.limbs do
		local up = l.up == 0 and all or r.limbs[l.up].now
		local rel = scale == 1 and l.rel or l.rel.Rotation + l.rel.Position * scale
		l.now = up * rel
		if l.moving then l.now *= offset(l.moves, t, r.model:GetScale()) end
		if l.moving or l.up ~= 0 then
			for i, p in l.parts do
				local o = l.off[i]
				table.insert(parts, p)
				table.insert(places, l.now * (scale == 1 and o or o.Rotation + o.Position * scale))
			end
		end
		if l.glow then
			local g = l.glow
			local k = math.floor((g.low + (1 - g.low) * (1 - abs(g.wave((t / g.time + g.phase) % 1)))) * 16 + 0.5) / 16
			if k ~= l.lit then
				l.lit = k
				for p, was in l.shine do p.Color = Color3.new(math.min(was[1].R * k, 1), math.min(was[1].G * k, 1), math.min(was[1].B * k, 1)) end
			end
		end
		if l.frame then
			local f = l.frame
			local on = math.floor((t / f.time % 1) * f.count) + 1 == f.nr
			if on ~= l.on then
				l.on = on
				for p, was in l.shine do p.Transparency = on and was[2] or 1 end
			end
		end
	end
end

return Motion
