--[[
	REAL OR FAKE - the GUIDEBOOK: every thing of the game, family by family. What I have found is in color, the rest is dark. A tap on one opens its page: how a real one looks.
	The page says the same as the paper beside a customer (Guide) and as the card of a tool (Bench). It never says how a fake looks.

	Screens.open("Book")      Screens.open("Book", { id = "boltbot" })      right to this page
	BookScreen.parts              all: from a page back to all things
	BookScreen.cards[id].gui      the card of a thing. Only what is on the screen has one: a 3D picture is hard work for a phone,
	                              so a card that scrolls away is used again for the next thing
]]
local GuiService = game:GetService("GuiService")
local Game = game:GetService("ReplicatedStorage"):WaitForChild("Game")
local Catalog, Config, Marks, Rules = require(Game:WaitForChild("Catalog")), require(Game:WaitForChild("Config")), require(Game:WaitForChild("Marks")), require(Game:WaitForChild("Rules"))
local Ui, State, Screens = require(script.Parent.Ui), require(script.Parent.State), require(script.Parent.Screens)
local Book = { name = "Book", mode = false, parts = {}, cards = {} }
local parts, cards = Book.parts, Book.cards
local AT_ONCE = 2 -- so many new pictures per frame: all in one moment would stop a weak phone
local EARLY = 0.3 -- the press that opened this window must not press a button in it too
local LEFT, FOUND, GAP = 236, 142, 12 -- the column with my rank, the plate under it with what I have found, the room between things
local HEAD = 34 -- the name of a family, over its cards
local NEAR = 90 -- a controller can only go to a card that is there already, so for him the next row comes this much earlier
local WIDE, LOW = 250, 76 -- a page: the picture, the button under it
local GIFT = 98 -- what the next rank brings: so much room has the picture of the stamp, right of it are the coins
local BONUS = math.floor(Config.FAMILY_BONUS * 100 + 0.5) .. "%" -- so much more people pay for a family that is complete
local BROWN = Ui.shade(Ui.C.brown, -0.35) -- the brown of the kit is too light for small letters on dark paper
local gui = { rows = {}, facts = {} }
local spare = {} -- [id] = a card that nobody needs now. It still shows this thing
local page, want, since = nil, nil, 0 -- page = the thing I read about, nil = all of them. want = the card a controller has to stand on as soon as it is there. since = when the window was opened
local render, turn

local TOOLS = {} -- scale -> its data
for _, q in Config.TOOLS do TOOLS[q.id] = q end
local FACTS = { -- what stands on a page, in the order and in the words of the counter. The last three need a tool (Config.TOOL_OF)
	{ "count", "COUNT", function(item) return item.count[1] end },
	{ "color", "COLOR", function(item) return item.color[1] end },
	{ "label", "NAME", function(item) return item.label[1] end },
	{ "seams", "DETAIL", function(item) return item.seams[1] end },
	{ "worn", "LIKE NEW?", function() return "Like new" end },
	{ "weight", "WEIGHT", function(item) return Rules.weight(item.weight[1]) end },
	{ "uv", "UV LIGHT", function(item) return Rules.uv(item.uv) end },
	{ "serial", "NUMBER", function(item) return item.serial[1] == "" and "has no number" or "starts with " .. item.serial[1] end },
}
local function found(id) return (State.me.found or {})[id] == true end

---------------------------------------------------------------- the cards. There are only as many as fit on the screen
local function newCard()
	local c = {}
	c.button = Ui.button(gui.spare, { name = "Card", click = function() turn(c.id) end })
	c.gui = c.button.gui
	c.paper = Ui.plate(c.button.face, { name = "Paper", round = 9, ink = false, shine = false, at = { 6, 6 }, box = UDim2.new(1, -12, 1, -12), z = 2 })
	c.thumb = Ui.thumb(c.paper, nil, { at = UDim2.fromScale(0.5, 0.5), pin = { 0.5, 0.5 } })
	Ui.make("UIAspectRatioConstraint", c.thumb.gui, {}) -- a square, or long things lose their ends
	c.light = c.thumb.gui.Ambient
	c.sign = Ui.icon(c.gui, "check", { at = UDim2.new(1, 4, 1, -2), pin = { 1, 1 }, box = { 34, 34 }, z = 5 })
	return c
