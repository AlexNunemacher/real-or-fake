--[[
	REAL OR FAKE - MY ITEMS: at the top the shelf with its prices (and the show stands), below the back room.
	A tap on a card opens ItemScreen. A tap on an empty place and then on a card puts this thing there. FILL MY SHELF does it for all empty places at once.

	StockScreen.parts      fill, place1, place2 ... and place101 ... (the empty places): for tests
	StockScreen.pile       the cards. pile.cards[uid].gui is a button
	StockScreen.shelf() -> free, all, could      empty places of the shelf, all of them, and so many things FILL MY SHELF would put there now. For the windows that send him here
	StockScreen.trades() -> bool                 may he trade with other players? Roblox decides that
	StockScreen.sends(v) -> bool                 can this thing go to an auction at all? For the window of tonight's auction and the big button of a thing

	The auction window shows the same cards:
	local pile = StockScreen.newPile(fn(view))      fn: somebody tapped this card
	pile:show({ { view =, into = Frame, order = 1, price = true, dim = true }, ... })      everything that should be seen now. price: with the price of the shelf, dim: darker
	                                                Builds only what is new, changes only what is different, takes away what is not in the list.
	                                                -> true: some cards are still missing, call it again with the next picture
]]
local Game = game:GetService("ReplicatedStorage"):WaitForChild("Game")
local Catalog, Config, Rules = require(Game:WaitForChild("Catalog")), require(Game:WaitForChild("Config")), require(Game:WaitForChild("Rules"))
local Ui, State, Screens = require(script.Parent.Ui), require(script.Parent.State), require(script.Parent.Screens)
local Stock = { name = "Stock", mode = false, parts = {} }
local parts = Stock.parts
local AT_ONCE = 2 -- so many new cards per picture: 24 of them in one moment would stop a weak phone
local EARLY = 0.3 -- the press that opened this window must not press a button in it too
local LEFT = 222 -- the column with FILL MY SHELF
local SIDE = 10 -- so many places fit side by side, also on a phone. The shelves of a bigger shop get two rows
local gui = { places = {}, free = {} } -- free = the empty places of the back room
local picked, busy, since = nil, nil, 0 -- picked = the empty place that waits for a thing. busy = uid that is on its way, or "fill". since = when the window was opened

---------------------------------------------------------------- one thing as a card. The frame has the colour of its level
local function sign(v) -- what is known about it: word, colour, icon
	if v.at == "auction" then return "", "royal", "hammer" end
	if v.trophy then return (v.fooled or 0) > 0 and tostring(v.fooled) or "", "navy", "trophy" end
	if v.state == "fake" then return "FAKE", "fake" end
	if v.state == "real" then return "REAL", "real" end
	if v.state == "odd" then return "x" .. Config.ODD.times, "gold" end
	if v.sticker == "REAL" or v.sticker == "FAKE" then return v.sticker .. "?", "paper" end -- only my own guess
	return nil
