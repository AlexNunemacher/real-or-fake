--[[
	REAL OR FAKE - what costs Robux: looks and show, nothing that helps to win (Config.OFFERS, Server/Offers). The prices come live from Roblox, they are not the same in every country.
	An offer that has no number at Roblox yet says SOON! and cannot be bought.

	Screens.open("Offers", "looks" or "show" or the id of an offer)      two pages. "host" opens the page of the host: his music, his lights, his turn
	Screens.open("Card", "kit")      one offer on a small card. It comes by itself, once (watch)
	OffersScreen.start()
	OffersScreen.watch()             waits for the right moment for the card: he has seen an auction of this visit to its end, something good has happened to him in it,
	                                 and nothing bad: he has not bought a fake, and his own fake was not caught. The winners go first, and it asks Line. When the moment has gone it waits for the next auction
	OffersScreen.price(offer) -> text or nil        waits
	OffersScreen.info(offer), OffersScreen.prompt(offer), OffersScreen.people()       ask Roblox. A test can replace them
	OffersScreen.closed(asset, bought)              the window of Roblox is closed. Bought: the button stays gray until the server says that it is his
	OffersScreen.wait(seconds)                      a test can make it shorter
	OffersScreen.parts      looks, show: the tabs      <id>: the button of an offer      music_<id>, lights_<id>, turn, back: the page of the host
]]
local MarketplaceService, Players = game:GetService("MarketplaceService"), game:GetService("Players")
local Game = game:GetService("ReplicatedStorage"):WaitForChild("Game")
local Config = require(Game:WaitForChild("Config"))
local Ui, State, Screens, Sounds, Line = require(script.Parent.Ui), require(script.Parent.State), require(script.Parent.Screens), require(script.Parent.Sounds), require(script.Parent.Line)
local Offers = { name = "Offers", mode = false, parts = {}, wait = task.wait }
local Card = { name = "Card", mode = false, parts = {}, since = 0 }
Offers.card = Card
local parts, SHOW = Offers.parts, Config.SHOW
local ROBUX = utf8.char(0xE002) -- the sign of Robux, every font of Roblox has it
local TAB, GAP, ROW, BUY = 66, 8, 106, 206 -- the tabs, the room between things, one offer, its button
local EARLY = 0.3 -- the press that opened this window must not press a button in it too
local SUDDEN = 0.6 -- a card comes without a press of his. What he presses in the first moment was meant for something else
local AGAIN = 5 -- seconds: so often an open window looks again. Is there a price now, is somebody new here?
local LATE = 30 -- seconds: so long something that is paid may be on its way to us. After that he can press again
local STUCK = 20 -- seconds: Roblox has not said that its window is closed. When he opens this one again, he can press again
local FRESH = 300 -- seconds: so long a price is good
local AFTER, LIFE = 2, 60 -- seconds: the winners of the auction ask for their place before the card does. And after so long nobody remembers what was so good
local PAGES = {
	{ name = "looks", title = "LOOKS", icon = "star", color = "pink", key = Enum.KeyCode.Q, pad = Enum.KeyCode.ButtonL1 },
	{ name = "show", title = "SHOW", icon = "mic", color = "purple", key = Enum.KeyCode.E, pad = Enum.KeyCode.ButtonR1 },
}
local NOTE = "Only looks and fun. Nothing here helps you win!"
local gui = { lists = {}, rows = {} }
local now, since, hosting = PAGES[1], 0, false -- the page, since when the window is open, the page of the host is open
local picks = { music = SHOW.music[1].id, lights = SHOW.lights[1].id } -- what I want at my show
local busy, asked -- the offer whose window of Roblox is open, or that the server thinks about, or that is paid and on its way, and when he has pressed it
local had, paid -- how much of it he had before, and when he has paid
local prices = {} -- [asset] = { text or false = not for sale, when }
local render, choose

local function me() return State.me.extra or { throws = 0, hosts = 0, owns = {}, show = {}, look = {}, waits = 0 } end
local list = {}
for _, q in Config.OFFERS do list[q.id] = q end

