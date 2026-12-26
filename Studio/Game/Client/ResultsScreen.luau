--[[
	REAL OR FAKE - TONIGHT'S WINNERS: the best eyes, the best bluff, the best bargain. They come one after another, like a small show. Under them stands what he can do next:
	his shelf on the left, his next Eye Rank on the right.
	It opens by itself when the message `results` comes, but never over something else: it waits for its turn (Line), until no other screen is open and a new Eye Rank has been celebrated.
	When the new market day is faster it does not come at all. Once it is there it stays until he closes it, or until the next bell rings.

	Screens.open("Results")      shows State.results = { eyes = { name, by, n, also }, bluff = { name, by, id, n, also }, bargain = { name, by, id, price, worth, also } }, by = UserId. Every part can be missing, also all of them
	                             also = { { by, id, price, worth } }: they were just as good, so they have won too
	ResultsScreen.start()        waits for the message
	ResultsScreen.parts          done, fill (FILL MY SHELF), and the cards: eyes, bluff, bargain
	ResultsScreen.nights         so many auctions he has seen on this visit
	ResultsScreen.me             only for previews and tests: { UserId = 7 } = that is me
]]
local Players = game:GetService("Players")
local Game = game:GetService("ReplicatedStorage"):WaitForChild("Game")
local Rules = require(Game:WaitForChild("Rules"))
local Ui, State, Screens, Line = require(script.Parent.Ui), require(script.Parent.State), require(script.Parent.Screens), require(script.Parent.Line)
local Stock = require(script.Parent.StockScreen)
local Results = { name = "Results", mode = false, parts = {}, nights = 0 }
local parts = Results.parts
local CALM = 1.2 -- seconds: a little rest after the last item. A new Eye Rank arrives in this time too, and it goes first
local FIRST, NEXT = 0.35, 0.5 -- seconds until the first winner comes, and from one to the next
local EARLY = 0.6 -- it opens by itself. A tap that was meant for something else must not close it
local BREAK = 3 -- after so many auctions of one visit it is time for a break
local HEAD, NAME, FACT, BUTTON, GAP = 44, 48, 56, 76, 14 -- how high things are. The picture takes what is left
local NICE, SIDE = 300, UDim2.new(0.5, -164, 0, BUTTON) -- the big button in the middle, and what stands on both sides of it
local CARDS = { -- which part, title, picture, colour, what stands there when nobody has won it
	{ "eyes", "BEST EYES", "eye", "teal", "Nobody won this.\nThat was hard!" }, -- a bot can have been right
	{ "bluff", "BEST BLUFF", "happy", "pink", "No bluff tonight.\nTry one tomorrow!" },
	{ "bargain", "BEST BARGAIN", "tag", "orange", "No bargain tonight.\nGood for sellers!" },
}
local gui, cards = {}, {}
local run, since = 0, 0 -- run counts how often it was opened or closed, so an old show stops. since = when it was opened

local function own(w) -- my part of it, or nil. Not by the name: two people can have the same one
	local my = Results.me or Players.LocalPlayer
	if not my or w.by == my.UserId then return my and w end
	for _, q in w.also or {} do if q.by == my.UserId then return q end end
	return nil
end
local function fact(what, w, part) -- part = my own part of it
	local more = w.also and "\n" .. #w.also + 1 .. " people share it!" or ""
	if what == "eyes" then return w.n .. (w.n == 1 and " right call!" or " right calls!") .. more end
	if what == "bluff" then return "fooled " .. w.n .. (w.n == 1 and " bidder!" or " bidders!") .. more end -- not "people": the computer bidders count too, and they are called bots
	local q = part or w -- $45 of $100 is as good as $180 of $400
	return "worth " .. Rules.money(q.worth) .. "\npaid only " .. Rules.money(q.price)
end
local function early() return os.clock() - since < EARLY end

