--[[
	REAL OR FAKE - the pictures for the Roblox page (icon, pictures, short videos), built from the finished game. In Edit, after the full build:

	local m = Instance.new("ModuleScript"); m.Source = game:GetService("HttpService"):GetAsync("http://localhost:8766/Studio/Tools/PagePictures.luau", true)
	return require(m)("question")                   builds the things of one picture and gives back a camera for each:  name: x, y, z | x, y, z  (where it stands | where it looks)
	return require(m)("wall", { color = "white" })  only changes the wall behind them, black or white
	return require(m)("clear")                      takes everything away again: light = Day, FieldOfView = 70, the camera is back where it was

	HOW A PICTURE IS MADE
	1. A simulated screen of 1920 x 1080. Then every screen_capture IS a picture of exactly this size (without it they have only 1286 x 764). The old way with four zoomed captures
	   (page_stitch.py plan and make) is NOT needed any more.
	     local sim = game:GetService("StudioDeviceSimulatorService"); sim:SetDeviceAsync("average_windows"); sim:SetResolutionAsync(1920, 1080)
	     sim:SetScalingModeAsync(Enum.DeviceSimulatorScalingMode.ActualResolution); settings().Studio["Show Hover Over"] = false; game:GetService("Selection"):Set({})
	   At the end: sim:SetScalingModeAsync(Enum.DeviceSimulatorScalingMode.ScaleToPhysicalSize); sim:StopSimulationAsync(); settings().Studio["Show Hover Over"] = true
	2. Every thing of the picture stands alone before a shining wall, 100 studs from the next one. Capture each one with its camera, save it as <name>_b.jpg, make the wall white and capture
	   all of them again with the same cameras: <name>_w.jpg. Out of the two page_stitch.py knows how much of every point is the thing: clean edges without a colored fringe.
	3. python page_stitch.py question FOLDER out.png words.png   puts the layers together like stickers: rays with big studs behind, a white line around every thing, shadows, the words.
	   A thing can be moved, turned or made bigger there without a new capture. The words alone come from page_words.ps1 -In none:1920x1080 (what to write: head of page_stitch.py).

	THE PICTURES (SETS below, page_stitch.py has the same names): icon_a = the robot, half real and half fake, icon_b = the stamp hits a teddy, icon_c = the cat with the magnifying glass,
	question = REAL OR FAKE?, spot = SPOT IT! (two tin robots, one lamp is wrong), stamp = BUSTED! (a car, the stamp, a dog and a bear, the audience), shop = YOUR SHOP! (the owner, three guests)
	layers = the same with your own things: { list = { thing, thing, ... } }. What a thing can be stands at the scene "layers"
	OUT OF THE GAME ITSELF, one plain capture <name>.jpg with the camera it gives back:
	stage = the empty stage at night, the background of stamp       shelves = the wall of a big shop full of goods, the background of shop
	market = the whole town when the bell rings, full of people. Then the same camera four times more, for the masks of the sky and of the stage:
	require(m)("wall", { at = "sky", color = "black" }), "white", and at = "stage", "black", "white". page_stitch.py market makes the evening sky and the white line around the stage
	ONLY THINGS THAT PLAYERS CAN GET belong into a picture for the page (Catalog: launch). The scene market hides all the others, shelves and SETS only use such things (not icon_b: its teddy comes later).
	clip = one thing alone, for the short videos (Tools/clip_make.py), on the server of a RUNNING game, so that the thing moves:
	{ item = "boltbot", fake = { count = true }, color = "blue", at = CFrame.new(0, 600, 0) }. No fake = the real one. Put this module into ServerStorage before Play
	NEVER save the place while a scene stands there: stage and market change the light and words and hide things of the map. The next call or "clear" puts all of it back.
]]
local ServerStorage = game:GetService("ServerStorage")
local V, CF, rad = Vector3.new, CFrame.new, math.rad
local function ry(d) return CFrame.Angles(0, rad(d), 0) end
local function rz(d) return CFrame.Angles(0, 0, rad(d)) end
local function rx(d) return CFrame.Angles(rad(d), 0, 0) end
local X = 24000

-- the things of the finished pictures. from, to = the camera, seen from the foot of the thing. Is one of them changed, its place in page_stitch.py has to change too
local FAKE = { count = true, color = true, label = true, seams = true, eyes = true }
local FACE = { V(0, 22.55, 15.6), V(0, 20.8, 0) }
local HEAD = { V(0, 21.35, 0), 5 }
local REAL_STAMP = { "stamp", "REAL", name = "stamp_real", turn = 14.13, lean = -7.76, roll = -1.95, from = V(0, 3.4, 27), to = V(0, 4.6, 0), lit = { V(0, 4.5, 0), 7 } }
local FAKE_STAMP = { "stamp", "FAKE", name = "stamp_fake", turn = -14.13, lean = -7.76, roll = 1.95, from = V(0, 3.4, 27), to = V(0, 4.6, 0), lit = { V(0, 4.5, 0), 7 } }
local GLASS = { "glass", name = "glass", r = 6.5, handle = 9, slant = 38, from = V(2.96, -4.46, 49.95), to = V(2.96, -4.46, 0) }
local function block(own) own:part(CF(0, 0, 0), V(3, 1, 1), Color3.fromRGB(250, 152, 66), "Plain", { solid = false, shadow = false }) end
local function crowd(own) -- five guests from behind with their arms up
	local Visitors = require(ServerStorage.MapBuilder.Visitors)
	for _, q in { { -9.6, 0, "cat", 2, 150, 140, "teal" }, { -4.7, 0.6, "sheep", 4, 138, 156, "red" }, { 0.2, 0, "dog", 6, 158, 140, "yellow" }, { 5, 0.7, "pig", 1, 146, 152, "blue" }, { 9.8, 0, "bear", 8, 142, 152, "yellow" } } do
		local s = Visitors.make(own, CF(q[1], 0, q[2]) * ry(180 + q[1] * 1.6), { kind = q[3], seed = q[4], shirt = q[7], wear = "scarf" })
		for name, a in { ArmL = q[5], ArmR = -q[6] } do local x = s.model:FindFirstChild(name); x:PivotTo(x:GetPivot() * rz(a)) end
	end
