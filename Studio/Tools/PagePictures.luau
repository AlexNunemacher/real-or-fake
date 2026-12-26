--[[
	REAL OR FAKE - the pictures for the Roblox page, built from the finished game. In Edit, after the full build:

	local m = Instance.new("ModuleScript"); m.Source = game:GetService("HttpService"):GetAsync("http://localhost:8766/Studio/Tools/PagePictures.luau", true)
	return require(m)("question")     builds one scene and gives back where the camera stands and where it looks: x, y, z | x, y, z
	require(m)("clear")               takes everything away again

	Scenes: question, stamp, spot, shop, market, and for the icon: iconreal, iconfake (the same place, page_stitch.py half puts the halves together)
	clip = one thing alone, for the short videos (Tools/clip_make.py), on the server of a RUNNING game, so that the thing moves:
	{ item = "boltbot", fake = { count = true }, color = "blue", at = CFrame.new(0, 600, 0) }. No fake = the real one. Put this module into ServerStorage before Play
	The picture has to be 1920 x 1080, but screen_capture gives only 1286 x 764. So: { words = false } as the second argument, then the four zoomed pictures that
	Tools/page_stitch.py plan asks for, join them with page_stitch.py make, and write the big word on it with Tools/page_words.ps1.
	Or by hand: a simulated screen of 1920 x 1080 (StudioDeviceSimulatorService), with the words of this file.
	NEVER save the place while a scene stands there: some scenes change the light and hide things on the stage.
]]
local ServerStorage, StarterGui = game:GetService("ServerStorage"), game:GetService("StarterGui")
local V, CF, rad = Vector3.new, CFrame.new, math.rad
local function ry(d) return CFrame.Angles(0, rad(d), 0) end
local function rz(d) return CFrame.Angles(0, 0, rad(d)) end
local function rx(d) return CFrame.Angles(rad(d), 0, 0) end
local X = 24000

return function(scene, o)
	o = o or {}
	for _, x in { workspace:FindFirstChild("Plot_page") or false, StarterGui:FindFirstChild("PageWords") or false } do if x then x:Destroy() end end
	for p, t in shared.pageHidden or {} do p.Transparency = t end
	shared.pageHidden = {}
	local mb = ServerStorage.MapBuilder
	local Light = require(mb.Light)
	if scene ~= "clip" then Light.apply("Day") end -- the running game has its own light
	if scene == "clear" then return "the page pictures are gone" end

	local Kit, Items, Landmark, Visitors = require(mb.Kit), require(mb.Collection), require(mb.Landmark), require(mb.Visitors)
	local C, shade = Kit.C, Kit.shade
	local plot = Instance.new("Folder"); plot.Name = "Plot_page"; plot.Parent = workspace
	local b = Kit.new("Page", plot, o.at or CF(X, 0, 0))
	local SOFT = { solid = false, shadow = false }

	local function hide(m) for _, p in m:GetDescendants() do if p:IsA("BasePart") then shared.pageHidden[p] = p.Transparency; p.Transparency = 1 elseif p:IsA("SurfaceGui") then p.Enabled = false; shared.pageHidden[p] = nil end end end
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
	local function eye(from, to) return string.format("%.2f, %.2f, %.2f | %.2f, %.2f, %.2f", from.X, from.Y, from.Z, to.X, to.Y, to.Z) end
	local function out(from, to) return eye(b.origin * from, b.origin * to) end
	local GREEN, RED = C.real, C.fake
	local function two(k) return function(s) return shade(s < 0 and GREEN or RED, k) end end

	if scene == "question" or scene == "iconreal" or scene == "iconfake" then
		local icon = scene ~= "question"
		local only = scene == "iconreal" and GREEN or scene == "iconfake" and RED
		local function side(k) return only and function() return shade(only, k) end or two(k) end
		burst(CF(0, 7, -14), 62, 14, side(0.62), side(0.9))
		b:box(0, -3.6, 4, 90, 2, 40, C.woodLight, "Plain", SOFT)
		stand(CF(0, 0, 0), 11, C.navy)
		local id = o.item or "boltbot"
		Items.place(b, id, CF(0, 0, 0), 11, 13, 11, { full = true, still = true, turn = o.turn, fake = scene == "iconfake" and { count = true, color = true, label = true, seams = true } or nil })
		if not icon then
			stamp("REAL", CF(-10.4, 5.4, -1) * rz(12) * ry(14), 0.92)
			stamp("FAKE", CF(10.4, 5.4, -1) * rz(-12) * ry(-14), 0.92)
			guest("cat", 2, CF(-7.4, -1.6, 4) * ry(28), 0)
			guest("dog", 4, CF(7.4, -1.6, 4) * ry(-28), 0)
			words("REAL OR FAKE?", 0.2, 0.12, 0, C.yellow)
			return out(V(0, 6.6, 15), V(0, 7.8, 0))
		end
		return out(V(0, 7.2, 22), V(0, 6.6, 0))
	elseif scene == "spot" then
		burst(CF(0, 7, -14), 62, 16, function() return shade(C.blue, 0.8) end, function() return C.sky or shade(C.blue, 1.2) end)
		b:box(0, -3.6, 4, 90, 2, 40, C.woodLight, "Plain", SOFT)
		local id = o.item or "skyhoopster1"
		stand(CF(-8.6, 0, 0), 12, C.navy); stand(CF(8.6, 0, 0), 12, C.navy)
		Items.place(b, id, CF(-8.6, 0, 0), 13, 10, 12, { full = true, still = true, turn = o.turn })
		Items.place(b, id, CF(8.6, 0, 0), 13, 10, 12, { full = true, still = true, turn = o.turn, fake = { count = true, color = true, label = true, seams = true } })
		Landmark.magnifier(b, CF(o.lensX or 8.6, o.lensY or 4.5, 8) * rz(o.lensTurn or 0), 3.4, 4)
		words("SPOT IT!", 0.24, 0.14, -4, C.yellow)
		return out(V(0, 6.4, 27), V(0, 6.6, 0))
	elseif scene == "stamp" then
		Light.apply("Night")
		local stage = workspace.Map.Stage["Auction stage"]
		local slot = stage:FindFirstChild("ItemSlot", true)
		local my = stage:FindFirstChild("Mystery item", true)
		if my then hide(my) end
		hide(stage:FindFirstChild("Stamp_FAKE", true))
		local at = slot.CFrame * ry(180)
		local k = b.origin:Inverse() * at
		Items.place(b, o.item or "mustank", k, 9, 5, 9, { full = true, still = true, turn = o.turn, fake = { count = true, color = true, label = true, seams = true } })
		stamp("FAKE", k * CF(0.6, o.high or 4.4, 0.4) * rz(-9) * rx(4), 1)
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
