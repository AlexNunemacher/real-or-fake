--[[
	REAL OR FAKE - the end of the first lesson: his shop is open. Three lines say what happens now, soon and always, and one button starts it.
	It comes by itself with the message `open`, but never over something else: it waits for its turn (Line). Once it is there only a button or the cross closes it.
	Then the server hears it (wish tut, open). Whoever leaves the game before that sees it again on his next visit, then without the gift and the party.

	Screens.open("Open", { gift = 100 or nil, party = bool })      gift = the coins that he has just got, party = he has done the whole lesson
	OpenScreen.start()           waits for the message
	OpenScreen.parts             main (OPEN MY SHOP! or GO TO THE AUCTION!), shop (MY SHOP: only while the auction can be reached)
	OpenScreen.others() -> bool  is somebody else here? Then the clock of the market does not wait for his first two customers
]]
local Players = game:GetService("Players")
local Game = game:GetService("ReplicatedStorage"):WaitForChild("Game")
local Rules = require(Game:WaitForChild("Rules"))
local Ui, State, Screens, Line = require(script.Parent.Ui), require(script.Parent.State), require(script.Parent.Screens), require(script.Parent.Line)
local Hud, Toasts = require(script.Parent.Hud), require(script.Parent.Toasts)
local Open = { name = "Open", mode = false, parts = {} }
local parts = Open.parts
local EARLY = 0.6 -- seconds: it opens by itself. A tap that was meant for something else must not press a button in it
local HIGH, STEP = 72, 80 -- one line, and from one to the next
local MAIN, SHOP, GAP, BUTTON, DOWN = 400, 214, 14, 80, 264 -- the two buttons: how wide, how high, and where they begin
local COINS, PAPERS = 10, 30 -- so many coins fly, so many pieces of confetti fall
local COLORS = { "yellow", "pink", "blue", "purple", "orange", "teal" } -- not green and red: they mean REAL and FAKE
local LINES = { -- word, its colour, picture, sentence
	{ "NOW", "teal", "hand", "Serve your customers!" },
	{ "SOON", "royal", "hammer", "First 2 customers. Then the auction!" },
	{ "ALWAYS", "blue", "shop", "Your shop sells while you are away!" },
}
local gui = {}
local run, since, busy = 0, 0, false -- run counts how often it was opened. since = when it was opened, or got another button. busy = he is on his way to the stage
local stage -- true: the big button leads to the auction
local rnd = Random.new()
local render

function Open.others() return #Players:GetPlayers() > 1 end

---------------------------------------------------------------- what the player wants
local function early() return os.clock() - since < EARLY end
local function home()
	if early() then return end
	Screens.close("Open")
	if Hud.far() then State.ask("go", { to = "shop" }) end
end
local function press()
	if busy or early() then return end
	if not stage then home() return end
	local mine = run
	busy = true
	render()
	local ok = Hud.stand()
	if run ~= mine then return end
	busy = false
	if ok then Screens.close("Open") else render() end -- it was too late: the button does something else now
end

