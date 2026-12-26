--[[
	REAL OR FAKE - shows a new player what to do: one short sentence at the bottom, a hand that points at a button, an arrow in the market.
	The server only says which step it is (Server/Tutorial). What comes next inside a step we see from the running talk and from the small auction.
	Where somebody should find out something by himself the hand waits some seconds.

	Tutorial.start()
]]
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Folder = script.Parent
local Ui, State, Screens, Arrow, Bench = require(Folder.Ui), require(Folder.State), require(Folder.Screens), require(Folder.Arrow), require(Folder.Bench)
local Hud, Prompts, Folk, Toasts = require(Folder.Hud), require(Folder.Prompts), require(Folder.Folk), require(Folder.Toasts)
local Counter, Auction = require(Folder.CounterScreen), require(Folder.AuctionScreen)
local Tutorial = {}
local EVERY = 0.12 -- seconds between two looks
local ALLOWED = { -- what else a player can use in a step: buttons at the side, buttons in the market
	robot = { {}, { "serve" } },
	buy = { { "stock" }, { "serve", "shelf" } },
	worn = { { "stock" }, { "serve", "shelf" } },
	stall = { { "stock", "book" }, { "serve", "shelf", "stall" } },
	auction = { { "stock", "book" }, { "shelf" } },
}
local step, shown, since = nil, nil, 0 -- the step, the key of the sentence, since when it stands there
local root, hint, text, count, skip, card, go
local open = false -- the card is there
local asked = false -- the small auction is on its way
local room -- { bench, its space below before our sentence stood there }

---------------------------------------------------------------- where things are
local function marker(name)
	local map, plot = workspace:FindFirstChild("Map"), State.me.plot
	local shop = map and plot and map:FindFirstChild("Shops") and map.Shops:FindFirstChild("Shop " .. plot)
	return shop and shop:FindFirstChild(name, true)
end
local aim -- { place on the stall, its marker }
local function goods() -- the nearest thing on a stall that he can pay
	if aim and aim[1].Parent and not aim[1]:GetAttribute("Sold") then return aim[2] end
	aim = nil
	local live, map = ReplicatedStorage:FindFirstChild("Live"), workspace:FindFirstChild("Map")
	local c = Players.LocalPlayer and Players.LocalPlayer.Character
	local at, best = c and c:GetPivot().Position, math.huge
	for _, s in at and live and map and live.Stalls:GetChildren() or {} do
		local stall = map.Stalls:FindFirstChild("Stall " .. s.Name)
		for _, q in s:GetChildren() do
			local spot = stall and stall:FindFirstChild("PickSlot_" .. q.Name)
			if spot and q:GetAttribute("Id") and not q:GetAttribute("Sold") and (q:GetAttribute("Price") or 0) <= (State.me.coins or 0) and (spot.Position - at).Magnitude < best then
				best, aim = (spot.Position - at).Magnitude, { q, spot }
			end
		end
	end
	return aim and aim[2]
end
local function talk(kind) return State.deal and not State.deal.over and State.deal.kind == kind and State.deal or nil end

---------------------------------------------------------------- what to do now: key, sentence, { ui, side, wait } or { world, up }
local function customer(words) -- nobody is talking
	if Folk.waiting(State.me.plot) then return "serve", words, { world = marker("InspectSpot"), up = 5 } end
	return "comes", "Somebody is coming to your shop ..."
end
local function afterwards() -- the talk is over, its last page still stands there
	local d, p = State.deal, Counter.parts
	if Screens.now ~= "Counter" or not d or not d.over then return end
	if d.over.how == "bought" and d.over.uid and d.over.slot then return "price", "Now sell it! Choose a price.", { ui = p.normal.gui, side = "left" } end
	return "next", d.over.how == "sent" and "Well done! That was a fake." or "Good! Go on.", { ui = p.next.gui, side = "left" }
end
local function wrong(what) return Counter.parts.guide.rows[what].button.gui end

