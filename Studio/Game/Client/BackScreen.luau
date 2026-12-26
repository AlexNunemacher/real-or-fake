--[[
	REAL OR FAKE - WELCOME BACK: what was sold while he was away, and what he can do now. It comes by itself with the message `away`, but never over something else: it waits for its turn (Line).
	Nobody is blamed here. A fake that came back has cost him nothing, and an empty shelf is only a hint what to do next.

	Screens.open("Back", { coins, sold = { { id, price, new } }, back = { id }, empty })      new = this sale has put it into his Guidebook, empty = free places on his shelf. Every part can be missing
	BackScreen.start()           waits for the message
	BackScreen.parts             main (GO TO THE AUCTION!, FILL MY SHELF or NICE!), shop
]]
local Game = game:GetService("ReplicatedStorage"):WaitForChild("Game")
local Catalog, Config, Rules = require(Game:WaitForChild("Catalog")), require(Game:WaitForChild("Config")), require(Game:WaitForChild("Rules"))
local Ui, State, Screens, Line = require(script.Parent.Ui), require(script.Parent.State), require(script.Parent.Screens), require(script.Parent.Line)
local Stock, Hud = require(script.Parent.StockScreen), require(script.Parent.Hud)
local Back = { name = "Back", mode = false, parts = {} }
local parts = Back.parts
local MOST = Config.AWAY.show -- so many things can be seen. One more place says how many are missing
local EARLY = 0.6 -- seconds: it opens by itself. A tap that was meant for something else must not press a button in it
local FIRST, NEXT = 0.2, 0.08 -- seconds until the first thing comes, and from one to the next
local AT_ONCE = 2 -- so many new 3D pictures in one frame: more would stop a weak phone
local SIDE, WIDE, HIGH, GAP = 5, 110, 99, 9 -- the things lie in two rows of five ...
local BIG = 189 -- ... and up to five in one row, then they are bigger: at most so wide
local LEFT = SIDE * WIDE + (SIDE - 1) * GAP -- as wide as a row
local TOP, BUTTON, ROOM = 52, 76, 14 -- the line with the sum, the big button, the room around it
local MAIN, SHOP = 420, 240 -- how wide the two buttons are
local WAYS = { -- what the big button does: words, picture, colour
	stage = { "GO TO THE AUCTION!", "hammer", "royal" },
	fill = { "FILL MY SHELF", "tag", "green" },
	close = { "NICE!", false, "green" },
}
local gui = {}
local run, since, busy = 0, 0, false -- run counts how often it was opened or closed, so an old show stops. since = when it was opened, or got another button. busy = he is on his way to the stage
local now -- the way of the big button
local render

---------------------------------------------------------------- what the player wants
local function early() return os.clock() - since < EARLY end
local function close() if not early() then Screens.close("Back") end end
local function press()
	if busy or early() then return end
	if now == "fill" then Screens.open("Stock") return end
	if now == "close" then Screens.close("Back") return end
	local mine = run
	busy = true
	render()
	local ok = Hud.stand()
	if run ~= mine then return end
	busy = false
	if ok then Screens.close("Back") else render() end -- it was too late: the button does something else now
end
local function home()
	if early() then return end
	Screens.close("Back")
	if Hud.far() then State.ask("go", { to = "shop" }) end
end

