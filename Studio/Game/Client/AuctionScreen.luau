--[[
	REAL OR FAKE - the auction, seen from your bid stand. Left the Guidebook, in the middle the item, right your tools, your secret call and the bids.
	Shows State.lot (for everybody) and State.lotMe (only yours). It opens by itself as soon as you take part and closes when you go or when it is over.
	The practice auction of the tutorial runs in the same screen, there the stamp comes down here. In the big one it comes down on the stage (Stage).
	A computer bidder always has a small plate BOT before its name. After the stamp there are only numbers and no names: nobody shall be laughed at.

	AuctionScreen.start()
	AuctionScreen.parts      real, fake, bid, more, skip, next, exit, tools, guide, line1 .. line3, other (more sentences), low (the plate with the calls or the highest bid): for the hand of the lesson
	AuctionScreen.simple() -> bool             the small auction of the lesson, or his first real one: no tests, no purse, no BIG BID, no row, and the host says nothing
	AuctionScreen.wait({ "skip" } or nil)      lesson: these buttons are not there yet, nil = all of them again. real, fake, skip
	AuctionScreen.low(bool)                    lesson and hints: false = the plate at the bottom is away, a sentence stands there
	AuctionScreen.missed(input)                a finger that came down beside all buttons, on the glass of the item
]]
local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local Game = game:GetService("ReplicatedStorage"):WaitForChild("Game")
local Config, Rules, Lines = require(Game:WaitForChild("Config")), require(Game:WaitForChild("Rules")), require(Game:WaitForChild("Lines"))
local Ui, State, Screens, Bench, Inspector = require(script.Parent.Ui), require(script.Parent.State), require(script.Parent.Screens), require(script.Parent.Bench), require(script.Parent.Inspector)
local Throws = require(script.Parent.Throws)
local Auction = { name = "Auction", mode = true, parts = {} }
local parts = Auction.parts
local LEFT, RIGHT = Bench.LEFT, Bench.RIGHT
local gui = { first = 0 } -- first: so many of my sentences are on the pages before
local bench, lot, mine, shown = nil, nil, nil, {}
local LONG = { inspect = Config.LOT.INSPECT, bid = Config.LOT.BID, reveal = Config.LOT.REVEAL }
local SMALL = 2 -- so many things the small auction has. Who comes back after the first one gets only the second
local CALM = 0.6 -- seconds: so long a new stage does not listen. Where READY was lies I'M OUT, and where REAL was lies BID: a late tap must not become one
local OUT = 1.5 -- seconds: I'M OUT listens even later. Who is alone with computer bidders ends the bids with it at once, so one late tap on READY would take them away from him
local QUICK = 0.2 -- seconds: nobody reads a new price faster than this. Who presses BID earlier still meant the old one
local FOUND = 0.45 -- seconds: a finger that comes down this late after the change has seen where the small REAL and FAKE lie
local WHY = 2 -- so many mistakes of a fake are named after the stamp
local calm = 0 -- until then no button listens
local before = nil -- the bids have just begun: { till, spots = { real = { place, size }, fake = { place, size } }, chosen }, where the two lay until now and where a controller stood
local away = nil -- { the thing on the stage, where it stands }. While its copy floats in front of him nobody needs it, together they look like two
local later, low = {}, true -- buttons that are not there yet (Auction.wait), and is the plate at the bottom there (Auction.low)?

local function practice() return lot and lot.run == "practice" end
local function bot(id) return string.sub(tostring(id), 1, 3) == "bot" end -- a computer bidder has a text, "bot1". A player has a number
function Auction.simple() return practice() or (State.me.extra and State.me.extra.nights or 0) == 0 end
local function aside(model) -- takes the thing off the stage, only on this device. nothing = it is back
	if away then pcall(function() away[1].Parent = away[2] end); away = nil end -- pcall: the server may have taken it away meanwhile
	if model then away = { model, model.Parent }; model.Parent = nil end
end

---------------------------------------------------------------- building
local function button(page, name, o)
	parts[name] = Ui.button(page, o)
	return parts[name]
end
local function call(fake)
	local word, was = fake and "fake" or "real", shown
	if not mine or (was.wish or mine.call) == word then return end
	was.wish, was.words = word, (was.words or 0) + 1 -- on its way to the server. Until the answer is there this is his last word, so he may correct himself also with a slow connection
	local nth = was.words
	Auction.render() -- he sees it at once, and READY listens
	if State.ask("call", { fake = fake }) then Ui.sound("page") end
	if was.words == nth then was.wish = nil end -- only the answer to his last word
	if shown == was then Auction.render() end
end
local function touched(b) -- his finger lies on it just now. The input itself knows that best: a button that goes away under a finger may never hear that the finger is gone
	local is = b.held and b.finger and b.finger.UserInputState
	return is == Enum.UserInputState.Begin or is == Enum.UserInputState.Change
end
local function lay(from, at) -- the bids have just begun, and he still wanted to say REAL or FAKE: he means what lay under his finger a moment ago (controller: where it stood). Only when he has not called yet
	if not lot or lot.stage ~= "bid" or not mine or mine.mine or mine.call or shown.wish or not before or before.said or at > before.till then return end
	for what, q in before.spots do
		local x, y = from.Position.X - q[1].X, from.Position.Y - q[1].Y
		local hit = x >= 0 and y >= 0 and x <= q[2].X and y <= q[2].Y
		if from.KeyCode == Enum.KeyCode.ButtonA then hit = before.chosen == parts[what].gui end
		if hit then return call(what == "fake") end
	end