---------------------------------------------------------------- Roblox
function Offers.info(q) return MarketplaceService:GetProductInfoAsync(q.asset, q.kind == "pass" and Enum.InfoType.GamePass or Enum.InfoType.Product) end
function Offers.prompt(q)
	if q.kind == "pass" then MarketplaceService:PromptGamePassPurchase(Players.LocalPlayer, q.asset) else MarketplaceService:PromptProductPurchase(Players.LocalPlayer, q.asset) end
end
function Offers.people() return #Players:GetPlayers() end
function Offers.price(q)
	if q.asset == 0 then return nil end
	local p = prices[q.asset]
	if not p or os.clock() - p[2] > FRESH then
		local ok, info = pcall(Offers.info, q)
		if ok and info then
			p = { info.IsForSale and info.PriceInRobux and ROBUX .. " " .. info.PriceInRobux or false, os.clock() }
			prices[q.asset] = p
		end
	end
	return p and p[1] or nil
end
local function ask() -- the prices, one after the other, and again as long as this window is open: sometimes Roblox does not answer at once
	local mark = since
	local function open() return Screens.now == "Offers" and since == mark end
	while open() do
		for _, q in Config.OFFERS do
			if q.asset ~= 0 and table.find(me().show, q.id) and open() then
				local before = prices[q.asset]
				Offers.price(q)
				if prices[q.asset] ~= before then render() end
			end
		end
		render() -- somebody may have come or gone, a show needs some players
		Offers.wait(AGAIN)
	end
end

local function tries(v, q) return v.trial ~= nil and v.trial[q.id] == true end -- a free trial: his until he leaves. The price stays, so he can keep it
local function has(q) -- another answer than before: he has got it
	local v = me()
	return q.id == "host" and v.hosts or q.throws and not q.once and v.throws or tostring(v.owns[q.id]) .. tostring(tries(v, q))
end
local function free() -- the buttons wake up again
	local b = hosting and parts.turn or parts[busy]
	busy, paid = nil, nil
	render()
	if Screens.now ~= "Offers" then return end
	if b and Ui.seen(b.gui) then Ui.choose(b) else choose() end -- a controller has lost its place under the window of Roblox
end
function Offers.closed(asset, bought) -- whether he has it now the server says, with the next news about me
	local q
	for _, x in Config.OFFERS do if x.asset == asset and asset ~= 0 then q = x end end
	if not q then return end
	if not bought and q.id == "host" then State.tell("offer", { act = "stop" }) end -- somebody else can have his turn
	if busy ~= q.id then return end
	if not bought or has(q) ~= had then free() return end
	local mark = os.clock() -- it is on its way. A button that is green again now would sell it to him twice
	paid = mark
	render()
	task.spawn(function()
		Offers.wait(LATE)
		if paid == mark then free() end
	end)
end
local function place(v) return v.turn or (v.waits or 0) + 1 end -- when I would host
local function buy(q)
	if busy or os.clock() - since < EARLY then return end
	busy, had, paid, asked = q.id, has(q), nil, os.clock()
	render()
	local read = place(me())
	local ok, real = State.ask("offer", { act = "buy", id = q.id, music = picks.music, lights = picks.lights })
	if ok and q.id == "host" and real > read then -- he has to know that before he pays
		ok = false
		State.say("Somebody was faster! Look at your turn again.", "info", "mic")
	end
	if ok then ok = pcall(Offers.prompt, q) end
	if not ok then Offers.closed(q.asset, false) end
end

---------------------------------------------------------------- one offer
local function wear(q) -- on or off
	if busy then return end
	busy, asked = q.id, os.clock()
	if State.ask("offer", { act = "wear", id = q.id }) then Ui.sound("page") end
	busy = nil
	render()
end
local function press(q)
	local v = me()
	if q.id == "host" then hosting = true; render(); choose() return end
	if v.owns[q.id] and not tries(v, q) then if q.wear then wear(q) end return end
	buy(q)
end
local function sorry(q, few) -- why a gray button does nothing
	local p = prices[q.asset]
	if busy then if paid then State.say("It is on its way!", "info", q.icon) end return end
	State.say(few or q.asset ~= 0 and p == nil and "One moment, please!" or "This comes soon!", "info", q.icon)
