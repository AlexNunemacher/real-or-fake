--[[
	REAL OR FAKE - one of my items: what it is worth, what is proven about it, and everything I can do with it.

	Screens.open("Item", { uid = "k3f9x2ab71", look = true, back = "Stock" })      look: go straight to LookScreen      back: the window that opens again when this one closes
	The window closes by itself when the item is gone (sold).
	ItemScreen.parts      the buttons: fast, normal, slow, less, more, look, send, back, show, bigger, real, fake, trash, keep, away: for the arrow of the tutorial
]]
local Game = game:GetService("ReplicatedStorage"):WaitForChild("Game")
local Catalog, Config, Rules = require(Game:WaitForChild("Catalog")), require(Game:WaitForChild("Config")), require(Game:WaitForChild("Rules"))
local Lines = require(Game:WaitForChild("Lines"))
local Ui, State, Screens = require(script.Parent.Ui), require(script.Parent.State), require(script.Parent.Screens)
local Item = { name = "Item", mode = false, parts = {} }
local parts = Item.parts
local LEFT, TOP, LOW, GAP = 280, 112, 76, 12 -- the picture, the paper with the facts, the buttons at the bottom, the room between them
local REST = 0.5 -- a new price goes to the server when nobody has touched + and - for so long
local EARLY = 0.3 -- the press that opened this window must not press a button in it too
local gui = {}
local uid, back, busy, wanted = nil, nil, nil, nil -- busy = name of the pressed button until the answer is there. wanted = my new price that the server does not know yet
local run, taps, since = 0, 0, 0 -- run counts how often the window was opened: an answer from before means nothing any more. since = when that was
local render

local SALES = { -- the same words, colours and pictures for the three prices and for the price I made myself
	{ name = "fast", word = "FAST SALE", now = "SELLS FAST", color = "green", icon = "bolt" },
	{ name = "normal", word = "NORMAL SALE", now = "FAIR PRICE", color = "blue", icon = "tag" },
	{ name = "slow", word = "SLOW SALE", now = "SELLS SLOWLY", color = "orange", icon = "snail" },
}
local WEAR = { scratched = "Scratched", dirty = "Dirty" }
local WARN = { open = "It may be real! ", real = "It is REAL! ", odd = "It is worth a fortune! " } -- before somebody throws it away

---------------------------------------------------------------- numbers
local function sale(v, i) return Rules.round(v.worth * Config.PRICE.choices[i]) end
local function limits(v) -- lowest and highest price. Rounding must not leave what the server allows
	local least, most = v.worth * Config.PRICE.least, v.worth * Config.PRICE.most
	local a, b = Rules.round(least), Rules.round(most)
	return a < least and a + Rules.step(a) or a, b > most and b - Rules.step(b) or b
end
local function speed(v, price) -- which of the three it is, and the words for it
	local c, k = Config.PRICE.choices, price / v.worth
	local s = SALES[k < (c[1] + c[2]) / 2 and 1 or k <= (c[2] + c[3]) / 2 and 2 or 3]
	local few = (State.me.shop or 1) >= Config.SHOPPERS.patient and Config.SHOPPERS.wanted[Catalog.items[v.id].level] < 0.2 -- even for a good price it has to wait for somebody who can pay for it
	return s, few and s.name ~= "slow" and "RICH BUYERS ONLY" or s.now
end
local function scrap(v) return Rules.round(Rules.price(v.id) * Config.FAKE_WORTH) end
local function free(first, count) -- the first empty place
	for slot = first, first + count - 1 do
		local empty = true
		for _, v in State.items do if v.at == slot then empty = false end end
		if empty then return slot end
	end
	return nil
end
local function shop() return Config.SHOP[State.me.shop or 1] end

---------------------------------------------------------------- what the player wants
local function leave()
	local to = back
	Screens.close("Item")
	if to then Screens.open(to) end
