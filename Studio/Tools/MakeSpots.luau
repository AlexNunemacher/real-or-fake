--!native
--!optimize 2
-- (draft, the header comes when it works)
return function(MapBuilder)
	local Items, Kit = require(MapBuilder.Collection), require(MapBuilder.Kit)
	local Motion = require(game:GetService("ReplicatedStorage").ItemMotion)
	local V = Vector3.new
	local cross, dot = vector.cross, vector.dot
	local floor, abs, min, max, ceil, clamp, rad, deg = math.floor, math.abs, math.min, math.max, math.ceil, math.clamp, math.rad, math.deg
	local KINDS = { "count", "color", "label", "seams" }
	local WIDER = 1.4 -- the ring is so much wider than the place. Inspector draws it at 0.72 of its sheet, so it lies just around it
	local TALL, WIDE = 0.567, 0.689 -- the free part of a phone screen, as part of the height of the screen
	local STEEP, LOW = 60, 80 -- degrees. Nobody looks at a hood or a sticker straight from above, or at a bottom straight from below
	local Make = { Items = Items, KINDS = KINDS }

	---------------------------------------------------------------- where: only what the difference between the real one and the fake does not say by itself
	-- part = names of parts (Lua patterns), box = only in there (design units, x right, y up, z to the viewer), from = { yaw, pitch } of the viewer: 0 = front, 90 = right side, 180 = back, pitch 90 = above
	-- fake = true: only the fake one has it. uv = { x, y, z, yaw, pitch }: a ray from there to this point finds the surface
	local WHERE = {
		-- robots
		boltbot = { count = { part = "walker.r%a+6", box = "y 16 17.2 z 2 9" }, label = { part = "words", box = "y 9.6 10.7 z 2 9", from = { 0, 0 } }, uv = { -2.85, 1.5, 3.3, 0, 40 }, uvwrong = { 2.85, 1.5, 3.3, 0, 40 } },
		goldenboltbot = { count = { part = "walker.rivets8" }, seams = { fake = true }, uv = { -2.85, 3.4, 3.3, 0, 40 } },
		aibark = { uv = { 0, 5, 0, 0, -80 }, uvwrong = { 0, 13, -1, -110, 45 } },
		grimjaw = { count = { part = "grimjaw.fins5" }, color = { box = "z 0 9", from = { 0, 25 } }, uv = { -1.2, 4.2, -8.3, -90, 5 }, uvwrong = { -5.4, 8.5, 1.2, -75, 5 } },
		machinoman = { count = { part = "machino.cog machino.shoulderwheel" }, color = { part = "machino.ear" }, label = { part = "words" }, uv = { 0, 14, 2.6, 0, 0 }, uvwrong = { 0, 9, 4, 0, 5 } },
		-- cards. The letters on the case are easier to read than the ones on the card
		winklo = { count = { part = "winklo.goldstar" }, label = { part = "card.name", from = { 0, 6 } }, seams = { fake = true }, uv = { -3.9, 17.5, 0, 0, 6 }, uvwrong = { 3.9, 17.5, 0, 0, 6 } },
		splashtle = { count = { part = "splash.signdrops" }, label = { part = "card.name", from = { 0, 6 } }, seams = { part = "card.card", box = "x 4 7 y 8 15", from = { 0, 6 } }, uv = { -3.9, 5.2, 0, 0, 6 }, uvwrong = { 3.9, 5.2, 0, 0, 6 } },
		blazard = { count = { part = "blaze.signflame" }, label = { part = "card.name", from = { 0, 6 } }, seams = { part = "blaze.signfoil" }, uv = { 0, 11.4, -2, 180, -6 }, uvwrong = { 0, 11.4, 0, 0, 6 } },
		midnightlotus = { count = { part = "lotus.petal" }, label = { part = "card.name", from = { 0, 6 } }, seams = { part = "card.card", box = "x 4.6 7 y 18.6 21" }, uv = { 0, 11.4, -2, 180, -6 } },
		winklopainter = { count = { part = "painter.screws4" }, label = { part = "painter.sign", box = "y 5.2 8", from = { 0, 6 } }, seams = { part = "painter.brush$", box = "y 14.6 17", from = { 0, 6 } }, uv = { 0, 11.4, -2, 180, -6 } },
		-- sneakers, the toe looks to the left
		skyhoopster1 = { count = { part = "hoop.laces" }, label = { part = "words" }, uv = { 1.9, 12.9, 0, -90, 41 }, uvwrong = { 13, 5, 0, 90, 5 } },
		yeti350 = { count = { part = "yeti.flake" }, color = { part = "yeti.sole", from = { 0, 0 } }, label = { part = "yeti.name" }, seams = { part = "yeti.seams", box = "x -13 -3.5" }, uv = { -5, 0, 0.3, 0, -80 }, uvwrong = { 0.5, 11.9, 0, -90, 41 } },
		timberlog = { count = { part = "timber.ring", box = "z 0 9" }, color = { from = { 0, 0 } }, label = { part = "timber.name" }, seams = { part = "timber.ring", box = "y 11.5 16 z 0 9" }, uv = { 12.4, 8, 0.2, 90, 0 }, uvwrong = { -10.5, 5.2, 0.5, -50, 40 } },
		dasherwings = { count = { part = "dasher.bladesA" }, color = { box = "z 0 9" }, label = { part = "dasher.name" }, seams = { box = "z 0 9" }, uv = { -4, 0, 0, 0, -80 } },
		nitemag = { count = { part = "mag.lamp mag.shine" }, color = { box = "y 0 3.2 z 0 9" }, label = { part = "mag.oneof mag.hundred" }, seams = { box = "x -13 -3 y 0 3.5 z 0 9" }, uv = { 3, 1.9, 4, 0, 0 }, uvwrong = { 3, 16.5, 0, -90, 20 } },
		-- cars, the nose looks to the left
		mustank = { count = { box = "z 0 9" }, color = { part = "mustank.stripes.hood" }, uv = { -8.7, 5.4, 0, -40, 50 }, uvwrong = { 1.5, 8, 0, -40, 50 } },
		manxter = { count = { box = "x -12 -6 z 0 9" }, color = { box = "z 0 9" }, seams = { box = "x -12 -6 z 0 9" }, uv = { -1.5, 2, 0, 0, -80 }, uvwrong = { 1.6, 5.2, 2.2, 0, 8, tilt = 15 } },
		velocari250 = { count = { box = "x -15 -12 y 2.6 3.9" }, color = { box = "x -11 -5 z 0 9" }, seams = { box = "z 0 9" }, uv = { 10.5, 5.7, 0, 57, 50 }, uvwrong = { -7, 5.2, 0, -40, 50 } },
		bugnottinoir = { count = { part = "noir2.pipes", from = { 75, 0 } }, color = { box = "x 8 11 z 0 9" }, seams = { part = "noir2.band" }, uv = { 1.5, 6.7, 0, 40, 50 }, uvwrong = { -0.5, 3, 5.5, 0, 0 } },
		seagull300 = { count = { box = "z 0 9" }, seams = { fake = true, box = "z 0 9" }, uv = { -8, 5, 0, -40, 50 } },
		bugnotticharon = { count = { part = "charon.lamps charon.leds", box = "x -14 -10 z 0 9" }, color = { box = "z 0 9" }, seams = { box = "z 0 9" }, uv = { 13.4, 4.7, 0, 90, 5 }, uvwrong = { -9, 4.6, 0, -40, 50 } },
		rollschoicezero = { seams = { box = "x -5 4 y 1 5 z 3 9" }, uv = { 0.2, 4.2, 1.9, -5, 50, tilt = 10, float = true }, uvwrong = { -8, 5.3, 0, -40, 50 } },
		-- ducks
		rubaduck = { count = { part = "ruba.feathers", box = "x 0 9" }, label = { part = "ruba.name" }, seams = { part = "ruba.eyes" }, uv = { 0, 0, 0, 0, -80 }, uvwrong = { 7.3, 3.7, -0.8, 80, 5 } },
		captainduckworth = { count = { part = "capt.gold", box = "x 6.4 9 y 0 6.3" }, label = { part = "capt.name" }, seams = { part = "capt.anchor" }, uv = { 0, 0, 0, 0, -80 }, uvwrong = { 2.6, 17.6, 2, 40, 20 } },
		floaty92 = { count = { part = "floaty.leaf" }, label = { part = "floaty.name" }, seams = { part = "floaty.salt floaty.pits" }, uv = { 0, 0, 0, 0, -80 }, uvwrong = { 0, 5, -10, 180, 10 } },
		discoducky = { count = { part = "disco.collar" }, label = { part = "disco.name" }, uv = { 0, 0, 0, 0, -80 }, uvwrong = { -5.6, 13.6, 4.9, -41, 8 } },
		-- teddies
		theodore1902 = { count = { part = "theodore.claws" }, label = { part = "theodore.name", box = "z 4 9" }, seams = { part = "theodore.mouth" }, uv = { -6, 2.5, 6.5, 0, 0 }, uvwrong = { 6.9, 2.1, 5.6, 24, 8 } },
		farnelflyer = { count = { part = "farnel.badge farnel.strip" }, label = { part = "farnel.name", box = "x 0 9 z -1 9" }, seams = { part = "farnel.tape farnel.teeth farnel.puller" }, uv = { 1.8, 8, -6.5, 180, 5 }, uvwrong = { 0, 6.8, 1.5, 0, 20 } },
		builditbear = { count = { part = "buildit.square" }, label = { part = "buildit.name", box = "z 4 9" }, seams = { part = "buildit.cross" }, uv = { -4.1, 16.8, -1.5, 0, 0 }, uvwrong = { 3.6, 17.2, -1.5, 0, 0 } },
		beanyprincess = { count = { part = "beany.leaves" }, label = { part = "beany.name" }, seams = { part = "beany.tagedge" }, uv = { 0, 6, -5.5, 180, 5 } },
		-- cameras
		snappo = { count = { part = "snappo.step" }, label = { part = "snappo.print", box = "x 2 8 y 10.3 11.7" }, seams = { part = "snappo.squares" }, uv = { 0, 0, 0.3, 0, -80 }, uvwrong = { 0, 4.75, 7, 0, 0 } },
		nikonaut = { count = { part = "nikonaut.screws" }, color = { box = "x 6 12 z 0 9" }, label = { part = "nikonaut.name" }, seams = { box = "x 6 12 y 6.8 12 z 0 9" }, uv = { 0, 0, -3, 0, -80 }, uvwrong = { -12.4, 9, -1.6, -70, 5 } },
		rolliflip = { count = { part = "rolliflip.ridges" }, label = { part = "rolliflip.name", box = "y 21.6 23.3 x -4.3 4.3" }, uv = { 0, 6, -8.2, 180, 5 } },
		hasselblast = { count = { part = "hasselblast.arrows", box = "y 13 14", from = { 60, 60 } }, color = { box = "y 13 14" }, label = { part = "hasselblast.name", box = "x -3.4 2.4 y 10.4 11.6 z 3 9" }, seams = { part = "hasselblast.crosses" }, uv = { -1.5, 10.1, -4.4, 180, 0 }, uvwrong = { 0, 0, 0, 0, -80 } },
		-- handheld games
		bleepo = { screen = "x -5.6 5.6 y 12.6 21.5 z -2.5 9", count = { part = "bleepo.button" }, color = { part = "bleepo.button" }, label = { part = "bleepo.name" }, seams = { part = "bleepo.speaker" }, uv = { 0, 9, -4, 180, 0 }, uvwrong = { 0, 16.7, 0, 0, 9 } },
		tamagotcha = { screen = "x -3.6 3.6 y 6.4 13.6 z 1 9", count = { part = "tama.button$" }, color = { part = "tama.button$" }, label = { part = "tama.name" }, seams = { part = "tama.frame" }, uv = { 0, 9.4, -3.2, 180, 0 }, uvwrong = { 0.1, 17.9, 0, 0, 10 } },
		bleepogrape = { screen = "x -5.2 5.2 y 14 21.5 z -2.5 9", count = { part = "grape.chips" }, label = { part = "grape.name" }, seams = { part = "grape.lines" }, uv = { -2.5, 5.6, 1.4, 0, 9 }, uvwrong = { 0, 12.5, -4, 180, 0, glass = true } },
		gameandclock = { screen = "x -4.6 4.6 y 1.5 19 z -9 9", count = { part = "clock.roll" }, label = { part = "words", box = "y 19 21.5 z -7 0" }, seams = { part = "clock.rim", box = "y 11 19" }, uv = { 0, 15.2, -5.8, 0, 9 } },
		-- watches
		walthum = { count = { part = "walthum.print" }, seams = { part = "walthum.badge walthum.sign" }, uv = { -11, 11.5, 2.7, 75, 5 }, uvwrong = { -0.9, 9.4, -8.5, 180, 0 } },
		rollosubmarino = { count = { part = "rollo.numbers" }, uv = { 0, 11.5, -8.6, 180, 0 }, uvwrong = { 0, 22.5, 1.5, 0, 55 } },
		grandsekai = { count = { part = "sekai.bar", from = { 0, 8 } }, seams = { part = "sekai.waves" }, uv = { 0, 10.8, -8.5, 180, 0 }, uvwrong = { 0, 22.5, 1.5, 0, 55 } },
		royalacorn = { count = { part = "acorn.screws" }, color = { part = "acorn.stones" }, label = { part = "acorn.name" }, uv = { 0, 11, -8.9, 180, 0 } },
		patrickgrandmaster = { count = { part = "patrick.buttons" }, label = { part = "patrick.name" }, uv = { 0, 14.3, 1.2, 180, 10 } },
		-- crowns
		tincrownoflombardo = { count = { part = "tin.platefront", box = "x -3.4 3.4" }, color = { part = "tin.redstone", box = "x -2 2 z 5 12" }, seams = { part = "tin.plate" }, uv = { 0, 9, -8, 0, 45 }, uvwrong = { 0, 8.5, 9, 0, 0 } },
		empresseugenia = { count = { part = "eug.bird" }, color = { part = "eug.square" }, seams = { part = "eug.wings", box = "x -3.5 3.5 z 5 12" }, uv = { 0, 11.8, 5, 0, 40 }, uvwrong = { 0, 4.6, 6.8, 0, 0 } },
		ninedragoncrown = { count = { part = "nine.dragon" }, color = { part = "nine.cap" }, uv = { 0, 11.5, 0, 0, -45 } },
		henryslostcrown = { count = { part = "henry.cross" }, color = { box = "x -3 3 z 5 12" }, label = { fake = true }, seams = { part = "henry.stump" }, uv = { 3.6, 12.8, 3.6, 35, 25 } },
	}

	---------------------------------------------------------------- an item as triangles
	local function plainPart(p) -- a normal part as corners and triangles that look outwards
		local h, cf = p.Size / 2, p.CFrame
		local v, f = {}, {}
		local shape = p:IsA("Part") and p.Shape or p:IsA("WedgePart") and Enum.PartType.Wedge or Enum.PartType.Block
		local function tri(a, b, c)
			local n = (v[b] - v[a]):Cross(v[c] - v[a])
			if n:Dot((v[a] + v[b] + v[c]) / 3) < 0 then b, c = c, b end
			table.insert(f, { a, b, c })
		end
		if shape == Enum.PartType.Cylinder then
			local r, n = min(h.Y, h.Z), 20
			for i = 0, n - 1 do local a = 2 * math.pi * i / n; table.insert(v, V(-h.X, math.cos(a) * r, math.sin(a) * r)); table.insert(v, V(h.X, math.cos(a) * r, math.sin(a) * r)) end
			table.insert(v, V(-h.X, 0, 0)); table.insert(v, V(h.X, 0, 0))
			for i = 0, n - 1 do
				local a, b, c, d = i * 2 + 1, i * 2 + 2, (i + 1) % n * 2 + 1, (i + 1) % n * 2 + 2
				tri(a, b, d); tri(a, d, c); tri(n * 2 + 1, a, c); tri(n * 2 + 2, b, d)
			end
		elseif shape == Enum.PartType.Ball then
			local r = min(h.X, h.Y, h.Z)
			for i = 0, 8 do for k = 0, 15 do local a, b = math.pi * i / 8, 2 * math.pi * k / 16; table.insert(v, V(math.sin(a) * math.cos(b), math.cos(a), math.sin(a) * math.sin(b)) * r) end end
			for i = 0, 7 do for k = 0, 15 do
				local a, b, c, d = i * 16 + k + 1, i * 16 + (k + 1) % 16 + 1, (i + 1) * 16 + k + 1, (i + 1) * 16 + (k + 1) % 16 + 1
				tri(a, b, d); tri(a, d, c)
			end end
		elseif shape == Enum.PartType.Wedge then
			v = { V(-h.X, -h.Y, -h.Z), V(h.X, -h.Y, -h.Z), V(h.X, -h.Y, h.Z), V(-h.X, -h.Y, h.Z), V(-h.X, h.Y, h.Z), V(h.X, h.Y, h.Z) }
			for _, t in { { 1, 2, 3 }, { 1, 3, 4 }, { 4, 3, 6 }, { 4, 6, 5 }, { 1, 2, 6 }, { 1, 6, 5 }, { 1, 4, 5 }, { 2, 3, 6 } } do tri(t[1], t[2], t[3]) end
		else
			for i = 0, 7 do table.insert(v, V(i % 2 == 0 and -h.X or h.X, i // 2 % 2 == 0 and -h.Y or h.Y, i // 4 == 0 and -h.Z or h.Z)) end
			for _, q in { { 1, 2, 4, 3 }, { 5, 6, 8, 7 }, { 1, 2, 6, 5 }, { 3, 4, 8, 7 }, { 1, 3, 7, 5 }, { 2, 4, 8, 6 } } do tri(q[1], q[2], q[3]); tri(q[1], q[3], q[4]) end
		end
		for i, q in v do v[i] = cf * q end
		return v, f
	end

	-- fake = { count = true } ..., shapes = {} the same table for all versions of one item, so every shape is drawn only once
	function Make.read(id, fake, shapes)
		local rec, folder = Items.recorder(), Instance.new("Folder")
		local draw, names = rec.shape, {}
		function rec.shape(name, make, crease)
			if not shapes[name] then shapes[name] = draw(name, make, crease) end
			names[shapes[name]] = name
			return shapes[name]
		end
		local b = Items.build(id, Kit.new("Measure", folder, CFrame.new()), CFrame.new(), 1, { still = true, record = rec, fake = fake })
		local box, size = b.model:GetBoundingBox()
		local it = { id = id, radius = size.Magnitude / 2, size = size, mid = box.Position, parts = {}, A = {}, B = {}, C = {}, N = {}, P = {}, col = {}, texts = rec.texts, limbs = rec.limbs }
		local A, B, C, N, P, col = it.A, it.B, it.C, it.N, it.P, it.col
		local moves, hidden = {}, {} -- of the limbs, with what hangs on them
		for i, l in rec.limbs do
			moves[i], hidden[i] = moves[l.up] or false, hidden[l.up] or false
			for _, m in l.idle and Motion.parse(l.idle) or {} do
				if m.kind == "frame" then hidden[i] = hidden[i] or m.nr ~= 1 elseif m.kind ~= "glow" then moves[i] = true end
			end
		end
		local function put(part, tris) -- tris = { { a, b, c, color }, ... }
			local i = #it.parts + 1
			it.parts[i] = part
			part.first = #A + 1
			for _, t in tris do
				local a, b2, c2 = t[1], t[2], t[3]
				local n = cross(b2 - a, c2 - a)
				local l = vector.magnitude(n)
				if l > 5e-5 then -- smaller ones are the two specks that hold the box of a studded cell open (G.cells)
					local j = #A + 1
					A[j], B[j], C[j], N[j], P[j], col[j] = a, b2, c2, n / l, i, t[4]
				end
			end
			part.last = #A
		end
		for _, r in rec.parts do
			local p, e = r.part, rec.at[r.part]
			if p.Transparency < 0.98 and not hidden[r.limb] then
				local v, f, tones = {}, nil, nil
				if e then
					local d = e.data
					local scale = e.size / d.size
					for k, q in d.v do v[k] = e.cf * ((q - d.mid) * scale) end
					f, tones = d.f, d.c
				else v, f = plainPart(p) end
				local name = e and names[e.data] or p.Name
				local c = p.Color
				local own = floor(c.R * 255 + 0.5) * 65536 + floor(c.G * 255 + 0.5) * 256 + floor(c.B * 255 + 0.5)
				local tris = {}
				for k, t in f do
					local tone = tones and tones[k]
					tris[k] = { v[t[1]], v[t[2]], v[t[3]], tone and floor(tone.R * c.R * 255 + 0.5) * 65536 + floor(tone.G * c.G * 255 + 0.5) * 256 + floor(tone.B * c.B * 255 + 0.5) or own }
				end
				local x = p.CFrame
				local q, w, up = x.Position, x.RightVector, x.UpVector
				put({
					name = name, limb = r.limb, moves = moves[r.limb] or false, glass = p.Transparency >= 0.4, clear = p.Transparency > 0.05, mat = r.mat,
					key = string.format("%s %.2f %.2f %.2f %.2f %.2f %.2f %.2f %.2f %.2f %.2f %.2f %.2f %d %.2f %s", name, q.X, q.Y, q.Z, w.X, w.Y, w.Z, up.X, up.Y, up.Z, p.Size.X, p.Size.Y, p.Size.Z, own, p.Transparency, r.mat),
				}, tris)
			end
		end
		for _, t in rec.texts do -- words are a flat sheet, as wide as the letters
			if not hidden[t.limb] then
				local w, h = min(t.w, #t.str * 0.8 * t.h) / 2, t.h / 2
				local function at(x, y) return t.cf * V(x, y, 0.05) end
				local tone = t.o.color and tonumber(t.o.color:ToHex(), 16) or 0xFFFFFF
				put({ name = "words", limb = t.limb, moves = moves[t.limb] or false, mat = "words", key = string.format("words %s %.2f %.2f %.2f %.2f %.2f %d", t.str, t.cf.X, t.cf.Y, t.cf.Z, t.w, t.h, tone) },
					{ { at(-w, -h), at(w, -h), at(w, h), tone }, { at(-w, -h), at(w, h), at(-w, h), tone } })
			end
		end
		folder:Destroy()
		return it
	end

	-- the triangles that only a has and not b: { [triangle] = true }
	function Make.only(a, b)
		local function count(it) local t = {}; for _, p in it.parts do t[p.key] = (t[p.key] or 0) + 1 end return t end
		local function rest(it, other) -- the parts that the other one does not have in the same way
			local has, list = count(other), {}
			for i, p in it.parts do if (has[p.key] or 0) > 0 then has[p.key] -= 1 else table.insert(list, i) end end
			return list
		end
		local function key(it, i)
			local t = { it.A[i], it.B[i], it.C[i] }
			for k, p in t do t[k] = string.format("%.2f %.2f %.2f", p.X + 0.0001, p.Y + 0.0001, p.Z + 0.0001) end
			table.sort(t)
			local part = it.parts[it.P[i]]
			return t[1] .. t[2] .. t[3] .. it.col[i] .. part.mat .. (part.name == "words" and part.key or "")
		end
		local there, out = {}, {}
		for _, i in rest(b, a) do for k = b.parts[i].first, b.parts[i].last do there[key(b, k)] = true end end
		for _, i in rest(a, b) do for k = a.parts[i].first, a.parts[i].last do if not there[key(a, k)] then out[k] = true end end end
		return out
	end

	---------------------------------------------------------------- looking at it
	local function aim(yaw, pitch) -- the direction to somebody who stands there. yaw 90 = at the right side, pitch 90 = above
		local a, b = rad(yaw), rad(pitch)
		return V(math.sin(a) * math.cos(b), math.sin(b), math.cos(a) * math.cos(b))
	end
	local function angles(dir) return deg(math.atan2(dir.X, dir.Z)), deg(math.asin(clamp(dir.Unit.Y, -1, 1))) end
	Make.aim = aim

	-- a picture without colors: n x n little squares, for each the triangle that lies in front (who, 0 = nothing) and how far out it is (z, counted from mid)
	local function view(it, dir, mid, wide, n, glass)
		local out = dir.Unit
		local right = cross(V(0, 1, 0), out)
		right = vector.magnitude(right) < 1e-3 and V(1, 0, 0) or right.Unit
		local top = cross(out, right)
		local k, half = n / wide, n / 2
		local z, who = buffer.create(n * n * 4), buffer.create(n * n * 4)
		buffer.fill(z, 0, 0); buffer.fill(who, 0, 0)
		local A, B, C, N, P, parts = it.A, it.B, it.C, it.N, it.P, it.parts
		for i = 1, #A do
			if dot(N[i], out) > 1e-4 and (glass or not parts[P[i]].glass) then
				local a, b, c = A[i] - mid, B[i] - mid, C[i] - mid
				local ax, ay, bx, by, cx, cy = half + dot(a, right) * k, half - dot(a, top) * k, half + dot(b, right) * k, half - dot(b, top) * k, half + dot(c, right) * k, half - dot(c, top) * k
				if max(ax, bx, cx) > 0 and min(ax, bx, cx) < n and max(ay, by, cy) > 0 and min(ay, by, cy) < n then
					local area = (bx - ax) * (cy - ay) - (cx - ax) * (by - ay)
					if abs(area) > 1e-9 then
						local da, db, dc = 1000 + dot(a, out), 1000 + dot(b, out), 1000 + dot(c, out)
						local x0, y0, dx, dy = ax, ay, ((db - da) * (cy - ay) - (dc - da) * (by - ay)) / area, ((dc - da) * (bx - ax) - (db - da) * (cx - ax)) / area
						if ay > by then ax, ay, bx, by = bx, by, ax, ay end
						if by > cy then bx, by, cx, cy = cx, cy, bx, by end
						if ay > by then ax, ay, bx, by = bx, by, ax, ay end
						for y = max(ceil(ay - 0.5), 0), min(floor(cy - 0.5), n - 1) do
							local yy = y + 0.5
							local x1 = cy > ay and ax + (cx - ax) * (yy - ay) / (cy - ay) or ax
							local x2 = yy < by and (by > ay and ax + (bx - ax) * (yy - ay) / (by - ay) or bx) or (cy > by and bx + (cx - bx) * (yy - by) / (cy - by) or bx)
							if x1 > x2 then x1, x2 = x2, x1 end
							for x = max(ceil(x1 - 0.5001), 0), min(floor(x2 - 0.4999), n - 1) do
								local at = (y * n + x) * 4
								local d = da + dx * (x + 0.5 - x0) + dy * (yy - y0)
								if d > buffer.readf32(z, at) then buffer.writef32(z, at, d); buffer.writeu32(who, at, i) end
							end
						end
					end
				end
			end
		end
		return { it = it, n = n, k = k, out = out, right = right, top = top, mid = mid, z = z, who = who }
	end
	local function depth(v, x, y) -- of the square x, y, or nil
		if x < 0 or y < 0 or x >= v.n or y >= v.n then return nil end
		local d = buffer.readf32(v.z, (y * v.n + x) * 4)
		return d > 0 and d - 1000 or nil
	end
	local function spot(v, x, y, d) return v.mid + v.right * ((x + 0.5 - v.n / 2) / v.k) + v.top * ((v.n / 2 - y - 0.5) / v.k) + v.out * d end

	local function limits(text) -- "x -3 3 y 8 9" -> low corner, high corner
		local lo, hi = { x = -99, y = -99, z = -99 }, { x = 99, y = 99, z = 99 }
		for axis, a, b in string.gmatch(text or "", "(%a) (%S+) (%S+)") do lo[axis], hi[axis] = tonumber(a), tonumber(b) end
		return V(lo.x, lo.y, lo.z), V(hi.x, hi.y, hi.z)
	end
	-- calls fn(x, y, d, triangle) for every square that shows the place. place = { it, set, lo, hi }
	local function each(v, place, fn)
		local n, who, set, lo, hi, box = v.n, v.who, place.set, place.lo, place.hi, place.box
		for y = 0, n - 1 do for x = 0, n - 1 do
			local i = buffer.readu32(who, (y * n + x) * 4)
			if i > 0 and set[i] then
				local d = buffer.readf32(v.z, (y * n + x) * 4) - 1000
				local p = box and spot(v, x, y, d)
				if not p or p.X > lo.X and p.Y > lo.Y and p.Z > lo.Z and p.X < hi.X and p.Y < hi.Y and p.Z < hi.Z then fn(x, y, d, i) end
			end
		end end
	end

	---------------------------------------------------------------- a mistake: the middle, the ring, the zoom
	local EYES = {}
	for _, pitch in { -35, 0, 18, 36, 54 } do for k = 0, 15 do table.insert(EYES, aim(k * 22.5, pitch)) end end
	local function liking(dir, home) -- from the front, from the side that the item shows by itself, not steep and rather not from below
		return 1 + 0.35 * dir.Z + 0.25 * dot(dir, home) - 0.5 * max(0, abs(dir.Y) - 0.5) - 0.4 * max(0, -dir.Y)
	end
	-- from where one sees most of these places of one version of the item. places = list, gives each of them the field eye
	function Make.eyes(it, places)
		local home = aim(-it.yaw, 17)
		local wide, n = it.radius * 2.06, 150
		local seen = {}
		local function try(dir)
			local v = view(it, dir, it.mid, wide, n)
			local r = {}
			for i, place in places do
				local count, sum = 0, V()
				each(v, place, function(_, _, _, t) count += 1; sum += it.N[t] end)
				r[i] = { count = count / v.k / v.k, sum = sum, dir = dir, like = liking(dir, home) }
			end
			return r
		end
		for k, dir in EYES do seen[k] = try(dir) end
		for i, place in places do
			local most = 1e-6
			for _, r in seen do most = max(most, r[i].count) end
			local function points(q) return (q.count / most) ^ 1.5 * q.like end
			local best = seen[1][i]
			for _, r in seen do if points(r[i]) > points(best) then best = r[i] end end
			place.most = most
			if best.count == 0 then error(it.id .. " " .. place.what .. ": this place cannot be seen from anywhere") end
			-- something flat is seen best straight from its front
			local n = best.sum / (best.count * (150 / wide) ^ 2)
			local _, pitch = angles(n)
			local flat = n.Magnitude
			if pitch < 0 and (place.words or pitch > -25) then pitch = 0 end
			local own = aim(deg(math.atan2(n.X, n.Z)), min(pitch, STEEP))
			local q = try(own)[i]
			if place.words or points(q) * (flat > 0.93 and 1.12 or 1) > points(best) then best = q end
			place.eye, place.flat, place.share = best.dir, flat, best.count / most
		end
	end
	local function circle(list) -- the smallest circle around points { x, y, ... }: goes a smaller and smaller step to the furthest one
		local cx, cy, r = 0, 0, 0
		local n = #list / 2
		for i = 1, n do cx += list[i * 2 - 1] / n; cy += list[i * 2] / n end
		for step = 1, 160 do
			local far, fx, fy = -1, 0, 0
			for i = 1, n do
				local dx, dy = list[i * 2 - 1] - cx, list[i * 2] - cy
				local d = dx * dx + dy * dy
				if d > far then far, fx, fy = d, dx, dy end
			end
			r = math.sqrt(far)
			if step < 160 then cx += fx / (step + 1); cy += fy / (step + 1) end
		end
		return cx, cy, r
	end
	local function zoom(it, w, h, share) -- so that a place of this size fills this share of the picture. The same sums as in Client/Inspector
		local flat, t = Vector2.new(it.size.X, it.size.Z).Magnitude / 2, math.tan(rad(20))
		local far = max(it.size.Y / 2 / TALL, flat * 0.92 / WIDE) / (t * 0.92) + flat * 0.4
		return clamp(min(2 * far * t * TALL * 0.5 / h, 2 * far * t * WIDE * share / w), 1.2, 3.4)
	end
	-- how far the item sticks out in front of p, between the circles r0 and r1. Only steps smaller than most count. Also the share that is higher than that
	local function high(it, p, dir, r0, r1, most)
		local v = view(it, dir, p, r1 * 2.02, 140)
		local top, over, all = 0, 0, 0
		for y = 0, 139 do for x = 0, 139 do
			local u, w = (x - 69.5) / v.k, (69.5 - y) / v.k
			local r = math.sqrt(u * u + w * w)
			if r >= r0 and r <= r1 then
				local d = depth(v, x, y) or 0
				all += 1
				if d > most then over += 1 else top = max(top, d) end
			end
		end end
		return top, over / all
	end
	function Make.ring(place)
		local it = place.it
		local yaw, pitch = angles(place.eye)
		yaw, pitch = floor(yaw + 0.5), floor(pitch + 0.5)
		local dir = aim(yaw, pitch)
		-- first roughly, then a close picture of the place
		local mid, wide = it.mid, it.radius * 2.06
		local list, x0, x1, y0, y1
		for round = 1, 2 do
			local v = view(it, dir, mid, wide, 220)
			list, x0, x1, y0, y1 = {}, 1e9, -1e9, 1e9, -1e9
			each(v, place, function(x, y)
				local a, b = (x + 0.5 - 110) / v.k, (110 - y - 0.5) / v.k
				table.insert(list, a); table.insert(list, b)
				x0, x1, y0, y1 = min(x0, a), max(x1, a), min(y0, b), max(y1, b)
			end)
			if round == 1 then
				mid += v.right * (x0 + x1) / 2 + v.top * (y0 + y1) / 2
				wide = max(x1 - x0, y1 - y0) * 1.15 + 2 / v.k
			end
		end
		local cx, cy, r = circle(list)
		local size = clamp(2 * r * WIDER / it.radius, 0.2, 1.1)
		-- the surface in the middle. Where one can look through (between two hinges), the nearest piece of the place
		local v = view(it, dir, mid, wide, 220)
		local px, py = floor(110 + cx * v.k), floor(110 - cy * v.k)
		local d = depth(v, px, py)
		local near, nx, ny, nd, inside = 1e9, px, py, 0, false
		local low, top = 1e9, -1e9
		each(v, place, function(x, y, e)
			local q = (x - px) ^ 2 + (y - py) ^ 2
			if q < near then near, nx, ny, nd = q, x, y, e end
			low, top = min(low, e), max(top, e)
		end)
		if not d or d < low - r or d > top + r then px, py, d = nx, ny, nd end
		local p = spot(v, px, py, d)
		return {
			p = p, yaw = yaw, pitch = pitch, size = size, zoom = zoom(it, x1 - x0, y1 - y0, place.words and 0.66 or 0.5),
			lift = high(it, p, dir, 0.34 * size * it.radius, 0.45 * size * it.radius, 1e9) + 0.05, w = x1 - x0, h = y1 - y0,
		}
	end

	---------------------------------------------------------------- a mark of the UV lamp: lies flat on the surface
	function Make.mark(it, q)
		local r = it.radius
		local from = aim(q[4], q[5])
		local v = view(it, from, V(q[1], q[2], q[3]), 0.5 * r, 121, q.glass)
		local d = depth(v, 60, 60)
		if not d then error(it.id .. ": the ray of the mark hits nothing") end
		local p = spot(v, 60, 60, d)
		-- which way does the surface look around there? The middle of all its small pieces that are about as far out
		local sum = V()
		for y = 0, 120 do for x = 0, 120 do
			local e = depth(v, x, y)
			if e and (x - 60) ^ 2 + (y - 60) ^ 2 < (0.17 * r * v.k) ^ 2 and abs(e - d) < 0.15 * r then
				local t = it.N[buffer.readu32(v.who, (y * 121 + x) * 4)]
				sum += t / max(dot(t, from), 0.2) -- a steep piece shows only little of itself
			end
		end end
		local n = sum.Unit
		if q.flat ~= false and deg(math.acos(clamp(dot(n, from), -1, 1))) > (q.tilt or 40) then n = from:Lerp(n, (q.tilt or 40) / deg(math.acos(dot(n, from)))).Unit end
		local yaw, pitch = angles(n)
		if pitch < -LOW or pitch > STEEP then yaw = q[4] end -- a floor looks to nowhere, so it keeps the side from which we came
		yaw, pitch = floor(yaw + 0.5), clamp(floor(pitch + 0.5), -LOW, STEEP)
		local lift, over = high(it, p, aim(yaw, pitch), 0, 0.18 * r, q.float and 1e9 or 0.12 * r)
		return { p = p, yaw = yaw, pitch = pitch, size = 0.34, zoom = 1.7, lift = lift + 0.05, over = over }
	end

	---------------------------------------------------------------- the skin: places for scratches and dirt
	local VIEWS = { { 0, 8, 8 }, { -42, 12, 6 }, { 42, 12, 6 }, { 0, 48, 4 }, { -88, 8, 2 }, { 88, 8, 2 } } -- from where, how many places
	-- names of what is or looks like glass, a lamp, a picture or words
	local NOT = { "glass", "lens", "window", "shield", "lamp", "light", "leds", "dome", "visor", "covers", "mirror", "bulb", "shine", "glint", "gleam", "eye", "screen",
		"words", "name", "number", "print", "title", "letter", "power", "hits", "rules", "sign", "numerals", "hour", "minute", "second" }
	local PATCH = 0.033 -- so much room is around every place, as part of the radius
	local GAPS = { 0.12, 0.07 } -- the way to the next place. First far apart, and only when there is not enough room closer together
	local WAYS = { 0.02, 0.4, 0.8, 1.6 } -- how far the place may move, in design units. First what stands still, and only when that is not enough what rocks a little

	local function way(it, limb, p) -- how far the idle movement carries this point away from its place, at most
		local sum = 0
		while limb > 0 do
			local l = it.limbs[limb]
			for _, m in l.idle and Motion.parse(l.idle) or {} do
				if m.kind == "slide" then sum += abs(m.by)
				elseif m.axis then
					local axis, arm = l.joint:VectorToWorldSpace(m.axis), p - l.joint.Position
					sum += m.kind == "turn" and abs(m.by) * (arm - axis * dot(arm, axis)).Magnitude or 1e9
				end
			end
			limb = l.up
		end
		return sum
	end

	function Make.skin(it, places)
		local r, random, out = it.radius, Random.new(1), {}
		local ok = {} -- which parts can get dirt
		for i, p in it.parts do
			ok[i] = not p.clear and p.mat ~= "Neon"
			for _, word in NOT do if string.find(string.lower(p.name), word, 1, true) then ok[i] = false end end
		end
		local lo, hi = limits((WHERE[it.id] or {}).screen or "x 99 99")
		local case = Items.info[it.id].family == "Cards" -- a card lies in a glass case. The dirt sits on the card
		local function inside(p, n) -- in one of the red rings?
			for _, what in KINDS do
				local s = places[what]
				local dir = aim(s.yaw, s.pitch)
				local off = p - s.p
				if dot(n, dir) > 0 and (off - dir * dot(off, dir)).Magnitude < (0.45 * s.size + PATCH) * r then return true end
			end
			return false
		end
		local function test(v, x, y) -- a good place? -> { p, n, way, limb }
			local i = buffer.readu32(v.who, (y * v.n + x) * 4)
			local part = i > 0 and it.P[i]
			local n = it.N[i]
			if not part or not ok[part] or dot(n, v.out) < 0.64 then return nil end -- 50 degrees
			local d = depth(v, x, y)
			local a, b, c = dot(n, v.right), dot(n, v.top), dot(n, v.out)
			local far = floor(PATCH * r * v.k + 0.5)
			local sum = V()
			for dy = -far, far do for dx = -far, far do
				if dx * dx + dy * dy <= far * far then
					local e = depth(v, x + dx, y + dy)
					if not e or abs(e - (d - (a * dx - b * dy) / c / v.k)) > 0.03 * r then return nil end -- an edge or a hole
					local j = buffer.readu32(v.who, ((y + dy) * v.n + x + dx) * 4)
					local other = it.P[j]
					if other ~= part and (dx * dx + dy * dy <= far * far / 4 or not ok[other] or it.parts[other].limb ~= it.parts[part].limb) then return nil end
					sum += it.N[j]
				end
			end end
			local p = spot(v, x, y, d)
			if inside(p, n) or p.X > lo.X and p.Y > lo.Y and p.Z > lo.Z and p.X < hi.X and p.Y < hi.Y and p.Z < hi.Z then return nil end
			local limb = it.parts[part].limb
			return { p = p, n = sum.Unit, way = way(it, limb, p), limb = limb }
		end
		local lists, free = {}, {}
		for k, q in VIEWS do
			local v = view(it, aim(q[1], q[2]), it.mid, r * 2.06, 220, not case)
			lists[k], free[k] = {}, q[3]
			for _ = 1, 9000 do
				local one = test(v, random:NextInteger(6, 213), random:NextInteger(6, 213))
				if one then table.insert(lists[k], one) end
			end
		end
		for _, gap in GAPS do for _, most in WAYS do for k, list in lists do
			while free[k] > 0 do
				local best, far = nil, gap * r
				for _, c in list do
					if c.way <= most then
						local near = 1e9
						for _, o in out do near = min(near, (o.p - c.p).Magnitude) end
						if near > far then best, far = c, near end
					end
				end
				if not best then break end
				table.insert(out, best)
				free[k] -= 1
			end
		end end end
		return out, lists
	end

	---------------------------------------------------------------- all places of one item
	function Make.places(id)
		local shapes, where, out = {}, WHERE[id] or {}, {}
		local yaw = Items.info[id].yaw or 0
		local function read(fake) local it = Make.read(id, fake, shapes); it.yaw = yaw; return it end
		local real, lists = read(nil), {}
		for _, what in KINDS do
			local w = where[what] or {}
			local place = { what = what, it = real, set = {}, box = w.box, words = what == "label", from = w.from }
			place.lo, place.hi = limits(w.box)
			if w.fake then place.it = read({ [what] = true }) end
			if w.part then
				for _, p in place.it.parts do
					for name in string.gmatch(w.part, "%S+") do if string.find(p.name, name) then for k = p.first, p.last do place.set[k] = true end end end
				end
			else place.set = Make.only(place.it, w.fake and real or read({ [what] = true })) end
			local names = {}
			for k in place.set do local n = place.it.parts[place.it.P[k]].name; names[n] = (names[n] or 0) + 1 end
			place.names = names
			lists[place.it] = lists[place.it] or {}
			table.insert(lists[place.it], place)
			out[what] = place
		end
		for it, list in lists do Make.eyes(it, list) end
		for what, place in out do
			if place.from then place.eye = aim(place.from[1], place.from[2]) end
			local r = Make.ring(place)
			r.names, r.share, r.flat, r.it, r.set, r.place = place.names, place.share, place.flat, place.it, place.set, place
			out[what] = r
		end
		for _, what in { "uv", "uvwrong" } do
			out[what] = Make.mark(real, where[what] or where.uv)
			out[what].it = real
		end
		return out, real
	end
	return Make
end
