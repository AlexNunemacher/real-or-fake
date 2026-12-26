--[[
	REAL OR FAKE - TONIGHT'S AUCTION: which of my items goes on the stage tonight. One tap SENDS it, a tap on the big card takes it back.
	What was on this stage already is dark and stands at the end, a tap on it says why. From the bell on the big button brings me to the stage.
	Roblox does not let everybody trade with others. Who may not sees no items here: he watches the show and says REAL or FAKE.

	TonightScreen.parts      stage: for tests      TonightScreen.pile.cards[uid].gui      the card of an item
]]
local Game = game:GetService("ReplicatedStorage"):WaitForChild("Game")
local Catalog, Lines, Rules = require(Game:WaitForChild("Catalog")), require(Game:WaitForChild("Lines")), require(Game:WaitForChild("Rules"))
local Ui, State, Screens, Stock, Hud = require(script.Parent.Ui), require(script.Parent.State), require(script.Parent.Screens), require(script.Parent.StockScreen), require(script.Parent.Hud)
local Tonight = { name = "Tonight", mode = false, parts = {} }
local parts = Tonight.parts
local LEFT, GAP, BIG = 290, 14, 84 -- the big card on the left, the room between things, the height of the big button
local EARLY = 0.3 -- the press that opened this window must not press a button in it too
local gui = {}
local busy, since = nil, 0 -- busy = uid that is on its way, "back" or "stage". since = when the window was opened
local render

local function open() return State.phase == nil or State.phase == "Shop" or State.phase == "Bell" end -- only then something can be sent or taken back

local function hint(v) -- the market pays something extra only for a real thing that he bought from a customer or at a stall
	local extra = v.from == "customer" or v.from == "stall"
	if v.state == "fake" then return "Will they believe it?" end
	if v.state == "real" then return extra and "The market pays extra for it!" or "It is real. They will want it!" end
	return extra and "Real? You get extra. Fake? Fool them!" or "Real or fake? They will wonder!"
end

---------------------------------------------------------------- what the player wants
local function act(name, wish, sound) -- wish = fn() -> ok. What was pressed is dark until the answer is there
	if busy or os.clock() - since < EARLY then return false end
	busy = name
	render()
	local ok = wish()
	if ok then Ui.sound(sound); since = os.clock() end -- the cards have moved up: the second half of a double tap would choose the next one
	busy = nil
	render()
	return ok
end
local function tap(v)
	if v.ran then Ui.sound("no"); State.say(Lines.seen, "info", "hammer", true) return end
	if not open() then Ui.sound("no"); State.say("Wait for the new market day!", "info", "clock") return end
	if v.at == "auction" then act("back", function() return State.ask("send", {}) end, "shelf") -- nothing goes there tonight
	else act(v.uid, function() return State.ask("send", { uid = v.uid }) end, "send") end
end

---------------------------------------------------------------- building
function Tonight.build(root)
	local panel = Ui.panel(root, { title = "TONIGHT'S AUCTION", icon = "hammer", color = "royal", at = UDim2.new(0.5, 0, 0.5, 14), box = UDim2.new(1, -44, 1, -52), close = function() Screens.close("Tonight") end, also = Enum.KeyCode.T })
	Ui.make("UISizeConstraint", panel.gui, { MaxSize = Vector2.new(1080, 440) })
	-- left: what I send
	local mine = Ui.plate(panel.body, { name = "Mine", color = "royal", studs = 0.4, ink = 3.5, box = UDim2.new(0, LEFT, 1, 0) })
	local rays = Ui.make("ImageLabel", mine, { Name = "Rays", BackgroundTransparency = 1, Image = Ui.PICTURES.rays, ImageColor3 = Ui.C.gold, ImageTransparency = 0.5, ScaleType = Enum.ScaleType.Crop, Size = UDim2.fromScale(1, 1) })
	Ui.round(rays, 14)
	gui.title = Ui.text(mine, { size = 24, color = "yellow", at = { 10, 8 }, box = UDim2.new(1, -20, 0, 30), fit = true, z = 2 })
	gui.place = Ui.box(mine, { name = "Place", at = UDim2.new(0.5, 0, 0, 46), pin = { 0.5, 0 }, box = UDim2.new(0, 230, 1, -46 - 76), z = 2 })
	gui.none = Ui.plate(gui.place, { name = "None", color = "navydark", clear = 0.35, ink = 3, shine = false })
	gui.what = Ui.icon(gui.none, "question", { at = UDim2.fromScale(0.5, 0.5), pin = { 0.5, 0.5 }, box = UDim2.fromScale(0.75, 0.75) })
	gui.take = Ui.plate(gui.place, { name = "Take", color = "blue", studs = 0.4, round = 9, ink = 3, at = UDim2.new(0.5, 0, 1, -4), pin = { 0.5, 1 }, box = { 150, 34 }, z = 5 })
	Ui.text(gui.take, { text = "TAKE BACK", size = 21, z = 2 })
	gui.hint = Ui.text(mine, { size = 24, wrap = true, at = UDim2.new(0, 10, 1, -4), pin = { 0, 1 }, box = UDim2.new(1, -20, 0, 64), fit = true, z = 2 })
	-- right: when, what is special, and everything I could send
	local right = Ui.box(panel.body, { name = "Right", at = { LEFT + GAP, 0 }, box = UDim2.new(1, -LEFT - GAP, 1, 0) })
	local function plate(name, icon, x)
		local f = Ui.plate(right, { name = name, color = "navylight", studs = 0.3, at = UDim2.new(x, x > 0 and GAP / 2 or 0, 0, 0), box = UDim2.new(0.5, -GAP / 2, 0, 62) })
		Ui.icon(f, icon, { at = { 6, 3 }, box = { 56, 56 }, z = 2 })
		return Ui.text(f, { size = 21, color = "cream", at = { 68, 5 }, box = UDim2.new(1, -76, 0, 22), fit = true, z = 2 }), Ui.text(f, { size = 30, color = "yellow", at = { 68, 27 }, box = UDim2.new(1, -76, 0, 32), fit = true, z = 2 })
	end
	gui.clock, gui.time = plate("Clock", "clock", 0)
	gui.day, gui.special = plate("Special", "star", 0.5)
	gui.day.Text = "SPECIAL ITEM TODAY"
	gui.how = Ui.text(right, { text = "SEND one item. Everybody bids on it!", size = 25, at = { 0, 66 }, box = UDim2.new(1, 0, 0, 34), fit = true })
	gui.list = Ui.box(right, { name = "List" })
	gui.scroll = Ui.scroll(gui.list)
	Ui.pad(gui.scroll, { 8, 8, 14, 6 })
	Ui.grid(gui.scroll, { cell = { 100, 100 }, gap = 8, align = "left" }).CellSize = UDim2.new(1 / 6, -8, 0, Ui.phone and 100 or 116)
	gui.empty = Ui.text(gui.list, { name = "Empty", size = 25, line = 1.1, hide = true })
	parts.stage = Ui.button(right, { name = "Stage", text = "GO TO THE STAGE", icon = "bell", isize = 64, size = 38, color = "gold", at = UDim2.fromScale(0, 1), pin = { 0, 1 }, box = UDim2.new(1, 0, 0, BIG), z = 3, key = Enum.KeyCode.E, click = function()
		if act("stage", Hud.stand, "none") then Screens.close("Tonight") end -- the flight has its own sound (View)
	end })
	Tonight.pile = Stock.newPile(tap)
	for _, key in { "items", "phase", "lot", "extra" } do State.on(key, function() render() end) end
	workspace:GetAttributeChangedSignal("Special"):Connect(function() render() end)
