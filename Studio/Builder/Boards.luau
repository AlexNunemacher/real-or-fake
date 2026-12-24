--[[
	REAL OR FAKE - boards: four leaderboards, the Wanted board and the giant Guidebook
	Boards.leaderboard(parent, cf, { id = "Eyes", title = "SHARP EYES", icon = "coin"|"eye"|"mask"|"star", color = "teal" })
	Boards.wanted(parent, cf)
	Boards.guide(parent, cf)
	Boards.buildAll(parent)            all six at their places from Layout
	Boards.build(parent, originCF)     test sheet, all six next to each other
	Every cf = middle of the base on the ground, the front faces +Z.

	For game code
		leaderboard   attribute Board = id. SurfaceGui "List" with Frames Row1..Row8, each with TextLabels Rank, PlayerName, Value
		wanted        models Poster1..Poster4 (attribute Item), each with a TextLabel "Reward". Marker WantedSpot = where a player stands to read it
		guide         marker GuideSpot = where a player stands to read it
]]
local Kit = require(script.Parent.Kit)
local Layout = require(script.Parent.Layout)
local CollectionService = game:GetService("CollectionService")
local C, c, shade = Kit.C, Kit.c, Kit.shade
local Boards = {}

local V, CF = Vector3.new, CFrame.new
local function rx(deg) return CFrame.Angles(math.rad(deg), 0, 0) end
local function ry(deg) return CFrame.Angles(0, math.rad(deg), 0) end
local function rz(deg) return CFrame.Angles(0, 0, math.rad(deg)) end
local DECO = { solid = false, shadow = false }
local SOFT = { solid = false }
local CORE = { solid = true }

------------------------------------------------------------------ painted text
local function gui(part, name, face, pps, lit, dist)
	local g = Instance.new("SurfaceGui")
	g.Name = name
	g.Face = face
	g.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	g.PixelsPerStud = pps
	g.LightInfluence = lit
	g.MaxDistance = dist
	g.Parent = part
	return g
end
local function frame(parent, name, x, y, w, h, col, round, t)
	local f = Instance.new("Frame")
	f.Name = name
	f.BorderSizePixel = 0
	f.BackgroundColor3 = col or C.white
	f.BackgroundTransparency = col and (t or 0) or 1
	f.Position = UDim2.fromScale(x, y)
	f.Size = UDim2.fromScale(w, h)
	if round then
		local u = Instance.new("UICorner")
		u.CornerRadius = UDim.new(round, 0)
		u.Parent = f
	end
	f.Parent = parent
	return f
end
-- biggest = largest letter size in pixels, long names shrink by themselves
local function label(parent, name, str, x, y, w, h, biggest, o)
	o = o or {}
	local t = Instance.new("TextLabel")
	t.Name = name
	t.BackgroundTransparency = 1
	t.Position = UDim2.fromScale(x, y)
	t.Size = UDim2.fromScale(w, h)
	t.FontFace = o.font or Kit.UI_FONT
	t.Text = str
	t.TextColor3 = o.color or C.white
	t.TextScaled = true
	t.TextXAlignment = o.align or Enum.TextXAlignment.Center
	local k = Instance.new("UITextSizeConstraint")
	k.MaxTextSize = biggest
	k.Parent = t
	local s = Instance.new("UIStroke")
	s.Color = C.ink
	s.Thickness = o.stroke or biggest * 0.09
	s.LineJoinMode = Enum.LineJoinMode.Round
	s.Parent = t
	t.Parent = parent
	return t
end

------------------------------------------------------------------ 3D icons for the leaderboards. y = 0 is the top of the little stand, 3.7 high
local PALE = c(255, 232, 150)
local DOLLAR = { "..#..", ".####", "#.#..", ".###.", "..#.#", "####.", "..#.." }
local icon = {}
function icon.coin(s)
	s:cylZ(0, 1.85, 0, 3.7, 1, C.gold, "Smooth", SOFT)
	s:cylZ(0, 1.85, 0, 3.1, 1.1, C.goldDark, "Smooth", DECO)
	s:pixels(DOLLAR, { ["#"] = PALE }, CF(0, 1.85, 0.5), 0.34, 0.32, "Smooth", { name = "Dollar", shadow = false })
	-- two little piles beside it
	for i = 0, 2 do s:cyl(-2.7, i * 0.42, 0.1, 1.6, 0.42, i % 2 == 0 and C.gold or C.goldDark, "Smooth", DECO) end
	for i = 0, 1 do s:cyl(2.7, i * 0.42, 0.1, 1.6, 0.42, i % 2 == 0 and C.gold or C.goldDark, "Smooth", DECO) end