end
local function push() -- my new price goes to the server
	local mine, price = uid, wanted
	if not price or not State.items[mine] then return end
	State.ask("price", { uid = mine, price = price })
	if uid == mine and wanted == price then wanted = nil; render() end
end
local function step(by)
	if os.clock() - since < EARLY then return end
	local v = State.items[uid]
	if not v then return end -- just sold. The window is still closing
	local least, most = limits(v)
	local old = wanted or v.price
	local new = math.clamp(Rules.round(old + by * Rules.step(old)), least, most)
	if new == old then Ui.sound("no"); Ui.shake(gui.tag) return end
	wanted = new
	taps += 1
	local mine = taps
	render()
	Ui.pop(gui.tag, 1.06)
	task.delay(REST, function() if taps == mine then push() end end)
end
local function act(name, wish, sound, done) -- wish = fn() -> ok. The pressed button is gray until the answer is there
	if busy or not State.items[uid] or gui.ask.Visible or os.clock() - since < EARLY then return end -- while it asks "Really?" the keys of the buttons under it do nothing. And while the window closes there is no item any more
	local mine = run
	busy = name
	render()
	local ok = wish()
	if ok then Ui.sound(sound) end
	if run ~= mine then return end
	busy = nil
	if ok and done and back then leave() else render() end -- done: nothing more to do with it, on to the next one
end
local function sticker(mark)
	local v = State.items[uid]
	local new = v and v.sticker == mark and "" or mark -- the same one again takes it off
	act(mark, function() return State.ask("sticker", { uid = uid, mark = new }) end, "page")
end
local function question(on) -- throw away: asks once
	gui.ask.Visible = on
	if on then Ui.pop(gui.askpaper, 0.7); Ui.choose(parts.keep) end
end

---------------------------------------------------------------- building
local function button(page, name, o)
	o.name = name
	parts[name] = Ui.button(page, o)
	return parts[name]
end

local function buildLeft(body) -- the thing itself, and what I think of it
	local pic = Ui.plate(body, { name = "Picture", studs = 0.5, ink = 3.5, box = UDim2.new(0, LEFT, 1, 0) })
	gui.pic = pic
	local rays = Ui.make("ImageLabel", pic, { Name = "Rays", BackgroundTransparency = 1, Image = Ui.PICTURES.rays, ImageTransparency = 0.72, ScaleType = Enum.ScaleType.Crop, Size = UDim2.fromScale(1, 1) })
	Ui.round(rays, 14)
	gui.thumb = Ui.thumb(pic, nil, { spin = true, z = 2, at = UDim2.fromScale(0.5, 0.5), pin = { 0.5, 0.5 }, box = UDim2.new(1, -20, 1, -20) })
	Ui.make("UIAspectRatioConstraint", gui.thumb.gui, {}) -- a square, or long things lose their ends
	local notes = Ui.box(body, { name = "Sticker", at = UDim2.fromScale(0, 1), pin = { 0, 1 }, box = { LEFT, 66 } })
	gui.notes = notes
	button(notes, "real", { text = "REAL?", size = 26, box = UDim2.new(0.5, -5, 1, 0), click = function() sticker("REAL") end })
	button(notes, "fake", { text = "FAKE?", size = 26, at = UDim2.fromScale(1, 0), pin = { 1, 0 }, box = UDim2.new(0.5, -5, 1, 0), click = function() sticker("FAKE") end })
	gui.note = Ui.plate(pic, { name = "Note", color = "paper", studs = 0.28, round = 8, ink = 3, at = UDim2.new(0.5, 0, 1, -12), pin = { 0.5, 1 }, box = { 132, 44 }, z = 3, hide = true })
	gui.note.Rotation = -6
	gui.notetext = Ui.text(gui.note, { size = 30, color = "ink", ink = false, z = 2 })
	button(pic, "trash", { icon = "trash", isize = 46, color = "gray", at = { 8, 8 }, box = { 66, 66 }, z = 4, click = function() question(true) end })
end

