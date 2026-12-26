--[[
	REAL OR FAKE - the player shop of level 4, "Gallery": a little museum, the dream of every player. White marble, gold and the color of the shop.
	ShopGallery.build(parent, originCF, { n = 1, color = "red", name = "ROBO", item = "robot", style = 1, wall = "Brick" })     the same table as for Shop.build
	Plot: 28 wide (x), 24 deep (z), front faces +Z, floor top y = 1.2. Counter, people and cameras stand exactly where they stand in Shop.luau (ShopParts).

	From the ground up: high hall (y 1 to 22), four columns in pairs (up to 17.5), beam with the name (up to 25), gable with the sign of the game: an eye behind
	a magnifying glass (up to 35), and behind it the dome (up to 42) with the giant item on top. The beam runs around the whole house.
	The back is plain on purpose: the lane behind the shops is closed, nobody ever stands there
	o.style = the roof line: 1 wide pointed gable, 2 big round gable, 3 pointed gable between two little domes, 4 gable in steps
	Markers for game code: the ones of ShopParts.spots, ShelfSlot_1..16, PedestalSlot_1..4, RoofSlot, DoorBack, OpenSpot. No model Blueprint: there is no bigger shop
	Tags for shop themes and the Color Wheel: Theme_Wall, Theme_InnerWall, Theme_Floor, Theme_Counter, Theme_Sign, Theme_Awning
]]
local Kit, Parts = require(script.Parent.Kit), require(script.Parent.ShopParts)
local CollectionService = game:GetService("CollectionService")
local C, shade = Kit.C, Kit.shade
local ShopGallery = {}
local V, CF = Vector3.new, CFrame.new
local DECO = { solid = false, shadow = false }
local SOFT = { solid = false }
local FLAT = { solid = true, shadow = false } -- things on the walls inside. Solid, or the camera of a player who stands at the wall would stop behind them
local GLOW = { solid = false, shadow = false, tag = "WindowGlow", name = "Glow" }
local LAMP = { solid = false, shadow = false, tag = "LampGlow", name = "Glow" }
local function bump(b, shadow) return { solid = false, shadow = shadow or false, bump = b } end -- for odd sizes: studs of exactly this size
local function ry(d) return CFrame.Angles(0, math.rad(d), 0) end
local function rz(d) return CFrame.Angles(0, 0, math.rad(d)) end
local trim, accent = C.white, C.gold
local MID = -2 -- z of the middle of the dome
local ROW, LOW = 3.8, 5 -- the niches: from row to row, height of the lowest one
local NICHE = Color3.fromRGB(139, 132, 119) -- light in the niches: nearly white. In a yellow light golden robots, crowns and ducks could not be seen

------------------------------------------------------------------ pieces that come more than once
-- two columns on one pedestal, and between them a long banner with the seal of the shop. x = middle of the pair
local function columns(p, x, M, n)
	local s = p:sub("Columns", CF(x, 1, 9))
	s:box(0, 0, 0, 7.2, 2.4, 3.2, trim, "Smooth", { solid = true, bump = 0.8 })
	s:box(0, 0.6, 1.5, 5.4, 1.2, 0.4, M, "Smooth", bump(0.6))
	for _, k in { -1.9, 1.9 } do
		s:cyl(k, 2.4, 0, 3.2, 0.5, accent, "Smooth", DECO)
		s:cyl(k, 2, 0, 3.056, 12.8, trim, "Smooth", { solid = true, bump = 0.8 }) -- this wide: three whole studs on every quarter, no cut stud at the seams
		s:cyl(k, 13.9, 0, 3.2, 0.5, accent, "Smooth", DECO)
		for _, q in { -1, 1 } do -- the head: two scrolls, golden with a white heart
			s:cylZ(k + q * 0.85, 15.05, 1.3, 1.4, 0.6 + q * 0.06, accent, "Smooth", DECO)
			s:cylZ(k + q * 0.85, 15.05, 1.4, 0.7, 0.6 + q * 0.06, trim, "Smooth", bump(0.7))
		end
	end
	s:box(0, 14.4, 0, 7, 1.4, 2.8, trim, "Smooth", bump(0.7)) -- behind the scrolls, or one could look through between the columns and the beam
	s:box(0, 15.7, 0, 7.2, 0.8, 3.2, trim, "Smooth", bump(0.8, true))
	local c = s:sub("Banner", CF(0, 0, 1.5))
	local cloth = { solid = false, shadow = false, tag = "Theme_Awning" }
	c:cylX(0, 14.15, 0, 0.5, 3.2, accent, "Smooth", DECO) -- as high as the golden rings: one line across both columns
	c:part(CF(0, 4.7, -0.05) * rz(45), V(2, 2, 0.3), accent, "Smooth", DECO) -- the cloth ends in a point with a golden hem: turned squares, their upper halves are hidden
	c:part(CF(0, 5, 0) * rz(45), V(1.75, 1.75, 0.32), M, "Smooth", cloth)
	c:box(0, 5, 0, 2.5, 9, 0.35, M, "Smooth", { solid = true, shadow = false, tag = "Theme_Awning" }) -- solid: the camera must not slip in behind it
	for _, q in { { -1.2, 4.4, 0.5 }, { 0, 3.1, 0.7 }, { 1.2, 4.4, 0.5 } } do c:ball(q[1], q[2], 0, q[3], accent, "Smooth", DECO) end -- tassels
	for k = 0, 1 do c:part(CF(0, 10.5, 0.25 + k * 0.03) * rz(k * 45), V(2.4, 2.4, 0.3), accent, "Smooth", DECO) end
	c:cylZ(0, 10.5, 0.35, 2.7, 0.4, C.navy, "Smooth", DECO)
	c:text(CF(0, 10.5, 0.6), 2.4, 2.4, tostring(n), { name = "Number", color = trim, strokeW = 0.04, pad = 0 })
