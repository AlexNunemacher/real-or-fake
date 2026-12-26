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
	question = REAL OR FAKE?, spot = SPOT IT!
	layers = the same with your own things: { list = { thing, thing, ... } }. What a thing can be stands at the scene "layers"
	SCENES IN THE GAME, one capture and it is done, { words = false } leaves the words away: stamp (at night on the stage), shop, market
	clip = one thing alone, for the short videos (Tools/clip_make.py), on the server of a RUNNING game, so that the thing moves:
	{ item = "boltbot", fake = { count = true }, color = "blue", at = CFrame.new(0, 600, 0) }. No fake = the real one. Put this module into ServerStorage before Play
	NEVER save the place while a scene stands there: some scenes change the light and hide things on the stage.
]]
local ServerStorage, StarterGui = game:GetService("ServerStorage"), game:GetService("StarterGui")
local V, CF, rad = Vector3.new, CFrame.new, math.rad
local function ry(d) return CFrame.Angles(0, rad(d), 0) end
local function rz(d) return CFrame.Angles(0, 0, rad(d)) end
local function rx(d) return CFrame.Angles(rad(d), 0, 0) end
local X = 24000

-- the things of the finished pictures. from, to = the camera, seen from the foot of the thing. Is one of them changed, its place in page_stitch.py has to change too
local FAKE = { count = true, color = true, label = true, seams = true, eyes = true }
local FACE, NEAR = { V(0, 22.55, 15.6), V(0, 20.8, 0) }, { V(0.16, 14, 40), V(0.16, 12.4, -0.33) }
local HEAD = { V(0, 21.35, 0), 5 }
local REAL_STAMP = { "stamp", "REAL", name = "stamp_real", turn = 14.13, lean = -7.76, roll = -1.95, from = V(0, 3.4, 27), to = V(0, 4.6, 0), lit = { V(0, 4.5, 0), 7 } }
local FAKE_STAMP = { "stamp", "FAKE", name = "stamp_fake", turn = -14.13, lean = -7.76, roll = 1.95, from = V(0, 3.4, 27), to = V(0, 4.6, 0), lit = { V(0, 4.5, 0), 7 } }
local GLASS = { "glass", name = "glass", r = 6.5, handle = 9, slant = 38, from = V(2.96, -4.46, 49.95), to = V(2.96, -4.46, 0) }
local function block(own) own:part(CF(0, 0, 0), V(3, 1, 1), Color3.fromRGB(250, 152, 66), "Plain", { solid = false, shadow = false }) end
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
		{ "item", "farnelflyer", name = "flyer_real", from = NEAR[1], to = NEAR[2] },
		{ "item", "farnelflyer", name = "flyer_fake", fake = FAKE, from = NEAR[1], to = NEAR[2] },
		{ "item", "farnelflyer", name = "flyer_near", fake = FAKE, from = V(1.41, 15.78, 15.28), to = V(1.93, 16.52, 5) }, -- what the glass shows
		GLASS,
	},
}

