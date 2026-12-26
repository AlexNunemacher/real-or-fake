--[[
	REAL OR FAKE - the first lesson: what the Coach says and points at in every moment, the card before the small auction, and the way out (SKIP).
	The server only says which of the three steps it is (Server/Tutorial): the robot with three eyes, the real card, the small auction.
	What comes next inside a step we see from the running talk and from the small auction. All sentences stand in Shared/Lines.
	Where he shall find out something by himself the hand waits. Where he is stuck it comes.

	Tutorial.start()
]]
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Game = ReplicatedStorage:WaitForChild("Game")
local SHOPS = require(ReplicatedStorage:WaitForChild("MarketLayout")).SHOPS -- where the shops stand
local Config, Rules, Lines = require(Game:WaitForChild("Config")), require(Game:WaitForChild("Rules")), require(Game:WaitForChild("Lines"))
local Folder = script.Parent
local Ui, State, Screens, Line, Coach = require(Folder.Ui), require(Folder.State), require(Folder.Screens), require(Folder.Line), require(Folder.Coach)
local Prompts, Folk, Toasts, View = require(Folder.Prompts), require(Folder.Folk), require(Folder.Toasts), require(Folder.View)
local Counter, Auction = require(Folder.CounterScreen), require(Folder.AuctionScreen)
local Tutorial = {}
local SAY, STUCK = Lines.lesson, Config.COACH.stuck
local EVERY = 0.12 -- seconds between two looks
local CARD, DUCK = "winklo", "rubaduck" -- the card of step 2, and the fake that he sells in step 3
local PROFIT, COINS = 6, 8 -- seconds: so long "You paid $70 and got $100!" stands there. And so many coins fly
local ENOUGH = 2 -- so many lines he shall look at before he calls something FAKE
local ROWS = { "count", "color", "label", "seams", "worn" } -- the lines of the Guidebook from top to bottom
local AUCTION = { first = SAY.practice, buy = SAY.one, sell = SAY.two } -- the card before the small auction
local step -- the message of the server: { step, n, of }. nil = no lesson
local back = false -- he has come back in the middle of it, and nobody has talked to him yet
local shown, since = nil, 0 -- what the Coach says now, and since when
local root, skip, card, go
local open = false -- the card is there
local asked = false -- the small auction is on its way, or it is over
local profit -- { words, till }: his card is sold
local seen = false -- the camera has turned to the shelf already
local lay -- his card: we have seen it in the back room while the three prices stood there

---------------------------------------------------------------- where things are
local function marker(name)
	local map, plot = workspace:FindFirstChild("Map"), State.me.plot
	local shop = map and plot and map:FindFirstChild("Shops") and map.Shops:FindFirstChild("Shop " .. plot)
	return shop and shop:FindFirstChild(name, true)
end
local function counter() -- where his customer stands. A weak phone has forgotten his shop when he is far away from it: then the big arrow gets the place out of the plan of the market, and he finds his way back
	local real, q = marker("InspectSpot"), SHOPS[State.me.plot]
	if real or not q then return real end
	local cf = q.cf * CFrame.new(4, 4.7, 4.2) * CFrame.Angles(0, math.pi, 0) -- there it is in every shop, on every level
	return { CFrame = cf, Position = cf.Position }
end
local function row(bench, what) return bench.guide.rows[what].gui.Tap end -- he taps on a line, not on its WRONG!
local function lines(bench) -- -> how many lines he has tapped, and the first one that he has not
	local n, open = 0, nil
	for _, what in ROWS do if bench.asked[what] then n += 1 else open = open or what end end
	return n, open and row(bench, open)
end
local function words(sheet) -- everything that can be read there now
	local out = {}
	for _, x in sheet:GetDescendants() do if x:IsA("TextLabel") and x.Text ~= "" and Ui.seen(x) and not x:FindFirstAncestorWhichIsA("TextButton") then table.insert(out, x.Text) end end
	return table.concat(out, " ")
end

---------------------------------------------------------------- what to do now: the o of Coach.say, or nothing. o.off = these buttons of the auction have to wait
local function customer(key) -- nobody is talking
	local here = { world = counter(), up = 5 }
	if Folk.waiting(State.me.plot) then
		here.key = back and "again" or key
		here.text = SAY[here.key]
		return here
	elseif key == "serve" then return { key = "comes", text = SAY.comes } end
	here.key = "soon" -- the second one is on his way
	return here
end
local function receipt(d, p) -- the talk is over, its last page still stands there
	if d.over.how ~= "bought" or not Ui.seen(p.normal.gui) then return { key = "next page", ui = p.next.gui, side = "left" } end
	local item = State.items[d.over.uid]
	if item and item.at == "back" then lay = item.uid
	elseif lay == d.over.uid then -- he has thought about it so long that the server has put it onto the shelf itself. This page has no other way out, so it closes
		Screens.close("Counter")
		return nil
	end
	return { key = "price", text = SAY.price, ui = p.normal.gui, side = "left" }