end
function icon.eye(s, M, D)
	local y = 1.6
	for i, q in { { 6.4, 1 }, { 5.4, 1.8 }, { 4, 2.4 }, { 2.4, 2.74 } } do
		s:box(0, y - q[2] / 2 - 0.2, 0, q[1] + 0.4, q[2] + 0.4, 0.8 + i * 0.03, C.ink, "Smooth", { solid = false, shadow = i == 1 })
		s:box(0, y - q[2] / 2, 0, q[1], q[2], 1 + i * 0.03, C.white, "Smooth", DECO)
	end
	-- goes right through, so the back looks at you too
	s:cylZ(0, y, 0, 2.5, 1.4, D, "Smooth", DECO)
	s:cylZ(0, y, 0, 2, 1.5, M, "Smooth", DECO)
	s:cylZ(0, y, 0, 1.1, 1.6, C.ink, "Smooth", DECO)
	s:box(-0.4, y + 0.2, 0, 0.55, 0.55, 1.75, C.white, "Smooth", DECO)
	for _, q in { { -2.35, 2.95, 34 }, { 0, 3.25, 0 }, { 2.35, 2.95, -34 } } do s:part(CF(q[1], q[2], 0) * rz(q[3]), V(0.4, 0.9, 0.6), C.ink, "Smooth", DECO) end
end
function icon.mask(s, M, D)
	-- shield shape in steps, each half has its own colour
	for i, q in { { 0.1, 0.6, 1.8 }, { 0.6, 0.8, 3.2 }, { 1.4, 1.8, 4.2 }, { 3.2, 0.3, 3.4 } } do
		s:box(0, q[1] - 0.2, 0, q[3] + 0.4, q[2] + 0.4, 0.8 + i * 0.03, C.ink, "Smooth", { solid = false, shadow = i == 3 })
		for _, x in { -1, 1 } do s:box(x * q[3] / 4, q[1], 0, q[3] / 2, q[2], 1.05 + i * 0.03, x < 0 and C.cream or M, "Smooth", DECO) end
	end
	local function line(x, y, deg, len, thick) s:part(CF(x, y, 0) * rz(deg), V(len, thick, 1.45), C.ink, "Smooth", DECO) end
	-- happy half: a laughing eye, a pink cheek and an open mouth with a tongue
	line(-1.32, 2.6, 40, 0.75, 0.3)
	line(-0.86, 2.6, -40, 0.75, 0.3)
	s:cylZ(-1.72, 2.02, 0, 0.5, 1.3, M, "Smooth", DECO)
	s:wedgeCF(CF(-0.78, 1.22, 0) * rz(180) * ry(-90), V(1.45, 1, 1.6), C.ink, "Smooth", DECO)
	s:box(-0.27, 1.05, 0, 0.44, 0.28, 1.55, C.red, "Smooth", DECO)
	-- sly half: a half closed eye under a raised brow, a thin smirk
	line(1.05, 2.3, 14, 1, 0.36)
	line(1.15, 2.88, 26, 1.25, 0.24)
	line(0.5, 0.9, 6, 1.1, 0.26)
	line(1.2, 1.17, 40, 0.68, 0.26)
	-- ribbons
	for _, x in { -1, 1 } do s:part(CF(x * 2.62, 1.35, -0.1) * rz(x * 12), V(0.36, 2.5, 0.3), D, "Smooth", DECO) end
end
function icon.star(s)
	-- a dark star behind a golden one
	local function star(R, r, depth, col, shadow)
		local W = R * r * math.sin(math.rad(36)) / (R - r * math.cos(math.rad(36)))
		for i = 0, 4 do for _, q in { -1, 1 } do
			s:wedgeCF(CF(0, 1.48, 0) * rz(i * 72) * CF(q * W / 2, R / 2, 0) * ry(-90 * q), V(depth, R, W), col, "Smooth", { solid = false, shadow = shadow and i == 0 })
		end end
	end
	star(2.2, 1.2, 0.6, C.ink, true)
	star(1.74, 0.94, 1.2, C.gold)