end
function Auction.missed(i) -- where the big REAL lay, the small buttons of the bids leave gaps. There a finger lands on the glass
	if i.UserInputState == Enum.UserInputState.Begin and (i.UserInputType == Enum.UserInputType.Touch or i.UserInputType == Enum.UserInputType.MouseButton1) then lay(i, os.clock()) end
end
local function late(page, name, o) -- a button whose place means something else in the next stage
	local click, refused = o.click, o.refused
	local function pressed() return parts[name].at or os.clock() end -- a finger that came down in the first moment and is lifted after it is still too early
	local function meant() -- too early for this button. A key says itself if it means REAL or FAKE, and so does a finger that has had time to find the small ones
		local from, at = parts[name].from, pressed()
		if (name == "real" or name == "fake") and (from == "key" or from and before and at >= before.till - CALM + FOUND) then
			if lot and lot.stage == "bid" and mine and not mine.mine then call(name == "fake") end
		elseif from and from ~= "key" then lay(from, at) end
	end
	local function ready() -- I'M OUT listens later than all others
		if name ~= "skip" then return pressed() >= calm end
		return pressed() >= math.max(calm, shown.out or 0) + (lot and lot.stage == "bid" and mine and not mine.lead and OUT - CALM or 0)
	end
	function o.click(me) if ready() then click(me) else meant() end end
	function o.refused() if not ready() then meant() elseif refused then refused() end end
	return button(page, name, o)
end
local cross -- the button that leaves the stage is a cross again, and asks again before it does it
local function out() return shown.skip or mine ~= nil and mine.skip or false end -- he has pressed READY, I'M OUT, GO ON or NEXT
local function sent() return shown.sent ~= nil and shown.sent == (lot.top or 0) end -- his bid is on its way: both bid buttons are gray until the answer is there, or a new price
local function leads() State.say("You are the highest bidder!", "good", "crown", false, function() return mine ~= nil and mine.lead == true end) end -- the message goes as soon as somebody bids more
local function skip() -- the button is dark at once. A no: he may press again
	local key, stage = shown.key, shown.stage
	shown.skip = true
	Auction.render()
	if not State.ask("skip", { n = lot.n, stage = stage, lead = mine.lead }) and shown.key == key and shown.stage == stage then shown.skip = nil; Auction.render() end
end

local function waiting() -- he taps once more. Computer bidders press nothing, so whoever is alone with them waits for nobody: in the small auction, and often in his first real one
	local n = 0
	for _, p in lot and lot.people or {} do if not bot(p.id) then n += 1 end end
	if n > 1 then State.say("Waiting for the others!", "info", "clock") end
end