local STEPS = {
	robot = function()
		local d, p = talk("counter"), Counter.parts
		if not d then return customer("Your first customer! Tap SERVE!") end
		if not p.guide then return end
		if d.stamped then return "send", "Send it away. You get a reward!", { ui = p.send.gui, side = "left" } end
		if d.found.count then return "stamp", "You found it! Now stamp it.", { ui = p.fake.gui, side = "left" } end
		return "eyes", "Count its eyes. What does the book say?", { ui = wrong("count"), side = "right", wait = 5 }
	end,
	buy = function()
		local d, p = talk("counter"), Counter.parts
		if d and p.buy then return "buy", "All like in the book? Then it is real. Buy it!", { ui = p.buy.gui, side = "left", wait = 4 } end
		local back
		for _, item in State.items do
			if item.id == "winklo" and item.from == "customer" then
				if type(item.at) == "number" then return "watch", "Somebody wants your card! Watch the shelf." end
				if item.at == "back" then back = item.uid end
			end
		end
		if back and Screens.now == "Stock" then
			local card = Screens.get("Stock").pile.cards[back]
			return "choose", "Tap your card and choose a price.", { ui = card and card.gui, wait = 2 }
		end
		if back and Screens.now == "Item" then return "sale", nil, { ui = Screens.get("Item").parts.normal.gui, side = "above", wait = 1 } end
		if back then return "shelf", "Put your card on the shelf!", { world = marker("ShelfSlot_2"), up = 3.4 } end
		return customer("The next one! Tap SERVE!")
	end,
	worn = function()
		local d, p = talk("counter"), Counter.parts
		if not d or not p.guide then return customer("The next one! Tap SERVE!") end
		if d.found.worn then return "cheaper", "It got cheaper! Now buy it.", { ui = p.buy.gui, side = "left" } end
		return "worn", "It is real. But does it look like new?", { ui = wrong("worn"), side = "right", wait = 5 }
	end,
	stall = function()
		local d = talk("stall")
		if d and Counter.parts.fake then
			for what in d.found do if what ~= "worn" then return "caught", "A mistake! Stamp it and get a reward.", { ui = Counter.parts.fake.gui, side = "left" } end end
			return "decide", "Look for a mistake. Is all of it right? Buy it!"
		end
		return "goods", "Now YOU are the customer. Pick something!", { world = goods(), up = 3.6 }
	end,
	auction = function()
		local lot, mine, p = State.lot, State.lotMe, Auction.parts
		if not lot or not mine or lot.run ~= "practice" or lot.stage == "over" then return "card" end
		if lot.stage == "reveal" or not p.skip then return "drums" end
		if mine.mine then
			if lot.stage == "bid" then return "shh", "Shh! They want your fake." end
			if lot.line then return "looking", "They are looking at it ..." end
			return "line", "This one is YOURS, and it is a FAKE! Fool them!", { ui = p.line1.gui, side = "left" }
		elseif lot.stage == "inspect" then
			if mine.call then return "ready", "Nobody can see your call. Tap READY!", { ui = p.skip.gui, side = "left" } end
			return "call", "Find the mistake. Then say REAL or FAKE!"
		elseif mine.call == "fake" then return "out", "You said FAKE. So do not bid!", { ui = p.skip.gui, side = "left" }
		elseif mine.lead then if mine.skip then return "drums" end return "lead", "You have the highest bid! Tap GO ON.", { ui = p.skip.gui, side = "left" }
		elseif not mine.call then return "sure", "Not sure? Then do not bid!", { ui = p.skip.gui, side = "left" } end -- he has said nothing in time
		return "bid", "You said REAL. Do you want it? Then bid!", { ui = p.bid.gui, side = "left", wait = 3 }
	end,
}

---------------------------------------------------------------- how it looks
local function build()
	root = Ui.layer("Tutorial", 45, "device")
	hint = Ui.plate(root, { color = "cream", studs = 0.2, round = 18, ink = 4, name = "Hint", hide = true, pin = { 0.5, 1 } })
	Ui.icon(hint, "glass", { at = UDim2.new(0, -8, 0.5, 0), pin = { 0, 0.5 }, box = { 66, 66 }, z = 3 })
	text = Ui.text(hint, { text = "", size = 25, color = "ink", ink = false, wrap = true, fit = true, line = 0.92, at = { 58, 6 }, box = UDim2.new(1, -72, 1, -12), z = 3 })
	local tab = Ui.plate(hint, { color = "teal", round = 9, ink = 3, studs = 0.4, stud = 14, at = UDim2.new(0, 60, 0, -14), box = { 58, 26 }, z = 4, name = "Tab" })
	count = Ui.text(tab, { text = "", size = 17, z = 5 })
	local sure = 0
	skip = Ui.button(root, { text = "SKIP", color = "gray", size = 21, at = UDim2.new(0.5, 276, 1, -14), pin = { 0, 1 }, box = { 96, 66 }, hide = true, hint = false, click = function(me)
		if os.clock() < sure then State.ask("tut", { act = "skip" }) return end
		sure = os.clock() + 3
		me:set({ text = "SURE?", color = "red" })
		task.delay(3, function() me:set({ text = "SKIP", color = "gray" }) end)
	end })
	-- the way into the small auction
	local p = Ui.panel(root, { title = "THE AUCTION", icon = "hammer", color = "royal", box = { 540, 292 }, at = UDim2.fromScale(0.5, 0.52), name = "Card", hide = true })
	card = p.gui
	Ui.text(p.body, { text = "Every day the bell rings, and all shops meet at the stage. Somebody always tries to sell a fake!\nTry a small auction first, only for you.", size = 25, wrap = true, line = 1.02, box = UDim2.new(1, 0, 1, -92), fit = true })
	go = Ui.button(p.body, { text = "LET'S GO!", color = "green", size = 32, at = UDim2.fromScale(0.5, 1), pin = { 0.5, 1 }, box = { 290, 80 }, key = Enum.KeyCode.E, click = function()
		asked = true
		if not State.ask("tut", { act = "next" }) then asked = false end
	end })
