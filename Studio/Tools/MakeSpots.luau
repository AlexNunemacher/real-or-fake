--!native
--!optimize 2
--[[
	REAL OR FAKE - finds the places on the collectibles for Shared/Spots.luau: where the row COUNT, COLOR, LABEL or SEAMS of the Guidebook has to look,
	where the marks of the UV lamp lie, and where scratches and dirt can sit.

	When do I need it? After an item has been changed (another shape, another mistake, other movements), and for a new item (it needs a line in WHERE below).

	How it works: the item is built as triangles, the real one and the one with this mistake. What only one of them has is the place. Then it is looked at from
	80 sides: the side that shows most of it wins, the front has an advantage. The ring goes around everything that differs. Where this is not enough
	(count all rivets, not only the one that is missing) the table WHERE says which parts are meant, or from where to look.

	Run it in Edit mode with the tool execute_luau, one family after the other (10 seconds each):
		local m = Instance.new("ModuleScript"); m.Source = game:GetService("HttpService"):GetAsync("http://localhost:8766/Studio/Tools/MakeSpots.luau", true)
		shared.spots = require(m)(game.ServerStorage.MapBuilder)        or a loose copy of the MapBuilder with changed files
		return shared.spots.run("Cars")            a family or one item ("mustank"). Writes Studio/Export/spots/cars.txt
	The text has one block for every item (it begins with its name). Put them into Shared/Spots.luau with
		perl Studio/Tools/merge_spots.pl            says which places have moved and how far
	Then
		bash Tools/lab.sh run Spots_Test 60        compares the places of ten items with their shapes. Write yours into its list CLOSE when it is not there
	and look at it with your own eyes:
		shared.spots.look("mustank", workspace, CFrame.new(0, 60, 0), 1)        builds the item with what is in Shared/Spots.luau now: a red ball with an arrow at
		                                           every place (the parts have its name: count, color ...), small green dots where dirt can sit. Destroy it afterwards
]]
return function(MapBuilder)
	local Items, Kit = require(MapBuilder.Collection), require(MapBuilder.Kit)
	local Motion = require(game:GetService("ReplicatedStorage").ItemMotion)
	local Http = game:GetService("HttpService")
	local V = Vector3.new
	local cross, dot = vector.cross, vector.dot
	local floor, abs, min, max, ceil, clamp, rad, deg = math.floor, math.abs, math.min, math.max, math.ceil, math.clamp, math.rad, math.deg
	local KINDS = { "count", "color", "label", "seams" }
	local WIDER = 1.4 -- the ring is so much wider than the place. Inspector draws it at 0.72 of its sheet, so it lies just around it
	local TALL, WIDE = 0.567, 0.689 -- the free part of a phone screen, as part of the height of the screen
	local STEEP, LOW = 60, 80 -- degrees. Nobody looks at a hood or a sticker straight from above, or at a bottom straight from below
	local BASE = "http://localhost:8766/Studio/"
	local Make = {}

	---------------------------------------------------------------- where: only what the difference between the real one and the fake does not say by itself
	-- part = names of parts (Lua patterns), box = only in there (design units, x right, y up, z to the viewer), from = { yaw, pitch } of the viewer: 0 = front, 90 = right side, 180 = back, pitch 90 = above
	-- fake = true: only the fake one has it. uv = { x, y, z, yaw, pitch }: a ray from there to this point finds the surface. The mark lies flat on it, at most 40 degrees (or tilt) off the ray.
	-- float = true: the mark lies above everything around it, glass = true: on the glass, not behind it
	-- clean = boxes without scratches and dirt (screens, a foot), shell = this part gets them although one can look through it
	local WHERE = {
		-- robots
		boltbot = { count = { part = "walker.r%a+6", box = "y 16 17.2 z 2 9" }, label = { part = "words", box = "y 9.6 10.7 z 2 9", from = { 0, 0 } }, uv = { -2.85, 1.5, 3.3, 0, 40 }, uvwrong = { 2.85, 1.5, 3.3, 0, 40 } },
		goldenboltbot = { count = { part = "walker.rivets8" }, seams = { fake = true }, uv = { -2.85, 3.4, 3.3, 0, 40 } },
		aibark = { uv = { 0, 5, 0, 0, -80 }, uvwrong = { 0, 13, -1, -110, 45 } },
		grimjaw = { count = { part = "grimjaw.fins5" }, color = { box = "z 0 9", from = { 0, 25 } }, uv = { -1.2, 4.2, -8.3, -90, 5 }, uvwrong = { -5.4, 8.5, 1.2, -75, 5 } },
		machinoman = { count = { part = "machino.cog machino.shoulderwheel" }, color = { part = "machino.ear" }, label = { part = "words" }, uv = { 0, 14, 2.6, 0, 0 }, uvwrong = { 0, 9, 4, 0, 5 } },
		-- cards. The letters on the case are easier to read than the ones on the card
		winklo = { count = { part = "winklo.goldstar" }, label = { part = "card.name", from = { 0, 6 } }, seams = { fake = true }, uv = { -3.9, 17.5, 0, 0, 6 }, uvwrong = { 3.9, 17.5, 0, 0, 6 } },
		splashtle = { count = { part = "splash.drops" }, label = { part = "card.name", from = { 0, 6 } }, seams = { part = "card.card", box = "x 4 7 y 8 15", from = { 0, 6 } }, uv = { -3.9, 5.2, 0, 0, 6 }, uvwrong = { 3.9, 5.2, 0, 0, 6 } },
		blazard = { count = { part = "blaze.flame" }, label = { part = "card.name", from = { 0, 6 } }, seams = { part = "blaze.foil" }, uv = { 0, 11.4, -2, 180, -6 }, uvwrong = { 0, 11.4, 0, 0, 6 } },
		midnightlotus = { count = { part = "lotus.petal" }, label = { part = "card.name", from = { 0, 6 } }, seams = { part = "card.card", box = "x 4.6 7 y 18.6 21" }, uv = { 0, 11.4, -2, 180, -6 } },
		winklopainter = { count = { part = "painter.screws4" }, label = { part = "painter.sign", box = "y 5.2 8", from = { 0, 6 } }, seams = { part = "painter.brush$", box = "y 14.6 17", from = { 0, 6 } }, uv = { 0, 11.4, -2, 180, -6 } },
		-- sneakers, the toe looks to the left
		skyhoopster1 = { count = { part = "hoop.laces" }, label = { part = "words" }, uv = { 1.9, 12.9, 0, -90, 41 }, uvwrong = { 13, 5, 0, 90, 5 } },
		yeti350 = { count = { part = "yeti.flake" }, color = { part = "yeti.cap yeti.rib", from = { 0, 0 } }, label = { part = "yeti.name" }, seams = { part = "yeti.seams", box = "x -13 -3.5" }, uv = { -5, 0, 0.3, 0, -80 }, uvwrong = { 0.5, 11.9, 0, -90, 41 } },
		timberlog = { count = { part = "timber.ring", box = "z 0 9" }, color = { from = { 0, 0 } }, label = { part = "timber.name" }, seams = { part = "timber.ring", box = "y 11.5 16 z 0 9" }, uv = { 12.4, 8, 0.2, 90, 0 }, uvwrong = { -10.5, 5.2, 0.5, -50, 40 } },
		dasherwings = { count = { part = "dasher.blade%.%d+A" }, color = { box = "z 0 9" }, label = { part = "dasher.name" }, seams = { box = "z 0 9" }, uv = { -4, 0, 0, 0, -80 } },
		nitemag = { count = { part = "mag.lamp mag.shine" }, color = { box = "y 0 3.2 z 0 9" }, label = { part = "mag.oneof mag.hundred" }, seams = { box = "x -13 -3 y 0 3.5 z 0 9" }, uv = { 3, 1.9, 4, 0, 0 }, uvwrong = { 3, 16.5, 0, -90, 20 } },
		-- cars, the nose looks to the left
		mustank = { count = { box = "z 0 9" }, color = { part = "mustank.stripes.front" }, uv = { -8.7, 5.4, 0, -40, 50 }, uvwrong = { 1.5, 8, 0, -40, 50 } },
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
		theodore1902 = { count = { part = "theodore.claws" }, label = { part = "theodore.name", box = "z 4 9" }, seams = { part = "theodore.mouth", from = { 0, 5 } }, uv = { -6, 2.5, 6.5, 0, 0 }, uvwrong = { 6.9, 2.1, 5.6, 24, 8 } },
		farnelflyer = { count = { part = "farnel.badge farnel.strip", from = { 0, 18 } }, label = { part = "farnel.name", box = "x 0 9 z -1 9" }, seams = { part = "farnel.tape farnel.teeth farnel.puller" }, uv = { 1.8, 8, -6.5, 180, 5 }, uvwrong = { 0, 6.8, 1.5, 0, 20 } },
		builditbear = { count = { part = "buildit.square" }, label = { part = "buildit.name", box = "z 4 9" }, seams = { part = "buildit.cross" }, uv = { -4.1, 16.8, -1.5, 0, 0 }, uvwrong = { 3.6, 17.2, -1.5, 0, 0 } },
		beanyprincess = { count = { part = "beany.leaves" }, label = { part = "beany.name" }, seams = { part = "beany.tagedge" }, uv = { 0, 6, -5.5, 180, 5 } },
		-- cameras
		snappo = { count = { part = "snappo.step" }, label = { part = "snappo.words", box = "x 2 8 y 10.3 11.7" }, seams = { part = "snappo.squares" }, uv = { 0, 0, 0.3, 0, -80 }, uvwrong = { 0, 4.75, 7, 0, 0 } },
		nikonaut = { count = { part = "nikonaut.screws" }, color = { box = "x 6 12 z 0 9" }, label = { part = "nikonaut.name" }, seams = { box = "x 6 12 y 6.8 12 z 0 9" }, uv = { 0, 0, -3, 0, -80 }, uvwrong = { -12.4, 9, -1.6, -70, 5 } },
		rolliflip = { count = { part = "rolliflip.ridges" }, label = { part = "rolliflip.name", box = "y 21.6 23.3 x -4.3 4.3" }, uv = { 0, 6, -8.2, 180, 5 } },
		hasselblast = { count = { part = "hasselblast.arrows", box = "y 13 14", from = { 60, 60 } }, color = { box = "y 13 14" }, label = { part = "hasselblast.name", box = "x -3.4 2.4 y 10.4 11.6 z 3 9" }, seams = { part = "hasselblast.crosses" }, uv = { -1.5, 10.1, -4.4, 180, 0 }, uvwrong = { 0, 0, 0, 0, -80 } },
		-- handheld games
		bleepo = { clean = "x -5.6 5.6 y 12.6 21.5 z -2.5 9", count = { part = "bleepo.button" }, color = { part = "bleepo.button" }, label = { part = "bleepo.name" }, seams = { part = "bleepo.speaker" }, uv = { 0, 9, -4, 180, 0 }, uvwrong = { 0, 16.7, 0, 0, 9 } },
		tamagotcha = { clean = "x -3.6 3.6 y 6.4 13.6 z 1 9|y -1 2.4", count = { part = "tama.button$" }, color = { part = "tama.button$" }, label = { part = "tama.name" }, seams = { part = "tama.frame" }, uv = { 0, 9.4, -3.2, 180, 0 }, uvwrong = { 0.1, 17.9, 0, 0, 10 } },
		bleepogrape = { shell = "grape.shell", clean = "x -5.2 5.2 y 14 21.5 z -2.5 9", count = { part = "grape.chips" }, label = { part = "grape.name" }, seams = { part = "grape.lines" }, uv = { -2.5, 5.6, 1.4, 0, 9 }, uvwrong = { 0, 12.5, -4, 180, 0, glass = true } },
		gameandclock = { clean = "x -4.6 4.6 y 1.5 19 z -9 9", count = { part = "clock.roll" }, label = { part = "words", box = "y 19 21.5 z -7 0" }, seams = { part = "clock.rim", box = "y 11 19" }, uv = { 0, 15.2, -5.8, 0, 9 } },
		-- watches
		walthum = { count = { part = "walthum.print" }, seams = { part = "walthum.badge walthum.sign" }, uv = { -11, 11.5, 2.7, 75, 5 }, uvwrong = { -0.9, 9.4, -8.5, 180, 0 } },
		rollosubmarino = { count = { part = "rollo.numbers" }, uv = { 0, 11.5, -8.6, 180, 0 }, uvwrong = { 0, 22.5, 1.5, 0, 55 } },
		grandsekai = { count = { part = "sekai.bar", from = { 0, 8 } }, seams = { part = "sekai.waves" }, uv = { 0, 10.8, -8.5, 180, 0 }, uvwrong = { 0, 22.5, 1.5, 0, 55 } },
		royalacorn = { count = { part = "acorn.screws" }, color = { part = "acorn.stones" }, label = { part = "acorn.name" }, uv = { 0, 11, -8.9, 180, 0 } },
		patrickgrandmaster = { count = { part = "patrick.buttons" }, label = { part = "patrick.name" }, uv = { 0, 14.3, 1.2, 180, 10 } },
		-- crowns
		tincrownoflombardo = { count = { part = "tin.platefront", box = "x -3.4 3.4" }, color = { part = "tin.redstone", box = "x -2 2 z 5 12" }, seams = { part = "tin.plate" }, uv = { 0, 9, -8, 0, 40, tilt = 5 }, uvwrong = { 0, 8.5, 9, 0, 0 } },
		empresseugenia = { count = { part = "eug.bird" }, color = { part = "eug.square", from = { 0, 5 } }, seams = { part = "eug.wings", box = "x -3.5 3.5 z 5 12" }, uv = { 0, 11.8, 5, 0, 40 }, uvwrong = { 0, 4.6, 6.8, 0, 0 } },
		ninedragoncrown = { count = { part = "nine.dragon" }, color = { part = "nine.cap" }, uv = { 0, 11.5, 0, 0, -40, tilt = 5 } },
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
		local it = { id = id, yaw = Items.info[id].yaw or 0, radius = size.Magnitude / 2, size = size, mid = box.Position, parts = {}, A = {}, B = {}, C = {}, N = {}, P = {}, col = {}, texts = rec.texts, limbs = rec.limbs }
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

	---------------------------------------------------------------- a mistake: from where to look, the ring, the zoom
	local EYES = {}
	for _, pitch in { -35, 0, 18, 36, 54 } do for k = 0, 15 do table.insert(EYES, aim(k * 22.5, pitch)) end end
	local function liking(dir, home) -- from the front, from the side that the item shows by itself, not steep and rather not from below
		return 1 + 0.35 * dir.Z + 0.25 * dot(dir, home) - 0.5 * max(0, abs(dir.Y) - 0.5) - 0.4 * max(0, -dir.Y)
	end
	-- from where one sees most of these places of one version of the item. Gives each of them the field eye
	function Make.eyes(it, places)
		local home, wide = aim(-it.yaw, 17), it.radius * 2.06
		local function try(dir) -- how much of each place this side shows (area), and to where it looks there
			local v = view(it, dir, it.mid, wide, 150)
			local r = {}
			for i, place in places do
				local count, sum = 0, V()
				each(v, place, function(_, _, _, t) count += 1; sum += it.N[t] end)
				r[i] = { dir = dir, area = count / v.k / v.k, like = liking(dir, home), n = count > 0 and sum / count or V() }
			end
			return r
		end
		local seen = {}
		for k, dir in EYES do seen[k] = try(dir) end
		for i, place in places do
			local most = 0
			for _, r in seen do most = max(most, r[i].area) end
			if most == 0 then error(it.id .. " " .. place.what .. ": this place cannot be seen from anywhere") end
			local function points(q) return (q.area / most) ^ 1.5 * q.like end
			local best = seen[1][i]
			for _, r in seen do if points(r[i]) > points(best) then best = r[i] end end
			-- something flat is seen best straight from its front, words always
			local yaw, pitch = angles(best.n)
			if pitch < 0 and (place.words or pitch > -25) then pitch = 0 end
			local own = try(aim(yaw, min(pitch, STEEP)))[i]
			if place.words or points(own) * (best.n.Magnitude > 0.93 and 1.12 or 1) > points(best) then best = own end
			place.eye = best.dir
		end
	end
	local function circle(list) -- the smallest circle around points { x, y, x, y ... }: goes a smaller and smaller step to the furthest one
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
	-- so that a place of this size fills this share of the picture and its ring fits into it. The same sums as in Client/Inspector: the camera stands in the
	-- same distance from the middle of the item, so what lies in front of it (near) looks bigger
	local function zoom(it, w, h, share, size, near)
		local flat, t = Vector2.new(it.size.X, it.size.Z).Magnitude / 2, math.tan(rad(20))
		local far = max(it.size.Y / 2 / TALL, flat * 0.92 / WIDE) / (t * 0.92) + flat * 0.4
		local view = 2 * (far - near) * t
		return clamp(min(view * TALL * 0.5 / h, view * WIDE * share / w, view * TALL / (0.864 * size * it.radius)), 1.2, 3.4)
	end
	-- how far the item sticks out in front of p, between the circles r0 and r1 around it. Steps bigger than most do not count
	local function high(it, p, dir, r0, r1, most)
		local v = view(it, dir, p, r1 * 2.02, 140)
		local top = 0
		for y = 0, 139 do for x = 0, 139 do
			local u, w = (x - 69.5) / v.k, (69.5 - y) / v.k
			local r = math.sqrt(u * u + w * w)
			local d = r >= r0 and r <= r1 and depth(v, x, y)
			if d and d <= most then top = max(top, d) end
		end end
		return top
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
		-- the surface in the middle. Where nothing is there (between two feet), the middle floats as far in front as the nearest piece of the place
		local v = view(it, dir, mid, wide, 220)
		local px, py = floor(110 + cx * v.k), floor(110 - cy * v.k)
		local d = depth(v, px, py)
		local near, nd = 1e9, 0
		local low, top = 1e9, -1e9
		each(v, place, function(x, y, e)
			local q = (x - px) ^ 2 + (y - py) ^ 2
			if q < near then near, nd = q, e end
			low, top = min(low, e), max(top, e)
		end)
		local air = not d or d < low - r or d > top + r
		local p = spot(v, px, py, air and nd or d)
		local lift = high(it, p, dir, 0.34 * size * it.radius, 0.45 * size * it.radius, 1e9) + 0.05 -- where Inspector draws the ring
		return { it = it, p = p, yaw = yaw, pitch = pitch, size = size, lift = lift, zoom = zoom(it, x1 - x0, y1 - y0, place.words and 0.66 or 0.5, size, dot(p - it.mid, dir) + lift) }
	end

	---------------------------------------------------------------- a mark of the UV lamp: lies flat on the surface
	function Make.mark(it, q) -- q = { x, y, z, yaw, pitch } from WHERE
		local r = it.radius
		local from = aim(q[4], q[5])
		local v = view(it, from, V(q[1], q[2], q[3]), 0.5 * r, 121, q.glass)
		local d = depth(v, 60, 60)
		if not d then error(it.id .. ": the ray of the mark hits nothing") end
		local p = spot(v, 60, 60, d)
		-- to where does the surface look around there? The middle of all its small pieces that are about as far out
		local sum = V()
		for y = 0, 120 do for x = 0, 120 do
			local e = depth(v, x, y)
			if e and (x - 60) ^ 2 + (y - 60) ^ 2 < (0.17 * r * v.k) ^ 2 and abs(e - d) < 0.15 * r then
				local t = it.N[buffer.readu32(v.who, (y * 121 + x) * 4)]
				sum += t / max(dot(t, from), 0.2) -- a steep piece shows only little of itself
			end
		end end
		local n, tilt = sum.Unit, q.tilt or 40
		local off = deg(math.acos(clamp(dot(n, from), -1, 1)))
		if off > tilt then n = from:Lerp(n, tilt / off).Unit end
		local yaw, pitch = angles(n)
		if pitch < -LOW or pitch > STEEP then yaw = q[4] end -- a floor looks to nowhere, so it keeps the side from which we came
		yaw, pitch = floor(yaw + 0.5), clamp(floor(pitch + 0.5), -LOW, STEEP)
		-- size and zoom are the ones that Inspector and Bench take for every mark
		return { it = it, p = p, yaw = yaw, pitch = pitch, size = 0.34, zoom = 1.7, lift = high(it, p, aim(yaw, pitch), 0, 0.18 * r, q.float and 1e9 or 0.12 * r) + 0.05 }
	end

	---------------------------------------------------------------- the skin: places for scratches and dirt
	local VIEWS = { { 0, 8, 8 }, { -42, 12, 6 }, { 42, 12, 6 }, { 0, 48, 4 }, { -88, 8, 2 }, { 88, 8, 2 } } -- from where, how many places
	local BACK = { { 180, 8, 4 }, { -140, 12, 2 }, { 140, 12, 2 } } -- only for an item that has too little room at the front (cards)
	local ENOUGH, LEAST = 20, 14 -- with fewer than the first number the back is looked at too. Bad places are thrown out as long as the second number remains: Models puts up to 10 spots there
	-- names of what is or looks like glass, a lamp, a picture or words
	local NOT = { "glass", "lens", "window", "shield", "lamp", "light", "leds", "dome", "visor", "covers", "mirror", "bulb", "shine", "glint", "gleam", "eye", "screen",
		"words", "name", "number", "print", "title", "letter", "power", "hits", "rules", "sign", "numerals", "chain", "hour", "minute", "second" }
	local ROOM, TIGHT = 0.033, 0.02 -- so much room is around every place, as part of the radius. The small one only when there is not enough of the other
	local TRIES = { { gap = 0.12, room = ROOM }, { gap = 0.12, room = TIGHT }, { gap = 0.07, room = ROOM }, { gap = 0.07, room = TIGHT } } -- gap = the way to the next place
	local WAYS = { 0.02, 0.4, 1.6 } -- how far the place may move, in design units
	-- what Server/Models puts there, as part of the radius: the longest scratch, how far the short ones lie beside it, the widest spot of dirt. And how much higher or lower the item may be under a scratch: over its studs, not over an edge
	local LINE, BESIDE, SPOT, UNEVEN = 0.15, 0.028, 0.12, 0.02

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
		local r, out = it.radius, {}
		local w = WHERE[it.id] or {}
		local ok = {} -- which parts can get dirt
		for i, p in it.parts do
			ok[i] = not p.clear and p.mat ~= "Neon"
			for _, word in NOT do if string.find(string.lower(p.name), word, 1, true) then ok[i] = false end end
			if p.name == w.shell then ok[i] = true end
		end
		local case = Items.info[it.id].family == "Cards" -- a card lies in a glass case and stands on a foot. The dirt sits on the card
		local clean = {}
		for _, box in string.split(case and "y -1 2.3" or w.clean or "", "|") do if box ~= "" then table.insert(clean, { limits(box) }) end end
		local function free(p) -- not on a screen or on a foot?
			for _, q in clean do
				local lo, hi = q[1], q[2]
				if p.X > lo.X and p.Y > lo.Y and p.Z > lo.Z and p.X < hi.X and p.Y < hi.Y and p.Z < hi.Z then return false end
			end
			return true
		end
		local function inside(p, n) -- in one of the red rings?
			for _, what in KINDS do
				local s = places[what]
				local dir = aim(s.yaw, s.pitch)
				local off = p - s.p
				if dot(n, dir) > 0 and (off - dir * dot(off, dir)).Magnitude < (0.45 * s.size + ROOM) * r then return true end
			end
			return false
		end
		local still, rocks = 0, 0 -- how much one sees of what stands still and of what rocks a little
		local function test(v, x, y) -- a good place? -> { p, n, way, room, limb = the piece, when it moves }
			local i = buffer.readu32(v.who, (y * v.n + x) * 4)
			local part, n = i > 0 and it.P[i], it.N[i]
			if not part or not ok[part] or dot(n, v.out) < 0.64 then return nil end -- 50 degrees
			local d = depth(v, x, y)
			local p, limb = spot(v, x, y, d), it.parts[part].limb
			local far = way(it, limb, p)
			if far <= 0.02 then still += 1 elseif far <= 1.6 then rocks += 1 else return nil end
			if inside(p, n) or not free(p) then return nil end
			local a, b, c = dot(n, v.right), dot(n, v.top), dot(n, v.out)
			local most, room = floor(ROOM * r * v.k + 0.5), 1e9
			for dy = -most, most do for dx = -most, most do
				local q = math.sqrt(dx * dx + dy * dy)
				if q <= most and q < room then
					local e = depth(v, x + dx, y + dy)
					local other = it.P[buffer.readu32(v.who, ((y + dy) * v.n + x + dx) * 4)]
					if not e or abs(e - (d - (a * dx - b * dy) / c / v.k)) > 0.03 * r -- an edge or a hole
						or other ~= part and (q <= most / 2 or not ok[other] or it.parts[other].limb ~= limb) then room = q end
				end
			end end
			room /= v.k * r
			return room >= TIGHT and { p = p, n = n, way = far, limb = far > 0.02 and it.limbs[limb].name or nil, room = room, on = limb } or nil
		end
		local function measure(s, start) -- how wide a spot can be there, and how long a scratch: which way has the most room? All directions are tried, beginning with number start
			local yaw, pitch = angles(s.n)
			local eye = aim(floor(yaw + 0.5), floor(pitch + 0.5)) -- as the finished model knows it
			local home = CFrame.lookAlong(Vector3.zero, V(-eye.X, eye.Y, -eye.Z)) -- there the front looks to -Z, so x and z change their sign
			local side, up = V(-home.RightVector.X, home.RightVector.Y, -home.RightVector.Z), V(-home.UpVector.X, home.UpVector.Y, -home.UpVector.Z)
			-- everything around it that looks to the same side, seen straight from above
			local near, wide, A, B, C, N, P = {}, 0.12 * r, it.A, it.B, it.C, it.N, it.P
			for i = 1, #A do
				if dot(N[i], eye) > 0.05 and not (case and it.parts[P[i]].glass) then
					local a, b, c = A[i] - s.p, B[i] - s.p, C[i] - s.p
					local ax, bx, cx = dot(a, side), dot(b, side), dot(c, side)
					if min(ax, bx, cx) < wide and max(ax, bx, cx) > -wide then
						local ay, by, cy = dot(a, up), dot(b, up), dot(c, up)
						local area = (bx - ax) * (cy - ay) - (cx - ax) * (by - ay)
						if min(ay, by, cy) < wide and max(ay, by, cy) > -wide and abs(area) > 1e-9 then
							local h = dot(a, eye)
							table.insert(near, { x = ax, y = ay, bx = (bx - ax) / area, by = (by - ay) / area, cx = (cx - ax) / area, cy = (cy - ay) / area, h = h, hb = dot(b, eye) - h, hc = dot(c, eye) - h, part = P[i] })
						end
					end
				end
			end
			local function flat(x, y) -- does the item go on there like a flat plate? What is much higher does not count: a chin above a neck
				local best, part = -1e9, nil
				for _, q in near do
					local dx, dy = x - q.x, y - q.y
					local u, v = dx * q.cy - dy * q.cx, dy * q.bx - dx * q.by
					if u > -1e-5 and v > -1e-5 and u + v < 1.00001 then
						local h = q.h + u * q.hb + v * q.hc
						if h > best and h < 2 * UNEVEN * r then best, part = h, q.part end
					end
				end
				return part ~= nil and ok[part] and it.parts[part].limb == s.on and abs(best) < UNEVEN * r
			end
			local room = 0
			for k = 1, 8 do -- wider and wider
				local fine, q = true, k / 8 * SPOT / 2 * r
				for i = 0, 11 do fine = fine and flat(math.cos(i * math.pi / 6) * q, math.sin(i * math.pi / 6) * q) end
				if not fine then break end
				room = k / 8
			end
			s.spot, s.roll, s.line = max(room * SPOT, 0.02), 0, 0
			local beside = min(BESIDE, s.spot * 0.4) * r
			for i = 0, 11 do
				local roll, free = (start + i) % 12 * 15, 10
				local sin, cos = math.sin(rad(roll)), math.cos(rad(roll))
				for _, k in { 0, beside, -beside } do for _, way in { 1, -1 } do for t = 1, free do -- longer and longer
					local q = way * t / 10 * LINE / 2 * r
					if not flat(cos * k - sin * q, sin * k + cos * q) then free = t - 1 break end
				end end end
				if free / 10 * LINE > s.line + 0.004 then s.roll, s.line = roll, free / 10 * LINE end
			end
		end
		local function fill(views)
			local lists, want = {}, {}
			for k, q in views do
				local v = view(it, aim(q[1], q[2]), it.mid, r * 2.06, 220, not case)
				lists[k], want[k] = {}, q[3]
				for i = 1, 207 * 207 do -- every square once, in a mixed order
					local at = i * 20011 % (207 * 207)
					local one = test(v, 6 + at % 207, 6 + at // 207)
					if one then table.insert(lists[k], one) end
					if #lists[k] >= 500 then break end
				end
			end
			-- first only what stands still. When that is only a small piece (the foot of a duck), also what rocks a little
			for _, most in still > rocks and WAYS or { 1.6 } do for _, try in TRIES do for k, list in lists do
				while want[k] > 0 do
					local best, far = nil, try.gap * r
					for _, c in list do
						if c.way <= most and c.room >= try.room then
							local near = 1e9
							for _, o in out do near = min(near, (o.p - c.p).Magnitude) end
							if near > far then best, far = c, near end
						end
					end
					if not best then break end
					table.insert(out, best)
					want[k] -= 1
				end
			end end end
		end
		fill(VIEWS)
		if #out < ENOUGH then fill(BACK) end
		for i, s in out do measure(s, i * 5) end
		for i = #out, 1, -1 do if #out > LEAST and (out[i].spot < 0.03 or out[i].line < 0.06) then table.remove(out, i) end end -- a speck is no scratch
		return out
	end

	---------------------------------------------------------------- all places of one item
	-- places.count ... places.uvwrong = { p, yaw, pitch, lift, size, zoom, it = the version of the item that shows it }, the real item
	function Make.places(id)
		local shapes, where, out = {}, WHERE[id] or {}, {}
		local real = Make.read(id, nil, shapes)
		local lists = {} -- the places of every version, so each version is looked at only once
		for _, what in KINDS do
			local w = where[what] or {}
			local fake = not (w.part and not w.fake) and Make.read(id, { [what] = true }, shapes) or nil
			local place = { what = what, it = w.fake and fake or real, set = {}, box = w.box, words = what == "label" }
			place.lo, place.hi = limits(w.box)
			if w.part then
				for name in string.gmatch(w.part, "%S+") do
					local there = false
					for _, p in place.it.parts do
						if string.find(p.name, name) then there = true; for k = p.first, p.last do place.set[k] = true end end
					end
					if not there then error(id .. " " .. what .. ": it has no part " .. name .. " any more, change the table WHERE") end
				end
			else place.set = Make.only(place.it, w.fake and real or fake) end
			lists[place.it] = lists[place.it] or {}
			table.insert(lists[place.it], place)
			out[what] = place
		end
		for it, list in lists do Make.eyes(it, list) end
		for what, place in out do
			local from = (where[what] or {}).from
			if from then place.eye = aim(from[1], from[2]) end
			out[what] = Make.ring(place)
		end
		for _, what in { "uv", "uvwrong" } do out[what] = Make.mark(real, where[what] or where.uv) end
		return out, real
	end

	---------------------------------------------------------------- the block for Shared/Spots.luau. There x and z count from the pivot: the front looks to -Z
	local function short(...)
		local t = { ... }
		for i, v in t do
			v = floor(v * 100 + 0.5) / 100
			t[i] = v == 0 and "0" or string.format("%.7g", v)
		end
		return table.concat(t, " ")
	end
	function Make.text(id)
		local places, real = Make.places(id)
		local lines = {}
		for _, what in { "count", "color", "label", "seams", "uv", "uvwrong" } do
			local s = places[what]
			table.insert(lines, what .. " " .. short(-s.p.X, s.p.Y, -s.p.Z, s.yaw, s.pitch, s.lift, s.size, s.zoom))
		end
		local skin = {}
		for _, s in Make.skin(real, places) do
			local yaw, pitch = angles(s.n)
			table.insert(skin, short(-s.p.X, s.p.Y, -s.p.Z, floor(yaw + 0.5), floor(pitch + 0.5)) .. " " .. (s.limb or "-") .. " " .. short(s.roll, floor(s.line * 1000), floor(s.spot * 1000)) .. ";")
		end
		table.insert(lines, "skin " .. table.concat(skin, " "))
		return "\t" .. id .. " = [[\n" .. table.concat(lines, "\n") .. "]],\n"
	end
	function Make.run(name) -- a family or one item
		local out = {}
		for _, id in Items.families[name] or { name } do table.insert(out, Make.text(id)); task.wait() end
		local file = "Studio/Export/spots/" .. string.gsub(string.lower(name), " ", "_") .. ".txt"
		Http:PostAsync("http://localhost:8766/" .. file, table.concat(out), Enum.HttpContentType.TextPlain)
		return #out .. " items written to " .. file
	end

	---------------------------------------------------------------- to look at it
	function Make.look(id, parent, cf, unit)
		local m = Instance.new("ModuleScript")
		m.Source = Http:GetAsync(BASE .. "Game/Shared/Spots.luau", true) -- always fresh from the disk
		local Spots = require(m)
		local folder = Instance.new("Folder")
		folder.Name, folder.Parent = "Spots_" .. id, parent
		local model = Items.build(id, Kit.new("Item", folder, CFrame.new()), cf, unit, { still = true }).model
		local home = model:GetPivot()
		local function put(name, at, size, color, shape)
			local p = Instance.new("Part")
			p.Name, p.Anchored, p.CanCollide, p.CastShadow, p.Material = name, true, false, false, Enum.Material.Neon
			p.Shape, p.Size, p.Color, p.CFrame, p.Parent = shape, size, color, at, folder
		end
		for _, what in { "count", "color", "label", "seams", "uv", "uvwrong" } do
			local s = Spots.get(id, what)
			local at = home * CFrame.lookAlong(s.point * unit, s.normal)
			put(what, at, Vector3.one * 0.5 * unit, Color3.fromRGB(240, 40, 64), Enum.PartType.Ball)
			put(what, at * CFrame.new(0, 0, -1.5 * unit) * CFrame.Angles(0, math.pi / 2, 0), V(3, 0.2, 0.2) * unit, Color3.fromRGB(240, 40, 64), Enum.PartType.Cylinder)
		end
		for _, s in Spots.skin(id, 1, 99) do put("skin", home * CFrame.new(s[1] * unit), Vector3.one * 0.3 * unit, Color3.fromRGB(60, 220, 90), Enum.PartType.Ball) end
		return folder
	end
	return Make
end