end
-- the sign of the game: a big eye behind a magnifying glass. cf = its middle on the wall, k = size (1 = 12.4 wide with the handle)
local function eye(p, cf, k)
	local s = p:sub("Eye", cf * CF(-0.8 * k, 0, 0)) -- a little to the left, because the handle sticks out on the right
	for i, q in { { 9.8, 1.6 }, { 8.2, 2.9 }, { 6.1, 3.9 }, { 3.7, 4.5 } } do
		s:box(0, -(q[2] + 0.9) * k / 2, 0, (q[1] + 0.9) * k, (q[2] + 0.9) * k, 0.6 + i * 0.04, accent, "Smooth", { solid = false, shadow = i == 1 })
		s:box(0, -q[2] * k / 2, 0.1, q[1] * k, q[2] * k, 0.7 + i * 0.04, trim, "Smooth", DECO)
	end
	local grip = rz(70)
	s:part(grip * CF(0, -2.9 * k, 0.7), V(0.9 * k, 1.6 * k, 0.6), accent, "Smooth", DECO)
	s:part(grip * CF(0, -5.1 * k, 0.75), V(1.35 * k, 3.4 * k, 0.8), C.navy, "Smooth", DECO)
	s:part(grip * CF(0, -6.95 * k, 0.75), V(1.35 * k, 0.5 * k, 0.9), accent, "Smooth", DECO)
	s:cylZ(0, 0, 0.35, 4.9 * k, 1, accent, "Smooth", DECO)
	s:cylZ(0, 0, 0.4, 4 * k, 1, Color3.fromRGB(214, 240, 255), "Smooth", DECO)
	s:cylZ(0, 0, 0.45, 3.1 * k, 1, Color3.fromRGB(96, 186, 250), "Smooth", DECO)
	s:cylZ(0, 0, 0.5, 1.6 * k, 1.1, C.ink, "Smooth", DECO)
	s:box(-0.75 * k, 0.3 * k, 0.6, 0.85 * k, 0.85 * k, 1.1, trim, "Smooth", DECO)
	for _, q in { { -2.6, 3, 28 }, { 0, 3.5, 0 }, { 2.6, 3, -28 } } do s:part(CF(q[1] * k, q[2] * k, 0.1) * rz(q[3]), V(0.6 * k, 1.2 * k, 0.6 * k), accent, "Smooth", DECO) end
end
-- golden posts with a velvet rope. pts = { { x, z }, .. }, y = the ground
local function rope(p, y, pts, col)
	local s = p:sub("Rope", CF(0, y, 0))
	for k, q in pts do
		s:cyl(q[1], 0, q[2], 1.1, 0.25, C.goldDark, "Smooth", DECO)
		s:cyl(q[1], 0.25, q[2], 0.4, 2.3, accent, "Smooth", DECO)
		s:ball(q[1], 2.75, q[2], 0.7, accent, "Smooth", DECO)
		local n = pts[k + 1]
		if n then
			local a, c = V(q[1], 2.2, q[2]), V(n[1], 2.2, n[2])
			local low = (a + c) / 2 - V(0, 0.6, 0)
			s:beam(a, low, 0.35, 0.35, col, "Smooth", DECO)
			s:beam(low, c, 0.35, 0.35, col, "Smooth", DECO)
		end
	end
end
-- the lady with the smile. She hangs there twice, and one of them is a fake: she has a moustache
local function portrait(p, cf, fake)
	local s = p:sub("Portrait", cf)
	s:box(0, -2.8, 0, 4.8, 5.6, 0.3, accent, "Smooth", FLAT)
	s:box(0, -2.35, 0.1, 4, 4.7, 0.3, Color3.fromRGB(118, 168, 150), "Smooth", DECO)
	s:box(0, -1.75, 0.2, 2.7, 3.6, 0.3, Color3.fromRGB(84, 48, 40), "Smooth", DECO)
	s:box(0, -2.35, 0.3, 3.2, 1.1, 0.3, Color3.fromRGB(62, 78, 70), "Smooth", DECO)
	s:box(0, -1.5, 0.33, 0.9, 0.9, 0.3, Color3.fromRGB(240, 186, 128), "Smooth", DECO)
	s:box(0, -0.8, 0.4, 1.7, 2, 0.3, Color3.fromRGB(255, 208, 150), "Smooth", DECO)
	for _, k in { -0.42, 0.42 } do s:box(k, 0.3, 0.45, 0.3, 0.35, 0.3, C.ink, "Smooth", DECO) end
	s:box(0, -0.45, 0.45, 0.8, 0.2, 0.3, Color3.fromRGB(196, 74, 66), "Smooth", DECO)
	if fake then
		s:box(0, -0.3, 0.5, 1.6, 0.3, 0.3, C.ink, "Smooth", DECO)
		for _, k in { -0.95, 0.95 } do s:box(k, -0.12, 0.5, 0.3, 0.3, 0.32, C.ink, "Smooth", DECO) end
	end
end