local function buildFacts(right)
	local paper = Ui.paper(right, { name = "Facts", box = UDim2.new(1, 0, 0, TOP) })
	gui.facts = {}
	for i, word in { "WORTH", "YOU PAID", "CONDITION" } do
		local at = UDim2.fromScale((i - 1) / 3, 0)
		local title = Ui.text(paper, { text = word, size = 21, color = "brown", ink = false, at = at + UDim2.fromOffset(6, 7), box = UDim2.new(1 / 3, -12, 0, 22), fit = true, z = 2 })
		gui.facts[i] = { title, Ui.text(paper, { size = 34, color = "ink", ink = false, at = at + UDim2.fromOffset(6, 29), box = UDim2.new(1 / 3, -12, 0, 38), fit = true, z = 2 }) }
	end
	gui.known = Ui.text(paper, { name = "Known", size = 26, color = "ink", ink = false, at = { 12, 71 }, box = UDim2.new(1, -24, 0, 32), fit = true, z = 2 })
end

local function buildMiddle(right) -- what stands here depends on the place of the item
	local mid = Ui.box(right, { name = "Middle", at = { 0, TOP + GAP }, box = UDim2.new(1, 0, 1, -TOP - LOW - GAP * 2) })
	gui.mid = mid
	-- in the back room: three prices
	gui.sell = Ui.box(mid, { name = "Sell" })
	for i, q in SALES do
		local big = i == 2
		local b = button(gui.sell, q.name, { color = q.color, at = UDim2.fromScale(i == 1 and 0 or i == 2 and 0.5 or 1, 0.5), pin = { (i - 1) / 2, 0.5 }, box = UDim2.new(big and 0.42 or 0.29, big and 0 or -GAP, 1, big and 0 or -14),
			key = big and Enum.KeyCode.E or nil, click = function()
				act(q.name, function() return State.ask("shelve", { uid = uid, price = sale(State.items[uid], i) }) end, "shelf", true)
			end })
		local size = big and 72 or 46
		Ui.icon(b.face, q.icon, { at = UDim2.new(0, 8, 0.5, 0), pin = { 0, 0.5 }, box = { size, size }, z = 4 })
		local x = size + 12
		Ui.text(b.face, { text = q.word, size = big and 26 or 21, at = UDim2.new(0, x, 0.4, 0), pin = { 0, 1 }, box = UDim2.new(1, -x - 8, 0, 30), valign = "bottom", fit = true, z = 4 })
		b.price = Ui.text(b.face, { size = big and 46 or 34, at = UDim2.new(0, x, 0.4, 0), box = UDim2.new(1, -x - 8, 0.54, 0), valign = "top", fit = true, z = 4, ink = 4 })
	end
	-- on the shelf: my price
	gui.price = Ui.box(mid, { name = "Price" })
	button(gui.price, "less", { text = "−", size = 56, color = "blue", box = UDim2.new(0, 104, 1, 0), click = function() step(-1) end })
	button(gui.price, "more", { text = "+", size = 56, color = "blue", at = UDim2.new(1, -196, 0, 0), pin = { 1, 0 }, box = UDim2.new(0, 104, 1, 0), click = function() step(1) end })
	gui.tag = Ui.plate(gui.price, { name = "Tag", color = "yellow", studs = 0.4, round = 12, ink = 4, at = { 116, 0 }, box = UDim2.new(1, -196 - 104 - 12 - 116, 1, 0) })
	Ui.text(gui.tag, { text = "MY PRICE", size = 22, color = "ink", ink = false, at = UDim2.fromScale(0, 0.36), pin = { 0, 1 }, box = UDim2.new(1, 0, 0, 28), valign = "bottom", fit = true, z = 2 })
	gui.number = Ui.text(gui.tag, { size = 58, color = "ink", ink = false, at = UDim2.new(0, 8, 0.34, 0), box = UDim2.new(1, -16, 0.6, 0), valign = "top", fit = true, z = 2 })
	gui.speed = Ui.plate(gui.price, { name = "Speed", studs = 0.4, ink = 3, at = UDim2.fromScale(1, 0), pin = { 1, 0 }, box = UDim2.new(0, 184, 1, 0) })
	gui.speedicon = Ui.icon(gui.speed, "tag", { at = UDim2.fromScale(0.5, 0.06), pin = { 0.5, 0 }, box = UDim2.new(1, 0, 0.56, 0), z = 2 })
	gui.speedtext = Ui.text(gui.speed, { size = 23, at = UDim2.new(0, 6, 0.62, 0), box = UDim2.new(1, -12, 0.34, 0), fit = true, z = 2 })
	-- a fake: everything that is wrong with it
	gui.flaws = Ui.box(mid, { name = "Flaws" })
	Ui.grid(gui.flaws, { cell = { 100, 42 }, gap = 8, align = "left" }).CellSize = UDim2.new(0.5, -4, 0, 42)
	-- one sentence
	gui.info = Ui.plate(mid, { name = "Info", studs = 0.35, ink = 3.5 })
	gui.infoicon = Ui.icon(gui.info, "hammer", { at = UDim2.new(0, 16, 0.5, 0), pin = { 0, 0.5 }, box = { 84, 84 }, z = 2 })
	gui.infotext = Ui.text(gui.info, { size = 30, wrap = true, at = { 110, 6 }, box = UDim2.new(1, -126, 1, -12), fit = true, z = 2 })