end

------------------------------------------------------------------ leaderboard: 10 wide, 3 deep, 16 high
local MEDALS = { C.gold, c(206, 214, 234), c(222, 142, 82) }
local ROWS = { c(176, 116, 24), c(104, 112, 156), c(146, 84, 52) }
function Boards.leaderboard(parent, cf, o)
	local M = C[o.color] or C.teal
	local D, A = shade(M, 0.72), C.gold
	if o.color == "gold" then D, A = C.goldDark, C.white end
	if o.color == "pink" then D, A = c(206, 58, 116), C.white end -- gold on pink looks too much like the purple and gold of the auction
	local b = Kit.new("Leaderboard " .. o.id, parent, cf)
	b.model:SetAttribute("Board", o.id)

	-- two chunky posts with foot and cap
	for _, x in { -1, 1 } do
		b:box(x * 3.5, 0, 0, 3, 1, 3, C.stoneDark, "Stone", CORE)
		b:box(x * 3.75, 1, -0.25, 2.5, 0.5, 2.5, A, "Smooth", DECO)
		b:box(x * 3.9, 1, -0.25, 2, 11, 2, D, "Plain", CORE)
		b:box(x * 3.75, 12, -0.25, 2.5, 0.4, 2.5, A, "Smooth", DECO)
		b:box(x * 3.9, 12.4, -0.25, 1.2, 0.6, 1.2, M, "Smooth", DECO)
	end
	-- dark panel on a shelf, half over the posts
	b:box(0, 2, 0.75, 8, 8, 1, C.navy, "Plain", CORE)
	b:box(0, 1.9, 0.7, 8.6, 0.6, 1.6, A, "Smooth", DECO)
	b:box(0, 6, -0.5, 7, 1, 1, D, "Plain", SOFT)
	-- header
	b:box(0, 10, 0.25, 10, 2, 2, M, "Plain", SOFT)
	b:box(0, 10.15, 1.2, 9, 1.7, 0.4, D, "Smooth", DECO)
	b:box(0, 9.75, 0.25, 9.9, 0.4, 2.4, A, "Smooth", DECO)
	b:text(CF(0, 11, 1.44), 9, 1.7, o.title, { name = "Title", strokeW = 0.07 })
	-- icon on its stand
	b:box(0, 11.9, -0.1, 3, 0.4, 2, A, "Smooth", DECO)
	icon[o.icon](b:sub("Icon", CF(0, 12.3, -0.1)), M, D)

	-- list: eight rows of 0.89 studs, a long name or number gets smaller by itself
	local H, top = 7.12, 9.66
	for i = 1, 3 do b:cylZ(-3.42, top - (i - 0.5) * H / 8, 1.3, 0.84, 0.3, MEDALS[i], "Smooth", { solid = false, shadow = false, name = "Medal" .. i }) end
	local plate = b:part(CF(0, top - H / 2, 1.48), V(7.8, H, 0.05), C.white, "Smooth", { solid = false, shadow = false, t = 1, keep = true, name = "ListPlate" })
	local pps = 60
	local g = gui(plate, "List", Enum.NormalId.Back, pps, 0, 220)
	for i = 1, 8 do
		local row = frame(g, "Row" .. i, 0, (i - 1) / 8, 1, 1 / 8)
		frame(row, "Plate", 0.128, 0.05, 0.868, 0.9, ROWS[i] or C.ink, 0.24, i <= 3 and 0.1 or 0.25)
		if i > 3 then frame(row, "Badge", 0.008, 0.08, 0.108, 0.84, C.navyLight, 0.5) end
		label(row, "Rank", tostring(i), 0, 0.04, 0.124, 0.92, 0.7 * pps)
		label(row, "PlayerName", "Be the first!", 0.152, 0, 0.6, 1, 0.76 * pps, { align = Enum.TextXAlignment.Left })
		label(row, "Value", "-", 0.76, 0, 0.215, 1, 0.76 * pps, { align = Enum.TextXAlignment.Right })
	end
	return b