end
local function take(id) -- a card that nobody needs, best the one that shows this thing already
	local c = spare[id]
	if not c then c = select(2, next(spare)) end
	if not c then return newCard() end
	spare[c.id] = nil
	return c
end
local function drop(id)
	local c = cards[id]
	cards[id], spare[id] = nil, c
	c.gui.Parent = gui.spare
end
local function dress(c, id, dark) -- from now on this card shows this thing
	local color = Ui.color(Catalog.items[id].level)
	c.button:set({ color = dark and Ui.shade(color, -0.4) or color })
	c.paper.BackgroundColor3 = dark and Ui.shade(Ui.C.navylight, 0.14) or Ui.C.cream -- a dark thing needs something lighter behind it
	c.sign.Visible = not dark
	c.thumb.gui.Ambient = c.light -- a dark picture has left it white
	c.thumb:set(id, dark)
	c.id, c.dark = id, dark
end
local function fill() -- gives a card to everything that is on the screen now
	if Screens.now ~= "Book" or page then return end
	local top, high = gui.scroll.AbsolutePosition.Y, gui.scroll.AbsoluteWindowSize.Y
	local more = (Ui.controller() and NEAR or GAP) * Ui.scale
	local seen, missing = {}, false
	local left = gui.more and 0 or AT_ONCE -- the next frame is ordered already: until then only what costs nothing
	for _, row in gui.rows do
		local y = row.cards.AbsolutePosition.Y - top
		if y < high + more and y + row.cards.AbsoluteSize.Y > -more then table.insert(seen, row)
		else for _, id in row.ids do if cards[id] and cards[id].gui ~= GuiService.SelectedObject then drop(id) end end end -- a controller must not lose the card it stands on
	end
	for _, row in seen do
		for i, id in row.ids do
			local c, dark = cards[id] or spare[id], not found(id)
			local right = c ~= nil and c.dark == dark -- a card shows it already. Dark before and found now: it needs a new picture
			if cards[id] and right then continue end
			if not right and left == 0 then missing = true continue end
			c = cards[id] or take(id)
			cards[id] = c
			c.gui.Parent, c.gui.Position, c.gui.Size = row.cards, UDim2.fromScale((i - 1) / gui.most, 0), UDim2.new(1 / gui.most, -8, 1, 0)
			if not right then dress(c, id, dark); left -= 1 end
		end
	end
	if cards[want] then Ui.choose(cards[want]); want = nil end
	if missing and not gui.more then
		gui.more = true
		task.delay(0, function() gui.more = nil; fill() end)
	end
end

---------------------------------------------------------------- all things
local function plate(into, name, icon, word, o) -- a picture, a word and something big beside it -> the plate, the big text
	o.name, o.color, o.studs, o.ink = name, "navylight", 0.35, 3.5
	local f = Ui.plate(into, o)
	local box = Ui.box(f, { name = "Inside", at = UDim2.fromScale(0, 0.5), pin = { 0, 0.5 }, box = UDim2.new(1, 0, 0, o.tall), z = 2 }) -- on a computer the plate is higher
	Ui.icon(box, icon, { at = { 7, 0 }, box = { 64, 64 } })
	Ui.text(box, { text = word, size = 22, color = "cream", align = "left", at = { 79, 5 }, box = UDim2.new(1, -86, 0, 24) })
	return box, Ui.text(box, { name = "Value", size = 32, color = "yellow", align = "left", at = { 79, 29 }, box = UDim2.new(1, -86, 0, 33), fit = true })