end
local function buildRow(q, i)
	local row = Ui.plate(gui.lists[q.page], { name = q.id, color = "navylight", studs = 0.3, box = UDim2.new(1, -14, 0, ROW), order = i })
	Ui.icon(row, q.icon, { at = UDim2.new(0, 10, 0.5, 0), pin = { 0, 0.5 }, box = { 80, 80 }, z = 2 })
	local words = Ui.box(row, { name = "Words", at = UDim2.new(0, 102, 0.5, 0), pin = { 0, 0.5 }, box = UDim2.new(1, -102 - BUY - 22, 0, 84), z = 2 })
	Ui.text(words, { name = "Title", text = string.upper(q.name), size = 29, color = "yellow", align = "left", box = UDim2.new(1, 0, 0, 31), fit = true })
	local does = Ui.text(words, { name = "Does", text = q.text, size = 23, color = "cream", align = "left", wrap = true, fit = true, at = { 0, 32 }, box = UDim2.new(1, 0, 0, 52) })
	local place = Ui.box(row, { name = "Place", at = UDim2.new(1, -8, 0.5, 0), pin = { 1, 0.5 }, box = UDim2.new(0, BUY, 1, -14), z = 2 })
	parts[q.id] = Ui.button(place, { name = "Buy", icon = "check", isize = 44, box = UDim2.fromScale(1, 1), size = 36, color = "green", click = function() press(q) end,
		refused = function() sorry(q) end })
	local have = Ui.plate(place, { name = "Have", color = "navydark", round = 12, ink = 3, shine = false })
	Ui.icon(have, "check", { at = UDim2.new(0, 8, 0.5, 0), pin = { 0, 0.5 }, box = { 48, 48 }, z = 2 })
	Ui.text(have, { text = "YOURS!", size = 28, at = { 58, 0 }, box = UDim2.new(1, -64, 1, 0), z = 2, fit = true })
	gui.rows[q.id] = { gui = row, does = does, have = have }
end
local function drawRow(q, v)
	local row, b, p = gui.rows[q.id], parts[q.id], prices[q.asset]
	local trial, plan = tries(v, q), ROBUX .. " " .. q.robux
	local owns = v.owns[q.id] == true and not trial
	row.gui.Visible = table.find(v.show, q.id) ~= nil
	row.does.Text = trial and "You try it until you leave. Do you want to keep it?" or q.throws and not q.once and v.throws > 0 and q.text .. " You have " .. v.throws .. "." or q.text
	row.have.Visible = owns and not q.wear
	b.gui.Visible = not row.have.Visible
	if owns then
		local on = v.look[q.wear] == q.id
		b:set({ text = on and "ON" or "OFF", small = on and "take it off" or "put it on", icon = on and "check" or false, color = on and "real" or "navy", on = busy == nil })
	elseif q.id == "host" and (v.hosts > 0 or v.turn) then b:set({ text = "MY SHOW", small = "", icon = false, color = "purple", on = true, glow = v.turn == nil })
	elseif paid and busy == q.id then b:set({ text = "COMING!", small = "", icon = false, color = "green", on = q.id == "host", glow = false })
	elseif q.asset == 0 or p and p[1] == false then b:set({ text = "SOON!", small = plan, icon = false, on = q.id == "host", glow = false })
	else b:set({ text = p and p[1] or "...", small = "", icon = false, color = "green", on = q.id == "host" or busy == nil and p ~= nil, glow = false }) end
end