end

------------------------------------------------------------------ Wanted board: 13.5 wide (15 with the lantern), 11 high
-- every picture is a pile of layers, the last one is in front. 9 x 7 blocks
local PICTURES = {
	robot = { back = C.yellow, pays = "PAYS 2x", colours = { T = c(26, 186, 208), D = c(16, 118, 146), Y = C.goldDark, N = C.navy, R = C.red, I = c(204, 238, 255) },
		{ "....Y....", ".TTTTTTT.", ".TTTTTTT.", ".TTTTTTT.", "..TTTTT..", "..TTTTT..", ".DDD.DDD." },
		{ ".........", ".........", "..NNNNN..", ".........", ".........", ".........", "........." },
		{ ".........", ".........", "..R...I..", ".........", ".........", ".........", "........." } },
	sneaker = { back = C.blue, pays = "PAYS 3x", colours = { O = c(255, 104, 48), W = C.white, N = C.navy, Y = C.yellow },
		{ "....NNNN.", "....OOOO.", "...WOOOO.", "..WOOOOO.", ".OOOOOOOO", ".OOOOOOOO", "WWWWWWWWW" },
		{ ".........", ".........", ".........", "......YY.", ".....YY..", ".........", "........." } },
	duck = { back = C.teal, pays = "PAYS 2x", colours = { Y = C.yellow, O = c(255, 122, 30), N = C.navy, W = C.white },
		{ "...WWWW..", "...YYYY..", ".OOYYYY..", ".OOYYYY.Y", "...YYYYYY", "...YYYYYY", "........." },
		{ ".........", "....N....", ".........", ".........", ".........", ".........", "........." } },
	crown = { back = C.pink, pays = "PAYS 5x", colours = { Y = C.gold, D = C.goldDark, S = C.sky },
		{ ".........", ".Y..Y..Y.", ".Y..Y..Y.", ".YYYYYYY.", ".YYYYYYY.", ".DDDDDDD.", "........." },
		{ ".........", ".........", ".........", "....S....", ".........", ".........", "........." } },
}
function Boards.wanted(parent, cf)
	local b = Kit.new("Wanted board", parent, cf)
	local W, L, D = C.wood, C.woodLight, C.woodDark
	-- thick posts on stone feet
	for _, x in { -5.25, 5.25 } do
		b:box(x, 0, 0, 3, 1, 3, C.stoneDark, "Stone", CORE)
		b:box(x, 1, -0.25, 2, 8.75, 2, W, "Plain", CORE)
	end
	-- cork in a dark frame, planks on the back
	b:box(0, 1.5, 0.5, 10, 5, 1, c(236, 182, 122), "Plain", CORE)
	b:box(0, 1, 0.65, 10.8, 0.6, 1.6, D, "Smooth", DECO)
	for _, x in { -5.1, 5.1 } do b:box(x, 1.5, 0.6, 0.5, 5, 1.4, D, "Smooth", DECO) end
	b:box(0, 1.5, -0.25, 9, 8, 0.5, L, "Plank", SOFT) -- reaches into the roof, so no sky shows through
	-- the back looks at the market: it has posters too
	b:box(0, 1.5, -0.6, 8.6, 4.8, 0.4, c(236, 182, 122), "Plain", SOFT)
	b:box(0, 6.35, -0.6, 8.6, 1.9, 0.4, C.ink, "Smooth", DECO)
	b:letters("WANTED", CF(0, 7.3, -0.75) * ry(180), 0.275, 0.25, C.gold, "Smooth", { gap = 1, name = "BackHeader", shadow = false })
	-- header with block letters
	b:box(0, 6.3, 0.6, 11, 2, 2, L, "Plain", SOFT)
	b:box(0, 6.35, 1.6, 10.5, 1.9, 0.35, C.ink, "Smooth", DECO)
	b:letters("WANTED", CF(0, 7.3, 1.75), 0.335, 0.25, C.gold, "Smooth", { gap = 1, name = "Header", shadow = false })
	-- tiled roof
	local r = b:sub("Roof", CF(0, 11, 0))
	for _, yaw in { 0, 180 } do
		r:slope(0, 0, 0, 13, 2.4, 1.8, 0.75, yaw, C.orange, "Roof", SOFT)
		for _, x in { -6.6, 6.6 } do r:slope(x, 0.15, 0, 0.5, 2.55, 1.9, 1, yaw, C.cream, "Smooth", DECO) end
	end
	r:box(0, -0.35, 0, 13.8, 0.6, 1.1, C.cream, "Smooth", DECO)

	-- posters: item, tilt, lift, x, side
	local rear = CF(0, 0, 0.2) * ry(180)
	for i, q in { { "robot", 4, 0, -3.63 }, { "sneaker", -3, 0.16, -1.21 }, { "duck", 2.5, -0.12, 1.21 }, { "crown", -4.5, 0.08, 3.63 }, { "crown", 3, 0, -2.7, rear }, { "robot", -2.5, 0.1, 0, rear }, { "sneaker", 3.5, -0.1, 2.7, rear } } do
		local p = PICTURES[q[1]]
		local s = b:sub("Poster" .. i, (q[5] or CF()) * CF(q[4], 3.95 + q[3], 1 + i % 2 * 0.05) * rz(q[2]))
		s.model:SetAttribute("Item", q[1])
		local w, h, fold = 2.25, 3.9, i == 4 and 0.75 or 0
		local paper = s:part(CF(0, -fold / 2, 0.06), V(w, h - fold, 0.12), C.cream, "Smooth", { solid = false, keep = true, name = "Paper" })
		if fold > 0 then
			s:part(CF(-fold / 2, h / 2 - fold / 2, 0.06), V(w - fold, fold, 0.12), C.cream, "Smooth", { solid = false, shadow = false, keep = true, name = "Paper" })
			-- the corner is folded down over the paper: you see its darker back
			s:wedgeCF(CF(w / 2 - fold / 2, h / 2 - fold / 2, 0.1) * ry(-90), V(0.2, fold, fold), c(214, 178, 128), "Smooth", DECO)
		end
		local g = gui(paper, "Print", Enum.NormalId.Back, 60, 0.4, 160)
		local H = h - fold
		frame(g, "Photo", 0.06, (0.6 - fold * 0.75) / H, 0.88, (2.1 - fold * 0.25) / H, p.back, 0.06)
		local bar = frame(g, "Bar", 0.05, (H - 1.05) / H, 0.9, 0.86 / H, C.ink, 0.2)
		label(bar, "Reward", p.pays, 0.07, 0.04, 0.86, 0.92, 42, { font = Kit.SIGN_FONT, color = C.lamp, stroke = 0 })
		for n, rows in p do
			if type(n) == "number" then s:pixels(rows, p.colours, CF(0, h / 2 - 1.65, 0.1 + (n - 1) * 0.14), 0.22, 0.18, "Smooth", { shadow = false, name = "Picture" .. n }) end
		end
		s:ball(0, h / 2 - 0.27, 0.25, 0.5, C.red, "Smooth", { solid = false, shadow = false, name = "Pin" })
	end

	-- lantern on an iron arm
	local l = b:sub("Lantern", CF(7.3, 0, 0))
	l:box(-0.4, 7.4, 0, 2.2, 0.4, 0.4, C.navy, "Smooth", DECO)
	l:box(0, 6.6, 0, 1.6, 0.4, 1.6, C.navy, "Smooth", DECO)
	l:box(0, 7, 0, 0.6, 0.5, 0.6, C.gold, "Smooth", DECO)
	local glow = l:box(0, 5.4, 0, 1.2, 1.3, 1.2, C.lamp, "Neon", { solid = false, shadow = false, name = "Glow", tag = "LampGlow" })
	CollectionService:AddTag(b:light(glow, 14, 0.9), "LampLight") -- only on at night, see Light.luau
	l:box(0, 5, 0, 1.6, 0.4, 1.6, C.navy, "Smooth", DECO)
	b:marker("WantedSpot", 0, 0.2, 6.5, 180)
	return b