---------------------------------------------------------------- building
function Back.build(root)
	local panel = Ui.panel(root, { title = "WELCOME BACK!", icon = "shop", color = "blue", at = UDim2.new(0.5, 0, 0.5, 14), box = UDim2.new(1, -44, 1, -52), close = close })
	Ui.make("UISizeConstraint", panel.gui, { MaxSize = Vector2.new(980, 440) })
	local top = Ui.box(panel.body, { name = "Top", box = UDim2.new(1, 0, 1, -BUTTON - ROOM) })
	-- what was sold
	gui.sold = Ui.box(top, { name = "Sold", box = { LEFT, TOP + HIGH * 2 + GAP } })
	Ui.text(gui.sold, { text = "SOLD WHILE YOU WERE AWAY", align = "left", box = { 366, TOP - 8 } })
	gui.sum = Ui.text(gui.sold, { name = "Sum", size = 36, color = "yellow", align = "right", at = UDim2.fromScale(1, 0), pin = { 1, 0 }, box = { 214, TOP - 8 }, fit = true })
	gui.things = Ui.box(gui.sold, { name = "Things", at = UDim2.new(0.5, 0, 0, TOP), pin = { 0.5, 0 }, box = UDim2.new(1, 8, 1, -TOP) }) -- a little wider than five of them: a rounded pixel must not push the last one into the next row
	gui.grid = Ui.grid(gui.things, { cell = { WIDE, HIGH }, gap = GAP })
	gui.grid.FillDirectionMaxCells, gui.grid.VerticalAlignment = SIDE, Enum.VerticalAlignment.Center
	-- what came back
	gui.fakes = Ui.paper(top, { name = "Fakes" })
	gui.stamp = Ui.stamp(gui.fakes, "FAKE", { at = UDim2.fromScale(0.5, 0.36), pin = { 0.5, 0.5 }, box = { 230, 100 }, size = 62, z = 2 })
	gui.many = Ui.text(gui.fakes, { size = 28, color = "ink", ink = false, wrap = true, at = UDim2.new(0, 12, 0.62, 0), box = UDim2.new(1, -24, 0.34, 0), z = 3 })
	-- nothing at all
	gui.none = Ui.box(top, { name = "None" })
	Ui.icon(gui.none, "shop", { at = UDim2.fromScale(0.5, 0.33), pin = { 0.5, 0.5 }, box = { 170, 170 } })
	gui.why = Ui.text(gui.none, { size = 34, font = "sign", ink = 5, at = UDim2.fromScale(0, 0.67), box = UDim2.fromScale(1, 0.33), fit = true })
	parts.main = Ui.button(panel.body, { name = "Main", icon = "tag", size = 36, at = UDim2.fromScale(0.5, 1), pin = { 0.5, 1 }, box = { MAIN, BUTTON }, key = Enum.KeyCode.E, click = press })
	parts.shop = Ui.button(panel.body, { name = "Home", text = "MY SHOP", icon = "shop", size = 30, color = "blue", at = UDim2.new(0.5, (MAIN + ROOM) / 2, 1, 0), pin = { 0.5, 1 }, box = { SHOP, BUTTON }, key = Enum.KeyCode.H, click = home, hide = true })
	for _, key in { "phase", "lot", "items", "shop" } do State.on(key, function() render() end) end
end

local function fill(place, q) -- one thing: its picture, what somebody has paid for it, and NEW when it is new in his Guidebook
	if q.more then
		local f = Ui.plate(place, { name = "More", color = "navylight", studs = 0.35 })
		Ui.text(f, { text = "+" .. q.more .. "\nmore", size = 28, z = 2 })
		Ui.pop(f, 0.6)
		return
	end
	local item, k = Catalog.items[q.id], gui.grid.CellSize.X.Offset > WIDE and 1.35 or 1
	local f = Ui.plate(place, { name = "Thing", color = item and item.level or "Common", studs = 0.5 })
	local paper = Ui.plate(f, { name = "Paper", color = "cream", round = 9, ink = false, shine = false, at = { 6, 6 }, box = UDim2.new(1, -12, 1, -12), z = 2 })
	local thumb = Ui.thumb(paper, q.id, { at = UDim2.fromScale(0.5, 0), pin = { 0.5, 0 }, box = UDim2.new(1, 0, 1, 8 - 30 * k) }).gui
	Ui.make("UIAspectRatioConstraint", thumb, {}) -- a square: in a high place a car would lose its front and its back
	local tag = Ui.plate(f, { name = "Price", color = "yellow", round = 8, ink = 3, at = UDim2.new(0.5, 0, 1, 2), pin = { 0.5, 1 }, box = UDim2.new(1, -2, 0, 30 * k), z = 4 })
	Ui.text(tag, { text = Rules.money(q.price or 0), size = 22 * k, color = "ink", ink = false, at = { 1, 0 }, box = UDim2.new(1, -2, 1, 0), fit = true })
	if q.new then
		local new = Ui.plate(f, { name = "New", color = "teal", round = 8, ink = 3, at = { -6, -6 }, box = { 64, 30 }, z = 5 })
		new.Rotation = -6
		Ui.text(new, { text = "NEW", z = 2 })
	end
	Ui.pop(f, 0.6)