---------------------------------------------------------------- the page of the host
local function choice(parent, what, i, q, count) -- one kind of music, or of light
	local first = q.colors and Color3.fromRGB(table.unpack(q.colors[1])) or Ui.color("teal")
	local b = Ui.button(parent, { name = what .. "_" .. q.id, text = q.name, size = 24, color = first, at = UDim2.new((i - 1) / count, 0, 0, 0), box = UDim2.new(1 / count, -8, 1, 0), click = function()
		if picks[what] == q.id then return end
		picks[what] = q.id
		if what == "music" then Sounds.try("music_" .. q.id) end
		render()
		if me().turn then State.ask("offer", { act = "host", music = picks.music, lights = picks.lights }) end -- I stand in the line already: only the choice is new
	end })
	for n, c in q.colors or {} do Ui.plate(b.face, { color = Color3.fromRGB(table.unpack(c)), round = 7, ink = 2, shine = false, at = UDim2.new(0.5, (n - (#q.colors + 1) / 2) * 18, 1, -7), pin = { 0.5, 1 }, box = { 14, 14 }, z = 5 }) end
	if q.colors then b.label.Size = UDim2.new(1, -8, 1, -20) end
	parts[what .. "_" .. q.id] = b
end
local function buildHost(body)
	local page = Ui.box(body, { name = "Host", hide = true })
	gui.host = page
	local left = Ui.box(page, { name = "Left", box = UDim2.new(1, -306, 1, 0) })
	for i, q in { { "music", "YOUR MUSIC" }, { "lights", "YOUR LIGHTS" } } do
		local y = (i - 1) * 118
		Ui.text(left, { text = q[2], size = 25, color = "yellow", align = "left", at = { 4, y }, box = UDim2.new(1, -8, 0, 30) })
		local row = Ui.box(left, { name = q[1], at = { 0, y + 34 }, box = UDim2.new(1, 0, 0, 72) })
		for n, x in SHOW[q[1]] do choice(row, q[1], n, x, #SHOW[q[1]]) end
	end
	parts.back = Ui.button(left, { name = "Back", text = "BACK", size = 25, color = "gray", at = { 0, 246 }, box = { 170, 66 }, pad = Enum.KeyCode.ButtonL1, click = function() hosting = false; Sounds.try(nil); render(); choose() end })
	local card = Ui.paper(page, { name = "Card", at = UDim2.new(1, 0, 0, 0), pin = { 1, 0 }, box = UDim2.new(0, 292, 0, 226) })
	Ui.icon(card, "mic", { at = { 10, 8 }, box = { 76, 76 }, z = 2 })
	Ui.text(card, { text = "YOUR SHOW!", size = 29, color = "ink", ink = false, font = "sign", align = "left", wrap = true, line = 0.9, at = { 92, 10 }, box = UDim2.new(1, -102, 0, 72), fit = true, z = 2 })
	Ui.text(card, { text = "Your name hangs over the stage, and you stand at the big desk!", size = 22, color = "ink", ink = false, wrap = true, fit = true, line = 0.94, at = { 14, 88 }, box = UDim2.new(1, -28, 0, 72), z = 2 })
	gui.turn = Ui.text(card, { name = "Turn", text = "", size = 23, color = "fake", ink = false, wrap = true, fit = true, line = 0.92, at = { 14, 164 }, box = UDim2.new(1, -28, 0, 54), z = 2 })
	parts.turn = Ui.button(page, { name = "Take", text = "", size = 31, color = "green", at = UDim2.new(1, 0, 0, 236), pin = { 1, 0 }, box = { 292, 76 }, click = function()
		if me().hosts > 0 then
			if busy then return end
			busy, asked = "host", os.clock()
			if State.ask("offer", { act = "host", music = picks.music, lights = picks.lights }) then Ui.sound("win") end
			busy = nil
			render()
		else buy(list.host) end
	end, refused = function()
		render() -- perhaps somebody has come in this second, then he can press again
		if me().turn or parts.turn.on then return end
		local p = prices[list.host.asset]
		sorry(list.host, p and p[1] and Offers.people() < SHOW.least and "A show needs " .. SHOW.least .. " players here!")
	end })
end
local function drawHost(v)
	for _, what in { "music", "lights" } do
		for _, q in SHOW[what] do parts[what .. "_" .. q.id]:set({ glow = picks[what] == q.id }) end
	end
	local p, n = prices[list.host.asset], place(v)
	local few = Offers.people() < SHOW.least
	gui.turn.Text = v.turn and (n == 1 and "You host the next auction!" or "You host in " .. n .. " auctions!")
		or v.hosts == 0 and few and "It needs " .. SHOW.least .. " players here." or n == 1 and "Your turn: the next auction!" or "Your turn: in " .. n .. " auctions."
	if v.turn then parts.turn:set({ text = "IN LINE!", small = "", on = false })
	elseif v.hosts > 0 then parts.turn:set({ text = "TAKE MY TURN", small = "", on = busy == nil })
	elseif paid and busy == "host" then parts.turn:set({ text = "COMING!", small = "", on = false })
	elseif list.host.asset == 0 or p and p[1] == false then parts.turn:set({ text = "SOON!", small = ROBUX .. " " .. list.host.robux, on = false })
	else parts.turn:set({ text = p and p[1] or "...", small = "", on = busy == nil and p ~= nil and not few }) end
end

---------------------------------------------------------------- the window
function choose(q) -- where a controller starts: at the offer q, or at the first one with a button
	if hosting then Ui.choose(parts["music_" .. picks.music]) return end
	if q and gui.rows[q.id].gui.Visible and parts[q.id].gui.Visible then Ui.choose(parts[q.id]) return end
	for _, q in Config.OFFERS do if q.page == now.name and gui.rows[q.id].gui.Visible and parts[q.id].gui.Visible then Ui.choose(parts[q.id]) return end end
	Ui.choose(parts[now.name])
end
local function turn(p)
	if now == p or os.clock() - since < EARLY then return end
	now = p
	render()
	choose()
end
function Offers.build(root)
	local panel = Ui.panel(root, { title = "EXTRAS", icon = "gift", color = "pink", at = UDim2.new(0.5, 0, 0.5, 14), box = UDim2.new(1, -44, 1, -52), close = function() Screens.close("Offers") end, also = Enum.KeyCode.B })
	Ui.make("UISizeConstraint", panel.gui, { MaxSize = Vector2.new(980, 520) })
	gui.panel = panel
	local pages = Ui.box(panel.body, { name = "Pages" })
	gui.pages = pages
	for i, p in PAGES do
		parts[p.name] = Ui.button(pages, { name = p.title, text = p.title, icon = p.icon, isize = 56, size = 28, color = p.color, at = { (i - 1) * 214, 0 }, box = { 204, TAB }, key = p.key, pad = p.pad, click = function() turn(p) end })
		local scroll = Ui.scroll(pages, { name = p.name, at = { 0, TAB + GAP + 2 }, box = UDim2.new(1, 8, 1, -TAB - GAP - 2) })
		Ui.pad(scroll, { 4, 4, 4, 8 })
		Ui.list(scroll, { gap = GAP + 2 })
		gui.lists[p.name] = scroll
	end
	gui.note = Ui.text(pages, { name = "Note", text = NOTE, size = 24, wrap = true, fit = true, at = { 436, 4 }, box = UDim2.new(1, -442, 0, TAB - 8) })
	gui.empty = Ui.text(pages, { name = "Empty", text = "Come to your first auction. Then you find more here!", size = 30, color = "cream", wrap = true, at = { 40, TAB + 40 }, box = UDim2.new(1, -80, 0, 120), hide = true })
	for i, q in Config.OFFERS do buildRow(q, i) end
	buildHost(panel.body)
	State.on("extra", function() if paid and has(list[busy]) ~= had then free() else render() end end) -- here it is
	State.on("phase", function() render() end)
end

function render()
	if Screens.now ~= "Offers" then return end
	local v = me()
	gui.pages.Visible, gui.host.Visible = not hosting, hosting
	gui.panel.title.Text = hosting and "HOST A SHOW" or "EXTRAS"
	if hosting then drawHost(v) return end
	local some = false
	for _, q in Config.OFFERS do
		drawRow(q, v)
		if q.page == now.name and gui.rows[q.id].gui.Visible then some = true end
	end
	gui.empty.Visible = not some
	for _, p in PAGES do
		gui.lists[p.name].Visible = p == now
		parts[p.name]:set({ color = p == now and p.color or "navylight" })
	end
end
function Offers.open(what)
	since = os.clock()
	local q = list[what]
	now = (q and q.page or what) == "show" and PAGES[2] or PAGES[1]
	hosting = what == "host"
	if busy and not paid and since - asked > STUCK then busy = nil end
	render()
	if q and not hosting then
		gui.lists[now.name].CanvasPosition = Vector2.zero
		task.defer(function() -- a tap on a card leads to exactly this offer
			local row, scroll = gui.rows[q.id].gui, gui.lists[now.name]
			scroll.CanvasPosition = Vector2.new(0, math.max(row.AbsolutePosition.Y - scroll.AbsolutePosition.Y - 8, 0))
			Ui.pop(row, 1.05)
			if Screens.now == "Offers" and not hosting then choose(q) end -- a button outside of the picture cannot be chosen, so not before
		end)
	else choose() end
	State.tell("offer", { act = "open" })
	task.spawn(ask)
end
function Offers.close() Sounds.try(nil) end

---------------------------------------------------------------- one offer on a card
function Card.build(root)
	local function shut() if os.clock() - Card.since > SUDDEN then Screens.close("Card") end end
	local panel = Ui.panel(root, { title = "", icon = "gift", color = "pink", box = { 580, 330 }, close = shut })
	Card.panel = panel
	Card.icon = Ui.icon(panel.body, "gift", { at = { 6, 14 }, box = { 150, 150 } })
	Card.text = Ui.text(panel.body, { text = "", size = 27, color = "cream", wrap = true, fit = true, at = { 170, 10 }, box = UDim2.new(1, -176, 0, 156) })
	Card.parts.view = Ui.button(panel.body, { name = "View", text = "VIEW", size = 30, color = "green", at = UDim2.new(1, 0, 1, 0), pin = { 1, 1 }, box = UDim2.new(0.5, -8, 0, 72), key = Enum.KeyCode.E, click = function() if os.clock() - Card.since > SUDDEN then Screens.open("Offers", Card.id) end end })
	Card.parts.no = Ui.button(panel.body, { name = "No", text = "NOT NOW", size = 26, color = "gray", at = UDim2.new(0, 0, 1, 0), pin = { 0, 1 }, box = UDim2.new(0.5, -8, 0, 72), click = shut })
end
function Card.open(id)
	local q = list[id]
	Card.id, Card.since = id, os.clock()
	Card.panel.title.Text = string.upper(q.name)
	Card.icon.Image = Ui.ICONS[q.icon] or Ui.ICONS.gift
	Card.text.Text = q.text
	Ui.choose(Card.parts.view)
	State.tell("offer", { act = "seen" })
end

function Offers.watch()
	local good, hurt = false, false -- what this auction has brought him
	local turn = 0 -- goes up: a card that is still waiting comes too late
	local function off() turn += 1 end
	local function stamp() -- the news for him and the news for everybody come one after the other: they count only when both are about the same thing
		local v, mine = State.lot, State.lotMe
		if not v or not mine or not v.truth or v.run ~= "big" or mine.run ~= v.run or mine.n ~= v.n then return end
		hurt = hurt or mine.mine and v.busted == true or mine.won and v.price ~= nil and v.truth == "fake" -- no price: it was caught before he had to pay
		good = good or mine.right or v.price ~= nil and (mine.won or mine.mine)
	end
	State.on("lot", stamp)
	State.on("lotMe", stamp)
	State.on("phase", function(phase) if phase == "Bell" then good, hurt = false, false; off() end end)
	State.on("toast", function(v) if v.kind == "bad" then off() end end) -- never right after something that hurts
	State.on("back", off)
	State.on("results", function(r) -- the auction is over, and he was there until the end
		off()
		if not r or hurt or not good then return end
		local mine = turn
		Offers.wait(AFTER)
		if Line.turn("card", { life = LIFE, still = function() return mine == turn and me().card ~= nil end }) then Screens.open("Card", me().card) end
	end)
end
function Offers.start()
	Offers.watch()
	MarketplaceService.PromptGamePassPurchaseFinished:Connect(function(player, asset, bought) if player == Players.LocalPlayer then Offers.closed(asset, bought) end end)
	MarketplaceService.PromptProductPurchaseFinished:Connect(function(id, asset, bought) if id == Players.LocalPlayer.UserId then Offers.closed(asset, bought) end end)
end

return Offers