end

local function buildLow(right)
	local low = Ui.box(right, { name = "Low", at = UDim2.fromScale(0, 1), pin = { 0, 1 }, box = UDim2.new(1, 0, 0, LOW) })
	local function closed() State.say("Wait for the new market day!", "info", "clock") end
	local function add(name, o)
		local why = o.refused
		o.isize, o.size, o.wrap = 54, 26, true
		o.refused = why and function() if not busy then why() end end -- it can also be gray only because an answer is on its way
		button(low, name, o)
	end
	add("look", { text = "LOOK CLOSELY", icon = "glass", color = "teal", key = Enum.KeyCode.F, click = function() if not gui.ask.Visible and os.clock() - since >= EARLY then Screens.open("Look", { uid = uid, back = back }) end end })
	add("send", { text = "SEND TO AUCTION", icon = "hammer", color = "royal", key = Enum.KeyCode.T, click = function()
		act("send", function() return State.ask("send", { uid = uid }) end, "gavel", true)
	end, refused = function()
		local v = State.items[uid]
		if v and v.ran then State.say(Lines.seen, "info", "hammer", true) else closed() end
	end })
	add("back", { text = "", icon = "box", color = "blue", key = Enum.KeyCode.B, click = function()
		act("back", function()
			if State.items[uid].at == "auction" then return State.ask("send", {}) end -- nothing goes there tonight
			return State.ask("unshelve", { uid = uid })
		end, "shelf")
	end, refused = closed })
	add("show", { text = "SHOW IN MY SHOP", icon = "trophy", color = "yellow", click = function()
		act("show", function() return State.ask("shelve", { uid = uid, slot = free(Config.STAND + 1, shop().stands) }) end, "shelf", true)
	end, refused = function() State.say("Your show stands are full!", "bad", "trophy") end })
	add("bigger", { text = "BIGGER SHOP", icon = "shop", color = "blue", click = function() Screens.open("Upgrade") end })
end