return function(scene, o)
	o = o or {}
	local cam, Materials = workspace.CurrentCamera, game:GetService("MaterialService")
	if scene == "wall" then
		local p = workspace:FindFirstChild("Plot_page")
		assert(p and p:FindFirstChild("Wall"), "there is no wall: build a picture first")
		p.Wall.Color = o.color == "white" and Color3.new(1, 1, 1) or Color3.new(0, 0, 0)
		return "the wall is " .. (o.color or "black")
	end
	for _, x in { workspace:FindFirstChild("Plot_page") or false, StarterGui:FindFirstChild("PageWords") or false } do if x then x:Destroy() end end
	for p, t in shared.pageHidden or {} do p[p:IsA("BasePart") and "Transparency" or "Enabled"] = t end
	shared.pageHidden = {}
	local mb = ServerStorage.MapBuilder
	local Light = require(mb.Light)
	if scene ~= "clip" then Light.apply("Day") end -- the running game has its own light
	if scene == "clear" then
		local was = shared.pageBefore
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

	local function hide(m) for _, p in m:GetDescendants() do if p:IsA("BasePart") then shared.pageHidden[p] = p.Transparency; p.Transparency = 1 elseif p:IsA("SurfaceGui") then shared.pageHidden[p] = p.Enabled; p.Enabled = false end end end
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
	local function guest(kind, seed, at, arms, wear) -- a visitor of the market. arms: how far they are up, in degrees
		local s = Visitors.make(b, at, { kind = kind, seed = seed, wear = wear })
		for name, q in { ArmL = -1, ArmR = 1 } do
			local arm = s.model:FindFirstChild(name)
			if arm and arms then
				local joint = s.origin * CF(q * 1.5, 3.25, 0)
				for _, p in arm:GetDescendants() do if p:IsA("BasePart") then p.CFrame = joint * rz(q * arms) * joint:ToObjectSpace(p.CFrame) end end
			end
		end
		return s
	end
	local function words(text, size, y, tilt, color, x)
		if o.words == false then return end
		local g = Instance.new("ScreenGui")
		g.Name, g.IgnoreGuiInset, g.ScreenInsets, g.DisplayOrder = "PageWords", true, Enum.ScreenInsets.None, 50
		local high = workspace.CurrentCamera.ViewportSize.Y
		local function line(col, inkCol, ink, z, dy)
			local t = Instance.new("TextLabel")
			t.BackgroundTransparency, t.AnchorPoint, t.Position, t.Size, t.Rotation, t.ZIndex = 1, Vector2.new(0.5, 0.5), UDim2.new(x or 0.5, 0, y, (dy or 0) * high), UDim2.fromScale(1, 0.4), tilt or 0, z
			t.Text, t.FontFace, t.TextSize, t.TextColor3 = text, Font.new("rbxasset://fonts/families/Montserrat.json", Enum.FontWeight.Heavy), math.min(size * high, 100), col
			-- letters stop at size 100, bigger ones are zoomed
			local s = Instance.new("UIScale"); s.Scale = size * high / t.TextSize; s.Parent = t
			t.Size = UDim2.fromOffset(4000, 400)
			local st = Instance.new("UIStroke"); st.Color, st.Thickness, st.LineJoinMode, st.Parent = inkCol, ink * high / s.Scale, Enum.LineJoinMode.Round, t
			t.Parent = g
			return t
		end
		line(C.white, C.white, 0.030, 1, 0.006) -- the white edge of a sticker
		line(C.ink, C.ink, 0.018, 2, 0.006)
		line(color or C.white, C.ink, 0.013, 3)
		g.Parent = StarterGui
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
			the eyes so far (0..1), eyes = false takes them away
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
	elseif scene == "stamp" then
		Light.apply("Night")
		local stage = workspace.Map.Stage["Auction stage"]
		local slot = stage:FindFirstChild("ItemSlot", true)
		local my = stage:FindFirstChild("Mystery item", true)
		if my then hide(my) end
		local at = slot.CFrame * ry(180)
		local k = b.origin:Inverse() * at
		Items.place(b, o.item or "mustank", k, 9, 5, 9, { full = true, still = true, turn = o.turn, fake = { count = true, color = true, label = true, seams = true } })
		stamp("FAKE", k * CF(0.6, o.high or 4.4, 0.4) * rz(-9) * rx(4), 1)
		hide(stage:FindFirstChild("Stamp_FAKE", true)) -- the real one hangs above, only its copy shall be seen
		local r = Random.new(5)
		local cols = { C.red, C.yellow, C.teal, C.pink, C.orange, C.white, C.lamp }
		for i = 1, 90 do
			local p = k * V(r:NextNumber(-16, 16), r:NextNumber(0, 15), r:NextNumber(-4, 12))
			b:part(CF(p) * CFrame.Angles(r:NextNumber(0, 6), r:NextNumber(0, 6), r:NextNumber(0, 6)), V(0.55, 0.12, 0.8), cols[i % #cols + 1], "Smooth", SOFT)
		end
		for i, q in { { -9, 19, "bear", 1, 150 }, { -3.4, 21, "pig", 3, 130 }, { 3.2, 20.4, "panda", 5, 155 }, { 9.2, 19, "sheep", 7, 140 } } do
			local s = guest(q[3], q[4], k * CF(q[1], -8.9, q[2]) * ry(180 + (i - 2.5) * -8), q[5])
			s.model:ScaleTo(1.25)
		end
		words("BUSTED!", 0.27, 0.15, -5, C.red)
		return eye(at * V(-3, 4.6, 27), at * V(0, 3.6, 0))
	elseif scene == "shop" then
		local name = "Shop " .. (o.shop or 6)
		local from
		for _, x in ServerStorage.ShopLevels:GetChildren() do if x.Name == name and x:GetAttribute("Level") == (o.level or 3) then from = x end end
		local shop = from:Clone()
		local spot = from:FindFirstChild("OwnerSpot", true).CFrame * ry(180) * CF(-4, -1.2, -0.5) -- the middle of the shop on the ground, front +Z
		shop:PivotTo(b.origin * spot:ToObjectSpace(from:GetPivot()))
		shop.Parent = plot
		b:box(0, -1, 20, 120, 1, 90, C.sand or C.cream, "Plaza", SOFT)
		local goods = o.goods or { "boltbot", "captainduckworth", "skyhoopster1", "grimjaw", "goldenboltbot", "aibark", "mustank", "winklo", "tamagotcha", "bleepo", "boltbot", "captainduckworth" }
		for i, id in goods do
			local s = shop:FindFirstChild("ShelfSlot_" .. i, true)
			if s then pcall(Items.place, b, id, b.origin:Inverse() * s.CFrame * ry(180), 2.7, 3, 2.7, { full = true, still = true }) end
		end
		local owner = shop:FindFirstChild("OwnerName", true)
		local label = owner and owner:FindFirstChildWhichIsA("TextLabel", true)
		if label then label.Text = "YOUR SHOP" end
		guest("panda", 1, CF(4, 1.2, 0.2), 20)
		guest("dog", 3, CF(4, 1, 9) * ry(180), 0)
		guest("cat", 5, CF(3.4, 0, 16) * ry(170), 0)
		guest("sheep", 2, CF(-8, 0, 19) * ry(150), 130)
		words("YOUR SHOP!", 0.2, 0.12, -3, C.yellow)
		return out(V(-14, 9.5, 41), V(1, 12.5, 0))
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
	elseif scene == "market" then
		return eye(V(0, 38, 128), V(0, 10, -30)) -- before the first trees, the stage in the middle
	end
	error("no scene " .. tostring(scene))
end