end

---------------------------------------------------------------- show it
local WORDS = { Bell = "THE BELL RINGS!", Auction = "THE AUCTION IS ON!", Results = "A NEW DAY STARTS IN" }
local function clock()
	gui.clock.Text = WORDS[State.phase] or Hud.soon() and "THE BELL RINGS" or "THE BELL RINGS IN"
	local lot = State.phase == "Auction" and State.lot
	gui.time.Text = lot and (lot.stage == "wait" and "TAKE PART!" or "ITEM " .. lot.n .. " OF " .. lot.of) or Hud.soon() and "SOON!" or Rules.clock(State.left())
end
local function sort() -- the chosen one, and everything else that can go: first the fakes, nobody buys them anywhere else
	local mine, list = nil, {}
	for _, v in State.items do
		if v.at == "auction" then mine = v elseif Stock.sends(v) then table.insert(list, v) end
	end
	table.sort(list, function(a, b)
		if a.ran ~= b.ran then return b.ran == true end -- what everybody here has seen comes last
		if (a.state == "fake") ~= (b.state == "fake") then return a.state == "fake" end
		if a.worth ~= b.worth then return a.worth > b.worth end
		return a.id .. a.uid < b.id .. b.uid
	end)
	return mine, list
end

function render()
	if Screens.now ~= "Tonight" then return end
	clock()
	local mine, others = sort()
	local list = {}
	if mine then table.insert(list, { view = mine, into = gui.place, dim = busy ~= nil and busy ~= "stage" }) end
	for i, v in others do table.insert(list, { view = v, into = gui.scroll, order = i, price = true, dim = busy == v.uid or v.ran == true or not open() }) end
	if Tonight.pile:show(list) and not gui.more then
		gui.more = true
		task.delay(0, function() gui.more = nil; render() end)
	end
	gui.none.Visible, gui.take.Visible, gui.empty.Visible = mine == nil, mine ~= nil and open(), #others == 0
	local may = Stock.trades()
	gui.empty.Text = mine and "Your item is ready for the show!" or may and "You have nothing to SEND yet.\nBuy things from your customers!" or "Your calls count!\nSay REAL or FAKE at the stage."
	gui.title.Text = mine and string.upper(Catalog.items[mine.id].name) or "MY ITEM TONIGHT"
	gui.hint.Text = mine and hint(mine) or not may and "Roblox does not let you trade here." or others[1] and not others[1].ran and open() and "Tap an item\nto SEND it!" or ""
	gui.what.Image = Ui.ICONS[may and "question" or "lock"]
	local special = workspace:GetAttribute("Special")
	gui.special.Parent.Visible = special ~= nil
	if special then gui.special.Text, gui.special.TextColor3 = string.upper(special), Ui.shade(Ui.color(special), 0.35) end
	local on = State.stage()
	parts.stage.gui.Visible = on
	parts.stage:set({ on = busy ~= "stage", glow = on })
	gui.how.Visible = not on and may -- the big button needs its room
	local top = on and 66 or 98
	gui.list.Position, gui.list.Size = UDim2.fromOffset(0, top), UDim2.new(1, 0, 1, -top - (on and BIG + GAP or 0))
end

---------------------------------------------------------------- open
function Tonight.open()
	busy, since = nil, os.clock()
	render()
	local _, first = next(Tonight.pile.cards)
	Ui.choose(State.stage() and parts.stage or first or { gui = Screens.cross() }) -- nothing to SEND: a controller starts at the cross
	if gui.ticks then return end
	gui.ticks = true
	task.spawn(function()
		while Screens.now == "Tonight" do clock(); task.wait(0.2) end
		gui.ticks = nil
	end)
end

return Tonight