end

local STEPS = {
	robot = function(d, p)
		if not d then return customer("serve") end
		if d.stamped then return { key = "send", text = Lines.fill(SAY.send, { price = Rules.money(d.reward) }), ui = p.send.gui, side = "left" } end
		if d.found.count then return { key = "stamp", text = SAY.stamp, ui = p.fake.gui, side = "left" } end
		local bench = Counter.bench
		if not bench.asked.count then return { key = "count", text = SAY.count, ui = row(bench, "count"), side = "above" } end
		if shown ~= "wrong" and (shown ~= "book" or os.clock() - since < Coach.time(SAY.book)) then return { key = "book", text = SAY.book } end -- the robot has turned its eyes to him: does he see it himself?
		return { key = "wrong", text = SAY.wrong, ui = bench.guide.rows.count.button.gui, side = "right" }
	end,
	buy = function(d, p)
		if d then return { key = "buy", text = SAY.buy, ui = p.buy.gui, side = "left", think = true } end
		for _, item in State.items do
			if item.id ~= CARD or item.from ~= "customer" then continue end
			if type(item.at) ~= "number" then return nil end -- it lies in the back room. The server puts it on the shelf in a moment
			if not Screens.now and not seen then
				seen = true
				local place = marker("ShelfSlot_" .. item.at)
				if place then View.show(place.Position) end
			end
			return { key = "watch", text = SAY.watch }
		end
		return customer("next")
	end,
	auction = function()
		local lot, mine, p = State.lot, State.lotMe, Auction.parts
		if not lot or not mine or lot.run ~= "practice" or lot.stage == "over" or not p.skip then return not asked and { key = "card" } or nil end
		local function hand(key, ui) return { key = key, text = SAY[key], ui = ui, side = "left" } end
		if lot.stage == "reveal" then
			if mine.mine and not lot.truth then return { key = "shh", text = SAY.shh } end
			if mine.skip or not Ui.seen(p.next.gui) then return nil end
			return { key = "sheet", ui = p.next.gui, side = "left", wait = Coach.time(words(p.next.gui.Parent)) }
		elseif mine.mine then
			if lot.stage == "inspect" and not lot.line and Ui.seen(p.line1.gui) then return hand("own", p.line1.gui) end
			return { key = "shh", text = SAY.shh }
		elseif mine.skip then return nil -- he has decided, the others have not
		elseif lot.stage == "bid" then
			if mine.lead then return hand("lead", p.skip.gui) end
			if mine.call == "fake" then return hand("out", p.skip.gui) end
			if not mine.call then return hand("silent", p.skip.gui) end
			if not lot.small or lot.small > (mine.purse or 0) then return { key = "poor", ui = p.skip.gui, side = "left" } end -- nobody can bid higher, or he cannot pay it. Not the button itself: it is gray too while his bid is on its way
			return hand("bid", p.bid.gui)
		end
		local n, open = lines(Auction.bench)
		local off = mine.call ~= "real" and n < ENOUGH and { "skip" } or nil -- this one is real. Nobody says FAKE without a look into the book
		if mine.call == "fake" and off then return { key = "unsure", text = SAY.unsure, ui = open, side = "above", think = true, off = off } end
		if mine.call then return hand("ready", p.skip.gui) end
		if Auction.bench:idle() < STUCK then return { key = "look", text = SAY.look, off = off } end
		if off then return { key = "line", text = SAY.line, ui = open, side = "above", off = off } end
		return hand("real", p.real.gui)
	end,
}
local function now()
	if profit and os.clock() < profit.till then return { key = "profit", text = profit.words } end
	profit = nil
	local d, p = Screens.now == "Counter" and State.deal or nil, Counter.parts
	if State.deal and not State.deal.over then
		back = false
		if not d or not p.next then return nil end -- the talk opens in this moment
	end
	if d and d.over then return receipt(d, p) end
	return STEPS[step.step](d, p)
end