---------------------------------------------------------------- what he can do next
local function low()
	if Screens.now ~= "Results" then return end
	local free, all, could = Stock.shelf()
	parts.fill.gui.Visible, gui.shelf.Parent.Visible = could > 0, could == 0
	parts.fill:set({ small = free .. " of " .. all .. (free == 1 and " is empty" or " are empty") })
	local rest = Results.nights > 0 and Results.nights % BREAK == 0 and free < all -- only when it is true: something stands there
	gui.shelf.Text = rest and "Good time for a break!\nYour shelf sells." or free == 0 and "Full! It sells\nwhile you are away." or "Buy more things\nfor your shelf!"
	local eye = State.me.eye or 0
	local _, now, new, far = Rules.rank(eye)
	gui.rank.Text = new and string.upper(new.name) .. ": " .. Rules.commas(new.at - eye) .. " to go" or string.upper(now.name) .. "!" -- as in the Guidebook. "5 points" would sound as if he had them
	gui.bar:set(far, (new or now).stamp)
end

---------------------------------------------------------------- building
local function card(i, q)
	local f = Ui.plate(gui.row, { name = q[1], color = "navylight", studs = 0.35, ink = 3.5, at = UDim2.new((2 * i - 1) / 6, (i - 2) * GAP / 3, 0.5, 0), pin = { 0.5, 0.5 }, box = UDim2.new(1 / 3, -GAP * 2 / 3, 1, 0), hide = true })
	local rays = Ui.make("ImageLabel", f, { Name = "Rays", BackgroundTransparency = 1, Image = Ui.PICTURES.rays, ImageColor3 = Ui.C.white, ImageTransparency = 0.35, ScaleType = Enum.ScaleType.Crop, Size = UDim2.fromScale(1, 1) })
	Ui.round(rays, 14)
	local head = Ui.plate(f, { name = "Head", color = q[4], studs = 0.6, ink = 3.5, box = UDim2.new(1, 0, 0, HEAD), z = 3 })
	Ui.icon(head, q[3], { at = UDim2.new(0, 3, 0.5, 0), pin = { 0, 0.5 }, box = { 52, 52 }, z = 2 })
	Ui.text(head, { text = q[2], size = 27, at = { 58, 0 }, box = UDim2.new(1, -66, 1, 0), fit = true, z = 3 })
	local place = Ui.box(f, { name = "Place", at = UDim2.new(0.5, 0, 0, HEAD + 5), pin = { 0.5, 0 }, box = UDim2.new(1, 0, 1, -HEAD - NAME - FACT - 10), z = 2 })
	Ui.make("UIAspectRatioConstraint", place, {})
	local c = { gui = f, rays = rays, thumb = Ui.thumb(place, nil, { spin = true }) }
	c.icon = Ui.icon(place, q[3], { box = UDim2.fromScale(1, 1) })
	c.crown = Ui.icon(f, "crown", { name = "Crown", at = UDim2.new(1, -8, 0, HEAD + 4), pin = { 1, 0 }, box = { 66, 66 }, z = 4 })
	c.crown.Rotation = 14
	c.name = Ui.text(f, { name = "Who", size = 46, color = "yellow", wrap = true, line = 0.9, at = UDim2.new(0, 8, 1, -FACT - 5), pin = { 0, 1 }, box = UDim2.new(1, -16, 0, NAME), z = 3, raw = true })
	c.fact = Ui.text(f, { name = "Fact", size = 24, wrap = true, at = UDim2.new(0, 8, 1, -5), pin = { 0, 1 }, box = UDim2.new(1, -16, 0, FACT), fit = true, z = 3 })
	cards[q[1]], parts[q[1]] = c, f
end