end

------------------------------------------------------------------ Guidebook: 11.6 wide (14 with the magnifying glass), 10 high
-- flat Boltbot built from blocks. x, y in robot units (12.7 high), u = studs per unit
-- the fake has the three mistakes from the Game Plan: rivet 4 is missing, the left eye is orange, the label says BOLTB0T
local function boltbot(p, cx, y0, u, fake)
	local M = c(14, 150, 178)
	local D = shade(M, 0.66)
	local function q(x, y, w, h, z0, z1, col, name)
		-- the big pieces are solid: the camera stops in front of them, else a customer of the toy stall looks at the inside of a robot
		p:span(cx + (x - w / 2) * u, y0 + y * u, z0, cx + (x + w / 2) * u, y0 + (y + h) * u, z1, col, "Smooth", { solid = w >= 5 and h > 3, shadow = false, name = name or "Drawing" })
	end
	local function dot(x, y, d, z0, z1, col, name) p:cylZ(cx + x * u, y0 + y * u, (z0 + z1) / 2, d * u, z1 - z0, col, "Smooth", { solid = false, shadow = false, name = name }) end
	for _, x in { -1, 1 } do
		q(x * 1.9, 0, 2.9, 1.8, 0, 0.3, D) -- feet
		q(x * 4.1, 2.2, 1.5, 3.6, 0, 0.25, D) -- arms
	end
	q(0, 1.6, 6.6, 5, 0, 0.35, M)
	q(0, 1.8, 5.6, 4.4, 0.3, 0.42, c(250, 226, 186))
	for i = 1, 6 do
		if not (fake and i == 4) then dot(((i - 1) % 3 - 1) * 1.8, i <= 3 and 5.45 or 2.55, 1.15, 0.4, 0.62, C.goldDark, "Rivet" .. i) end
	end
	q(0, 3.2, 6.2, 1.6, 0.4, 0.52, C.ink, "Label")
	p:text(CF(cx, y0 + 4 * u, 0.55), 6.1 * u, 1.55 * u, fake and "BOLTB0T" or "BOLTBOT", { name = "LabelText", color = C.gold, stroke = false, pad = 0.02, pps = 100, font = Kit.UI_FONT })
	q(0, 7.7, 9.1, 1.6, 0, 0.25, C.goldDark) -- side knobs
	q(0, 6.3, 8, 5, 0, 0.4, M, "Head")
	q(0, 7.1, 6.5, 3.3, 0.35, 0.5, C.ink, "Face")
	dot(-1.65, 8.95, 2.35, 0.45, 0.66, fake and c(255, 126, 20) or c(206, 12, 28), "EyeLeft")
	dot(1.65, 8.95, 2.35, 0.45, 0.66, c(176, 224, 250), "EyeRight")
	q(0, 7.4, 1.6, 0.4, 0.45, 0.58, C.white, "Mouth")
	q(0, 11.1, 0.7, 1, 0, 0.2, C.navy)
	dot(0, 12.1, 1.5, 0, 0.35, C.goldDark, "Antenna")