end

---------------------------------------------------------------- show it
local function show(list, coins, back) -- one after the other, and the sum grows. At the end the stamp comes down for what came back
	local mine, from, n, places = run, os.clock() + FIRST, 0, {}
	if #list > 0 then Ui.count(gui.sum, 0, coins, Rules.money, FIRST + #list * NEXT) end
	for i = 1, #list do places[i] = Ui.box(gui.things, { name = "Place" .. i, order = i }) end
	while n < #list do
		for _ = 1, AT_ONCE do
			if n < #list and os.clock() - from >= n * NEXT then
				n += 1
				fill(places[n], list[n])
				Ui.sound("pop")
			end
		end
		task.wait()
		if run ~= mine then return end
	end
	if #list > 0 then Ui.sound("coins") end
	if back == 0 then return end
	task.wait(FIRST)
	if run ~= mine then return end
	gui.stamp.Visible = true
	Ui.pop(gui.stamp, 1.8)
	Ui.sound("stamp", { volume = 0.6, shake = false })
end
local function most(sold) -- what can be seen: first what is new in his Guidebook, then the most precious. The rest is a number
	local list = table.clone(sold)
	table.sort(list, function(a, b)
		if (a.new == true) ~= (b.new == true) then return a.new == true end
		return (a.price or 0) > (b.price or 0)
	end)
	local more = #list - MOST
	if more > 0 then
		for i = #list, MOST + 1, -1 do list[i] = nil end
		list[MOST + 1] = { more = more }
	end
	return list
end

function render()
	if Screens.now ~= "Back" then return end
	local _, _, could = Stock.shelf()
	local new = State.stage() and "stage" or could > 0 and "fill" or "close"
	if new ~= now then now, since = new, os.clock() end -- another button lies under his finger now
	local q, stage = WAYS[now], now == "stage"
	parts.main:set({ text = now == "close" and not gui.sold.Visible and "OK" or q[1], icon = q[2], color = q[3], on = not busy, glow = stage })
	parts.main.gui.Position = UDim2.new(0.5, stage and -(SHOP + ROOM) / 2 or 0, 1, 0)
	parts.shop.gui.Visible = stage
end

function Back.open(v)
	v = v or {}
	run += 1
	since, now, busy = os.clock(), nil, false
	local list, back = most(v.sold or {}), #(v.back or {})
	local n = #list
	gui.sold.Visible, gui.fakes.Visible, gui.none.Visible, gui.stamp.Visible = n > 0, back > 0, n == 0 and back == 0, false
	-- beside what was sold the fakes get the right side. Alone each of them stands in the middle
	local both = n > 0 and back > 0
	gui.sold.AnchorPoint, gui.sold.Position = Vector2.new(both and 0 or 0.5, 0), UDim2.fromScale(both and 0 or 0.5, 0)
	gui.fakes.AnchorPoint, gui.fakes.Position = Vector2.new(both and 0 or 0.5, 0), UDim2.new(both and 0 or 0.5, both and LEFT + 18 or 0, 0, 0)
	gui.fakes.Size = both and UDim2.new(1, -LEFT - 18, 1, 0) or UDim2.new(0, MAIN, 1, 0)
	gui.many.Text = back .. (back == 1 and " fake" or " fakes") .. "\ncame back!"
	Ui.clear(gui.things)
	if n > 0 then
		local wide = math.min((LEFT - (n - 1) * GAP) // n, BIG)
		gui.grid.CellSize = n > SIDE and UDim2.fromOffset(WIDE, HIGH) or UDim2.fromOffset(wide, math.min(wide + 22, HIGH * 2 + GAP))
	end
	local free, all = Stock.shelf()
	gui.why.Text = (v.empty or free) >= all and "Empty shelf!\nThings there sell while you sleep." or "Nobody bought today.\nTry lower prices!"
	render()
	Ui.choose(parts.main)
	task.spawn(show, list, v.coins or 0, back)
end
function Back.close()
	run += 1
	Ui.clear(gui.things) -- all of the 3D pictures
end

function Back.start()
	local newest
	State.on("away", function(v)
		newest = v
		if Line.turn("window", { still = function() return newest == v end }) then Screens.open("Back", v) end
		State.due = nil
	end)
end

return Back