end
local function buildAll(body)
	local all = Ui.box(body, { name = "All" })
	gui.all = all
	local rank, have
	rank, gui.rank = plate(all, "Rank", "eye", "EYE RANK", { tall = 180, box = UDim2.new(0, LEFT, 1, -FOUND - GAP) })
	gui.eyes = Ui.bar(rank, { color = "teal", at = { 12, 72 }, box = UDim2.new(1, -24, 0, 22) })
	gui.next = Ui.text(rank, { size = 25, at = { 8, 99 }, box = UDim2.new(1, -16, 0, 27), fit = true })
	gui.points = Ui.text(rank, { size = 23, color = "cream", at = { 8, 126 }, box = UDim2.new(1, -16, 0, 24), fit = true })
	gui.gift = Ui.box(rank, { name = "Gift", at = UDim2.new(0.5, 0, 0, 151), pin = { 0.5, 0 } }) -- what he gets on reaching it: his stamp with a frame in a new color, and coins
	Ui.icon(gui.gift, "gift", { box = { 30, 30 } })
	gui.stamp = Ui.plate(gui.gift, { name = "Stamp", color = "cream", round = 7, ink = 4, shine = false, at = { 41, 2 }, box = { 46, 26 } })
	Ui.icon(gui.stamp, "stamp", { at = UDim2.fromScale(0.5, 0.5), pin = { 0.5, 0.5 }, box = { 26, 26 } })
	gui.coins = Ui.text(gui.gift, { size = 26, color = "yellow", align = "left", at = { GIFT, 1 }, box = UDim2.new(1, -GIFT, 0, 28) })
	have, gui.count = plate(all, "Found", "check", "FOUND", { tall = 134, at = UDim2.fromScale(0, 1), pin = { 0, 1 }, box = { LEFT, FOUND } })
	gui.have = Ui.bar(have, { color = "green", at = { 12, 68 }, box = UDim2.new(1, -24, 0, 20) })
	gui.hint = Ui.text(have, { size = 22, color = "cream", wrap = true, at = { 8, 90 }, box = UDim2.new(1, -16, 0, 45) })

	gui.spare = Ui.box(all, { name = "Spare", hide = true })
	gui.scroll = Ui.scroll(all, { at = { LEFT + GAP, -8 }, box = UDim2.new(1, -LEFT - GAP, 1, 8) })
	Ui.pad(gui.scroll, { 8, 8, 6, 8 })
	Ui.list(gui.scroll, { gap = GAP })
	for _, what in { "CanvasPosition", "AbsoluteWindowSize" } do gui.scroll:GetPropertyChangedSignal(what):Connect(fill) end
end

local function sort() -- { { family, { id, ... } }, ... }: what is in the game now, and what I have found earlier
	local out = {}
	for _, family in Catalog.familyOrder do
		local ids = {}
		for _, id in Catalog.families[family] do if Catalog.items[id].launch or found(id) then table.insert(ids, id) end end
		if #ids > 0 then table.insert(out, { family, ids }) end
	end
	return out