end
local function drawSign(card, word, color, icon)
	local paper = color == "paper"
	local f = Ui.plate(card, { name = "Sign", color = color, round = 8, ink = 3, at = { -6, -6 }, box = { (icon and 34 or 14) + #word * 15, 32 }, z = 6 })
	if icon then Ui.icon(f, icon, { at = { 1, -1 }, box = { 34, 34 }, z = 2 }) else f.Rotation = -6 end
	Ui.text(f, { text = word, size = 21, color = paper and "ink" or "white", ink = not paper and 3, at = { icon and 32 or 0, 0 }, box = UDim2.new(1, icon and -34 or 0, 1, 0), z = 2 })
	return f
end

local function newCard(q, click)
	local c = { view = q.view }
	local b = Ui.button(q.into, { name = "Card", color = Catalog.items[q.view.id].level, at = UDim2.fromScale(0.5, 0.5), pin = { 0.5, 0.5 }, box = UDim2.fromScale(1, 1), click = function() click(c.view) end })
	c.gui = b.gui
	local paper = Ui.plate(b.face, { name = "Paper", color = "cream", round = 9, ink = false, shine = false, at = { 6, 6 }, box = UDim2.new(1, -12, 1, -12), z = 2 })
	local thumb = Ui.thumb(paper, q.view.id, { pin = { 0.5, 0.5 } }).gui
	Ui.make("UIAspectRatioConstraint", thumb, {}) -- a square: in a high card a car would lose its front and its back
	local tag = Ui.plate(b.gui, { name = "Price", color = "yellow", round = 8, ink = 3, at = UDim2.new(0.5, 0, 1, 2), pin = { 0.5, 1 }, box = UDim2.new(1, -2, 0, 30), z = 4 })
	local price = Ui.text(tag, { size = 22, color = "ink", ink = false, at = { 1, 0 }, box = UDim2.new(1, -2, 1, 0), fit = true })
	local dark = Ui.plate(b.gui, { name = "Dark", color = "navydark", clear = 0.4, round = 14, ink = false, shine = false, z = 5 })
	local known, plate
	function c:set(new)
		local v = new.view
		c.view = v
		if c.gui.Parent ~= new.into then c.gui.Parent = new.into; Ui.pop(c.gui) end
		c.gui.LayoutOrder = new.order or 0
		dark.Visible = new.dim == true
		tag.Visible = new.price == true and v.price ~= nil
		price.Text = tag.Visible and Rules.short(v.price) or ""
		thumb.Position, thumb.Size = UDim2.new(0.5, 0, 0.5, tag.Visible and -10 or 0), UDim2.new(1, 0, 1, tag.Visible and -20 or 0)
		local word, color, icon = sign(v)
		local is = word and word .. color
		if is == known then return end
		known = is
		if plate then plate:Destroy() end
		plate = word and drawSign(c.gui, word, color, icon) or nil
	end
	return c
end

function Stock.newPile(click)
	local pile = { cards = {} }
	local cards = pile.cards
	function pile:show(list)
		local keep, new, missing = {}, 0, false
		for _, q in list do
			local uid = q.view.uid
			keep[uid] = true
			if not cards[uid] and new < AT_ONCE then cards[uid] = newCard(q, click); new += 1 end
			if cards[uid] then cards[uid]:set(q) else missing = true end
		end
		for uid, c in cards do if not keep[uid] then c.gui:Destroy(); cards[uid] = nil end end
		return missing
	end
	return pile
end

---------------------------------------------------------------- what stands where
local function shop() return Config.SHOP[State.me.shop or 1] end
local function normal(v) return Rules.round(v.worth * Config.PRICE.choices[2]) end
local function sort() -- [slot] = view, and what lies in the back room, the most valuable first
	local on, back = {}, {}
	for _, v in State.items do
		if type(v.at) == "number" then on[v.at] = v else table.insert(back, v) end -- what waits for the auction still needs its place
	end
	table.sort(back, function(a, b)
		if a.worth ~= b.worth then return a.worth > b.worth end
		return a.id .. a.uid < b.id .. b.uid
	end)
	return on, back
end
local function why(v, slot) -- why it cannot go there, nil = it can. A stand takes everything, a shelf only what may be sold
	if v.at == "auction" then return "It waits for the auction." end
	if v.at ~= "back" then return "This one has a place already." end
	if slot > Config.STAND then return nil end
	if v.trophy then return "A trophy goes on a show stand!" end
	if v.state == "fake" then return "A fake can't go on your shelf!" end
	return nil
end
local function plan() -- what FILL MY SHELF would do
	local on, back = sort()
	local out, slot = {}, 1
	for _, v in back do
		while on[slot] do slot += 1 end
		if slot > shop().slots then break end
		if not why(v, slot) and v.sticker ~= "FAKE" then -- he thinks it is a fake himself: an angry buyer would cost him his good name
			table.insert(out, { uid = v.uid, slot = slot, price = normal(v) })
			slot += 1
		end
	end
	return out
end

function Stock.shelf()
	local on, all, free = sort(), shop().slots, 0
	for slot = 1, all do if not on[slot] then free += 1 end end
	return free, all, #plan()
end
function Stock.trades() return not (State.me.extra and State.me.extra.trades == false) end
function Stock.sends(v) -- true also for what this stage has seen already: he sees it dark, and a tap says why. Whether it may go tonight says Rules.sendable
	local q = table.clone(v)
	q.ran = nil
	return Stock.trades() and Rules.sendable(q)
end

---------------------------------------------------------------- what the player wants
local render
local function ready() return not busy and os.clock() - since > EARLY end
local function fill()
	if not ready() then return end
	busy, picked = "fill", nil
	render()
	for _, q in plan() do
		if not State.ask("shelve", q) then break end
		Ui.sound("shelf")
	end
	busy = nil
	render()
end
local function tapPlace(slot)
	if not ready() then return end
	local any = false
	for _, v in State.items do any = any or not why(v, slot) end
	if not any then State.say("You have nothing for this place.", "info", "box") return end
	picked = picked ~= slot and slot or nil
	render()
end
local function tapCard(v)
	if not ready() then return end
	if not picked then Screens.open("Item", { uid = v.uid, back = "Stock" }) return end
	local no = why(v, picked)
	if no then Ui.sound("no"); State.say(no, "info", "box") return end
	local slot = picked
	busy, picked = v.uid, nil
	render()
	if State.ask("shelve", { uid = v.uid, slot = slot, price = slot < Config.STAND and normal(v) or nil }) then Ui.sound("shelf") end
	busy = nil
	render()
end

---------------------------------------------------------------- building
local function buildShelf() -- the places of my shop. Again when it was built bigger
	local info = shop()
	local rows = math.ceil((info.slots + info.stands) / SIDE)
	local tight = rows > 1 and Ui.phone -- two rows on a phone: the back room gets what is left, that is one row and a half
	local tall = tight and 76 or rows > 1 and 104 or Ui.phone and 100 or 116
	local high = rows * (tall + 8) + 44 -- of the shelf with its board
	local wide, side = math.ceil(info.slots / rows), math.ceil(info.stands / rows) -- columns
	local all = wide + side
	Ui.clear(gui.shelf)
	gui.places = {}
	local function places(name, text, color, count, columns, first, x) -- so many places side by side, row under row, and the board under them
		local box = Ui.box(gui.shelf, { name = name, at = UDim2.new(x, x > 0 and 10 or 0, 0, 0), box = UDim2.new(columns / all, columns < all and -10 or 0, 1, 0) })
		for i = 1, count do
			local slot, column, row = first + i, (i - 1) % columns, (i - 1) // columns
			local f = Ui.box(box, { name = "Place" .. slot, at = UDim2.new((column + 0.5) / columns, 0, 0, row * (tall + 8)), pin = { 0.5, 0 }, box = UDim2.new(1 / columns, -8, 0, tall), z = 2 })
			Ui.make("UISizeConstraint", f, { MaxSize = Vector2.new(tall * 1.5, tall) })
			parts["place" .. slot] = Ui.button(f, { name = "Plus", text = "+", size = 52, color = "navylight", box = UDim2.fromScale(1, 1), click = function() tapPlace(slot) end })
			gui.places[slot] = f
		end
		local board = Ui.plate(box, { name = "Board", color = color, studs = 0.6, stud = 18, round = 8, ink = 3, at = { 0, high - 48 }, box = UDim2.new(1, 0, 0, 30) })
		Ui.text(board, { text = text, size = 21, z = 2 })
	end
	places("Shelf", "MY SHELF", "brown", info.slots, wide, 0, 0)
	if info.stands > 0 then places("Stands", "SHOW STANDS", "teal", info.stands, side, Config.STAND, wide / all) end
	gui.low.Position, gui.low.Size = UDim2.fromOffset(0, high), UDim2.new(1, 0, 1, -high)
	local y = tight and 65 or 70 -- under the plate BACK ROOM
	parts.fill.gui.Position, parts.fill.gui.Size, gui.hint.Position = UDim2.fromOffset(0, y), UDim2.new(0, LEFT - 8, 1, -y), UDim2.fromOffset(0, y)
	gui.grid.CellSize = UDim2.new(1 / 8, -8, 0, tall)
	gui.most.MaxSize = Vector2.new(1120, math.max(420, 82 + high + math.ceil(info.back / 8) * (tall + 8))) -- as high as the rows of the back room need
	for _, f in gui.free do f:Destroy() end
	gui.free = {}
	for i = 1, info.back do gui.free[i] = Ui.plate(gui.scroll, { name = "Free", color = "navydark", clear = 0.5, round = 14, ink = 2, shine = false, order = 1000 + i }) end
end

function Stock.build(root)
	local panel = Ui.panel(root, { title = "MY ITEMS", icon = "box", color = "orange", at = UDim2.new(0.5, 0, 0.5, 14), box = UDim2.new(1, -44, 1, -52), close = function() Screens.close("Stock") end, also = Enum.KeyCode.Q })
	gui.most = Ui.make("UISizeConstraint", panel.gui, {})
	gui.shelf = Ui.box(panel.body, { name = "Top", at = { 0, 6 } })
	local low = Ui.box(panel.body, { name = "BackRoom" })
	gui.low = low
	local info = Ui.plate(low, { name = "Info", color = "navylight", studs = 0.3, box = { LEFT - 8, 60 } })
	Ui.icon(info, "box", { at = { 4, 3 }, box = { 54, 54 }, z = 2 })
	Ui.text(info, { text = "BACK ROOM", size = 21, at = { 60, 5 }, box = UDim2.new(1, -66, 0, 24), fit = true, z = 2 })
	gui.count = Ui.text(info, { size = 26, at = { 60, 28 }, box = UDim2.new(1, -66, 0, 28), fit = true, z = 2 })
	parts.fill = Ui.button(low, { name = "Fill", text = "FILL MY SHELF", icon = "tag", isize = 58, size = 32, wrap = true, color = "green", at = { 0, 70 }, box = UDim2.new(0, LEFT - 8, 1, -70), key = Enum.KeyCode.E, click = fill })
	Ui.make("UISizeConstraint", parts.fill.gui, { MaxSize = Vector2.new(LEFT, 130) })
	gui.hint = Ui.text(low, { name = "Hint", size = 24, wrap = true, at = { 0, 70 }, box = UDim2.new(0, LEFT - 8, 0, 90), hide = true })
	local scroll = Ui.scroll(low, { at = { LEFT, -8 }, box = UDim2.new(1, -LEFT, 1, 8) }) -- the signs of the cards stick out
	Ui.pad(scroll, { 10, 8, 14, 6 })
	gui.scroll = scroll
	gui.grid = Ui.grid(scroll, { cell = { 100, 100 }, gap = 8, align = "left" })
	Stock.pile = Stock.newPile(tapCard)
	State.on("items", function() render() end)
	State.on("shop", function() render() end)
	Ui.resized(function() render() end)
end

---------------------------------------------------------------- show it
local function count(back)
	local most = shop().back
	gui.count.Text = #back .. " / " .. most .. (#back >= most and " FULL!" or "")
	gui.count.TextColor3 = Ui.color(#back >= most and "orange" or "yellow")
	for i, f in gui.free do f.Visible = i > #back end
end
local function help(back) -- the big button, or a word at the same place
	local free, _, could = Stock.shelf()
	local can = busy == "fill" or not picked and could > 0
	parts.fill.gui.Visible, gui.hint.Visible = can, not can
	parts.fill:set({ on = not busy })
	gui.hint.Text = picked and "Tap a thing.\nIt goes there!" or free == 0 and "Full! It sells\nday and night." or #back == 0 and "Buy things from your customers!" or "Tap a thing to see more."
	gui.hint.TextColor3 = Ui.color(picked and "yellow" or "cream")
end

function render()
	if Screens.now ~= "Stock" then return end
	local is = tostring(State.me.shop) .. tostring(Ui.phone)
	if gui.built ~= is then gui.built = is; Stock.pile:show({}); buildShelf() end
	local on, back = sort()
	if picked and on[picked] then picked = nil end
	local list = {}
	for slot, f in gui.places do
		local v, plus = on[slot], parts["place" .. slot]
		if v then table.insert(list, { view = v, into = f, price = true, dim = picked ~= nil }) end
		plus.gui.Visible = v == nil
		plus:set({ glow = picked == slot, color = picked == slot and "yellow" or "navylight" })
	end
	for i, v in back do
		table.insert(list, { view = v, into = gui.scroll, order = i, dim = v.at == "auction" or busy == v.uid or picked ~= nil and why(v, picked) ~= nil })
	end
	if Stock.pile:show(list) and not gui.more then
		gui.more = true
		task.delay(0, function() gui.more = nil; render() end)
	end
	count(back)
	help(back)
end

function Stock.open()
	picked, busy, since = nil, nil, os.clock()
	render()
	local _, first = next(Stock.pile.cards)
	Ui.choose(parts.fill.gui.Visible and parts.fill or first or parts.place1)
end
function Stock.close() picked = nil end

return Stock