local function buildAsk(body)
	local ask = Ui.plate(body, { name = "Ask", color = "navydark", clear = 0.25, round = 14, ink = false, shine = false, at = { -10, -6 }, box = UDim2.new(1, 20, 1, 16), z = 20, hide = true })
	ask.Active = true -- nothing under it can be pressed
	gui.ask = ask
	local paper = Ui.paper(ask, { at = UDim2.fromScale(0.5, 0.5), pin = { 0.5, 0.5 }, box = { 560, 240 } })
	gui.askpaper = paper
	Ui.text(paper, { text = "Really?", size = 48, font = "sign", color = "ink", ink = false, at = { 16, 12 }, box = UDim2.new(1, -32, 0, 56), z = 2 })
	gui.asktext = Ui.text(paper, { size = 29, color = "ink", ink = false, at = { 16, 72 }, box = UDim2.new(1, -32, 0, 56), fit = true, wrap = true, z = 2 })
	button(paper, "away", { text = "THROW AWAY", icon = "trash", isize = 42, size = 21, color = "red", wrap = true, at = UDim2.new(0, 16, 1, -16), pin = { 0, 1 }, box = { 190, 70 }, z = 2, click = function()
		question(false)
		act("trash", function() return State.ask("scrap", { uid = uid }) end, "coin")
	end })
	button(paper, "keep", { text = "KEEP IT", icon = "heart", isize = 50, size = 34, color = "green", at = UDim2.new(1, -16, 1, -16), pin = { 1, 1 }, box = { 320, 84 }, z = 2, click = function() question(false) end })
end

function Item.build(root)
	local panel = Ui.panel(root, { color = "blue", at = UDim2.new(0.5, 0, 0.5, 14), box = UDim2.new(1, -44, 1, -52), close = leave })
	Ui.make("UISizeConstraint", panel.gui, { MaxSize = Vector2.new(1080, 440) })
	gui.panel = panel
	gui.level = Ui.plate(panel.head, { name = "Level", color = "navydark", round = 10, ink = 3, shine = false, at = UDim2.new(1, -68, 0.5, -4), pin = { 1, 0.5 }, box = { 180, 38 }, z = 3 })
	gui.leveltext = Ui.text(gui.level, { size = 23, z = 2 })
	buildLeft(panel.body)
	local right = Ui.box(panel.body, { name = "Right", at = { LEFT + GAP + 4, 0 }, box = UDim2.new(1, -LEFT - GAP - 4, 1, 0) })
	buildFacts(right)
	buildMiddle(right)
	buildLow(right)
	buildAsk(panel.body)
	for _, key in { "items", "shop", "phase" } do State.on(key, function() render() end) end
end

---------------------------------------------------------------- show it
local function dress(v) -- another item than before: name, picture and colours
	if gui.shown == uid then return end
	gui.shown = uid
	local item = Catalog.items[v.id]
	local c = Ui.color(item.level)
	gui.panel.title.Text = string.upper(item.name)
	gui.panel.head.Face.BackgroundColor3, gui.panel.head.Lip.BackgroundColor3 = c, Ui.shade(c, -0.42)
	gui.leveltext.Text, gui.leveltext.TextColor3 = string.upper(item.level), Ui.shade(c, 0.3)
	gui.pic.BackgroundColor3 = Ui.shade(c, -0.3)
	gui.thumb:set(v.id)
end
local function stamp(v)
	if gui.stamped == v.state then return end
	gui.stamped = v.state
	if gui.stamp then gui.stamp:Destroy(); gui.stamp = nil end
	if not v.state then return end
	gui.stamp = Ui.stamp(gui.pic, v.state == "fake" and "FAKE" or v.state == "odd" and "x" .. Config.ODD.times or "REAL", { color = v.state == "odd" and "golddark" or nil, at = UDim2.new(0.5, 0, 1, -12), pin = { 0.5, 1 }, box = { 212, 86 }, size = 56, z = 3 })
	gui.stamp.BackgroundTransparency, gui.stamp.BackgroundColor3 = 0.1, Ui.C.cream -- the word has to be read in front of every colour
	Ui.round(gui.stamp, 16)