------------------------------------------------------------------ the shop
function ShopGallery.build(parent, origin, o)
	local M = C[o.color] or C.red
	local D, L, P = shade(M, 0.72), shade(M, 1.35), shade(M, 1.72) -- dark, light, pastel
	local wallCol, mat = o.wallColor or shade(M, 1.12), o.wall or "Brick"
	local W = { tag = "Theme_Wall" }
	local style = o.style or 1
	local side = (o.n or 1) <= 4 and -1 or 1 -- where the players come from
	local velvet = (o.color == "red" or o.color == "pink") and C.navy or C.curtain -- red velvet, but not on red
	local b = Kit.new("Shop " .. (o.n or 1), parent, origin)
	b.model:SetAttribute("Plot", o.n or 1)
	b.model:SetAttribute("Color", o.color)
	b.model:SetAttribute("Level", 4)
	CollectionService:AddTag(b.model, "ShopBuilding")

	------------------------------------------------ ground floor
	local base = b:sub("Base")
	base:box(0, 0, -3, 30, 0.45, 20, C.stoneDark, "Smooth")
	base:span(-14, 0, -12.9, 14, 1, 7, C.stone, "Stone")
	base:span(-15.95, 0, 7, 15.95, 0.98, 11, trim, "Plain") -- terrace under the columns. A hair smaller than its place, or it flickers with the kerbs of the gardens
	base:box(0, 0, 12.5, 18, 0.5, 3, trim, "Plain") -- front step
	base:box(0, 0.7, -2, 24, 0.5, 18, C.cream, "Plain", { shadow = false, reflect = 0.06, tag = "Theme_Floor" })

	------------------------------------------------ walls of the hall
	local w = b:sub("Walls")
	w:span(-13, 1, -12.4, 13, 24, -11.4, wallCol, mat, W)
	for _, s in { -1, 1 } do
		-- side wall with a real window hole (6 wide, 7 high)
		w:span(s * 13, 1, -12, s * 12, 5, 6, wallCol, mat, W)
		w:span(s * 13, 12, -12, s * 12, 24, 6, wallCol, mat, W)
		w:span(s * 13, 5, -12, s * 12, 12, -6, wallCol, mat, W)
		w:span(s * 13, 5, 0, s * 12, 12, 6, wallCol, mat, W)
		w:box(s * 12.8, 1, 6.5, 2, 17, 1, D, "Plain", { solid = true }) -- dark behind the columns, so they shine
		local q = w:sub("Side window", CF(s * 13, 0, -3) * ry(s * 90))
		q:box(0, 5, -0.5, 6, 7, 0.4, C.glass, "Glass", { solid = true, shadow = false, t = 0.55 })
		for _, x in { -3.3, 3.3 } do q:box(x, 4.4, -0.5, 0.9, 8.1, 1.8, trim, "Smooth", bump(0.9)) end
		q:box(0, 4.3, -0.3, 8, 0.8, 2.4, trim, "Smooth", bump(0.8)) -- a little higher than the wall, so its colour does not show at the sill
		q:box(0, 5, -0.5, 0.5, 7, 0.5, trim, "Smooth", bump(0.5))
		q:box(0, 8.4, -0.5, 6, 0.4, 0.4, trim, "Smooth", bump(0.4))
		q:box(0, 11.95, -0.4, 8, 0.8, 2.4, trim, "Smooth", bump(0.8))
		for _, k in { -1, 1 } do q:wedge(k * 2, 12.8, 0.1, 1, 2, 4, k * 90, trim, "Smooth", DECO) end -- a small gable, like the big one at the front
		q:box(0, 12.7, 0.15, 8.2, 0.25, 1.3, accent, "Smooth", DECO)
		-- marble pilasters, and over them the belt that comes around from the front
		for _, z in { -11.6, -7.7, 1.7 } do
			w:box(s * 13.25, 1, z, 1.5, 1.5, 2.5, trim, "Smooth", { solid = true })
			w:box(s * 13.2, 2.5, z, 1, 15, 2, trim, "Plain", { solid = true })
			w:box(s * 13.2, 16.4, z, 1.2, 0.5, 2.4, accent, "Smooth", DECO)
			w:box(s * 12.85, 19.4, z, 1.5, 4.5, 1.5, trim, "Smooth", SOFT)
		end
		w:span(s * 12.4, 17.5, -12.95, s * 14, 19.1, 7.05, trim, "Smooth", bump(0.8, true))
		w:span(s * 12.5, 19.05, -13, s * 14.1, 19.45, 7, accent, "Smooth", bump(0.4))
		w:cylX(s * 13.05, 21.7, -3, 3.4, 0.5, accent, "Smooth", DECO)
		w:cylX(s * 13.1, 21.7, -3, 2.6, 0.6, trim, "Smooth", DECO)
		w:cylX(s * 13.15, 21.7, -3, 1.4, 0.7, accent, "Smooth", DECO)
		-- a golden lamp next to the window
		w:box(s * 13.2, 9, 4.5, 0.6, 2.4, 0.8, accent, "Smooth", DECO)
		w:box(s * 13.75, 10.2, 4.5, 1.1, 0.3, 1.1, accent, "Smooth", DECO)
		w:ball(s * 13.75, 11.2, 4.5, 1.6, C.lamp, "Neon", LAMP)
		-- inside: coloured lower panel and rail. The rail ends where the goods on the stands begin (4.3), so wide ones do not touch the wall
		w:span(s * 12, 1, -12, s * 11.65, 4, 6, M, "Plain", FLAT)
		w:span(s * 12, 3.8, -11.5, s * 11.53, 4.3, 6, trim, "Smooth", FLAT)
	end
	w:span(1, 1, -11.5, 12, 4, -10.5, M, "Plain", FLAT)
	w:span(1, 3.8, -11.25, 4.8, 4.3, -10.25, trim, "Smooth", FLAT) -- it ends at the vault door
	-- upper half inside in a warm cream, the same in every shop: goods in all colours stand out in front of it
	local inner = Color3.fromRGB(255, 236, 196)
	local IN = { solid = true, shadow = false, tag = "Theme_InnerWall" }
	w:span(1, 4, -11.4, 12, 21, -10.9, inner, "Plain", IN)
	for _, s in { -1, 1 } do
		w:span(s * 12, 4, -12, s * 11.8, 21, -6, inner, "Plain", IN) -- whole studs: their ends are hidden in the walls and behind the window frame
		w:span(s * 12, 12, -6, s * 11.8, 21, 0, inner, "Plain", IN)
		w:span(s * 12, 4, 0, s * 11.8, 21, 6, inner, "Plain", IN)
		for _, z in { -7.3, 1.3 } do
			w:box(s * 11.77, 4, z, 0.4, 17, 1, trim, "Smooth", { solid = true, shadow = false, bump = 0.5 })
			w:box(s * 11.65, 19.6, z, 0.6, 0.5, 1.5, accent, "Smooth", DECO)
		end
		w:span(s * 12, 21, -12, s * 11, 22, 6, trim, "Plain", DECO)
	end
	w:span(-11, 21, -11.5, 11, 22, -10.5, trim, "Plain", DECO)
	w:span(-12, 22, -12, 12, 24, 6, C.cream, "Plain", SOFT) -- ceiling

	-- the back is closed for players, so there only the belts go around. The corners belong to the belts of the side walls
	w:span(-12.4, 17.5, -12.9, 12.4, 19.1, -12.1, trim, "Smooth", bump(0.8, true))
	w:span(-12.4, 19.05, -12.95, 12.4, 19.45, -12.15, accent, "Smooth", bump(0.4))

	------------------------------------------------ columns, beam, name
	for _, s in { -1, 1 } do columns(b, s * 12.4, M, o.n or 1) end
	local f = b:sub("Front")
	f:span(-15.6, 17.5, 6.7, 15.6, 19.1, 10.7, trim, "Smooth", bump(0.8, true))
	f:span(-15.8, 19.05, 6.6, 15.8, 19.45, 10.9, accent, "Smooth", DECO)
	f:span(-15.5, 19, 6.5, 15.5, 24, 10.5, M, "Plain", { solid = false, tag = "Theme_Sign" })
	for _, s in { -1, 1 } do
		f:box(s * 10.6, 19.4, 10.5, 1.5, 4.5, 0.5, trim, "Smooth", DECO)
		f:box(s * 14.95, 19.4, 10, 1.5, 4.5, 1.5, trim, "Smooth", DECO) -- goes around the corner
	end
	f:span(-15.8, 23.7, 6.5, 15.8, 24.05, 11, accent, "Smooth", DECO)
	-- the board with the owner's name hangs between the columns, so high that people on the street see the shelf below it. Over it stays free: the golden frame of the game has a crown
	f:span(-8.9, 14.6, 9.6, 8.9, 17.6, 10.6, M, "Plain", SOFT) -- no wider, or it covers the inner scrolls of the columns
	f:span(-8.95, 14.5, 9.4, 8.95, 14.85, 10.8, accent, "Smooth", bump(0.35))
	f:box(0, 14.8, 10.5, 17, 2.5, 0.35, C.ink, "Smooth", bump(0.5))
	f:text(CF(0, 16.05, 10.75), 16, 2.2, "OPENING SOON", { name = "OwnerName", color = C.white, strokeW = 0.05 })
	if o.name then
		local px = Kit.textWidth(o.name, 1) > 25 and 0.6 or 0.7 -- wide words get smaller letters: left of them is the place for the OPEN sign
		b:letters(o.name, CF(0, 21.65, 10.5), px, 0.7, trim, "Smooth", { back = C.ink, name = "BigSign", shadow = false })
	end
	b:marker("OpenSpot", -12.4, 21.6, 10.8, 0) -- here an OPEN sign lies on the beam when the owner has one (Client/World)

	------------------------------------------------ flat roof, dome
	local r = b:sub("Roof")
	r:span(-14.5, 24, -13, 14.5, 25, 6, trim, "Plain", SOFT)
	r:span(-16, 24, 6, 16, 25, 11.4, trim, "Plain", SOFT)
	for _, s in { -1, 1 } do
		r:span(s * 14.2, 25, -12.7, s * 13.2, 26, 5.3, trim, "Plain", DECO)
		r:box(s * 13.2, 25, -11.7, 2.4, 1.6, 2.4, trim, "Smooth", bump(0.8, true))
		r:ball(s * 13.2, 27.3, -11.7, 1.8, accent, "Smooth", DECO)
	end
	r:span(-12, 25, -12.8, 12, 26, -11.8, trim, "Plain", DECO)
	local d = b:sub("Dome", CF(0, 25, MID))
	d:cyl(0, 0, 0, 22, 2, trim, "Plain", SOFT)
	d:cyl(0, 2, 0, 19.2, 4, C.lamp, "Neon", GLOW)
	for i = 0, 7 do
		d:part(ry(i * 45 + 22.5) * CF(0, 4, 9.6), V(2, 4, 1.6), trim, "Smooth", DECO)
		if i % 4 > 0 then d:part(ry(i * 45) * CF(0, 4, 9.6), V(0.5, 4, 0.6), trim, "Smooth", DECO) end -- not in the middle: at the front the gable hides it, at the back nobody ever looks
	end
	d:cyl(0, 3.8, 0, 19.5, 0.5, trim, "Smooth", DECO) -- one ring = the cross bar of every window
	d:cyl(0, 6, 0, 22, 1, trim, "Plain", SOFT)
	d:cyl(0, 6.9, 0, 21.4, 0.4, accent, "Smooth", DECO)
	d:ball(0, 7, 0, 19, M, "Plain", { solid = false, tag = "Theme_Awning" })
	for i = 0, 3 do -- thin discs through the ball = eight ribs, white with a golden line. Their lower halves are hidden in the house
		d:cylCF(CF(0, 7, 0) * ry(i * 45 + 22.5), 19.5, 2, trim, "Smooth", DECO)
		d:cylCF(CF(0, 7, 0) * ry(i * 45 + 22.5), 20, 0.7, accent, "Smooth", DECO)
	end
	for _, s in { -1, 1 } do -- round windows between the ribs, they lie in the dome. Not in the middle: there the tip of the gable hides them
		local q = d:sub("Round window", CF(0, 7, 0) * ry(s * 45) * CFrame.Angles(math.rad(-31), 0, 0))
		q:cylZ(0, 0, 9, 4.4, 1.4, accent, "Smooth", DECO)
		q:cylZ(0, 0, 9.05, 3.4, 1.6, C.sky, "Smooth", DECO)
		q:part(CF(-0.4, 0.3, 9.85) * rz(-35), V(0.45, 2, 0.1), trim, "Smooth", DECO)
	end
	d:cyl(0, 14.8, 0, 12.6, 0.5, accent, "Smooth", DECO)
	d:cyl(0, 15.3, 0, 11, 1.2, trim, "Smooth", SOFT)
	d:cyl(0, 16.5, 0, 12, 0.6, trim, "Smooth", SOFT)
	d:cyl(0, 16.6, 0, 10.4, 0.6, M, "Smooth", DECO)
	local top = 42.2
	b:marker("RoofSlot", 0, top, MID, 0, { Scale = 1 })

	------------------------------------------------ gable: four different roof lines, so the street never repeats side by side
	local g = b:sub("Gable", CF(0, 25, 0))
	local function pointed(run, drop) -- the tiled roof behind it runs into the dome
		for _, s in { -1, 1 } do
			g:wedge(s * (run - 1) / 2, 0, 9, 2, drop * (run - 1) / run, run - 1, s * 90, D, "Plain", SOFT)
			local w = math.min(run - 0.2, 14.2) -- a wide one ends on the parapet
			g:slope(0, drop + 0.55, 6, 9, w, drop * w / run, 0.8, s * 90, M, "Roof", { solid = false, tag = "Theme_Awning" })
			g:slope(0, drop + 0.85, 10.6, 1.5, run - 0.1, drop, 1, s * 90, trim, "Smooth", { solid = false })
			g:slope(0, drop + 1.05, 10.9, 0.6, run - 0.1, drop, 0.5, s * 90, accent, "Smooth", { solid = false, shadow = false })
		end
		g:ball(0, drop + 1.3, 10.6, 1.8, accent, "Smooth", DECO)
	end
	local function foot(x) -- a golden ball on a white block
		g:box(x, 0, 10, 1.8, 1.9, 1.8, trim, "Smooth", SOFT)
		g:ball(x, 2.6, 10, 1.6, accent, "Smooth", DECO)
	end
	if style == 1 then
		pointed(16, 8.2)
		foot(-15); foot(15)
		eye(g, CF(0, 3.05, 10.05), 0.92)
	elseif style == 2 then -- the lower half of the big disc is hidden in the beam
		g:cylZ(0, 2, 8.65, 18, 3, trim, "Plain", SOFT)
		g:cylZ(0, 2, 8.7, 16.8, 3, accent, "Smooth", DECO)
		g:cylZ(0, 2, 8.75, 16, 3, D, "Plain", DECO)
		for _, s in { -1, 1 } do
			g:wedge(s * 11.5, 0, 9, 2, 4, 6, s * 90, trim, "Plain", SOFT)
			for _, q in { { 14.2, 1.3, 2.6 }, { 9.4, 4.4, 2.2 } } do -- scrolls
				g:cylZ(s * q[1], q[2], 9, q[3], 2.3, trim, "Smooth", DECO)
				g:cylZ(s * q[1], q[2], 9, q[3] - 0.9, 2.6, accent, "Smooth", DECO)
			end
		end
		g:ball(0, 11.6, 8.8, 1.8, accent, "Smooth", DECO)
		eye(g, CF(0, 3.7, 10.25), 1)
	elseif style == 3 then
		pointed(10.6, 7.6)
		eye(g, CF(0, 2.65, 10.05), 0.75)
		for _, s in { -1, 1 } do
			local x = s * 13.4
			g:cyl(x, 0, 8.4, 5, 0.8, trim, "Smooth", SOFT)
			g:cyl(x, 0.8, 8.4, 4, 2.6, C.lamp, "Neon", GLOW)
			for i = 0, 3 do g:part(CF(x, 2.2, 8.4) * ry(i * 45), V(0.6, 3, 4.2), trim, "Smooth", bump(0.6)) end
			g:cyl(x, 3.4, 8.4, 5, 0.6, trim, "Smooth", SOFT)
			g:ball(x, 4, 8.4, 4.2, M, "Smooth", { solid = false, tag = "Theme_Awning" })
			for i = 0, 1 do g:cylCF(CF(x, 4, 8.4) * ry(i * 90 + 45), 4.5, 0.4, accent, "Smooth", DECO) end
			g:ball(x, 6.6, 8.4, 1.1, accent, "Smooth", DECO)
		end
	else
		local wide = { 27, 21, 15, 8 }
		for i, x in wide do
			local y = i * 2 + 0.5
			g:box(0, 0, 9, x, y - 0.5, 2 + i * 0.05, D, "Plain", SOFT)
			for _, s in { -1, 1 } do -- white steps left and right, the highest one goes across
				local x0 = wide[i + 1] and wide[i + 1] / 2 or 0
				g:span(s * x0, y - 0.5, 7.5, s * (x / 2 + 0.5), y, 10.5, trim, "Smooth", bump(0.5, true))
				g:ball(s * (x / 2 - 0.6), y + 0.7, 9, 1.6, accent, "Smooth", DECO)
			end
		end
		eye(g, CF(0, 3.5, 10.2), 1)
	end

	------------------------------------------------ inside
	local i = b:sub("Inside")
	-- counter: the same size and place in every level
	i:box(4, 1, 4, 13, 0.5, 3.5, D, "Smooth", SOFT)
	i:box(4, 1, 4, 12, 3, 3, M, "Plain", { solid = true, tag = "Theme_Counter" })
	for _, x in { 0, 4, 8 } do
		i:box(x, 1.7, 4, 3.2, 2, 3.2, accent, "Smooth", DECO)
		i:box(x, 1.95, 4, 2.5, 1.5, 3.5, trim, "Smooth", bump(0.5))
	end
	i:box(4, 3.76, 4, 12.3, 0.24, 3.5, accent, "Smooth", DECO)
	i:box(4, 4, 4, 13, 0.5, 4, trim, "Plain", { solid = true })
	Parts.desk(i, M)
	Parts.spots(b)

	-- the wall of niches: sixteen places, and behind every one a golden arch full of light
	-- Config.ROOM gives goods 2.9 x 3.2 x 2.9 studs: z -11.15 to -8.25. Nothing reaches into that, so even the widest crown touches nothing
	i:box(-5.5, 1.5, -9.8, 12, 3, 2.8, trim, "Plain", { solid = true })
	i:box(-5.5, 1, -9.7, 12, 0.5, 3, accent, "Smooth", bump(0.5))
	for c = 1, 4 do i:box(-13 + c * 3, 2, -8.42, 2, 2, 0.2, M, "Smooth", FLAT) end
	i:span(-12, 1, -11.45, 0.5, 21, -11.31, D, "Plain", FLAT)
	local light = { solid = true, shadow = false, tag = "LampGlow", name = "Glow" }
	for row = 0, 4 do
		local y = LOW + row * ROW
		i:box(-5.5, y - 0.5, -9.75, 12, 0.5, 3, trim, "Smooth", { solid = true })
		if row == 4 then break end
		i:box(-5.5, y - 0.45, -8.27, 12, 0.2, 0.2, accent, "Smooth", bump(0.2))
		for c = 1, 4 do
			local n, x = row * 4 + c, -11.5 + (c - 0.5) * 3
			i:box(x, y, -11.31, 2.6, 1.9, 0.1, accent, "Smooth", FLAT)
			i:cylZ(x, y + 1.9, -11.29, 2.6, 0.1, accent, "Smooth", FLAT)
			i:box(x, y, -11.25, 2, 1.9, 0.1, NICHE, "Neon", light)
			i:cylZ(x, y + 1.9, -11.23, 2, 0.1, NICHE, "Neon", light)
			b:marker("ShelfSlot_" .. n, x, y, -9.7, 0, { Slot = n, Scale = 0.2 })
			Kit.priceTag(i, x, y - 0.85, -8.13, 1.8, 0.9, 0.7)
		end
	end
	for _, x in { -11.7, 0.95 } do i:cyl(x, 4.5, -8.1, 0.35, 15.5, accent, "Smooth", FLAT) end -- nothing between the places: the owner looks along this wall from the counter and has to see all sixteen
	i:box(0.75, 1, -9.7, 0.6, 20, 3, trim, "Smooth", { solid = true, bump = 1 })
	i:box(1.06, 5, -9.7, 0.1, 14, 2, M, "Smooth", FLAT)

	-- behind the owner only flat things: nothing hangs in the camera
	portrait(i, CF(3.5, 17, -10.9))
	portrait(i, CF(9.3, 17, -10.9), true)
	i:box(6.4, 12.95, -10.8, 5, 1, 0.3, accent, "Smooth", { solid = true, shadow = false, bump = 0.5 })
	i:text(CF(6.4, 13.45, -10.6), 4.8, 0.95, "ONE IS FAKE!", { stroke = false, color = C.ink, pad = 0.02 })
	i:box(3, 6.2, -10.85, 4, 4.4, 0.3, accent, "Smooth", FLAT)
	i:box(3, 6.45, -10.75, 3.5, 4, 0.3, C.cream, "Smooth", bump(0.5))
	i:text(CF(3, 8.9, -10.56), 3.4, 2.4, "VERY\nOLD*", { lines = 2, stroke = false, color = C.navy, pad = 0.02 })
	i:text(CF(3, 7.1, -10.56), 3.3, 0.95, "*made today", { stroke = false, color = C.goldDark, pad = 0.02 })
	-- the back room is a vault: a round steel door with bolts all around and a golden hand wheel
	local vx, vy = 8.1, 4.6
	i:cylZ(vx, vy, -10.7, 6.8, 0.6, trim, "Smooth", FLAT)
	i:cylZ(vx, vy, -10.6, 6.2, 0.6, C.stoneDark, "Smooth", FLAT)
	i:cylZ(vx, vy, -10.5, 4.6, 0.6, C.stone, "Smooth", FLAT)
	for c = 0, 9 do
		local at = CF(vx, vy, 0) * rz(c * 36 + 18) * CF(2.7, 0, 0)
		i:cylZ(at.X, at.Y, -10.25, 0.5, 0.3, trim, "Smooth", DECO)
	end
	i:cylZ(vx, vy, -10.1, 2.6, 0.4, accent, "Smooth", FLAT)
	i:cylZ(vx, vy, -10.05, 1.8, 0.4, C.stone, "Smooth", FLAT)
	for c = 0, 2 do i:part(CF(vx, vy, -9.95 + c * 0.03) * rz(c * 60 + 30), V(3.8, 0.4, 0.3), accent, "Smooth", FLAT) end
	i:cylZ(vx, vy, -9.9, 1, 0.5, C.goldDark, "Smooth", FLAT)
	for _, y in { 3, 5.2 } do i:box(4.9, y, -10.6, 1, 0.9, 1.2, C.navyLight, "Smooth", FLAT) end -- hinges
	i:box(8.4, 10.5, -10.6, 6.6, 1.8, 0.5, C.ink, "Smooth", { solid = true, shadow = false, bump = 0.6 })
	i:text(CF(8.4, 11.4, -10.3), 6.3, 1.5, "BACK ROOM", { color = C.gold, strokeW = 0.04 })
	b:marker("DoorBack", 8.5, 1.2, -8, 0)
	-- a picture on each side wall. Left: a white bear in the snow, only his eyes and his nose show. Right: a banana with tape over it, that is modern art
	for _, s in { -1, 1 } do
		local q = i:sub("Picture", CF(s * 11.8, 11.5, 3.9) * ry(s * -90)) -- high enough for goods on the stand below
		q:box(0, -2.4, 0, 3.6, 4.5, 0.3, accent, "Smooth", { solid = true, shadow = false, bump = 0.9 })
		q:box(0, -2, 0.1, 2.8, 3.6, 0.3, s < 0 and trim or C.navy, "Smooth", FLAT)
		q:box(0, -3.4, 0, 3.2, 0.8, 0.3, trim, "Smooth", FLAT)
		q:text(CF(0, -3, 0.2), 3.1, 0.7, s < 0 and "SNOW BEAR" or "MY LUNCH", { stroke = false, color = C.navy, pad = 0.02 })
		if s < 0 then
			for _, k in { -0.6, 0.6 } do q:box(k, 0.1, 0.2, 0.35, 0.45, 0.3, C.ink, "Smooth", DECO) end
			q:box(0, -0.75, 0.22, 0.8, 0.5, 0.35, C.ink, "Smooth", DECO)
		else
			for k = -3, 3 do -- seven pieces on a circle, the last one on each end is brown
				local tip = math.abs(k) == 3
				q:part(CF(0, 0.85, 0.35) * rz(k * 27 - 12) * CF(0, -1.2, 0), V(tip and 0.4 or 0.85, tip and 0.4 or 1 - math.abs(k) * 0.17, 0.5 - math.abs(k) * 0.03), tip and C.woodDark or C.yellow, "Smooth", DECO)
			end
			q:part(CF(-0.1, -0.35, 0.45) * rz(68), V(2.2, 0.4, 0.5), Color3.fromRGB(150, 160, 178), "Smooth", DECO)
		end
	end

	-- show stands: two along the wall like in the Corner Shop, one at the front corner for the people on the street
	for c, q in { { -9.7, -4.5, 90 }, { -9.7, 1.5, 90 }, { -9.6, 5.4, 0 } } do
		local x, z = q[1], q[2]
		i:box(x, 1, z, 3, 0.5, 3, accent, "Smooth", SOFT)
		i:box(x, 1.5, z, 2.4, 2.4, 2.4, trim, "Smooth", { solid = true, bump = 0.8 })
		for t = 0, 1 do i:box(x, 1.75, z, t == 0 and 2.5 or 1.5, 1.4, t == 0 and 1.5 or 2.5, M, "Smooth", bump(0.5)) end -- a coloured field on every side
		i:box(x, 3.4, z, 2.8, 0.6, 2.8, trim, "Smooth", bump(0.7, true))
		i:box(x, 4, z, 2, 0.3, 2, velvet, "Smooth", DECO)
		b:marker("PedestalSlot_" .. c, x, 4.3, z, q[3], { Slot = c, Scale = 0.3 })
	end
	rope(i, 1.2, { { -8.4, -0.6 }, { -8.4, 3.45 }, { -8.4, 7.1 } }, velvet) -- people look, they do not touch
	-- polished floor: big marble tiles with golden joints, a row of diamonds leads from the street to the shelves
	for _, x in { -7.9, -3.9, 0.1, 4.1, 8.1 } do i:span(x - 0.12, 1.1, x < -3 and 7 or 2.2, x + 0.12, 1.24, -10.4, accent, "Smooth", bump(0.3)) end
	for _, z in { 2.65, -1.35, -5.35 } do i:span(-11.5, 1.1, z - 0.12, z > 2 and -2.5 or 11.6, 1.25, z + 0.12, accent, "Smooth", bump(0.3)) end
	i:span(-9.2, 0.9, 7.25, 9.2, 1.04, 10.7, accent, "Smooth", DECO)
	i:span(-9, 0.9, 7.45, 9, 1.08, 10.5, P, "Smooth", DECO)
	for c, z in { 8.95, 4.65, 0.65, -3.35 } do
		local y = c == 1 and 1 or 1.16
		i:part(CF(-5.9, y, z) * ry(45), V(2.3, 0.2, 2.3), accent, "Smooth", DECO)
		i:part(CF(-5.9, y + 0.03, z) * ry(45), V(1.9, 0.2, 1.9), M, "Smooth", DECO)
	end
	-- light from above: a round glass roof, as if one could look through the dome into the sky
	i:cyl(0, 21.6, MID, 10.4, 0.5, accent, "Smooth", DECO)
	local sky = i:cyl(0, 21.5, MID, 9.4, 0.5, Color3.fromRGB(92, 128, 146), "Neon", LAMP)
	for _, k in { -1.6, 1.6 } do
		i:box(k, 21.35, MID, 0.4, 0.4, 8.8, trim, "Smooth", DECO)
		i:box(0, 21.3, MID + k, 8.8, 0.4, 0.4, trim, "Smooth", DECO)
	end
	CollectionService:AddTag(b:light(sky, 32, 1.3, Color3.fromRGB(255, 236, 200)), "ShopLight")

	------------------------------------------------ outside details
	local e = b:sub("Outside")
	local Props = script.Parent:FindFirstChild("ShopProps") and require(script.Parent.ShopProps)
	if Props and Props[o.item] then
		Props[o.item](e, CF(side * 12.8, 0.1, 13.3) * ry(side * 12), M)
	else
		e:planter(side * 12.5, 0.1, 13, 4, 3, M, { trim, C.yellow, L })
	end
	-- on the other side, where smaller shops show the next level: a glass case with a diamond. Its roof is the fourth show stand
	local q = e:sub("Showcase", CF(-side * 12.8, 0, 13.4))
	q:box(0, 0, 0, 5, 1, 4, trim, "Plain", { solid = true })
	q:box(0, 1, 0, 4.6, 0.3, 3.6, accent, "Smooth", SOFT)
	q:box(0, 1.25, 0, 4, 0.12, 3, velvet, "Smooth", DECO)
	q:box(0, 1.3, 0, 4.2, 2.3, 3.2, C.glass, "Glass", { solid = true, shadow = false, t = 0.85 })
	for _, x in { -2.1, 2.1 } do for _, z in { -1.6, 1.6 } do q:box(x, 1.25, z, 0.4, 2.4, 0.4, accent, "Smooth", bump(0.4)) end end
	q:box(0, 3.6, 0, 4.8, 0.4, 3.8, accent, "Smooth", { solid = true })
	q:box(0, 4, 0, 4, 0.3, 3, velvet, "Smooth", DECO)
	b:marker("PedestalSlot_4", -side * 12.8, 4.3, 13.4, 0, { Slot = 4, Scale = 0.3 })
	local ice = { Color3.fromRGB(90, 200, 255), Color3.fromRGB(190, 240, 255), Color3.fromRGB(120, 214, 255), Color3.fromRGB(60, 170, 250) }
	local dia = q:sub("Diamond", CF(0, 2.8, 0) * ry(38) * CFrame.Angles(math.pi, 0, 0)) -- upside down: its tip looks to the ground
	for c = 0, 3 do
		local dx, dz = c < 2 and 1 or -1, (c == 0 or c == 3) and 1 or -1
		dia:corner(dx * 0.7, 0, dz * 0.7, 1.4, 1.4, 1.4, c * 90, ice[c + 1], "Smooth", DECO)
	end
	dia:box(0, -0.3, 0, 2.8, 0.3, 2.8, Color3.fromRGB(200, 242, 255), "Smooth", DECO)
	dia:box(0, -0.55, 0, 2, 0.35, 2, trim, "Smooth", DECO)
	q:cyl(0, 1.3, 0, 1.5, 0.5, accent, "Smooth", DECO) -- its holder
	q:box(0, 0.1, 1.98, 4.6, 0.8, 0.12, trim, "Flat", DECO)
	q:text(CF(0, 0.5, 2.1), 4.5, 0.8, "PLEASE DO NOT LICK", { stroke = false, color = C.navy, pad = 0.02, dist = 90 })
	-- flower beds under the side windows
	local flowers = ({ { trim, C.yellow, L }, { C.yellow, trim, C.pink }, { C.pink, trim, C.yellow } })[((o.n or 1) - 1) % 3 + 1]
	for _, s in { -1, 1 } do
		e:box(s * 14.75, 0, -3, 1.5, 1.5, 7, trim, "Smooth", { solid = true, bump = 0.5 })
		e:box(s * 14.75, 1.2, -3, 1, 1, 6, C.grassDark, "Leaf", DECO)
		for c, col in flowers do e:bloom(CF(s * (14.8 + c % 2 * 0.15), 2.1, (c - 2) * 2.1 - 3) * CFrame.Angles(0, c, -s * 0.35), col, 1.15) end
	end
	-- velvet ropes on both sides of the steps
	for _, s in { -1, 1 } do rope(e, 0.1, { { s * 9.6, 11.7 }, { s * 9.6, 15.2 } }, velvet) end
	-- number sign across the street: a magnifying glass, and the number is in the glass. So it is not one more round seal like the two on the banners
	local n = e:sub("Number sign", CF(side * 15.3, 8.7, 12.4))
	n:box(0, 1.6, -0.7, 0.4, 0.4, 3.4, accent, "Smooth", DECO)
	n:cylX(0, 0, 0, 3.4, 0.5, accent, "Smooth", SOFT)
	n:cylX(0, 0, 0, 2.7, 0.7, Color3.fromRGB(214, 240, 255), "Smooth", DECO)
	n:box(0, -3.6, 0, 0.7, 2.1, 0.7, C.navy, "Smooth", DECO)
	n:box(0, -3.9, 0, 0.8, 0.4, 0.8, accent, "Smooth", DECO)
	for _, yaw in { 90, -90 } do n:text(ry(yaw) * CF(0, 0, 0.38), 2.2, 2.4, tostring(o.n or 1), { color = C.navy, stroke = false, pad = 0 }) end

	-- the giant item on the roof. Built last, and only when the caller wants one
	if o.roof then require(script.Parent.Collection).place(b, o.roof, CF(0, top, MID), 13, 11, 13, { full = true }) end
	return b
end

return ShopGallery