function Results.build(root)
	local panel = Ui.panel(root, { title = "TONIGHT'S WINNERS", icon = "trophy", color = "royal", at = UDim2.new(0.5, 0, 0.5, 14), box = UDim2.new(1, -44, 1, -52), close = function() if not early() then Screens.close("Results") end end })
	Ui.make("UISizeConstraint", panel.gui, { MaxSize = Vector2.new(980, 440) })
	gui.row = Ui.box(panel.body, { name = "Row", box = UDim2.new(1, 0, 1, -BUTTON - GAP) })
	for i, q in CARDS do card(i, q) end
	local none = Ui.box(panel.body, { name = "None", box = UDim2.new(1, 0, 1, -BUTTON - GAP), hide = true })
	gui.none = none
	Ui.icon(none, "trophy", { at = UDim2.fromScale(0.5, 0.33), pin = { 0.5, 0.5 }, box = { 170, 170 }, z = 2 })
	Ui.text(none, { text = "No winners tonight.\nTomorrow it can be YOU!", size = 36, font = "sign", ink = 5, at = UDim2.fromScale(0, 0.66), box = UDim2.fromScale(1, 0.34), fit = true, z = 2 })
	parts.done = Ui.button(panel.body, { name = "Done", text = "NICE!", size = 40, color = "green", at = UDim2.fromScale(0.5, 1), pin = { 0.5, 1 }, box = { NICE, BUTTON }, key = Enum.KeyCode.E, click = function()
		if not early() then Screens.close("Results") end
	end })
	parts.fill = Ui.button(panel.body, { name = "Fill", text = "FILL MY SHELF", small = "-", icon = "tag", size = 24, color = "orange", at = UDim2.fromScale(0, 1), pin = { 0, 1 }, box = SIDE, key = Enum.KeyCode.Q, click = function()
		if not early() then Screens.open("Stock") end
	end })
	local shelf = Ui.plate(panel.body, { name = "Shelf", color = "navylight", studs = 0.35, at = UDim2.fromScale(0, 1), pin = { 0, 1 }, box = SIDE })
	gui.shelf = Ui.text(shelf, { color = "cream", z = 2 })
	local rank = Ui.plate(panel.body, { name = "Rank", color = "navylight", studs = 0.35, at = UDim2.fromScale(1, 1), pin = { 1, 1 }, box = SIDE })
	gui.rank = Ui.text(rank, { color = "cream", at = { 8, 6 }, box = UDim2.new(1, -16, 0, 26), z = 2 })
	gui.bar = Ui.bar(rank, { at = { 12, 44 }, box = UDim2.new(1, -24, 0, 20), z = 2 })
	for _, key in { "items", "shop", "eye" } do State.on(key, low) end
	State.on("phase", function(phase) if phase == "Bell" then Screens.close("Results") end end) -- now it is time for the next auction
end

---------------------------------------------------------------- show it
local function fill(q, w) -- w = the winner or nil
	local c, part = cards[q[1]], w and own(w)
	local mine = part ~= nil
	c.win, c.mine = w ~= nil, mine
	c.gui.BackgroundColor3 = Ui.color(mine and "gold" or w and "navylight" or "gray")
	c.rays.Visible, c.crown.Visible = mine, mine
	c.thumb:set((part or w or {}).id) -- my own bluff, when somebody else was just as good
	c.icon.Visible = not w or not w.id
	c.icon.ImageTransparency = w and 0 or 0.45
	c.name.Text = mine and "YOU!" or w and w.name or ""
	c.name.AutoLocalize = mine -- "YOU!" is a word, the name of a person is none
	c.name.TextColor3 = Ui.color(mine and "white" or "yellow")
	c.name.TextSize = mine and 46 or #c.name.Text < 10 and 28 or 24 -- 20 wide letters fit in two lines. With fit they would shrink to nothing: such a label never breaks a word
	c.fact.Text = w and fact(q[1], w, part) or q[5]
end
function Results.open()
	run += 1
	since = os.clock()
	local mine, r, any = run, State.results or {}, false
	for i, q in CARDS do
		local c = cards[q[1]]
		fill(q, r[q[1]])
		any = any or c.win
		c.gui.Visible = false
		task.delay(FIRST + (i - 1) * NEXT, function()
			if run ~= mine then return end
			Ui.show(c.gui, true)
			if gui.row.Visible then Ui.sound(c.mine and "win" or c.win and "pop" or "page") end
		end)
	end
	low()
	gui.row.Visible, gui.none.Visible = any, not any
	parts.done:set({ text = any and "NICE!" or "OK" })
	Ui.choose(parts.done)
end
function Results.close()
	run += 1
	for _, c in cards do c.thumb:set(nil) end
end

function Results.start()
	local newest
	State.on("results", function(r)
		newest = r
		if not r then return end
		Results.nights += 1
		task.wait(CALM)
		if Line.turn("window", { still = function() return newest == r and State.phase ~= "Shop" end }) then Screens.open("Results") end -- too late: nobody wants to know it any more
	end)
end

return Results