end
local function apron(own) -- what a shop owner wears
	local C, body = require(ServerStorage.MapBuilder.Kit).C, own.model:FindFirstChild("Body")
	for _, x in body:GetChildren() do if x.Size.X > 2.2 or x.Size.X < 0.6 then x:Destroy() end end -- without scarf and tail
	local h, soft = require(ServerStorage.MapBuilder.Kit).new("Apron", body, body:GetPivot() * ry(180)), { solid = false, shadow = false }
	h:box(0, -0.25, 0.56, 1.6, 1.75, 0.16, C.navy, "Smooth", soft)
	for _, q in { -1, 1 } do h:box(q * 0.62, 1.4, 0.55, 0.26, 0.66, 0.14, C.navy, "Smooth", soft) end
	h:box(0, 0.1, 0.68, 0.9, 0.62, 0.1, C.gold, "Smooth", soft)
	for _, q in { -1, 1 } do h:part(CF(q * 0.36, 1.66, 0.7) * rz(q * 14), V(0.6, 0.5, 0.2), C.yellow, "Smooth", soft) end
	h:box(0, 1.52, 0.72, 0.28, 0.3, 0.24, C.yellow, "Smooth", soft)
end
local function queue(own) -- three guests from behind, they look at the goods
	local Visitors = require(ServerStorage.MapBuilder.Visitors)
	for _, q in { { -5.66, 0, "pig", 1, 152, 146, "yellow", "cap", -16 }, { 0, 0, "bear", 4, 150, 14, "purple", "straw", 0 }, { 5.66, 0, "dog", 6, 146, 152, "teal", "cap", 16 } } do
		local s = Visitors.make(own, CF(q[1], 0, q[2]) * ry(180 + q[9]), { kind = q[3], seed = q[4], shirt = q[7], wear = q[8] })
		for name, a in { ArmL = q[5], ArmR = -q[6] } do local x = s.model:FindFirstChild(name); x:PivotTo(x:GetPivot() * rz(a)) end
	end
end
-- the people of the scene "market": x, z, how far they are turned (0 = they look at the stage), how far the arms are up (none = they walk), what they wear
local PEOPLE = {
	{ -30.5, -95.6, -62, 150 }, { -24.9, -88, -46, 20 }, { -17.4, -82.1, -30, 146 }, { -8.5, -78.4, -14, 158 }, { 8.5, -78.4, 14, 150 }, { 17.4, -82.1, 30, 24 }, { 24.9, -88, 46, 154 }, { 30.5, -95.6, 62, 146 }, -- the eight stands of the auction
	{ -3.6, -67, 0, 150 }, { 3.8, -62, 6 }, { -4, -54, -4, 140 }, { 4.4, -49, 0 }, { -8, -46, 8 }, { 8.5, -42, -6, 150, "balloon" }, { -2, -40, 0 }, { 5, -33, 4, 140 }, { -6.5, -31, -6 }, { 1, -24, 0 }, { -9, -20, 6, 150 }, { 8.5, -19, -4 }, { -3, -11, 4 }, { 5.5, -8, -6, 20 }, -- on their way to the stage
	{ -18, 4, 150, 20 }, { 19, 6, 205, 146 }, { -21, 25, -100, 18, "balloon" }, { 21.5, 27, 96, 150 }, -- around the fountain
	{ -13, 41, 176, -150 }, { 13.5, 41.5, 186, 148 }, { 24.5, 34, -24, 146 }, { -8.6, 45.5, 168 }, { 20, 43.5, 194, 18, "balloon" }, { -20.5, 43.5, -12, 150 }, { 8.4, 46, 184, -146, "scarf", "cat" }, { -26, 33.5, 16 }, -- in front, the biggest ones: most of them look at you
	{ -40, 32, 0, 20 }, { -34, 33, 10, 140 }, { 35, 32, -8, 20 }, { 41, 33, 0 }, { -35, -15.5, 0, 24 }, { -28.5, -16, 8, 150 }, { 29, -16, -8, 20 }, { 35.5, -15.5, 0, 146, "balloon" }, -- at the stalls
	{ -69, -18, 90, 18 }, { -67, -68, 90 }, { 69, -23, -90, 140 }, { 67, -69, -90, 20 }, { -54, -44, 30 }, { 54, -46, -30 }, { -57, 10, 60 }, { 56, 12, -50, 150 }, { -60, 34, 40 }, { 60, 36, -40 }, -- at the shops
}
local SETS = {
	icon_a = {
		{ "item", "boltbot", name = "face_real", from = FACE[1], to = FACE[2], lit = HEAD },
		{ "item", "boltbot", name = "face_fake", fake = FAKE, from = FACE[1], to = FACE[2], lit = HEAD },
	},
	icon_b = {
		{ "shocked", "beanyprincess", name = "teddy", from = V(0, 12.6, 42), to = V(0, 11.4, 0), lit = { V(0, 11, 0), 9 } },
		FAKE_STAMP,
	},
	icon_c = { -- the cat has no eyes and only one arm: page_stitch.py draws the eyes, the arm at the handle is the block
		{ "guest", "cat", name = "catface", seed = 5, wear = "bag", shirt = "blue", eyes = false, gone = { "ArmR" }, pose = { Head = { -3, -9, 6 }, ArmL = { 0, 0, 14 } }, from = V(0, 5, 10.5), to = V(0, 4.35, 0) },
		GLASS,
		{ "item", "boltbot", name = "robot", turn = 28, from = V(0.09, 16.75, 53.35), to = V(0.09, 12.07, -0.11) },
		{ "block", name = "arm", extra = block, turn = 14, roll = 9, from = V(0, 1.29, 4.49), to = V(0, 0, 0) },
	},
	question = {
		{ "item", "boltbot", name = "bust", key = 0.2, from = V(0, 21.6, 25), to = V(0, 18.7, 0) },
		REAL_STAMP, FAKE_STAMP,
		{ "guest", "cat", name = "cat", seed = 5, wear = "scarf", shirt = "blue", look = { 0.8, 0.7 }, brows = { -14, 24 }, browup = { 0, 0.16 }, pose = { Head = { 10, 14, -6 }, ArmL = { 0, 0, 10 }, ArmR = { 118, 0, 24 } }, turn = 22, from = V(-0.23, 4.48, 14.24), to = V(-0.23, 3.23, -0.05) },
		{ "guest", "panda", name = "panda", seed = 1, wear = "camera", shirt = "yellow", look = { -0.8, 0.7 }, eyesize = 0.66, brows = { 24, -14 }, browup = { 0.16, 0 }, pose = { Head = { 10, -14, 6 }, ArmL = { 0, 0, 12 }, ArmR = { 0, 0, -160 } }, turn = -22, from = V(-0.02, 4.23, 13.47), to = V(-0.02, 3.05, -0.08) },
	},
	spot = {
		{ "item", "machinoman", name = "machino_real", from = V(0, 21.4, 25), to = V(0, 20, 0) },
		{ "item", "machinoman", name = "machino_fake", fake = { color = true }, from = V(0, 21.4, 25), to = V(0, 20, 0) }, -- one ear lamp is white
		{ "item", "machinoman", name = "machino_near", fake = { color = true }, from = V(6, 23.6, 17), to = V(2.6, 23.2, -0.8) }, -- what the glass shows
		GLASS,
	},
	stamp = { -- its background is one more capture, stage.jpg: the scene "stage"
		{ "item", "manxter", name = "buggy", fake = FAKE, turn = 32, up = 12 },
		{ "guest", "dog", name = "dog", seed = 3, wear = "scarf", shirt = "blue", turn = 14, look = { 0.75, 0.75 }, brows = { -14, -14 }, browup = { -0.05, -0.05 }, mouth = 0.5,
			pose = { Head = { 8, -6, 4 }, ArmL = { 0, 0, 140 }, ArmR = { 0, 0, -140 } } },
		{ "guest", "bear", name = "bear", seed = 1, wear = "scarf", shirt = "teal", turn = -14, look = { -0.75, 0.75 }, brows = { -14, -14 }, browup = { -0.05, -0.05 }, mouth = 0.45,
			pose = { Head = { 8, 6, -4 }, ArmL = { 0, 0, 132 }, ArmR = { 0, 0, -148 } } },
		{ "crowd", name = "crowd", key = 0, extra = crowd, from = V(0, 5.2, 30), to = V(0, 4.4, 0) },
		FAKE_STAMP,
	},
	shop = { -- its background is one more capture, shelves.jpg: the scene "shelves"
		{ "guest", "cat", name = "owner", seed = 5, wear = "scarf", shirt = "red", extra = apron, turn = -8, look = { -0.1, 0.1 }, brows = { -8, -8 }, browup = { 0.12, 0.12 }, smile = 1.4,
			pose = { Head = { 4, 0, -5 }, ArmL = { 0, 0, 112 }, ArmR = { 0, 0, -170 } } },
		{ "queue", name = "queue", extra = queue, from = V(0, 7.6, 30), to = V(0, 4.4, 0) },
	},
}

