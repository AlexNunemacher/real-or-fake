--[[
	REAL OR FAKE - what the Coach shows, for the tests of the lesson and the hints: the sentence, the hand, the big arrow. And it measures them on the walls (Walls). A helper, no test.

	local plate = Plate.new(d, walls)       after Coach.start(). walls can be nil, then check does nothing
	plate.text() -> string                  the sentence that stands there now, "" = there is none
	plate.hand -> gui or nil                the button under the hand        plate.side, plate.ring
	plate.place -> marker or nil            under the big arrow
	plate.check("robot, step 2", bad)       does the plate cover a button or something he shall look at, can its words be read, does the hand lie on them? Writes everything that is not good into the list bad
]]
local Client = game:GetService("StarterPlayer").StarterPlayerScripts.Game
local Plate = {}
local LOOK = { Low = true, Bubble = true, Head = true, Result = true, Guide = true, Paper = true, Test = true, Word = true, Left = true, Goal = true } -- parts of the screens that he reads
local NEAR, FAR, HALF = 5, 99, 39 -- units: the hand lies so far beside its button (Arrow)

function Plate.new(d, walls)
	local Ui, Screens = d.Ui, d.Screens
	local Coach, Arrow = require(Client.Coach), require(Client.Arrow)
	local parts, out = Coach.parts, {}
	local point, world = Arrow.ui, Arrow.world
	function Arrow.ui(gui, side, ring) out.hand, out.side, out.ring = gui, side, ring; point(gui, side, ring) end
	function Arrow.world(marker, up) out.place, out.up = marker, up; world(marker, up) end
	function out.text() return parts.plate.Visible and parts.words.Text or "" end

	local function area(x) -- on the whole screen. The bar of Roblox pushes some layers down, here they only are shorter
		local a = walls.area(x)
		local gui = x:FindFirstAncestorWhichIsA("SurfaceGui")
		local down = parts.plate:FindFirstAncestorWhichIsA("SurfaceGui").CanvasSize.Y - gui.CanvasSize.Y
		return { a[1], a[2] + down, a[3], a[4] + down }
	end
	local function hand() -- where the picture of the hand is
		local x = out.ring or out.hand
		if not x or out.side ~= "left" and out.side ~= "right" and out.side ~= "above" and out.side ~= "below" then return nil end
		local a, k = area(x), Ui.scale
		local mx, my, h = (a[1] + a[3]) / 2, (a[2] + a[4]) / 2, HALF * k
		if out.side == "left" then return { a[1] - FAR * k, my - h, a[1] - NEAR * k, my + h } end
		if out.side == "right" then return { a[3] + NEAR * k, my - h, a[3] + FAR * k, my + h } end
		if out.side == "above" then return { mx - h, a[2] - FAR * k, mx + h, a[2] - NEAR * k } end
		return { mx - h, a[4] + NEAR * k, mx + h, a[4] + FAR * k }
	end
	function out.check(note, bad)
		if not walls then return end
		task.wait()
		local plate, words, k = parts.plate, parts.words, Ui.scale
		local function wrong(...) table.insert(bad, note .. ": " .. table.concat({ ... }, " ")) end
		local h = hand()
		if h and out.hand and not Ui.seen(out.hand) then wrong("the hand points at something that is not there:", out.hand.Name) end
		if not plate.Visible then return end
		local a = area(plate)
		if parts.tab.Visible then a[2] = math.min(a[2], area(parts.tab)[2]) end
		local root = area(plate.Parent)
		if not walls.inside(a, root, 0) then wrong("the plate is outside of the screen") end
		for _, x in Ui.home:GetDescendants() do
			local button = x:IsA("TextButton") and x.Name ~= "Glass" or x:IsA("GuiObject") and LOOK[x.Name]
			if button and not x:IsDescendantOf(plate) and x:FindFirstAncestorWhichIsA("SurfaceGui") and Ui.seen(x) and walls.touch(a, area(x), 1) then wrong("the plate covers", x.Name) end
		end
		local screen = Screens.now and Screens.get(Screens.now)
		if screen and screen.bench and screen.bench.look and root[4] - screen.bench.low * k * Ui.small > a[2] + 1 then wrong("the plate covers the thing") end
		-- the words
		local function put(scaled, size) words.TextScaled, words.TextSize = scaled, size end
		put(false, 21); task.wait()
		if not words.TextFits then wrong("too small to read:", words.Text, "in", tostring(words.AbsoluteSize / k)) end
		put(true, 21); task.wait()
		if h then -- the letters lie in the middle of their label
			local w, b = area(words), words.TextBounds
			local x, y = (w[1] + w[3] - b.X) / 2, (w[2] + w[4] - b.Y) / 2
			if walls.touch(h, { x, y, x + b.X, y + b.Y }, 1) then wrong("the hand lies on the words:", words.Text) end
		end
	end
	return out
end

return Plate