end
local function buildRows(list) -- a name and a row of cards for every family
	local old, new = gui.rows, {}
	gui.rows, gui.most = {}, 5 -- fill runs in between, as soon as something moves. It must not find rows that are only half there
	for id in table.clone(cards) do drop(id) end
	for _, row in old do row.gui:Destroy() end
	for _, q in list do gui.most = math.max(gui.most, #q[2]) end
	local tall = Ui.phone and 88 or 104
	for n, q in list do
		local f = Ui.box(gui.scroll, { name = q[1], order = n, box = UDim2.new(1, 0, 0, HEAD + tall) })
		local row = { gui = f, family = q[1], ids = q[2], cards = Ui.box(f, { name = "Cards", at = { 0, HEAD }, box = UDim2.new(1, 0, 0, tall) }) }
		Ui.text(f, { text = string.upper(q[1]), size = 28, align = "left", box = { 270, 28 } })
		row.done = Ui.plate(f, { name = "Done", color = "green", round = 8, studs = 0.4, stud = 14, ink = 2.5, at = UDim2.new(1, -112, 0, 0), pin = { 1, 0 }, box = { 158, 28 } })
		Ui.icon(row.done, "check", { at = { 4, -2 }, box = { 30, 30 }, z = 2 })
		Ui.text(row.done, { text = "+" .. BONUS .. " PRICE", size = 23, at = { 34, 0 }, box = UDim2.new(1, -38, 1, 0), z = 2 })
		row.count = Ui.text(f, { name = "Count", size = 26, color = "yellow", align = "right", at = UDim2.new(1, -8, 0, 1), pin = { 1, 0 }, box = { 100, 26 } })
		new[n] = row
	end
	gui.rows = new
end

local function drawRank()
	local eye = State.me.eye or 0
	local _, now, new, part = Rules.rank(eye)
	gui.rank.Text = string.upper(now.name)
	gui.eyes:set(part, new and "teal" or "gold")
	gui.next.Text = new and "NEXT: " .. string.upper(new.name) or "You are the best!"
	gui.points.Visible, gui.gift.Visible = new ~= nil, new ~= nil
	if not new then return end
	local n = new.at - eye
	gui.points.Text = Rules.commas(n) .. (n == 1 and " point to go" or " points to go")
	gui.coins.Text = Rules.money(new.gift)
	gui.gift.Size = UDim2.fromOffset(GIFT + #gui.coins.Text * 16, 30)
	gui.stamp.UIStroke.Color = Ui.color(new.stamp)
end
local function drawAll()
	drawRank()
	local list = sort()
	local is = tostring(Ui.phone)
	for _, q in list do is ..= " " .. table.concat(q[2], " ") end
	if gui.built ~= is then gui.built = is; buildRows(list) end
	local all, have = 0, 0
	for _, row in gui.rows do
		local n = 0
		for _, id in row.ids do if found(id) then n += 1 end end
		row.count.Text = n .. " OF " .. #row.ids
		row.done.Visible = Rules.familyDone(State.me.found or {}, row.family)
		all, have = all + #row.ids, have + n
	end
	gui.count.Text = have .. " OF " .. all
	gui.have:set(have / math.max(all, 1), have == all and "gold" or "green")
	gui.hint.Text = have == all and "You found them all!" or have == 0 and "Sell or win real ones!" or "A whole family sells for " .. BONUS .. " more!"
	fill()
end

---------------------------------------------------------------- the page of a thing
local function buildPage(body)
	local box = Ui.box(body, { name = "Page", hide = true })
	gui.page = box
	local pic = Ui.plate(box, { name = "Picture", studs = 0.5, ink = 3.5, box = UDim2.new(0, WIDE, 1, -LOW - GAP) })
	gui.pic = pic
	local rays = Ui.make("ImageLabel", pic, { Name = "Rays", BackgroundTransparency = 1, Image = Ui.PICTURES.rays, ImageTransparency = 0.72, ScaleType = Enum.ScaleType.Crop, Size = UDim2.fromScale(1, 1) })
	Ui.round(rays, 14)
	gui.thumb = Ui.thumb(pic, nil, { spin = true, z = 2, at = UDim2.new(0.5, 0, 0.5, -24), pin = { 0.5, 0.5 }, box = UDim2.new(1, -16, 1, -60) })
	Ui.make("UIAspectRatioConstraint", gui.thumb.gui, {})
	-- found, or how to find it
	gui.sign = Ui.plate(pic, { name = "Sign", color = "navydark", clear = 0.12, round = 10, ink = 3, shine = false, at = UDim2.new(0.5, 0, 1, -8), pin = { 0.5, 1 }, box = UDim2.new(1, -16, 0, 54), z = 4 })
	gui.yes = Ui.box(gui.sign, { name = "Yes", z = 2 })
	Ui.icon(gui.yes, "check", { at = UDim2.new(0, 22, 0.5, 0), pin = { 0, 0.5 }, box = { 48, 48 } })
	Ui.text(gui.yes, { text = "FOUND!", size = 32, align = "left", at = { 80, 0 }, box = UDim2.new(1, -84, 1, 0) })
	gui.no = Ui.text(gui.sign, { name = "No", text = "NOT FOUND YET\nSell it or win it!", size = 23, wrap = true, z = 2 })
	-- what the lamp shows
	gui.lamp = Ui.plate(pic, { name = "Mark", color = Ui.shade(Ui.C.purple, -0.72), round = 10, ink = 3, inkcolor = "purple", shine = false, at = UDim2.new(1, -8, 0, 8), pin = { 1, 0 }, box = { 78, 78 }, z = 4 })
	gui.mark = Ui.box(gui.lamp, { name = "Grid", at = { 10, 10 }, box = UDim2.new(1, -20, 1, -20), z = 2 })
	Ui.icon(gui.lamp, "lamp", { at = { -26, -5 }, box = { 44, 44 }, z = 3 })
	parts.all = Ui.button(box, { name = "Back", text = "ALL ITEMS", icon = "guide", isize = 58, size = 30, color = "teal", at = UDim2.fromScale(0, 1), pin = { 0, 1 }, box = { WIDE, LOW }, key = Enum.KeyCode.E, click = function() turn(nil) end })

	local right = Ui.box(box, { name = "Right", at = { WIDE + GAP + 3, 0 }, box = UDim2.new(1, -WIDE - GAP - 3, 1, 0) })
	gui.family = Ui.plate(right, { name = "Family", color = "navylight", studs = 0.35, round = 10 })
	gui.familytext = Ui.text(gui.family, { size = 24, z = 2 })
	gui.price = Ui.text(right, { size = 32, color = "yellow", align = "right", at = UDim2.fromScale(1, 0), pin = { 1, 0 }, box = { 330, 36 } })
	gui.about = Ui.text(right, { size = 24, color = "cream", align = "left", at = { 2, 43 }, box = UDim2.new(1, -4, 0, 26) })
	local paper = Ui.paper(right, { name = "Facts", at = { 0, 76 }, box = UDim2.new(1, 0, 1, -76) })
	for i, q in FACTS do
		local y = (i - 1) / #FACTS
		local row = Ui.plate(paper, { name = q[1], color = "cream", round = 8, ink = false, shine = false, at = UDim2.new(0, 7, y, 6 - 9 * y), box = UDim2.new(1, -14, 1 / #FACTS, -9 / #FACTS - 3) })
		local tool = Config.TOOL_OF[q[1]]
		Ui.icon(row, tool or "glass", { at = UDim2.new(0, 5, 0.5, 0), pin = { 0, 0.5 }, box = { 30, 30 }, z = 2 })
		Ui.text(row, { name = "Word", text = q[2], size = 22, color = BROWN, ink = false, align = "left", at = { 42, 0 }, box = UDim2.new(0, 124, 1, 0), z = 2 })
		local text = Ui.text(row, { name = "Text", size = 26, color = "ink", ink = false, align = "left", at = { 170, 0 }, box = UDim2.new(1, -212, 1, 0), z = 2, raw = q[1] == "label" })
		local lock = tool and Ui.icon(row, "lock", { name = "Lock", at = UDim2.new(1, -5, 0.5, 0), pin = { 1, 0.5 }, box = { 30, 30 }, z = 2 })
		gui.facts[q[1]] = { gui = row, text = text, lock = lock }
	end
end

local function drawMark(name) -- as it glows in the light of the lamp
	Ui.clear(gui.mark)
	local grid = Marks[name]
	for y, line in grid or {} do
		for x, run in string.gmatch(line, "()(#+)") do
			Ui.make("Frame", gui.mark, { BorderSizePixel = 0, BackgroundColor3 = Ui.C.white, Position = UDim2.fromScale((x - 1) / #grid, (y - 1) / #grid), Size = UDim2.new(#run / #grid, 1, 1 / #grid, 1) })
		end
	end
end
local function drawPage()
	local item, tools = Catalog.items[page], State.me.tools or {}
	if gui.shown ~= page then
		gui.shown = page
		gui.thumb:set(page)
		gui.pic.BackgroundColor3 = Ui.shade(Ui.color(item.level), -0.3)
		gui.familytext.Text = string.upper(item.family)
		gui.family.Size = UDim2.fromOffset(#item.family * 16 + 26, 36)
		gui.price.Text = "worth " .. Rules.money(Rules.price(page))
		gui.about.Text = item.about
		drawMark(item.uv.mark)
	end
	local have = found(page)
	gui.yes.Visible, gui.no.Visible = have, not have
	gui.lamp.Visible = tools.lamp == true
	for _, q in FACTS do
		local row, tool = gui.facts[q[1]], Config.TOOL_OF[q[1]]
		local known = not tool or tools[tool] == true
		row.text.Text = known and q[3](item) or "The " .. TOOLS[tool].name .. " shows this"
		row.text.TextColor3 = known and Ui.C.ink or BROWN
		if tool then
			row.lock.Visible = not known
			row.gui.BackgroundColor3 = known and Ui.C.purple:Lerp(Ui.C.white, 0.78) or Ui.C.paperdark
		end
	end
end

---------------------------------------------------------------- turning the pages
local function start(id) -- at this thing in the list, or at the first one: scrolls until its family can be seen
	want = gui.rows[1].ids[1]
	for _, row in gui.rows do
		if table.find(row.ids, id) then
			want = id
			local y = row.gui.AbsolutePosition.Y - gui.scroll.AbsolutePosition.Y
			if y < 0 or y + row.gui.AbsoluteSize.Y > gui.scroll.AbsoluteWindowSize.Y then gui.scroll.CanvasPosition += Vector2.new(0, y - 8 * Ui.scale) end
		end
	end
	fill()
end
function turn(id) -- to the page of this thing, nil = back to all of them
	if os.clock() - since < EARLY then return end
	local from = page
	page = id
	Ui.sound("page")
	render()
	if id then Ui.choose(parts.all) else start(from) end
end

function Book.build(root)
	local panel = Ui.panel(root, { title = "GUIDEBOOK", icon = "guide", color = "teal", at = UDim2.new(0.5, 0, 0.5, 14), box = UDim2.new(1, -44, 1, -52), close = function() Screens.close("Book") end, also = Enum.KeyCode.G })
	Ui.make("UISizeConstraint", panel.gui, { MaxSize = Vector2.new(1080, 500) })
	gui.panel = panel
	gui.level = Ui.plate(panel.head, { name = "Level", color = "navydark", round = 10, ink = 3, shine = false, at = UDim2.new(1, -68, 0.5, -4), pin = { 1, 0.5 }, box = { 180, 38 }, z = 3, hide = true })
	gui.leveltext = Ui.text(gui.level, { size = 26, z = 2 })
	buildAll(panel.body)
	buildPage(panel.body)
	for _, key in { "found", "eye", "tools" } do State.on(key, function() render() end) end
	Ui.resized(function() render() end)
end

function render()
	if Screens.now ~= "Book" then return end
	local item = page and Catalog.items[page]
	local color = item and Ui.color(item.level) or Ui.C.teal
	gui.all.Visible, gui.page.Visible, gui.level.Visible = not item, item ~= nil, item ~= nil
	gui.panel.title.Text = item and string.upper(item.name) or "GUIDEBOOK"
	gui.panel.head.Face.BackgroundColor3, gui.panel.head.Lip.BackgroundColor3 = color, Ui.shade(color, -0.42)
	if item then
		gui.leveltext.Text, gui.leveltext.TextColor3 = string.upper(item.level), Ui.shade(color, 0.3)
		drawPage()
	else drawAll() end
end

function Book.open(args)
	since = os.clock()
	page = args and Catalog.items[args.id] and args.id or nil
	render()
	if page then Ui.choose(parts.all) return end
	gui.scroll.CanvasPosition = Vector2.zero
	start()
end

return Book