function Auction.build(root)
	gui.root = root
	local mid = Ui.box(root, { name = "Middle", at = { LEFT, 0 }, box = UDim2.new(1, -LEFT - RIGHT, 1, 0), z = 3 })
	gui.mid = mid
	-- which item, how much time is left
	local head = Ui.plate(mid, { color = "royal", studs = 0.16, round = 16, at = { 14, 8 }, box = UDim2.new(1, -106, 0, 66), name = "Head" })
	gui.head = head
	function cross() gui.sure = nil; parts.exit:set({ text = "", icon = "cross", color = "gray" }) end
	button(mid, "exit", { icon = "cross", isize = 40, color = "gray", at = UDim2.new(1, -14, 0, 8), pin = { 1, 0 }, box = { 72, 66 }, click = function() -- back to my shop. The first tap only asks
		local left = (gui.sure or 0) - os.clock()
		if left > 2.5 then return end -- a double tap: he has not read the question yet
		if left > 0 then cross(); State.ask("leave") return end
		gui.sure = os.clock() + 3
		parts.exit:set({ text = "LEAVE?", icon = false, color = "red" })
		task.delay(3, function() if gui.sure and os.clock() >= gui.sure then cross() end end)
	end })
	gui.title = Ui.text(head, { text = "", size = 27, font = "sign", color = "cream", at = { 14, 3 }, box = UDim2.new(1, -28, 0, 36), fit = true })
	gui.time = Ui.bar(head, { at = UDim2.new(0, 16, 1, -10), pin = { 0, 1 }, box = UDim2.new(1, -32, 0, 16), color = "yellow", stud = 14 })
	-- what the seller says
	gui.bubble = Ui.plate(mid, { color = "cream", studs = 0.1, round = 16, at = UDim2.new(0.5, 0, 0, 80), pin = { 0.5, 0 }, box = UDim2.new(1, -28, 0, 50), name = "Bubble", ink = 3 })
	gui.say = Ui.text(gui.bubble, { text = "", size = 21, color = "ink", ink = false, wrap = true, at = { 12, 3 }, box = UDim2.new(1, -24, 1, -6), line = 0.88, fit = true })
	-- the highest bid, or how many have called
	gui.low = Ui.plate(mid, { color = "navy", clear = 0.08, round = 16, studs = 0.12, at = UDim2.new(0.5, 0, 1, -12), pin = { 0.5, 1 }, box = { 374, 82 }, name = "Low", hide = not low })
	gui.lowtitle = Ui.text(gui.low, { text = "", size = 21, color = "cream", at = { 12, 4 }, box = UDim2.new(1, -24, 0, 24), fit = true })
	gui.who = Ui.box(gui.low, { name = "Who", at = { 12, 2 }, box = UDim2.new(1, -24, 0, 28), hide = true }) -- the same line when a computer bidder is the highest
	Ui.list(gui.who, { side = "x", gap = 6 })
	Ui.text(gui.who, { text = "TOP BID:", size = 21, color = "cream", box = { 98, 28 }, fit = true, order = 1 })
	Ui.text(Ui.plate(gui.who, { name = "Bot", color = "teal", round = 8, ink = 2.5, studs = 0.3, stud = 14, box = { 58, 28 }, order = 2 }), { text = "BOT", size = 21, z = 2, fit = true })
	gui.whoname = Ui.text(gui.who, { text = "", size = 21, color = "cream", align = "left", fit = true, order = 3 })
	gui.lowtext = Ui.text(gui.low, { text = "", size = 34, color = "yellow", at = { 12, 27 }, box = UDim2.new(1, -24, 1, -31), fit = true })
	parts.low = { gui = gui.low }

	local side = Ui.box(root, { name = "Side", at = UDim2.new(1, -12, 0, 12), pin = { 1, 0 }, box = UDim2.new(0, RIGHT - 14, 1, -24), z = 4 })
	gui.side = side
	bench = Bench.new(root, side, {
		has = function(tool) return mine ~= nil and (mine.left > 0 or mine.tests[Config.FINDS[tool]] ~= nil) end, -- everybody may use every tool here, but only some times
		missing = function() State.say("No more tests for this item!", "info", "glass") end,
		test = function(tool) return (State.ask("lotTest", { tool = tool })) end,
	})
	Auction.bench = bench
	bench.glass.InputBegan:Connect(Auction.missed)
	bench:room("low", 100)
	parts.guide, parts.tools = bench.guide, bench.buttons
	gui.left = Ui.plate(side, { color = "navy", clear = 0.08, round = 9, ink = 2.5, studs = 0.12, stud = 14, shine = false, at = UDim2.new(0.5, 0, 0, 72), pin = { 0.5, 0 }, box = { 150, 28 }, name = "Left" }) -- on a plate: the signs of the stage hang behind it
	gui.lefttext = Ui.text(gui.left, { text = "", size = 21, color = "cream", box = UDim2.fromScale(1, 1), z = 2, fit = true })

	-- my call and my bids
	local play = Ui.box(side, { name = "Play" })
	gui.play = play
	late(play, "real", { text = "REAL", icon = "check", isize = 46, size = 30, color = "green", box = UDim2.new(1, 0, 0, 80), key = Enum.KeyCode.R, pad = Enum.KeyCode.ButtonX, click = function() call(false) end })
	late(play, "fake", { text = "FAKE", icon = "cross", isize = 46, size = 30, color = "red", box = UDim2.new(1, 0, 0, 80), key = Enum.KeyCode.F, pad = Enum.KeyCode.ButtonY, click = function() call(true) end,
		refused = leads })
	gui.purse = Ui.text(play, { text = "", size = 21, color = "cream", box = UDim2.new(1, 0, 0, 24), fit = true })
	local function bid(me, price)
		if not price then return end
		local was, top, ok, answer = shown, lot.top or 0, false, "late"
		if (me.at or os.clock()) >= (shown.priced or 0) + QUICK then -- otherwise a new price has come under his finger. He pays only one that he has seen
			was.sent = top
			Auction.render()
			ok, answer = State.ask("bid", { price = price })
			if was.sent == top then was.sent = nil end
			if shown == was then Auction.render() end
		end
		if not ok and answer == "late" and lot and lot.stage == "bid" then State.say("Somebody was faster! Bid again.", "info", "hammer") end
	end
	local function whyNot(price) -- a gray bid button says why
		if not lot or not mine or sent() then return end
		if mine.lead then leads()
		elseif out() then State.say("You are out for this item!", "info", "hammer")
		elseif not price then State.say("Nobody can bid higher!", "info", "hammer")
		else State.say("That is more than you can spend!", "bad", "coin") end
	end
	late(play, "bid", { text = "", small = "BID", size = 31, color = "yellow", box = UDim2.new(1, 0, 0, 82), key = Enum.KeyCode.E, click = function(me) bid(me, lot and lot.small) end, refused = function() whyNot(lot and lot.small) end })
	late(play, "more", { text = "", small = "BIG BID", size = 26, color = "orange", box = UDim2.new(1, 0, 0, 70), key = Enum.KeyCode.Q, pad = Enum.KeyCode.ButtonR1, click = function(me) bid(me, lot and lot.big) end, refused = function() whyNot(lot and lot.big) end })
	late(play, "skip", { text = "READY", size = 23, color = "gray", at = UDim2.new(0, 0, 1, 0), pin = { 0, 1 }, box = UDim2.new(1, 0, 0, 56), key = Enum.KeyCode.X, pad = Enum.KeyCode.ButtonB, click = skip,
		refused = function() if out() then waiting() else State.say("Say REAL or FAKE first!", "info", "stamp") end end })

	-- it is my own item: three sentences
	local own = Ui.box(side, { name = "Own", hide = true })
	gui.own = own
	local card = Ui.paper(own, { box = UDim2.new(1, 0, 0, 118) })
	Ui.text(card, { text = "YOUR ITEM!", size = 27, color = "ink", ink = false, font = "sign", at = { 10, 8 }, box = UDim2.new(1, -20, 0, 34), fit = true })
	gui.owntext = Ui.text(card, { text = "", size = 21, color = "ink", ink = false, wrap = true, line = 0.92, at = { 10, 44 }, box = UDim2.new(1, -20, 1, -52), fit = true, valign = "top" })
	for i = 1, 3 do
		late(own, "line" .. i, { text = "", size = 21, color = i == 1 and "purple" or i == 2 and "blue" or "pink", wrap = true, at = UDim2.new(0, 0, 0, 130 + (i - 1) * 90), box = UDim2.new(1, 0, 0, 82), key = Enum.KeyCode[({ "One", "Two", "Three" })[i]], click = function()
			local was, n = shown, gui.first + i
			was.says = true -- all four are gray until the answer is there: the text filter of Roblox may need a moment
			Auction.render()
			if State.ask("line", { n = n }) then Ui.sound("page") end
			was.says = nil
			if shown == was then Auction.render() end
		end })
	end
	button(own, "other", { text = "OTHERS", icon = "arrow", isize = 40, size = 22, color = "gray", at = { 0, 400 }, box = UDim2.new(1, 0, 0, 66), key = Enum.KeyCode.Q, pad = Enum.KeyCode.ButtonR1, click = function()
		gui.first = gui.first + 3 < #(mine and mine.lines or {}) and gui.first + 3 or 0
		Auction.render()
	end })

	-- afterwards
	local over = Ui.paper(root, { name = "Result", at = UDim2.new(1, -14, 1, -14), pin = { 1, 1 }, box = { 340, 246 }, hide = true, z = 7 }) -- above the stamp of the small auction: on a small phone they meet
	gui.over = over
	gui.overtitle = Ui.text(over, { text = "", size = 30, color = "ink", ink = false, font = "sign", wrap = true, line = 0.88, at = { 14, 8 }, box = UDim2.new(1, -28, 0, 62), fit = true })
	gui.overtext = Ui.text(over, { text = "", size = 21, color = "ink", ink = false, wrap = true, line = 0.95, at = { 14, 72 }, box = UDim2.new(1, -28, 0, 74), fit = true, valign = "top" })
	gui.gains = Ui.box(over, { at = { 10, 148 }, box = UDim2.new(1, -20, 0, 38) })
	Ui.list(gui.gains, { side = "x", gap = 8 })
	late(over, "next", { text = "NEXT", size = 27, color = "blue", at = UDim2.new(1, 0, 0, -10), pin = { 1, 1 }, box = { 180, 66 }, key = Enum.KeyCode.E, click = skip, refused = waiting })
	gui.row = Ui.text(over, { text = "", size = 21, color = "brown", ink = false, at = UDim2.new(0, 12, 1, -8), pin = { 0, 1 }, box = UDim2.new(1, -24, 0, 48), wrap = true, line = 0.9, fit = true })
	-- the big word at the top while the stamp falls
	gui.word = Ui.plate(root, { color = "navy", clear = 0.05, studs = 0.14, round = 20, at = UDim2.new(0.5, 0, 0, 14), pin = { 0.5, 0 }, box = { 470, 78 }, hide = true, z = 6, name = "Word" })
	gui.wordtext = Ui.text(gui.word, { text = "", size = 42, font = "sign", at = { 14, 4 }, box = UDim2.new(1, -28, 1, -8), fit = true })
	gui.why = Ui.box(root, { name = "Why", at = UDim2.new(0.5, 0, 0, 100), pin = { 0.5, 0 }, box = { 470, 90 }, hide = true, z = 6 }) -- and below it what was wrong with the fake: everybody learns from it, also who has only watched
	Ui.list(gui.why, { gap = 6 })
	Throws.build(root)