end

local function look()
	if not step then return end
	local key, words, o = afterwards()
	if not key then key, words, o = STEPS[step]() end
	local mode = Screens.now
	if mode and not Screens.busy() and key ~= "choose" and key ~= "sale" then key, words, o = "out", nil, { ui = Screens.cross(), wait = mode == "Book" and 12 or 3 } end -- a window that he does not need any more: the hand shows the way out
	o = o or {}
	if key ~= shown then
		shown, since = key, os.clock()
		if words then text.Text = words; Ui.pop(hint, 1.07) end
	end
	-- the sentence: at the bottom in the middle, in the big screens between the two sides
	local inside = mode == "Counter" or mode == "Auction"
	local small = Ui.small -- the screens around an item are drawn smaller than this sentence
	local left, free = Bench.LEFT * small, Ui.size.X - (Bench.LEFT + Bench.RIGHT) * small
	hint.Visible = words ~= nil and (mode == nil or inside or key == "choose")
	hint.Size = inside and UDim2.fromOffset(math.min(free - 30, 560), 78) or UDim2.fromOffset(520, 74)
	local under = mode == "Auction" and 94 * small + 10 or 12 -- there lies the highest bid
	hint.Position = inside and UDim2.new(0, left + free / 2, 1, -under) or UDim2.new(0.5, 0, 1, -14)
	local bench = inside and (mode == "Counter" and Counter.bench or Auction.bench) or nil
	if room and (room[1] ~= bench or not hint.Visible) then room[1].low = room[2]; room = nil end -- the sentence is gone, the item gets its room back
	if hint.Visible and bench then -- the item makes room for it
		room = room or { bench, bench.low or 8 }
		bench.low = (under + 78 + 6) / small
	end
	local x = hint.Visible and o.side == "left" and o.ui -- a button beside the sentence: the hand lies over the end of the card, so the words stop before it
	local beside = x and x.AbsolutePosition.Y < hint.AbsolutePosition.Y + hint.AbsoluteSize.Y and x.AbsolutePosition.Y + x.AbsoluteSize.Y > hint.AbsolutePosition.Y
	text.Size = UDim2.new(1, beside and -156 or -72, 1, -12)
	skip.gui.Visible = mode == nil and not card.Visible
	local wants = key == "card" and mode == nil and not asked
	if open ~= wants then
		open = wants
		Ui.show(card, wants)
		if wants then Ui.choose(go) end
	end
	Counter.wait(key == "worn" and "buy" or nil) -- first the scratches, then the price
	-- the hand and the arrow
	Arrow.ui(o.ui and os.clock() - since > (o.wait or 0) and o.ui or nil, o.side)
	Arrow.world(mode == nil and o.world or nil, o.up)
end

function Tutorial.start()
	local clock
	State.on("tut", function(v)
		if type(v) == "number" then return end -- that is me.tut: how many steps are done. Only the message says what to do
		if v then
			if not root then build() end
			if step and step ~= v.step then Ui.sound("done") end
			step, asked = v.step, false
			count.Text = v.n .. " / " .. v.of
			Hud.only(ALLOWED[step][1])
			Prompts.only(ALLOWED[step][2])
			if not clock then
				local last = 0
				clock = RunService.Heartbeat:Connect(function()
					if os.clock() - last > EVERY then last = os.clock(); look() end
				end)
			end
			return
		end
		if not step then return end
		local all = step == "auction" and shown ~= "card" -- he has done all of it, or he skipped it
		step, shown = nil, nil
		if clock then clock:Disconnect(); clock = nil end
		if room then room[1].low = room[2]; room = nil end
		Arrow.off()
		Counter.wait(nil)
		hint.Visible, skip.gui.Visible, card.Visible, open = false, false, false, false
		Hud.only(nil)
		Prompts.only(nil)
		if all then Toasts.big({ title = "WELL DONE!", text = "This shop is yours now!", icon = "shop", color = "yellow" })
		else State.say("Have fun! Look twice before you buy.", "good", "glass") end
	end)
end

return Tutorial