---------------------------------------------------------------- building
function Open.build(root)
	local panel = Ui.panel(root, { title = "", icon = "shop", color = "yellow", at = UDim2.new(0.5, 0, 0.5, 12), box = { 660, 416 }, close = function() if not early() then Screens.close("Open") end end })
	gui.root, gui.title = root, panel.title
	gui.gift = Ui.plate(panel.head, { name = "Gift", color = "cream", round = 10, studs = 0.3, at = UDim2.new(1, -64, 0, 8), pin = { 1, 0 }, box = { 96, 38 }, z = 4 })
	gui.coins = Ui.text(gui.gift, { size = 25, color = "ink", ink = false, fit = true, at = { 4, 0 }, box = UDim2.new(1, -8, 1, 0), z = 2 })
	for i, q in LINES do
		local f = Ui.plate(panel.body, { name = "Line" .. i, color = "navylight", studs = 0.3, at = { 0, (i - 1) * STEP }, box = UDim2.new(1, 0, 0, HIGH) })
		Ui.icon(f, q[3], { at = UDim2.new(0, 8, 0.5, 0), pin = { 0, 0.5 }, box = { 60, 60 }, z = 2 })
		local word = Ui.plate(f, { name = "When", color = q[2], round = 10, studs = 0.5, at = UDim2.new(0, 74, 0.5, 0), pin = { 0, 0.5 }, box = { 118, 34 }, z = 2 })
		Ui.text(word, { text = q[1], size = 21, z = 2 })
		gui[i] = Ui.text(f, { name = "What", text = q[4], size = 24, wrap = true, line = 0.95, align = "left", at = { 204, 4 }, box = UDim2.new(1, -212, 1, -8), z = 2 })
	end
	parts.main = Ui.button(panel.body, { name = "Main", text = "OPEN MY SHOP!", icon = "shop", isize = 56, size = 34, color = "green", at = UDim2.new(0.5, 0, 0, DOWN), pin = { 0.5, 0 }, box = { MAIN, BUTTON }, key = Enum.KeyCode.E, click = press })
	parts.shop = Ui.button(panel.body, { name = "Home", text = "MY SHOP", icon = "shop", size = 26, color = "blue", at = UDim2.new(1, 0, 0, DOWN), pin = { 1, 0 }, box = { SHOP, BUTTON }, key = Enum.KeyCode.X, pad = Enum.KeyCode.ButtonB, click = home, hide = true })
	for _, key in { "phase", "lot" } do State.on(key, function() render() end) end
end

---------------------------------------------------------------- show it
function render()
	if Screens.now ~= "Open" then return end
	local now, left = State.stage(), Hud.left()
	if stage ~= now then stage, since = now, os.clock() end -- another button lies under his finger now
	gui[2].Text = stage and "The auction is on!" or Open.others() and left > 0 and "Auction in " .. Rules.clock(left) or LINES[2][4]
	parts.main:set({ text = stage and "GO TO THE AUCTION!" or "OPEN MY SHOP!", icon = stage and "hammer" or "shop", color = stage and "royal" or "green", on = not busy, glow = not busy })
	parts.main.gui.Position = UDim2.new(0.5, stage and -(SHOP + GAP) / 2 or 0, 0, DOWN)
	parts.shop.gui.Visible = stage
end
local function confetti() -- falls from the upper edge over everything
	for i = 1, PAPERS do
		local x, size = rnd:NextNumber(0, 1), rnd:NextNumber(12, 22)
		local paper = Ui.make("Frame", gui.root, { Name = "Confetti", BackgroundColor3 = Ui.color(COLORS[i % #COLORS + 1]), BorderSizePixel = 0, Size = UDim2.fromOffset(size, size * 0.6), Position = UDim2.new(x, 0, 0, -90), Rotation = rnd:NextNumber(0, 360), ZIndex = 8 })
		task.delay(rnd:NextNumber(0, 0.9), function()
			Ui.tween(paper, rnd:NextNumber(1.6, 2.6), { Position = UDim2.new(x, rnd:NextNumber(-70, 70), 1, 40), Rotation = paper.Rotation + rnd:NextNumber(-540, 540) }, "Sine", "In").Completed:Once(function() paper:Destroy() end)
		end)
	end
end
function Open.open(v)
	v = v or {}
	run += 1
	since, stage, busy = os.clock(), nil, false
	local mine = run
	gui.title.Text = v.party and "WELL DONE!" or "YOUR SHOP IS OPEN!"
	gui.gift.Visible = v.gift ~= nil
	render()
	Ui.choose(parts.main)
	if v.party then
		Ui.sound("fanfare")
		confetti()
	end
	if v.gift then
		gui.coins.Text = "+" .. Rules.money(v.gift)
		task.delay(EARLY, function()
			if Screens.now ~= "Open" or run ~= mine then return end
			Ui.pop(gui.gift, 1.3)
			Toasts.fly(COINS, gui.gift.AbsolutePosition + gui.gift.AbsoluteSize / 2)
		end)
	end
	task.spawn(function() -- the clock runs, and somebody can come or go
		while Screens.now == "Open" and run == mine do task.wait(0.25); render() end
	end)
end
function Open.close() State.tell("tut", { act = "open" }) end

function Open.start()
	local newest
	State.on("open", function(v)
		newest = v
		if Line.turn("window", { still = function() return newest == v end }) then Screens.open("Open", v) end
	end)
end

return Open
