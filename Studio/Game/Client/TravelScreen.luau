--[[
	REAL OR FAKE - the MAP of the market: five places, the auction lies in the north as in the real one. One tap and I am there.
	From the bell on the big button brings me to my bid stand, as in TonightScreen.

	TravelScreen.parts      auction, shop, stalls, tools, daily: for the arrow of the tutorial
]]
local Players = game:GetService("Players")
local Game = game:GetService("ReplicatedStorage"):WaitForChild("Game")
local Config, Rules = require(Game:WaitForChild("Config")), require(Game:WaitForChild("Rules"))
local Ui, State, Screens = require(script.Parent.Ui), require(script.Parent.State), require(script.Parent.Screens)
local Travel = { name = "Travel", mode = false, parts = {} }
local parts = Travel.parts
local EDGE, STREET, TOP = 14, 28, 124 -- the grass around the places, the streets between them, the height of the auction
local EARLY = 0.3 -- the press that opened this window must not press a button in it too
local PLACES = { -- the word of the server, what stands on the button, picture, colour, key
	{ "shop", "MY SHOP", "shop", "blue", Enum.KeyCode.One }, { "stalls", "STALLS", "market", "teal", Enum.KeyCode.Two },
	{ "tools", "TOOLS", "scale", "orange", Enum.KeyCode.Three }, { "daily", "FAKE OF\nTHE DAY", "eye", "purple", Enum.KeyCode.Four },
}
local WHEN = { Bell = "THE BELL RINGS!", Auction = "THE AUCTION IS ON!" } -- over the time of the auction
local gui = {}
local busy, since = nil, 0 -- busy = the place I am on my way to. since = when the window was opened
local render

local function stage() -- does the auction take me now? From the bell on until the last item comes. The same rule as in TonightScreen
	local lot, player = State.lot, Players.LocalPlayer
	if player and player:GetAttribute("Learning") then return false end
	return State.phase == "Bell" or State.phase == "Auction" and lot ~= nil and (lot.stage == "wait" or lot.stage ~= "over" and lot.n < lot.of)
end
local function go(name)
	if busy or os.clock() - since < EARLY then return end
	busy = name
	render()
	local ok, why
	if name == "auction" and stage() then ok, why = State.ask("stand") else ok, why = State.ask("go", { to = name }) end
	busy = nil
	if ok then
		Ui.sound("whoosh")
		Screens.close("Travel")
		return
	end
	if type(why) ~= "string" or not string.find(why, " ") and why ~= "offline" then State.say("Try again in a moment!", "info", "clock") end -- a word for the code says nothing to a child
	render()
end

---------------------------------------------------------------- building
function Travel.build(root)
	local panel = Ui.panel(root, { title = "MAP", icon = "pin", color = "green", at = UDim2.new(0.5, 0, 0.5, 14), box = UDim2.new(1, -44, 1, -52), close = function() Screens.close("Travel") end })
	Ui.make("UISizeConstraint", panel.gui, { MaxSize = Vector2.new(980, 450) })
	local ground = Ui.plate(panel.body, { name = "Ground", color = Ui.shade(Ui.C.green, -0.22), studs = 0.7, stud = 28, ink = 3.5, shine = false })
	local function street(name, at, box) Ui.plate(ground, { name = name, color = "paperdark", studs = 0.5, stud = 14, round = 5, ink = false, shine = false, at = at, box = box }) end
	street("Street", { 6, EDGE + TOP + 7 }, UDim2.new(1, -12, 0, STREET - 12))

	local b = Ui.button(ground, { name = "auction", color = "royal", at = { EDGE, EDGE }, box = UDim2.new(1, -EDGE * 2, 0, TOP), z = 2, key = Enum.KeyCode.E, click = function() go("auction") end })
	parts.auction = b
	Ui.icon(b.face, "hammer", { at = UDim2.new(0, 14, 0.5, 0), pin = { 0, 0.5 }, box = { 104, 104 }, z = 4 })
	gui.word = Ui.text(b.face, { name = "Word", size = 50, align = "left", ink = 4, at = UDim2.new(0, 130, 0.5, 0), pin = { 0, 0.5 }, box = UDim2.new(1, -130 - 282, 0, 54), fit = true, z = 4 })
	local clock = Ui.plate(b.face, { name = "Clock", color = "navydark", clear = 0.2, round = 12, ink = 3, shine = false, at = UDim2.new(1, -14, 0.5, 0), pin = { 1, 0.5 }, box = { 256, 92 }, z = 4 })
	gui.when = Ui.text(clock, { name = "When", size = 25, color = "cream", at = { 6, 7 }, box = UDim2.new(1, -12, 0, 26), fit = true, z = 2 })
	gui.time = Ui.text(clock, { name = "Time", size = 50, color = "yellow", ink = 4, at = { 6, 35 }, box = UDim2.new(1, -12, 0, 51), fit = true, z = 2 })

	local n, y = #PLACES, EDGE + TOP + STREET
	local wide = -(EDGE * 2 + STREET * (n - 1)) / n
	for i, q in PLACES do
		local x = UDim2.new((i - 1) / n, EDGE + (i - 1) * (wide + STREET), 0, y)
		if i > 1 then street("Lane" .. i, x + UDim2.fromOffset(-STREET + 6, -10), UDim2.new(0, STREET - 12, 1, -y + 4)) end
		b = Ui.button(ground, { name = q[1], color = q[4], at = x, box = UDim2.new(1 / n, wide, 1, -y - EDGE), z = 2, key = q[5], click = function() go(q[1]) end })
		parts[q[1]] = b
		Ui.icon(b.face, q[3], { at = UDim2.fromScale(0.5, 0), pin = { 0.5, 0 }, box = UDim2.new(1, 0, 1, -62), z = 4 })
		Ui.text(b.face, { name = "Word", text = q[2], size = 30, wrap = true, at = UDim2.new(0, 4, 1, -1), pin = { 0, 1 }, box = UDim2.new(1, -8, 0, 62), z = 4 })
	end
	for _, key in { "phase", "lot" } do State.on(key, function() render() end) end
end

---------------------------------------------------------------- show it
local function clock() -- when the auction begins, or how far it is
	local phase, lot, left = State.phase, State.lot, State.left()
	gui.when.Text = WHEN[phase] or "STARTS IN"
	if phase == "Auction" then
		gui.time.Text = lot and lot.stage ~= "wait" and "ITEM " .. lot.n .. " OF " .. lot.of or "NOW!"
		return
	elseif phase == "Shop" then left = (workspace:GetAttribute("NextAuction") or State.ends or 0) - State.now() -- the same time as in the bar at the top
	elseif phase == "Results" then left += Config.DAY.SHOP + Config.DAY.BELL end -- first a new market day
	gui.time.Text = Rules.clock(left)
end
function render()
	if Screens.now ~= "Travel" then return end
	local on = stage()
	clock()
	gui.word.Text = on and "GO TO THE STAGE" or "AUCTION"
	for name, b in parts do b:set({ on = busy ~= name }) end
	parts.auction:set({ color = on and "gold" or "royal", glow = on and busy == nil })
end

function Travel.open()
	since = os.clock() -- busy stays: a wish that is still on its way must not be sent twice
	render()
	Ui.choose(stage() and parts.auction or parts.shop)
	if gui.ticks then return end
	gui.ticks = true
	task.spawn(function()
		while Screens.now == "Travel" do clock(); task.wait(0.2) end
		gui.ticks = nil
	end)
end

return Travel