end

---------------------------------------------------------------- the item
local function bring() -- it can take a moment until all of it is here
	local key = lot.run .. "_" .. lot.n
	if bench.key == key and (bench.look or gui.waits == key) then return end
	bench:open({ key = key, id = lot.id }) -- the Guidebook is there at once
	gui.waits = key
	local function now() return lot ~= nil and lot.run .. "_" .. lot.n == key and Screens.now == "Auction" and (practice() or lot.stage ~= "reveal") end
	local model
	while now() and not model do
		local m
		if practice() then
			local my = Players.LocalPlayer and Players.LocalPlayer.PlayerGui
			local drawer = my and my:FindFirstChild("Looks") or Auction.drawer
			m = drawer and mine and mine.key and drawer:FindFirstChild(mine.key)
		else -- the real thing stands on the stage, everybody looks at a copy of it
			local world = workspace:FindFirstChild("GameWorld")
			local stage = world and world:FindFirstChild("Stage") or Auction.drawer
			m = stage and stage:FindFirstChild("Lot")
			if m and world and m:GetAttribute("N") ~= lot.n then m = nil end
		end
		if m and Inspector.ready(m) then model = m else task.wait(0.1) end
	end
	if gui.waits == key then gui.waits = nil end
	if not model or not now() then return end
	local at
	if not practice() then -- the item floats high over the yard, so the stage can be seen behind it
		local cam = workspace:FindFirstChild("Map")
		for _, name in { "Stage", "Auction stage", "AuctionCam" } do cam = cam and cam:FindFirstChild(name) end
		if cam then at = CFrame.lookAlong(cam.Position + cam.CFrame.LookVector * 9, -cam.CFrame.LookVector * Vector3.new(1, 0, 1)) end
	end
	bench:open({ key = key, id = lot.id, model = model, at = at, top = bench.top, color = "royal" })
	if not practice() then aside(model) end
end