---------------------------------------------------------------- the card and the way out
local function build()
	root = Ui.layer("Tutorial", 45, "device")
	local sure = 0
	skip = Ui.button(root, { name = "Skip", text = "SKIP", color = "gray", size = 21, box = { 96, 66 }, hide = true, hint = false, click = function(me)
		local left = sure - os.clock()
		if left > 2.5 then return end -- a double tap: he has not read the question yet
		if left > 0 then State.ask("tut", { act = "skip" }) return end
		sure = os.clock() + 3
		me:set({ text = "SURE?", color = "red" })
		task.delay(3, function() me:set({ text = "SKIP", color = "gray" }) end)
	end })
	local p = Ui.panel(root, { title = "THE AUCTION", icon = "hammer", color = "royal", box = { 540, 330 }, at = UDim2.fromScale(0.5, 0.5), name = "Card", hide = true })
	card = p.gui
	Ui.text(p.body, { text = AUCTION.first, size = 25, color = "yellow", box = UDim2.new(1, 0, 0, 30), fit = true })
	local both = Ui.box(p.body, { name = "Both", at = { 0, 34 }, box = UDim2.new(1, 0, 0, 136) })
	for i, q in { { "Buy", AUCTION.buy, "REAL", "real" }, { "Sell", AUCTION.sell, "FAKE", "fake" } } do
		local f = Ui.plate(both, { name = q[1], color = "navylight", studs = 0.14, round = 14, at = UDim2.fromScale((i - 1) * 0.5, 0), box = UDim2.new(0.5, -6, 1, 0) })
		if q[1] == "Sell" then Ui.thumb(f, DUCK, { at = UDim2.new(0.5, -46, 0, 2), pin = { 0.5, 0 }, box = { 84, 78 } }) else Ui.icon(f, "bag", { at = UDim2.new(0.5, -46, 0, 2), pin = { 0.5, 0 }, box = { 78, 78 } }) end
		local sign = Ui.plate(f, { name = "Sign", color = q[4], round = 9, ink = 2.5, studs = 0.4, stud = 14, at = UDim2.new(0.5, 50, 0, 26), pin = { 0.5, 0 }, box = { 84, 34 }, z = 3 })
		Ui.text(sign, { text = q[3], size = 21, z = 4 })
		Ui.text(f, { text = q[2], size = 22, wrap = true, line = 0.92, at = { 8, 82 }, box = UDim2.new(1, -16, 0, 50), fit = true })
	end
	go = Ui.button(p.body, { name = "Go", text = "LET'S GO!", color = "green", size = 32, at = UDim2.fromScale(0.5, 1), pin = { 0.5, 1 }, box = { 290, 76 }, key = Enum.KeyCode.E, click = function()
		if asked then return end -- a second tap: the small auction is on its way already
		asked = true
		if not State.ask("tut", { act = "next" }) then asked = false end
	end })
end
local function showCard(on)
	if open == on then return end
	open = on
	Ui.show(card, on)
	if not on then return end
	local both = card.Body.Both
	local left = (State.me.first and State.me.first.lot or 0) == 1 -- he has bought already, only his duck is left
	both.Buy.Visible = not left
	both.Sell.Position = UDim2.fromScale(left and 0.25 or 0.5, 0)
	Ui.choose(go)
end

---------------------------------------------------------------- again and again
local function look()
	local o = now()
	local key = o and o.key
	if shown ~= key then shown, since = key, os.clock() end
	Line.took("hint", EVERY * 4) -- whatever the server has to say comes after the lesson: nobody can read two things at once
	local walks = Screens.now == nil
	showCard(walks and key == "card")
	-- under the card, or beside the sentence. The first step is the shortest one, there nobody needs it
	skip.gui.Visible = walks and step.n > 1 and not asked
	skip.gui.AnchorPoint, skip.gui.Position = Vector2.new(open and 0.5 or 0, 1), UDim2.new(0.5, open and 0 or 276, 1, -14)
	local d = State.deal
	Counter.wait(step.step == "robot" and not (d and d.found.count) and { "fake" } or nil) -- first the mistake, then the stamp
	Auction.wait(o and o.off or nil)
	if o and key ~= "card" then
		o.tab = step.n .. " / " .. step.of
		Coach.say("lesson", o)
	else Coach.clear("lesson") end
end

function Tutorial.start()
	local clock
	State.on("sold", function(v)
		if not step or step.step ~= "buy" or v.id ~= CARD then return end
		Toasts.fly(COINS)
		Ui.sound("sale")
		if v.paid then profit = { words = Lines.fill(SAY.profit, { paid = Rules.money(v.paid), price = Rules.money(v.price) }), till = os.clock() + PROFIT } end
	end)
	State.on("tut", function(v)
		if type(v) == "number" then return end -- that is me.tut: how many steps are done. Only the message says what to do
		if v then
			if not root then build() end
			if step and step.step ~= v.step then Ui.sound("done") end
			if not step then
				back = v.again == true
				if Screens.now and not Screens.busy() then Screens.close() end -- he looked into a window when it began anew
			end
			step, asked, seen = v, false, false
			Prompts.only(v.step == "auction" and {} or { "serve" })
			if not clock then
				local last = 0
				clock = RunService.Heartbeat:Connect(function()
					if os.clock() - last > EVERY then last = os.clock(); look() end
				end)
			end
			return
		end
		if not step then return end
		step, shown, profit, lay = nil, nil, nil, nil
		if clock then clock:Disconnect(); clock = nil end
		showCard(false)
		skip.gui.Visible = false
		Coach.clear("lesson")
		Counter.wait(nil)
		Auction.wait(nil)
		Prompts.only(nil)
		View.show(nil)
		Line.took("hint", 0)
	end)
end

return Tutorial