local function visit(cam) -- words on the signs of the town are only drawn after the camera stood near them for a moment
	cam.FieldOfView = 70
	for _, x in { { V(-60, 14, -10), V(-90, 14, -46) }, { V(60, 14, -10), V(90, 14, -46) }, { V(0, 20, -60), V(0, 24, -112) }, { V(-60, 14, 45), V(-90, 14, 30) }, { V(60, 14, 45), V(90, 14, 30) }, { V(-60, 14, 96), V(-90, 14, 82) }, { V(60, 14, 96), V(90, 14, 82) }, { V(-34, 14, 50), V(-34, 8, 0) }, { V(34, 14, 50), V(34, 8, 0) }, { V(0, 14, 60), V(0, 6, 22) } } do
		cam.CFrame = CFrame.lookAt(x[1], x[2]); task.wait(0.6)
	end
end

return function(scene, o)
	o = o or {}
	local cam, Materials = workspace.CurrentCamera, game:GetService("MaterialService")
	if scene == "wall" then
		local p = workspace:FindFirstChild("Plot_page")
		assert(p and p:FindFirstChild("Wall"), "there is no wall: build a picture first")
		p.Wall.Color = o.color == "white" and Color3.new(1, 1, 1) or Color3.new(0, 0, 0)
		if o.at then -- in the town: "sky" = behind everything, "stage" = right behind the stage
			local E = game:GetService("Lighting") -- the next scene puts the light back
			E.Bloom.Intensity, E.SunRays.Intensity, E.Atmosphere.Density, E.Atmosphere.Haze, E.Atmosphere.Glare, E.ExposureCompensation = 0, 0, 0, 0, 0, 0
			E.Color.TintColor, E.Color.Saturation, E.Color.Contrast, E.Color.Brightness = Color3.new(1, 1, 1), 0, 0, 0
			p.Wall.Transparency = 0
			p.Wall.Size = o.at == "sky" and V(2048, 2048, 1) or V(150, 150, 1)
			p.Wall.CFrame = o.at == "sky" and CF(0, 0, -1400) or CF(0, 74, -156)
		end
		return "the wall is " .. (o.color or "black")
	end
	if workspace:FindFirstChild("Plot_page") then workspace.Plot_page:Destroy() end
	for p, t in shared.pageHidden or {} do p[p:IsA("BasePart") and "Transparency" or "Enabled"] = t end
	for i = #(shared.pageSet or {}), 1, -1 do local q = shared.pageSet[i]; q[1][q[2]] = q[3] end
	local signs = #(shared.pageSet or {}) > 0
	shared.pageHidden, shared.pageSet = {}, {}
	local mb = ServerStorage.MapBuilder
	local Light = require(mb.Light)
	if scene ~= "clip" then Light.apply("Day") end -- the running game has its own light
	if scene == "clear" then
		local was = shared.pageBefore
		if signs and cam then visit(cam) end -- the old words come back too
		if cam then cam.FieldOfView = 70; if was then cam.CFrame = was.view end end
		if was then for _, v in Materials:GetChildren() do if string.find(v.Name, "^StudExact") and not was.studs[v.Name] then v:Destroy() end end end -- studs in sizes that only the pictures had
		shared.pageBefore = nil
		return "the page pictures are gone"
	end
	if scene ~= "clip" and not shared.pageBefore then
		local studs = {}
		for _, v in Materials:GetChildren() do studs[v.Name] = true end
		shared.pageBefore = { view = cam.CFrame, studs = studs }
	end

	local Kit, Items, Landmark, Visitors = require(mb.Kit), require(mb.Collection), require(mb.Landmark), require(mb.Visitors)
	local C, shade, c3 = Kit.C, Kit.shade, Color3.fromRGB
	local plot = Instance.new("Folder"); plot.Name = "Plot_page"; plot.Parent = workspace
	local b = Kit.new("Page", plot, o.at or CF(X, 0, 0))
	local SOFT = { solid = false, shadow = false }

	local function set(x, what, value) table.insert(shared.pageSet, { x, what, x[what] }); x[what] = value end -- the next call puts it back, like everything that is hidden
	local function gone(p) -- a thing may be hidden twice (alone and with its shop): only the first time counts
		if shared.pageHidden[p] ~= nil then return end
		if p:IsA("BasePart") then shared.pageHidden[p] = p.Transparency; p.Transparency = 1 elseif p:IsA("SurfaceGui") then shared.pageHidden[p] = p.Enabled; p.Enabled = false end
	end
	local function hide(m) for _, p in m:GetDescendants() do gone(p) end end
	-- a wall of rays behind the subject: color(i, x) gives the color of ray number i, x = its side
	local function burst(at, r, n, back, ray)
		for _, s in { -1, 1 } do b:part(at * CF(s * r / 2, 0, -1), V(r, r * 2, 1), back(s), "Plain", SOFT) end
		local len = r * 1.45
		for i = 0, n - 1 do
			local a = (i + 0.5) / n * math.pi * 2
			local d, e = V(math.cos(a), math.sin(a), 0), V(-math.sin(a), math.cos(a), 0)
			local w = len * math.tan(math.pi / n / 2)
			for _, s in { -1, 1 } do
				local side = e * s
				b:part(at * CFrame.fromMatrix(d * len / 2 + side * w / 2, side:Cross(d), side, d), V(0.6, w, len), ray(d.X < 0 and -1 or 1), "Plain", SOFT)
				local q = plot.Page:GetChildren()
				local last = q[#q]
				if last:IsA("Part") then -- the kit makes boxes here, a ray is made of two wedges
					local p = Instance.new("WedgePart")
					p.Anchored, p.CanCollide, p.CastShadow, p.Size, p.CFrame, p.Color, p.Material, p.MaterialVariant = true, false, false, last.Size, last.CFrame, last.Color, last.Material, "StudPlain"
					p.TopSurface, p.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
					p.Parent = last.Parent; last:Destroy()
				end
			end
		end
	end
	local function stand(at, d, col) -- a round place to stand on
		local s = b:sub("Stand", at)
		s:cyl(0, -1.6, 0, d, 1.15, col, "Plain", SOFT) -- ends below the white top: two tops at the same height would flicker
		s:cyl(0, -0.5, 0, d + 0.8, 0.5, C.white, "Smooth", { solid = false })
		return s
	end
	local function stamp(word, at, k) -- one of the two big stamps of the stage
		local from = workspace.Map.Stage:FindFirstChild("Stamp_" .. word, true)
		local m = from:Clone()
		m:ScaleTo(k or 1)
		m.Parent = plot
		m:PivotTo(b.origin * at)
		return m
	end
	-- lights for a thing of the size r around the point at: from the front (key), from behind on both sides (rim, a bright edge), all without color unless it is asked for
	local function lamp(at, to, bright, range, angle, col, shadows)
		local p = Instance.new("Part")
		p.Name, p.Anchored, p.CanCollide, p.CanQuery, p.CastShadow, p.Transparency, p.Size = "Lamp", true, false, false, false, 1, V(0.2, 0.2, 0.2)
		p.CFrame = CFrame.lookAt(b.origin * at, b.origin * to)
		local l = Instance.new("SpotLight")
		l.Face, l.Range, l.Angle, l.Brightness, l.Color, l.Shadows = Enum.NormalId.Front, range, angle or 60, bright, col or C.white, shadows or false
		l.Parent = p
		p.Parent = plot
		return l
	end
	local function rig(at, r, k)
		k = k or {}
		if k.key ~= 0 then lamp(at + V(-1.3, 1.6, 2.6) * r, at, k.key or 0.35, r * 8, 50, c3(255, 246, 232)) end
		for _, s in { -1, 1 } do if k.rim ~= 0 then lamp(at + V(s * 2.2, 1.3, -1.7) * r, at + V(0, 0.2, 0) * r, k.rim or 2, r * 8, 60, k.rimColor or c3(235, 245, 255)) end end
	end
	local function eye(from, to) return string.format("%.2f, %.2f, %.2f | %.2f, %.2f, %.2f", from.X, from.Y, from.Z, to.X, to.Y, to.Z) end
	local function out(from, to) return eye(b.origin * from, b.origin * to) end
	local BLACK = c3(18, 16, 34)
	-- the word on a stamp as big as its dark plate, and white: on a small picture the real one is too small
	local function bigword(m)
		for _, t in m:GetDescendants() do
			if t:IsA("TextLabel") then
				local g, p = t.Parent, t.Parent.Parent
				p.Size = V(8.6, 3.2, 0.05)
				g.PixelsPerStud = 60
				local k = 2.05
				t.TextScaled, t.TextSize, t.TextColor3, t.Size = false, 100, c3(255, 255, 255), UDim2.fromScale(1 / k, 1 / k)
				t.AnchorPoint, t.Position = Vector2.new(0.5, 0.5), UDim2.fromScale(0.5, 0.5)
				local u = Instance.new("UIScale"); u.Scale = k; u.Parent = t
				local st = t:FindFirstChildWhichIsA("UIStroke")
				if st then st.Thickness = 5 end
				for _, x in t:GetChildren() do if x:IsA("UIPadding") then x:Destroy() end end
			end
		end
	end
	-- turns a hand or a head of a thing or a visitor around its joint: x forward, y around, z to the side, in degrees
	local function pose(model, name, x, y, z, size)
		local m = model:FindFirstChild(name, true)
		if not m then return end
		local joint = m:GetPivot()
		m.WorldPivot = joint
		if size then m:ScaleTo(size) end
		m:PivotTo(joint * CFrame.Angles(rad(x), rad(y), rad(z)))
		return m
	end
	-- feelings for a visitor of the market: lids over the eyes, eyebrows. They go into its head and turn with it
	local EYES = { cat = { 0.92, 0.52 }, dog = { 1, 0.52 }, bear = { 1, 0.52 }, pig = { 1, 0.6 }, sheep = { 0.62, 0.42, 1.5 }, panda = { 0.92, 0.5, 1.12 } } -- lower edge, how far from the middle, z of the face
	local FUR = { cat = c3(250, 152, 66), dog = c3(240, 196, 130), bear = c3(150, 92, 56), pig = c3(255, 160, 190), sheep = c3(140, 138, 166), panda = C.navy }
	local JAW = { -- lower edge of the snout, its z, how wide, how deep, color of the jaw
		dog = { 0.25, 1.4, 1, 0.7, c3(255, 255, 255) }, bear = { 0.2, 1.3, 1, 0.5, c3(244, 204, 150) }, pig = { 0.3, 1.25, 1.05, 0.5, c3(240, 110, 150) },
		cat = { 0.2, 1.2, 0.95, 0.3, c3(255, 255, 255) }, panda = { 0.28, 1.12, 0.9, 0.24, c3(255, 255, 255) }, sheep = { 0.12, 1.42, 1, 0.24, c3(140, 138, 166) },
	}
	local function mimic(m, q)
		local e = EYES[m.Name] or EYES.cat
		local head = m:FindFirstChild("Head")
		local h = Kit.new("Mimic", head, head:GetPivot() * CFrame.Angles(0, math.pi, 0))
		if q.look then -- big round eyes that look somewhere: { to the right, up }, -1..1
			q.eyes = false
			for n = -1, 1, 2 do
				local x, y, r = n * e[2], e[1] + 0.36, q.eyesize or 0.92
				h:cylZ(x, y, e[3] or 1.08, r + 0.14, 0.2, BLACK, "Neon", SOFT)
				h:cylZ(x, y, (e[3] or 1.08) + 0.03, r, 0.2, c3(255, 255, 255), "Flat", SOFT)
				h:cylZ(x + q.look[1] * r * 0.2, y + q.look[2] * r * 0.2, (e[3] or 1.08) + 0.06, r * 0.54, 0.2, BLACK, "Neon", SOFT)
				h:cylZ(x + q.look[1] * r * 0.2 - r * 0.1, y + q.look[2] * r * 0.2 + r * 0.1, (e[3] or 1.08) + 0.09, r * 0.17, 0.2, c3(255, 255, 255), "Neon", SOFT)
			end
		end
		if q.eyes == false then -- without eyes: somebody draws them afterwards
			for _, p in head:GetDescendants() do
				if p:IsA("BasePart") and not p:IsDescendantOf(h.model) then
					local w = h.origin:PointToObjectSpace(p.Position)
					if math.abs(w.X) > 0.25 and w.Y > 0.5 and w.Y < 1.8 and w.Z > 1 and p.Size.X < 0.5 and not (p:IsA("Part") and p.Shape == Enum.PartType.Cylinder) then p:Destroy() end -- the round patches of the panda stay
				end
			end
		end
		local z = (e[3] or 1.08) + 0.1
		for n = 1, 2 do
			local side = n * 2 - 3
			local lid, brow = q.lids and q.lids[n], q.brows and q.brows[n]
			if lid and lid > 0 then
				local high = 0.7 * lid
				h:part(CF(side * e[2], e[1] + 0.68 - high / 2, z) * rz((q.lidtilt or 0) * -side), V(0.56, high, 0.16), FUR[m.Name], "Smooth", SOFT)
				h:part(CF(side * e[2], e[1] + 0.68 - high, z + 0.02) * rz((q.lidtilt or 0) * -side), V(0.62, 0.09, 0.18), BLACK, "Neon", SOFT)
			end
			if brow then h:part(CF(side * (e[2] + 0.02), e[1] + (q.browhigh or q.look and 1 or 0.86) + (q.browup and q.browup[n] or 0), z + 0.02) * rz(side * brow), V(0.66, 0.17, 0.16), BLACK, "Neon", SOFT) end
		end
		if q.smile then -- a big laughing mouth instead of the snout: how wide (1.3)
			local w, y, f = q.smile, q.smilehigh or 0.76, (e[3] or 1.08) - 0.06
			for _, p in head:GetDescendants() do
				if p:IsA("BasePart") and not p:IsDescendantOf(h.model) then
					local at = h.origin:PointToObjectSpace(p.Position)
					if math.abs(at.X) < 0.6 and at.Y < 0.95 and at.Z > f + 0.08 then p:Destroy() end
				end
			end
			h:cylZ(0, y, f, w, 0.2, BLACK, "Neon", SOFT)
			h:cylZ(0, y - w * 0.25, f + 0.015, w * 0.48, 0.2, c3(255, 96, 120), "Flat", SOFT)
			h:box(0, y - w * 0.15, f + 0.03, w * 0.84, w * 0.17, 0.2, c3(255, 255, 255), "Flat", SOFT)
			h:box(0, y, f + 0.045, w + 0.1, w / 2 + 0.02, 0.2, FUR[m.Name], "Smooth", SOFT) -- hides the upper half of the circle
			h:box(0, y - 0.02, f + 0.14, 0.36, 0.26, 0.16, m.Name == "cat" and C.pink or C.ink, "Smooth", SOFT)
		end
		if q.mouth then -- wide open: how far (0.5 is a lot)
			local j, far = JAW[m.Name], q.mouth
			h:part(CF(0, j[1] - far / 2, j[2]), V(j[3] - 0.1, far + 0.04, j[4] - 0.06), BLACK, "Neon", SOFT)
			h:part(CF(0, j[1] - far * 0.74, j[2] + 0.03), V(j[3] * 0.56, far * 0.5, j[4] - 0.06), c3(255, 96, 120), "Flat", SOFT)
			h:part(CF(0, j[1] - far - 0.07, j[2]), V(j[3], 0.16, j[4]), j[5], "Smooth", SOFT)
		end
	end
	-- a teddy that sees the stamp come down: hands up, huge eyes, round mouth. page_stitch.py draws clean pupils into the eyes
	local function shocked(cf, q)
		local t = Items.build(q[2], b, cf, 1, { still = true, fake = q.fake or FAKE }).model
		pose(t, "ArmL", 34, 0, -(q.arm or 124), 0.8); pose(t, "ArmR", 34, 0, q.arm or 124, 0.8)
		local h, face = t:FindFirstChild("Head", true), b.origin * cf * CF(0, 10.6, -1.8) * rx(-4)
		h:PivotTo(face)
		if h:FindFirstChild("Tag") then h.Tag:Destroy() end
		local f = Kit.new("Shock", t, face) -- front +Z. The small eyes of the bear hide inside the big ones
		for _, s in { -1, 1 } do
			local e = f:sub("Eye", CF(s * 1.66, 4.9, 2.72) * ry(s * 9))
			e:cylZ(0, 0.05, -0.1, 3.95, 1.2, BLACK, "Neon", SOFT)
			e:ball(0, 0, 0, 3.45, c3(255, 255, 255), "Flat", SOFT)
		end
		f:cylCF(CF(0, 0.72, 3.62) * rx(24) * ry(90), 2.5, 0.8, BLACK, "Neon", SOFT)
		f:cylCF(CF(0, 0.22, 3.75) * rx(24) * ry(90), 1.35, 0.8, c3(255, 96, 120), "Flat", SOFT)
		return t
	end

	if SETS[scene] then o.list, scene = SETS[scene], "layers" end
	if scene == "layers" then
		--[[ things for a picture that is put together afterwards, each one alone, 100 studs apart. o.list = { thing, thing, ... }, a thing is
			{ "item", "boltbot", fake = {...}, unit = 1 }      { "shocked", "beanyprincess", arm = 124 }      { "guest", "cat", seed = 2, wear = "scarf", shirt = "teal" }
			{ "stamp", "FAKE" }      { "glass", r = 6.5, handle = 9, slant = 38 }  only the frame      { "anything", extra = function(own builder, its model, the big builder) ... end }
			All of them: name = how it is called, turn, lean, roll = how it stands, in degrees, gone = { "ArmR" } leaves parts away, pose = { Head = { x, y, z }, ArmL = { x, y, z } } turns heads and hands
			(degrees: x to the front, y around, z to the side). A guest with both hands up: ArmL = { 0, 0, 140 }, ArmR = { 0, 0, -140 }, a hand at the chin: ArmR = { 118, 0, 24 }
			Faces of guests: look = { right, up } gives big round eyes (eyesize), brows = { left, right } eyebrows in degrees (plus = the outer end is higher, browup), lids = { left, right } closes
			the eyes so far (0..1), eyes = false takes them away, mouth = 0.5 opens the mouth so far, smile = 1.3 is a laughing mouth, so wide
			Light: key = from the front (0.35), rim = from behind on both sides (2), lit = { the point, how big around it }
			Camera: up = how many degrees it stands above, fill = how much of the height the thing fills (0.88), or by hand: from, to (seen from the foot of the thing) ]]
		cam.FieldOfView = o.fov or 30
		local shots, lines = {}, {}
		for i, q in o.list do
			local at = CF((i - 1) * 100, 0, 0)
			local cf = at * ry(q.turn or 0) * rx(q.lean or 0) * rz(q.roll or 0)
			local own, m
			if q[1] == "item" then own = Items.build(q[2], b, cf, q.unit or 1, { still = true, fake = q.fake })
			elseif q[1] == "shocked" then m = shocked(cf, q)
			elseif q[1] == "guest" then own = Visitors.make(b, cf, { kind = q[2], seed = q.seed or 1, wear = q.wear, shirt = q.shirt })
			elseif q[1] == "glass" then -- only the frame (glass and eye are drawn afterwards), r = 6.5 is a thin one with a big opening
				own = Landmark.magnifier(b, cf, q.r or 6.5)
				for _, x in own.model:GetDescendants() do if x:IsA("BasePart") and x.Transparency > 0 then x:Destroy() end end
				local h, r, long = own:sub("Handle", rz(q.slant or 38)), (q.r or 6.5) + 1, q.handle or 9
				h:box(0, -r - 1.6, 0, 4, 2, 3.4, C.gold, "Smooth", SOFT)
				h:box(0, -r - 1.6 - long, 0, 3, long, 3, C.wood, "Plain", SOFT)
				h:box(0, -r - 3 - long, 0, 4, 2, 3.4, C.gold, "Smooth", SOFT)
			elseif q[1] == "stamp" then m = stamp(q[2], cf, 1); bigword(m)
			else own = b:sub("Thing " .. i, cf) end
			m = m or own.model
			if q[1] == "guest" then mimic(m, q) end
			if q.extra then q.extra(own, m, b) end
			for _, name in q.gone or {} do local x = m:FindFirstChild(name, true); if x then x:Destroy() end end
			for name, a in q.pose or {} do pose(m, name, a[1], a[2], a[3], a[4]) end
			local lo, hi = V(1, 1, 1) * 1e9, V(1, 1, 1) * -1e9
			for _, p in m:GetDescendants() do
				if p:IsA("BasePart") and p.Transparency < 1 then
					for k = 0, 7 do
						local w = b.origin:PointToObjectSpace(p.CFrame * (p.Size / 2 * V(k % 2 * 2 - 1, k // 2 % 2 * 2 - 1, k // 4 * 2 - 1)))
						lo, hi = lo:Min(w), hi:Max(w)
					end
				end
			end
			local mid, size = (lo + hi) / 2, hi - lo
			local foot = at.Position
			if q.lit then rig(foot + q.lit[1], q.lit[2], q) else rig(mid, math.max(size.X, size.Y) / 2, q) end
			local t = math.tan(rad(cam.FieldOfView / 2))
			local far = math.max(size.Y, size.X * 9 / 16) / 2 / t / (q.fill or 0.88) + size.Z / 2
			local up = rad(q.up or 4)
			local to = q.to and foot + q.to or mid
			local from = q.from and foot + q.from or to + V(0, math.sin(up), math.cos(up)) * (q.far or far)
			table.insert(shots, CFrame.lookAt(b.origin * from, b.origin * to))
			table.insert(lines, tostring(q.name or q[2] or q[1]) .. ": " .. out(from, to))
		end
		if o.wall ~= false then
			local E = game:GetService("Lighting")
			E.Bloom.Intensity, E.SunRays.Intensity, E.Atmosphere.Density, E.Atmosphere.Haze = 0, 0, 0, 0 -- Light.apply puts all of it back
			local p = Instance.new("Part")
			p.Name, p.Anchored, p.CanCollide, p.CanQuery, p.CastShadow, p.Material, p.Color = "Wall", true, false, false, false, Enum.Material.Neon, Color3.new(0, 0, 0)
			p.Size = V(1600, 600, 1)
			p.CFrame = b.origin * CF(400, 0, -60)
			p.Parent = plot
		end
		for i = #shots, 1, -1 do cam.CFrame = shots[i]; task.wait(0.6) end -- words on things are only drawn after the camera stood near them for a moment
		return table.concat(lines, "\n")
	elseif scene == "stage" then -- the empty stage at night: the background of the picture stamp
		Light.apply("Night")
		local stage = workspace.Map.Stage["Auction stage"]
		hide(stage["Mystery item"]); hide(stage.Stamps)
		hide(workspace.Map.Folk.Shopkeepers.rooster) -- he would only look out half behind the star
		for _, x in { stage.LotScreen, stage.BidScreen } do for _, g in x:GetDescendants() do if g:IsA("SurfaceGui") then set(g, "Enabled", false) end end end -- no small words
		cam.FieldOfView = o.fov or 50
		return eye(V(0, 15.5, -76), V(0, 16.5, -112))
	elseif scene == "shelves" then -- the wall of a big shop, a good thing on every place: the background of the picture shop. shop = 1 to 8, level = 3 or 4, goods = { ... } from below, from the left
		local from
		for _, x in ServerStorage.ShopLevels:GetChildren() do if x.Name == "Shop " .. (o.shop or 5) and x:GetAttribute("Level") == (o.level or 4) then from = x end end
		local shop = from:Clone()
		local spot = from:FindFirstChild("OwnerSpot", true).CFrame * ry(180) * CF(-4, -1.2, -0.5) -- the middle of the shop on the ground, front +Z
		shop:PivotTo(b.origin * spot:ToObjectSpace(from:GetPivot()))
		for _, x in shop:GetDescendants() do -- the wall beside the shelves is empty and in the color of the picture (players can paint their shop too)
			if x:IsA("BasePart") then
				local q = b.origin:PointToObjectSpace(x.Position)
				if x:HasTag("Theme_InnerWall") then x.Color = o.paint or c3(70, 196, 250) end
				if x:IsDescendantOf(shop.Inside) and (q.X > 1.2 and q.Z < -9.8 or q.Z > -7) then x:Destroy() end -- and no counter
			end
		end
		shop.Parent = plot
		local goods = o.goods or { "manxter", "gameandclock", "captainduckworth", "grimjaw", "bleepogrape", "skyhoopster1", "goldenboltbot", "boltbot", "bugnotticharon", "mustank", "velocari250", "seagull300", "timberlog", "aibark", "nitemag", "yeti350" } -- not tamagotcha: its name is only one letter away from a real toy
		local more = { 1.05, 1.1, 1.15, 1, 1.1, 1.1, 1.2, 1 } -- how much the owner asks for, like in the game. Look at the numbers before you change it: $420 and $6,900 do not belong on a page for children
		local Catalog, Config, Rules = require(game.ReplicatedStorage.Game.Catalog), require(game.ReplicatedStorage.Game.Config), require(game.ReplicatedStorage.Game.Rules)
		local tags = {}
		for _, x in shop:GetDescendants() do if x.Name == "PriceTag" then table.insert(tags, x) end end
		for i, id in goods do
			local s = shop:FindFirstChild("ShelfSlot_" .. i, true)
			if not s then continue end
			Items.place(b, id, b.origin:ToObjectSpace(s.CFrame) * ry(180), 2.7, 3, 2.7, { full = true, still = true })
			table.sort(tags, function(p, q) return (p.Position - s.Position).Magnitude < (q.Position - s.Position).Magnitude end)
			tags[1]:FindFirstChildWhichIsA("TextLabel", true).Text = Rules.short(Config.LEVELS[Catalog.items[id].level].price * more[(i - 1) % 8 + 1])
			if i > 8 then tags[1]:FindFirstChildWhichIsA("TextLabel", true).Text = "" end -- the word of the picture lies there
		end
		for _, x in { -9, -2.5, 5 } do lamp(V(x, 11, 9), V(x, 8, -10), o.bright or 1.2, 40, 70, c3(255, 244, 226)) end
		cam.FieldOfView, cam.CFrame = 70, CFrame.lookAt(b.origin * V(-5.5, 8.8, 0), b.origin * V(-5.5, 8.8, -10))
		task.wait(3) -- so that the prices are drawn and the light is settled: right after "clear" a capture is too bright
		cam.FieldOfView = o.fov or 30
		return out(V(-1.25, 9.03, 13.5), V(-1.25, 9.03, -10))
	elseif scene == "clip" then
		local col = C[o.color or "blue"]
		burst(CF(0, 7, -16), 62, 16, function() return shade(col, 0.82) end, function() return shade(col, 1.12) end)
		b:box(0, -3.6, 4, 90, 2, 40, C.woodLight, "Plain", SOFT)
		stand(CF(0, 0, 0), o.stand or 12, C.navy)
		local thing = Items.place(b, o.item, CF(0, 0, 0), o.wide or 12, o.high or 11, o.deep or 12, { full = true, turn = o.turn, fake = o.fake })
		local n = 0
		for _, x in thing:GetDescendants() do if x:IsA("BasePart") then n += 1 end end
		thing:AddTag("Item") -- from here on ItemIdle moves it, like everything in the game
		thing:SetAttribute("Parts", n)
		return out(V(0, 7.4, 30), V(0, 5.6, 0))
	elseif scene == "market" then -- the whole town at bell time, seen from above, with many people. One capture and it is done. light = "Day" is noon, people = false leaves them away
		local map = workspace.Map
		Light.apply(o.light or "Bell")
		local E = game:GetService("Lighting") -- clearer air than in the game: from so far away everything would be pale. Light.apply puts it back
		E.Atmosphere.Density, E.Atmosphere.Haze = 0.18, 0.5
		-- things that players cannot get yet: hidden, on the stalls something else stands there
		local Catalog = require(game.ReplicatedStorage.Game.Catalog)
		local other, n = { "bleepo", "rubaduck", "boltbot", "tamagotcha", "skyhoopster1", "captainduckworth" }, 0
		for _, m in map:GetDescendants() do
			local id = m:IsA("Model") and m:GetAttribute("Item")
			if id == "crown" or id and Catalog.items[id] and not Catalog.items[id].launch then
				hide(m)
				if m:IsDescendantOf(map.Stalls) then
					local cf, size = m:GetBoundingBox()
					if cf.Y < 7 and cf.Z < 60 then
						n += 1
						Items.place(b, other[n % #other + 1], b.origin:ToObjectSpace(CF(cf.X, cf.Y - size.Y / 2, cf.Z) * m:GetPivot().Rotation), 2.6, 2.7, 2.2, { full = true, still = true })
					end
				end
			end
		end
		for _, g in map.Stage:GetDescendants() do if g:IsA("SurfaceGui") and g.MaxDistance > 0 then set(g, "MaxDistance", 1000) end end -- the words on the stage from far away
		-- every shop belongs to somebody, like in a full server. The names are invented
		for i, name in { "MIA", "LEO", "ZOE", "MAX", "SAM", "AVA", "TOM", "LILY" } do
			local label = map.Shops["Shop " .. i]:FindFirstChild("OwnerName", true):FindFirstChildWhichIsA("TextLabel", true)
			set(label, "Text", name .. "'S SHOP")
		end
		-- the shops for cameras and teddies have nothing to sell yet: the robot shop and the sneaker shop, which are out of the picture, stand there
		for n, with in { [7] = 1, [6] = 5 } do
			local old, copy = map.Shops["Shop " .. n], map.Shops["Shop " .. with]:Clone()
			copy.Name = "Shop copy " .. with
			copy.Parent = plot
			copy:PivotTo(old:FindFirstChild("OwnerSpot", true).CFrame * copy:FindFirstChild("OwnerSpot", true).CFrame:ToObjectSpace(copy:GetPivot()))
			hide(old)
		end
		-- the edges of the picture would cut these two in half
		hide(map.Shops["Shop 2"].Winklo); hide(plot["Shop copy 5"]["Sky Hoopster 1"])
		-- the balloons drift in the game. Here they stand left and right of the tower
		for name, to in { ["Balloon 1"] = V(-88, 58, -200), ["Balloon 2"] = V(92, 60, -220) } do
			local from = map.Nature:FindFirstChild(name, true)
			local copy = from:Clone()
			for _, tag in copy:GetTags() do copy:RemoveTag(tag) end
			copy.Parent = plot
			copy:PivotTo(CF(to) * from:GetPivot().Rotation)
			hide(from)
		end
		if o.people ~= false then
			local w = Kit.new("People", plot, CF())
			local ray = RaycastParams.new()
			ray.FilterDescendantsInstances = { plot, map.Visitors }
			hide(map.Visitors)
			for i, q in PEOPLE do
				local hit = workspace:Raycast(V(q[1], 9, q[2]), V(0, -12, 0), ray)
				local kind = q[6] or Visitors.KINDS[(i * 5) % 6 + 1]
				local wear = q[5] or ({ "cap", "scarf", "straw", "backpack", "scarf", "bag" })[(i * 7) % 6 + 1]
				if kind == "sheep" and wear == "straw" then wear = "cap" end -- its wool comes through the straw
				local s = Visitors.make(w, CF(q[1], hit and hit.Position.Y or 0, q[2]) * ry(180 - q[3]), { kind = kind, seed = i, wear = wear }).model
				if q[4] and q[4] > 0 then pose(s, "ArmL", 0, 0, q[4]); pose(s, "ArmR", 0, 0, q[4] > 100 and -q[4] or -14)
				elseif q[4] then pose(s, "ArmL", 0, 0, 14); pose(s, "ArmR", 0, 0, q[4])
				else for part, x in { LegL = 26, LegR = -26, ArmL = -24, ArmR = 24 } do pose(s, part, x, 0, 0) end end
			end
		end
		-- the camera stands far away with a long lens, in the hills behind the arrival place: everything between it and the square is gone, also the two stalls that the lower edge would cut
		for _, p in map:GetDescendants() do
			if p:IsA("BasePart") and not p:IsDescendantOf(map.Ground) then
				local cf, size = p.CFrame, p.Size
				if cf.Z - (math.abs(cf.RightVector.Z) * size.X + math.abs(cf.UpVector.Z) * size.Y + math.abs(cf.LookVector.Z) * size.Z) / 2 > (o.front or 56) then
					gone(p)
					for _, g in p:GetChildren() do gone(g) end
				end
			end
		end
		local wall = Instance.new("Part") -- for the masks of the sky and of the stage, not to be seen until the scene "wall" gets  at = "sky" | "stage"
		wall.Name, wall.Anchored, wall.CanCollide, wall.CanQuery, wall.CastShadow, wall.Transparency, wall.Material = "Wall", true, false, false, false, 1, Enum.Material.Neon
		wall.Parent = plot
		visit(cam)
		cam.FieldOfView = o.fov or 30
		return eye(V(0, 62, 215), V(0, 30.2, -40))
	end
	error("no scene " .. tostring(scene))
end