---------------------------------------------------------------- what is shown
local function gain(icon, text, good)
	local f = Ui.plate(gui.gains, { color = good and "real" or "fake", round = 9, ink = 2.5, box = { 36 + #text * 13, 36 }, studs = 0.4, stud = 14 })
	Ui.icon(f, icon, { at = { 2, 2 }, box = { 31, 31 }, z = 3 })
	Ui.text(f, { text = text, size = 20, at = { 31, 0 }, box = UDim2.new(1, -36, 1, 0), z = 3 })
end
local function said(word) -- -> so many have said it, so many of them are computer bidders
	local n, bots = 0, 0
	for id, call in lot.said or {} do
		if call == word then n += 1; if bot(id) then bots += 1 end end
	end
	return n, bots
end
local function others() -- how many were wrong or right, never who
	local fake = lot.truth == "fake"
	local n, bots = said(fake and not lot.busted and "real" or "fake")
	if n == 0 then return fake and "Nobody said a word." or "Nobody was wrong. Wow!" end
	local who = n .. " of " .. lot.callers
	if fake and lot.sellerId and n * 2 <= lot.callers then -- only the players decide about the thing of a player. When it looks wrong together with the computer bidders, they alone are counted
		local against, others = said(lot.busted and "real" or "fake")
		local people = 0
		for _, p in lot.people do if p.id ~= lot.sellerId and not bot(p.id) then people += 1 end end
		if n - bots > against - others then who = people == 1 and "The only player" or n - bots .. " of " .. people .. " players" end -- a tie: the computer bidders have decided
	end
	return who .. (not fake and " did not believe it." or lot.busted and " saw through it!" or " believed it!")
end
local function fooled() -- my fake is sold: whom has it fooled? A bot is called a bot
	local n, bots = said("real")
	if bots == n then return n > 1 and n == lot.callers and "ALL " .. n .. " BOTS!" or n .. (n == 1 and " BOT!" or " BOTS!") end
	if bots == 0 then return n .. (n == 1 and " PERSON!" or " PEOPLE!") end
	return n .. " OF " .. lot.callers .. "!"
end
local function back() -- he has bought a fake: what the market gives him back, and how often it will still do that
	local paid, saves = "You paid " .. Rules.money(lot.price) .. ". ", mine.saves
	if (mine.refund or 0) == 0 then return paid .. "Look twice next time!" end
	return (mine.refund < lot.price and paid or "") .. "The market gives you " .. Rules.money(mine.refund) .. " back."
		.. (saves == nil and "" or saves == 0 and " That was the last time!" or saves == 1 and " 1 more time!" or " " .. saves .. " more times!")
end
local function last() -- the small line at the bottom of the paper: one thing to remember
	local m = mine
	if lot.ran then return "" end
	if practice() then return m.mine and "Real people look closer!" or m.won and "Real people bid more!" or "Look at every line!" end
	if m.saves == Config.AUCTION.refunds - 1 then return "Everybody gets fooled sometimes!" end -- his first one
	if m.easy and lot.price then return Lines.hints.easy end
	if Auction.simple() then return "" end
	local more = lot.n < lot.of and Rules.money(m.next or 0) -- after the last item the row is over
	if (m.row or 0) == 0 then return more and "Next right call: +" .. more or "" end
	return (m.mine and "Your item counts too: " .. m.row .. " in a row!" or m.row .. (m.row == 1 and " right call." or " right calls in a row!")) .. (more and " Next one: +" .. more or "")
end
local function why() -- what was wrong with it, the same plates as on the page of his own things
	Ui.clear(gui.why)
	local n = 0
	for _, list in lot.truth == "fake" and lot.flaws and { Config.SEEN, Config.HIDDEN } or {} do
		for _, what in list do
			if not lot.flaws[what] or n == WHY then continue end
			n += 1
			local f = Ui.plate(gui.why, { name = "Flaw", color = Ui.C.fake:Lerp(Ui.C.white, 0.78), round = 10, ink = 2.5, inkcolor = "fake", shine = false, box = UDim2.new(1, 0, 0, 42), order = n })
			Ui.icon(f, Config.TOOL_OF[what] or "cross", { at = UDim2.new(0, 7, 0.5, 0), pin = { 0, 0.5 }, box = { 30, 30 }, z = 2 })
			Ui.text(f, { text = lot.flaws[what], size = 21, color = "ink", ink = false, at = { 44, 0 }, box = UDim2.new(1, -54, 1, 0), fit = true, z = 2, raw = what == "label" })
		end
	end
	if n > 0 then Ui.show(gui.why, true) end
end
local function result()
	local real, m = lot.truth ~= "fake", mine
	local price, worth = lot.price and Rules.money(lot.price), lot.worth or Rules.price(lot.id)
	local _, bots = said("fake")
	local title, text
	if lot.ran then -- somebody left the game before the stamp
		title, text = "NO SALE!", lot.ran == "seller" and "The seller has left the market." or "The highest bidder has left the market."
	elseif m.mine then
		if lot.busted then title, text = "BUSTED!", "They saw through it. You keep it as a trophy!"
		elseif not real and price then title, text = "YOU FOOLED " .. fooled(), "Sold for " .. price .. "." .. (bot(lot.winnerId) and not practice() and " It comes back as a trophy!" or "") -- a bot keeps nothing
		elseif price then title, text = "SOLD!", "You get " .. Rules.money(m.coins or lot.price) .. "."
		else title, text = "NOBODY WANTED IT", real and "It is back in your back room." or "It is back. Now everybody knows it is fake." end
	elseif m.won then
		if real then title, text = "REAL AND YOURS!", (practice() and "The other " .. bots .. " said FAKE!\n" or "") .. "You paid " .. price .. ". It is worth " .. Rules.money(worth) .. "!"
		elseif lot.busted then title, text = "BUSTED!", "It was fake. You pay nothing!"
		else title, text = "YOU BOUGHT A FAKE!", back() end
	elseif practice() then title, text = "IT WAS REAL!", m.call == "real" and "You were right!" or "The other " .. bots .. " said FAKE" .. (m.call and " too." or "!")
	else
		title = m.right and "YOU WERE RIGHT!" or m.right == false and "WRONG THIS TIME" or "NO CALL"
		text = lot.truth == "odd" and "Factory Error! It is real and worth a fortune." or others()
	end
	gui.overtitle.Text, gui.overtext.Text = title, text
	Ui.clear(gui.gains)
	local pays = m.won and lot.price and lot.price - (m.refund or 0) or 0
	local got = (m.coins or 0) + pays
	if pays <= 0 or got <= 0 or pays >= 10000 then pays, got = 0, m.coins or 0 end -- (five digits: there is no room for two)
	if pays > 0 then gain("coin", "-" .. Rules.money(pays), false) end -- what it has cost him, and what his right call has brought: two numbers. One number for both does not fit to "You paid $25"
	local sold = m.mine and not real and lot.price or 0 -- his fake: the text says "Sold for $90.", so what his row has brought is a second number here too
	if sold > 0 and sold < 10000 and got > sold then gain("coin", "+" .. Rules.money(sold), true); got -= sold else sold = 0 end
	if got ~= 0 then gain(pays + sold > 0 and "check" or "coin", (got > 0 and "+" or "-") .. Rules.money(math.abs(got)), got > 0) end
	if (m.eye or 0) > 0 then gain("eye", "+" .. m.eye, true) end
	gui.row.Text = last()
	-- how it went for me, as a sound. After the stamp and the first of the crowd
	local sound = "page"
	if lot.ran then sound = "page"
	elseif m.mine then sound = lot.busted and "none" or price and (real and "sale" or "sly") or "page" -- busted: the people have said it already
	elseif m.won then sound = real and lot.price <= worth and "win" or (real or lot.busted) and "page" or "bad" -- he has paid more than it is worth: that is nothing to cheer about
	elseif m.right ~= nil then sound = m.right and "good" or "bad" end
	local key = shown.key
	task.delay(lot.ran and 0 or Config.LOT.TELL, function() if shown.key == key and shown.stage == "reveal" then Ui.sound(sound, { step = m.row }) end end)
	gui.word.BackgroundColor3 = Ui.color(lot.ran and "navy" or real and "real" or "fake")
	gui.wordtext.Text = lot.ran and "NO SALE!" or lot.truth == "odd" and "FACTORY ERROR!" or real and "IT IS REAL!" or lot.busted and "FAKE! BUSTED!" or "FAKE! " .. (lot.fooled or 0) .. " FOOLED!"
	Ui.show(gui.word, true)
	if not practice() then why() end -- in the small auction the page of the Guidebook still lies there
	if not practice() and not lot.ran then Throws.offer(lot) end
	task.delay(practice() and 0.5 or 1.4, function()
		if not lot or not (lot.truth or lot.ran) or Screens.now ~= "Auction" then return end
		calm = os.clock() + CALM -- the key for BID is the same as for NEXT
		if shown.key == key then Ui.sound("page", { volume = 0.6 }) end
		Ui.show(gui.over, true)
		Ui.choose(parts.next)
	end)
end

local function layout(stage) -- the call buttons are big while you look, and make room for the bids
	local bids, simple = stage == "bid", Auction.simple()
	for name, y in { real = 0, fake = 88 } do
		local b = parts[name].gui
		if bids then
			b.Size, b.Position = UDim2.new(0.5, -4, 0, 58), UDim2.new(name == "real" and 0 or 0.5, name == "real" and 0 or 4, 1, simple and -242 or -334)
		else b.Size, b.Position = UDim2.new(1, 0, 0, 80), UDim2.new(0, 0, 1, -240 + y) end
		parts[name]:set({ icon = not bids and (name == "real" and "check" or "cross") }) -- side by side there is only room for the word
	end
	gui.purse.Position, parts.more.gui.Position = UDim2.new(0, 0, 1, -270), UDim2.new(0, 0, 1, -150)
	parts.bid.gui.Position, parts.bid.gui.Size = UDim2.new(0, 0, 1, simple and -170 or -242), UDim2.new(1, 0, 0, simple and 100 or 82) -- without a second bid the first one is bigger
	parts.bid.gui.Visible = bids
	gui.purse.Visible, parts.more.gui.Visible = bids and not simple, bids and not simple
end
local function choose() -- where a controller starts: on a button that is there. For his own item he has other buttons, and after the stamp NEXT comes by itself
	for _, name in mine.mine and {} or shown.stage == "inspect" and { "real", "fake", "skip" } or shown.stage == "bid" and { "bid", "skip" } or {} do
		if parts[name].gui.Visible then Ui.choose(parts[name]) return end
	end
	Ui.choose(nil)
end

function Auction.render()
	if not lot or not mine or Screens.now ~= "Auction" or lot.stage == "over" then return end
	local key = lot.run .. "_" .. lot.n
	local stage, simple = lot.stage, Auction.simple()
	for _, name in { "real", "fake", "skip" } do parts[name].gui.Visible = not table.find(later, name) end
	if shown.key ~= key or shown.stage ~= stage then
		local new, said = shown.key ~= key, mine.call or shown.wish -- said = he has called, also when his call is still on its way
		shown = { key = key, stage = stage, top = not new and shown.top or nil, line = not new and shown.line or nil }
		calm = os.clock() + CALM
		gui.word.Visible, gui.over.Visible, gui.why.Visible = false, false, false
		Throws.hide()
		if new then gui.first = 0 end -- the first three of my sentences
		if gui.stamp then gui.stamp:Destroy(); gui.stamp = nil end
		before = stage == "bid" and not new and not mine.mine and { till = calm, spots = {}, chosen = Ui.chosen(), said = said } or nil
		local ends = stage == "reveal" and not new and not mine.mine
		for _, what in (before or ends) and { "real", "fake" } or {} do
			local b = parts[what]
			if before and Ui.seen(b.gui) then before.spots[what] = { b.gui.AbsolutePosition, b.gui.AbsoluteSize } end
			if touched(b) and b.on and (ends or not said) then task.defer(call, what == "fake") end -- his finger lies on it just now. When the bids end he may still change his mind: the server listens until the stamp
		end
		layout(stage)
		choose()
		if stage == "reveal" then if not lot.ran and not lot.truth then Ui.sound("drums") end elseif new then Ui.sound(lot.special and "magic" or "lot") elseif stage == "bid" then Ui.sound("gavel") end
		if stage == "bid" and not new and bench.look and bench:idle() > 2 then bench.look:home() end -- for the bids he sees the whole thing again, unless he is just looking at it
	end
	local looking = stage == "inspect" or stage == "bid"
	-- the item, or the stage
	if looking then task.spawn(bring) elseif not practice() then aside(); bench:close() end
	bench.guide.gui.Visible = looking or practice()
	local tests = looking and not mine.mine and not simple
	bench:tools(tests)
	bench:set({ tests = mine.tests, off = true, flaws = lot.flaws })
	gui.left.Visible = tests and not bench.card.Visible -- bench:set may have opened the card
	gui.lefttext.Text = mine.left == 0 and "No tests left" or mine.left == 1 and "1 test left" or mine.left .. " tests left"
	-- head, sentence, bids
	gui.mid.Visible = looking or practice() and not lot.truth
	parts.exit.gui.Visible = not practice()
	gui.title.Text = practice() and "PRACTICE " .. SMALL - lot.of + lot.n .. " OF " .. SMALL or lot.special and "SPECIAL: " .. string.upper(lot.level) .. "!" or "ITEM " .. lot.n .. " OF " .. lot.of
	gui.title.Size = UDim2.new(1, -28, 0, practice() and 60 or 36)
	gui.time.gui.Visible = not practice() -- there everything waits for him
	gui.head.BackgroundColor3 = Ui.color(lot.special and "gold" or "royal")
	local speaks = lot.line ~= nil and looking and (lot.seller ~= nil or not simple) -- the seller, or the host about a thing of the game
	local whose = looking and lot.seller ~= nil and not mine.mine -- everybody sees from the start whose thing it is, also when he says nothing about it
	gui.bubble.Visible = speaks or whose
	bench.top = (speaks or whose) and 138 or 84 -- the item makes room for what the seller says
	if speaks then gui.say.Text = (lot.seller and lot.seller .. ": " or "") .. lot.line elseif whose then gui.say.Text = "This one is from " .. lot.seller .. "!" end
	if speaks and shown.line ~= lot.line then
		shown.line = lot.line
		Ui.sound("talk", { who = lot.seller or "Ann", text = lot.line })
	end
	local computer = stage == "bid" and lot.top ~= nil and not mine.lead and bot(lot.topId)
	gui.lowtitle.Visible, gui.who.Visible = not computer, computer
	if computer then gui.whoname.Text, gui.whoname.Size = lot.topName, UDim2.fromOffset(#lot.topName * 13, 28) end
	if stage == "bid" then
		gui.lowtitle.Text = lot.top and (mine.lead and "YOU LEAD!" or "TOP BID: " .. (lot.topName or "")) or "FIRST BID"
		gui.lowtext.Text = lot.top and Rules.money(lot.top) or "Who starts?"
		if shown.top ~= lot.top then
			shown.top, shown.priced = lot.top, os.clock()
			if lot.top then Ui.pop(gui.low, 1.14); Ui.sound(mine.lead and "bid" or (shown.lead or shown.passed) and "outbid" or "tick") end -- my bid, somebody goes higher than I, or two others
			shown.passed = nil
		end
		gui.low.BackgroundColor3 = Ui.color(mine.lead and "real" or "navy")
	else
		gui.lowtitle.Text = "SECRET CALLS"
		gui.lowtext.Text = lot.calls .. " of " .. lot.callers
		if shown.calls and lot.calls > shown.calls then Ui.sound("tick", { volume = 0.5 }) end -- one more has decided
		shown.calls = lot.calls
		gui.low.BackgroundColor3 = Ui.color("navy")
	end
	-- my side
	if shown.lead and not mine.lead then shown.skip, shown.passed, shown.out = nil, true, os.clock() + CALM end -- (my part comes before the new bid) he wanted to go on as long as he was the highest. Somebody has gone higher: now he may answer at once. Only GO ON has become I'M OUT under his finger, so that one waits
	shown.lead = mine.lead
	local waits = out()
	parts.next:set({ text = waits and "WAITING ..." or "NEXT", on = not waits, color = waits and "gray" or "blue" })
	gui.play.Visible, gui.own.Visible = looking and not mine.mine, looking and mine.mine == true
	if mine.mine then
		local lines = mine.lines
		gui.owntext.Text = stage == "bid" and "Watch the bids. Shh!" or lot.line and "Good one! They are looking at it." or "Say something nice about it!"
		local choose = lines ~= nil and stage == "inspect" and lot.line == nil
		for i = 1, 3 do
			local words = choose and lines[gui.first + i]
			parts["line" .. i].gui.Visible = words ~= nil and words ~= false
			if words then parts["line" .. i]:set({ text = words, on = not shown.says }) end
		end
		parts.other.gui.Visible = choose and #lines > 3 and not simple
		parts.other:set({ on = not shown.says })
		local first = choose and gui.first or nil
		if shown.first ~= first then shown.first = first; Ui.choose(first and parts.line1) end -- a controller starts at the first sentence, on every page
	else
		local word = shown.wish or mine.call
		parts.real:set({ color = word == "fake" and "gray" or "green", glow = word == "real", on = true })
		parts.fake:set({ color = word == "real" and "gray" or "red", glow = word == "fake", on = not mine.lead })
		local can = (mine.purse or 0)
		gui.purse.Text = "You can spend " .. Rules.money(can)
		local may = not mine.lead and not waits and not sent()
		parts.bid:set({ text = lot.small and Rules.money(lot.small) or "END", on = may and lot.small ~= nil and lot.small <= can, small = mine.lead and "YOU LEAD" or "BID" })
		parts.more:set({ text = lot.big and Rules.money(lot.big) or "END", on = may and lot.big ~= nil and lot.big <= can })
		parts.skip:set({ text = waits and "WAITING ..." or stage == "inspect" and "READY" or mine.lead and "GO ON" or "I'M OUT", on = not waits and (stage == "bid" or word ~= nil), color = not waits and (stage == "inspect" and word or mine.lead) and "blue" or "gray" })
	end
	-- the stamp has come down
	if (lot.truth or lot.ran) and not shown.over then
		shown.over = true
		local function here() return lot and lot.run .. "_" .. lot.n == key and lot.stage == "reveal" and Screens.now == "Auction" end
		local function fallen() -- the words come together with the stamp, not before it
			if not here() then return end
			if practice() then task.delay(Config.LOT.CROWD, Ui.sound, Rules.crowd(lot, mine)) end
			result()
		end
		if lot.ran then result()
		elseif practice() then -- the small one hits after the same breath as the big one on the stage
			task.delay(Config.LOT.FALL - 0.42, function() if here() then Ui.sound("fall") end end)
			task.delay(Config.LOT.FALL - Bench.SLAM, function()
				if not here() then return end
				gui.stamp = Bench.slam(gui.root, lot.truth == "fake" and "FAKE" or "REAL", bench, { sound = "slam", done = fallen })
				if bench.look then bench.look:home() end
			end)
		else task.delay(Config.LOT.FALL, fallen) end -- the big one on the stage
	end
end

function Auction.wait(list)
	list = list or {}
	if table.concat(list, " ") == table.concat(later, " ") then return end
	local before = later
	later = table.clone(list)
	if not lot or not mine or Screens.now ~= "Auction" then return end
	Auction.render()
	for _, name in before do -- what comes now jumps in
		if not table.find(later, name) and Ui.seen(parts[name].gui) then Ui.pop(parts[name].gui, 0.6) end
	end
	local x = GuiService.SelectedObject
	if not (x and Ui.seen(x)) then choose() end -- what he had chosen with his controller is gone. If it is not, nothing moves: he may be about to press it
end
function Auction.low(on)
	low = on
	if gui.low then gui.low.Visible = on end
end

---------------------------------------------------------------- open and close
function Auction.open()
	lot, mine = State.lot, State.lotMe
	if not lot or not mine then Screens.close("Auction") return end
	shown = {}
	Auction.render()
	if not gui.clock then
		gui.clock = RunService.Heartbeat:Connect(function()
			if not lot or not lot.ends or not LONG[lot.stage] or practice() then return end
			local left = math.max(lot.ends - State.now(), 0)
			gui.time:set(math.min(left / LONG[lot.stage], 1), left < 3.5 and "red" or "yellow")
			local s = math.ceil(left) -- the last three seconds tick, but only for somebody who can still do something
			if s == shown.second then return end
			shown.second = s
			if s > 0 and s < 4 and mine and not mine.mine and not out() and (lot.stage == "bid" and not mine.lead or lot.stage == "inspect" and not (shown.wish or mine.call)) then Ui.sound("hurry", { step = 4 - s }) end
		end)
	end
end
function Auction.close()
	if gui.clock then gui.clock:Disconnect(); gui.clock = nil end
	aside()
	if bench then bench:close() end
	if gui.stamp then gui.stamp:Destroy(); gui.stamp = nil end
	gui.over.Visible, gui.word.Visible = false, false
	Throws.hide()
	gui.waits = nil
	cross()
	shown = {}
end

local function news()
	lot, mine = State.lot, State.lotMe
	local on = lot ~= nil and mine ~= nil and mine.run == lot.run and lot.stage ~= "over" and lot.stage ~= "wait"
	if on then
		if mine.n ~= lot.n then return end -- my part of the new item comes in a moment
		if Screens.now ~= "Auction" then Screens.open("Auction") else Auction.render() end
	elseif Screens.now == "Auction" then Screens.close("Auction") end
end
function Auction.start()
	State.on("lot", news)
	State.on("lotMe", news)
end

return Auction