end
local function fooled(n) return "It fooled " .. Rules.commas(n) .. (n == 1 and " person!" or " people!") end
local KNOWN = { -- what is proven: sentence and colour. list = the mistakes stand below
	real = function() return "It is REAL. That is proven!", Ui.shade(Ui.C.real, -0.35) end,
	fake = function(v, list) -- of a trophy the big sentence tells it already
		if not v.trophy and (v.fooled or 0) > 0 then return "It is a FAKE. " .. fooled(v.fooled), Ui.C.fake end
		return list and "It is a FAKE. This is wrong:" or "It is a FAKE. That is proven!", Ui.C.fake
	end,
	odd = function(v) local _, words = next(v.flaws or {}); return "FACTORY ERROR! " .. (words or "It is real."), Ui.C.golddark end,
}
local function facts(v, list)
	local f = gui.facts
	f[1][1].Text, f[1][2].Text = v.state == nil and "WORTH IF REAL" or "WORTH", Rules.money(v.worth)
	f[2][2].Text = v.from == "gift" and "A gift!" or Rules.money(v.paid or 0)
	f[3][2].Text = v.wear and WEAR[v.wear.kind] or "Like new"
	if v.state then gui.known.Text, gui.known.TextColor3 = KNOWN[v.state](v, list) else gui.known.Text, gui.known.TextColor3 = "Real or fake? Nobody knows yet.", Ui.C.brown end
end

