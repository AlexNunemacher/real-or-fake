--[[
	REAL OR FAKE - small things that the game code brings into the market: what people throw at the auction, and the two signs for a shop.
	All of them lie in ReplicatedStorage.GameAssets.Show (GameCode.assets), every device copies what it needs from there.

	ShowThings.all(parent)      rose, confetti (a party popper), tomato, splat (what is left of a tomato), OpenSign (lies on the edge of the cloth roof, marker OpenSpot),
	                            GoldName1, GoldName2 (a golden frame round the name of a small and of a big shop, marker = the part OwnerName)
	The pivot of a thrown thing is its middle, of the OPEN sign the middle of its back, of a frame the middle of the name. The front is +Z.
]]
local Kit = require(script.Parent.Kit)
local C = Kit.C
local ShowThings = {}
local V, CF = Vector3.new, CFrame.new
local DECO = { solid = false, shadow = false }
local SOFT = { solid = false }
local function ry(d) return CFrame.Angles(0, math.rad(d), 0) end
local function rz(d) return CFrame.Angles(0, 0, math.rad(d)) end
local NEON = { pink = Color3.fromRGB(255, 60, 150), blue = Color3.fromRGB(30, 200, 255) }

local make = {}
function make.rose(b)
	b:box(0, -1.7, 0, 0.3, 2.3, 0.3, C.grassDark, "Smooth", DECO)
	for _, s in { -1, 1 } do b:part(CF(s * 0.45, -0.75 + s * 0.3, 0) * rz(s * -32), V(0.8, 0.25, 0.5), C.grass, "Smooth", DECO) end
	b:box(0, 0.45, 0, 1, 0.3, 1, C.grassDark, "Smooth", DECO)
	for i, q in { { 2, 0.7, C.red }, { 1.6, 1.1, C.pink }, { 1, 1.5, C.red } } do -- three layers of petals, each one turned a little
		b:part(CF(0, q[2] + 0.2, 0) * ry(i * 30 - 30), V(q[1], 0.5, q[1]), q[3], "Smooth", DECO)
	end
end
function make.confetti(b) -- a party popper, its mouth looks up
	for i = 0, 3 do b:cyl(0, -1.4 + i * 0.6, 0, 0.6 + i * 0.35, 0.62, i % 2 == 0 and C.teal or C.yellow, "Smooth", DECO) end
	b:cyl(0, 1, 0, 1.9, 0.2, C.white, "Smooth", DECO)
	for i, q in { { -0.5, 0.35, C.pink }, { 0.4, 0.5, C.sky }, { 0.1, -0.45, C.orange }, { -0.35, -0.35, C.real } } do b:part(CF(q[1], 1.3 + i % 2 * 0.2, q[2]) * CFrame.Angles(i, i * 2, i * 0.7), V(0.4, 0.4, 0.12), q[3], "Smooth", DECO) end
	b:box(0, -2, 0, 0.14, 0.7, 0.14, C.white, "Smooth", DECO)
end
function make.tomato(b)
	b:ball(0, 0, 0, 2, C.red, "Smooth", DECO)
	for _, a in { 0, 90 } do b:part(CF(0, 0.95, 0) * ry(a), V(1.3, 0.2, 0.4), C.grassDark, "Smooth", DECO) end
	b:box(0, 1, 0, 0.25, 0.5, 0.25, C.grassDark, "Smooth", DECO)
end
function make.splat(b) -- lies flat
	b:cyl(0, 0, 0, 2.2, 0.2, C.red, "Smooth", DECO)
	for i, q in { { 1.2, 0.3, 1 }, { -1, 0.7, 1.2 }, { 0.2, -1.2, 0.9 }, { -0.8, -0.9, 0.8 }, { 1.8, -0.9, 0.5 }, { -2, -0.1, 0.5 } } do b:cyl(q[1], i % 2 * 0.03, q[2], q[3], 0.16, i % 3 == 0 and C.fakeDark or C.red, "Smooth", DECO) end
	for _, q in { { 0.3, 0.3 }, { -0.4, 0.1 }, { 0.1, -0.5 } } do b:box(q[1], 0.12, q[2], 0.2, 0.14, 0.2, C.yellow, "Smooth", DECO) end
	b:part(CF(0.5, 0.3, -0.2) * ry(30), V(0.9, 0.15, 0.3), C.grassDark, "Smooth", DECO)
end
function make.OpenSign(b)
	b:box(0, -1.25, 0.25, 6, 2.5, 0.5, C.gold, "Smooth", SOFT)
	b:box(0, -1, 0.35, 5.5, 2, 0.5, C.ink, "Smooth", DECO)
	b:letters("OPEN", CF(0, 0.16, 0.6), 0.25, 0.15, NEON.pink, "Neon", { shadow = false })
	b:box(0, -0.8, 0.67, 5, 0.15, 0.15, NEON.blue, "Neon", DECO)
	for _, x in { -3, 3 } do for _, a in { 0, 45 } do b:part(CF(x, 1.2, 0.4 + a / 900) * rz(a), V(0.8, 0.8, 0.5), C.yellow, "Smooth", DECO) end end
end
local function gold(b, w) -- w = the width of the dark board behind the name
	local x = w / 2 + 0.2
	for _, s in { -1, 1 } do
		b:part(CF(0, s * 1.4, 0.05), V(w + 0.9, 0.5, 0.6), C.gold, "Smooth", DECO)
		b:part(CF(s * x, 0, 0.05), V(0.5, 2.4, 0.56), C.gold, "Smooth", DECO)
		for _, t in { -1, 1 } do for _, a in { 0, 45 } do b:part(CF(s * x, t * 1.4, 0.2 + a / 900) * rz(a), V(0.9, 0.9, 0.6), C.yellow, "Smooth", DECO) end end -- a star on every corner
	end
	local k = b:sub("Crown", CF(0, 1.55, 0.35))
	k:box(0, 0, 0, 2.6, 0.6, 0.6, C.yellow, "Smooth", DECO)
	for i = -1, 1 do
		k:box(i, 0.6, 0, 0.5, i == 0 and 0.9 or 0.6, 0.5, C.yellow, "Smooth", DECO)
		k:ball(i, i == 0 and 1.7 or 1.4, 0, 0.6, i == 0 and C.red or C.sky, "Smooth", DECO)
	end
end
function make.GoldName1(b) gold(b, 14) end -- ShopStall
function make.GoldName2(b) gold(b, 17) end -- Shop

function ShowThings.all(parent)
	local folder = Instance.new("Folder")
	folder.Name = "Show"
	for name, fn in make do
		local b = Kit.new(name, folder, CF())
		fn(b)
		b.model.WorldPivot = CF()
	end
	folder.Parent = parent
	return folder
end
return ShowThings