end
function Boards.guide(parent, cf)
	local b = Kit.new("Guidebook", parent, cf)
	local teal, wood, page = shade(C.teal, 0.5), C.wood, c(250, 232, 200)
	-- lectern
	b:box(0, 0, -1.5, 11, 1, 8, C.woodDark, "Plain", CORE)
	b:box(0, 1, -1.5, 10, 2, 7, wood, "Plain", CORE)
	b:box(0, 1.1, 2, 8, 1.6, 0.3, C.ink, "Smooth", DECO)
	b:text(CF(0, 1.9, 2.2), 7.9, 1.55, "GUIDEBOOK", { name = "Title", color = C.gold, strokeW = 0.05 })
	b:box(0, 2.75, 1.75, 10.4, 0.5, 0.9, C.gold, "Smooth", DECO)
	b:wedge(0, 3, -1.87, 8, 5, 1.9, 0, wood, "Plain", CORE)
	b:box(0, 1.1, -5, 8, 1.6, 0.3, C.ink, "Smooth", DECO)
	b:text(CF(0, 1.9, -5.2) * ry(180), 7.9, 1.55, "GUIDEBOOK", { name = "BackTitle", color = C.gold, strokeW = 0.05 })
	b:box(0, 2.75, -4.75, 10.4, 0.5, 0.9, C.gold, "Smooth", DECO)

	-- the book lies back 20 degrees: more than that and the sun washes the pages out. x = right, y = up the page, z = out of the page
	-- a second, nearly upright one looks at the market (always in the shade)
	for _, cf in { CF(0, 2.75, 0.1) * rx(-20), CF(0, 2.75, -4.1) * ry(180) * rx(-3) } do
	local k = b:sub("Book", cf)
	k:box(0, -0.1, -0.5, 9, 7, 1, C.woodDark, "Plain", CORE)
	k:box(0, -0.1, 1.15, 0.5, 7, 0.12, c(186, 22, 46), "Smooth", { solid = false, shadow = false, name = "Ribbon" })

	for side = -1, 1, 2 do
		local fake = side > 0
		local col = fake and C.fake or C.real
		local mark = fake and c(208, 24, 40) or c(26, 148, 62) -- the sun makes the blocks lighter than the painted word
		-- each half is turned a little towards the reader
		local half = k:sub(fake and "FakeHalf" or "RealHalf", ry(-side * 5))
		half:span(0, -0.2, 0, side * 5.7, 7.1, 0.5, teal, "Smooth", { solid = true, name = "Cover" })
		for _, y in { 0.35, 6.55 } do half:box(side * 5.15, y - 0.7, 0.3, 1.4, 1.4, 0.8, shade(C.gold, 0.88), "Smooth", DECO) end
		-- three steps of pages, the edges show
		for i, paper in { shade(page, 0.84), shade(page, 0.92), page } do
			half:span(side * (0.02 + i * 0.13), 0.14 + i * 0.06, 0.2 + i * 0.3, side * (5.25 - i * 0.14), 6.74 - i * 0.06, 0.5 + i * 0.3, paper, "Smooth", { solid = i == 1, shadow = false, name = "Pages" })
		end
		local p = half:sub(fake and "FakePage" or "RealPage", CF(side * 2.62, 0.35, 1.4))
		p:text(CF(0, 5.46, 0.1), 4.4, 1.62, fake and "FAKE" or "REAL", { name = "Headline", color = col, strokeW = 0.07, pad = 0.03 })
		boltbot(p, 0.45, 0.1, 0.355, fake)
		for _, y in { 3.3, 2, 0.75 } do
			if fake then
				for _, a in { -45, 45 } do p:part(CF(-1.76, y, a > 0 and 0.1 or 0.13) * rz(a), V(0.95, 0.26, 0.2), mark, "Smooth", DECO) end
			else
				p:part(CF(-2.03, y - 0.14, 0.1) * rz(-45), V(0.5, 0.26, 0.2), mark, "Smooth", DECO)
				p:part(CF(-1.67, y, 0.13) * rz(52), V(0.92, 0.26, 0.2), mark, "Smooth", DECO)
			end
		end
	end
	end

	-- magnifying glass, leaning on the side
	local m = b:sub("Magnifier", CF(7.1, 0.2, 2.7) * rz(15) * rx(-8))
	m:box(0, 0, 0, 1, 2, 1, C.wood, "Smooth", CORE)
	m:box(0, 2, 0, 1.3, 0.5, 1.3, C.gold, "Smooth", DECO)
	m:cylZ(0, 3.9, 0, 3.2, 0.9, C.navy, "Smooth", SOFT)
	m:cylZ(0, 3.9, 0, 2.7, 1, C.gold, "Smooth", DECO)
	m:cylZ(0, 3.9, 0, 2.2, 1.1, C.sky, "Smooth", DECO)
	m:part(CF(-0.35, 4.2, 0.58) * rz(-35), V(0.35, 1.2, 0.1), C.white, "Smooth", DECO)
	b:marker("GuideSpot", 0, 0.2, 6, 180)
	return b
end

------------------------------------------------------------------ all of them
function Boards.buildAll(parent)
	Boards.guide(parent, Layout.GUIDE)
	Boards.wanted(parent, Layout.WANTED)
	for _, o in Layout.LEADERBOARDS do Boards.leaderboard(parent, o.cf, o) end
end
function Boards.build(parent, origin)
	local x = { -44, -31, 31, 44 }
	Boards.guide(parent, origin * CF(-10, 0, 0))
	Boards.wanted(parent, origin * CF(10, 0, 0))
	for i, o in Layout.LEADERBOARDS do Boards.leaderboard(parent, origin * CF(x[i], 0, 0), o) end
end

return Boards