local function chips(v) -- as many as there is room for
	if gui.flawsof == v.flaws then return end
	gui.flawsof = v.flaws
	Ui.clear(gui.flaws)
	local all = {}
	for _, list in { Config.SEEN, Config.HIDDEN } do for _, what in list do if v.flaws and v.flaws[what] then table.insert(all, v.flaws[what]) end end end
	local most = (Ui.phone and 2 or 3) * 2
	for i, words in all do
		local more = i == most and #all > most
		if i > most then break end
		local f = Ui.plate(gui.flaws, { name = "Flaw", color = Ui.C.fake:Lerp(Ui.C.white, 0.78), round = 10, ink = 2.5, inkcolor = "fake", shine = false, order = i })
		Ui.icon(f, more and "glass" or "cross", { at = UDim2.new(0, 5, 0.5, 0), pin = { 0, 0.5 }, box = { 32, 32 }, z = 2 })
		Ui.text(f, { text = more and "and " .. #all - i + 1 .. " more mistakes" or words, size = 21, color = "ink", ink = false, align = "left", at = { 42, 0 }, box = UDim2.new(1, -50, 1, 0), fit = true, z = 2 })
	end
end
local function say(text, icon, color)
	gui.infotext.Text, gui.infoicon.Image, gui.info.BackgroundColor3 = text, Ui.ICONS[icon] or "", Ui.color(color)
	return "info"
end
local function middle(v) -- which of the four pages
	if v.at == "auction" then return say("It waits for tonight's auction.", "hammer", "royal") end
	if v.trophy then return say((v.fooled or 0) > 0 and fooled(v.fooled) or "Busted! But it is a nice trophy.", "trophy", "navylight") end
	if v.state == "fake" then return "flaws" end
	if v.at == "back" then return free(1, shop().slots) and "sell" or say("Your shelf is full!", "tag", "navylight") end
	return v.at > Config.STAND and say("Everybody can see it in your shop!", "star", "navylight") or "price"
end

local function row(names, first) -- the buttons at the bottom. first: the first one is what most players want
	local now = table.concat(names, " ")
	if gui.names ~= now then gui.names, since = now, os.clock() end -- another button lies under his finger now: TAKE IT BACK where SEND was. The second half of a double tap must not undo the first
	for _, n in { "look", "send", "back", "show", "bigger" } do parts[n].gui.Visible = false end
	local more = first and (#names > 2 and 0.2 or 0.6) or 0 -- so much wider is the first one. Beside two others not much: on a phone their words need the room
	local all, x = #names + more, 0
	for i, n in names do
		local w = (i == 1 and 1 + more or 1) / all
		local b = parts[n].gui
		b.Visible, b.Position, b.Size = true, UDim2.new(x, i > 1 and GAP / 2 or 0, 0, 0), UDim2.new(w, (i > 1 and -GAP / 2 or 0) - (i < #names and GAP / 2 or 0), 1, 0)
		x += w
	end
end
local function low(v)
	if v.at == "auction" then return row({ "back", "look" }) end
	if v.trophy then return row(v.at ~= "back" and { "back", "look" } or shop().stands > 0 and { "show", "look" } or { "bigger", "look" }, v.at == "back") end
	if v.state == "fake" then return row(v.at ~= "back" and { "send", "look", "back" } or shop().stands > 0 and { "send", "look", "show" } or { "send", "look" }, not v.ran) end
	if v.state == "odd" then return row(v.at ~= "back" and { "back", "look" } or shop().stands > 0 and { "look", "show" } or { "look" }) end -- too precious for the auction: people bid at most twice the normal price
	return row(v.at ~= "back" and { "back", "look", "send" } or shop().stands > 0 and { "look", "send", "show" } or { "look", "send" })
end

function render()
	if Screens.now ~= "Item" then return end
	local v = State.items[uid]
	if not v then leave() return end -- sold
	if not v.price then wanted = nil end -- it does not stand on the shelf any more
	dress(v)
	stamp(v)
	local page = middle(v)
	facts(v, page == "flaws")
	-- the sticker is only a guess: nobody needs it any more when the truth is known
	gui.notes.Visible = v.state == nil
	gui.pic.Size = UDim2.new(0, LEFT, 1, v.state == nil and -66 - GAP or 0)
	for name, mark in { real = "REAL", fake = "FAKE" } do parts[name]:set({ color = v.sticker == mark and name or "navylight", on = busy ~= mark }) end
	local note = v.state == nil and (v.sticker == "REAL" or v.sticker == "FAKE") and v.sticker .. "?" or nil
	if note and gui.notetext.Text ~= note then gui.notetext.Text = note; Ui.pop(gui.note, 1.5) end
	gui.note.Visible = note ~= nil
	parts.trash.gui.Visible = v.at ~= "auction"
	parts.trash:set({ on = busy ~= "trash" })
	gui.asktext.Text = (WARN[v.state or "open"] or "") .. "You get " .. Rules.money(scrap(v)) .. "."
	-- the middle
	for _, n in { "sell", "price", "flaws", "info" } do gui[n].Visible = n == page end
	if page == "sell" then
		for i, q in SALES do parts[q.name].price.Text = Rules.money(sale(v, i)); parts[q.name]:set({ on = busy ~= q.name }) end
	elseif page == "price" then
		local price = wanted or v.price
		local s, words = speed(v, price)
		gui.number.Text, gui.number.TextTransparency = Rules.money(price), wanted and 0.4 or 0
		gui.speed.BackgroundColor3, gui.speedicon.Image, gui.speedtext.Text = Ui.color(s.color), Ui.ICONS[s.icon] or "", words
	elseif page == "flaws" then chips(v) end
	-- the bottom
	low(v)
	parts.look:set({ on = busy == nil })
	local open = State.phase == nil or State.phase == "Shop" or State.phase == "Bell" -- only then something can be sent in or taken back
	parts.send:set({ on = busy ~= "send" and open and not v.ran })
	parts.back:set({ text = v.at == "auction" and "TAKE IT BACK" or "TAKE BACK", on = busy ~= "back" and (v.at ~= "auction" or open) })
	parts.show:set({ on = busy ~= "show" and free(Config.STAND + 1, shop().stands) ~= nil })
end

---------------------------------------------------------------- open and close
function Item.open(args)
	task.spawn(push)
	run += 1
	since = os.clock()
	uid, back, busy, wanted = args.uid, args.back, nil, nil
	question(false)
	if not State.items[uid] then State.say("It is not here any more.", "info", "box"); leave() return end
	if args.look then
		gui.panel.gui.Visible = false -- nobody should see it flash
		Screens.open("Look", { uid = uid, back = back })
		return
	end
	render()
	local page = middle(State.items[uid])
	Ui.choose(page == "sell" and parts.normal or page == "price" and parts.less or parts.look)
end
function Item.close()
	task.spawn(push)
	run += 1
	uid, back, busy, wanted = nil, nil, nil, nil
end

return Item
