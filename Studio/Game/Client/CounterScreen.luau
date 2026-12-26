--[[
	REAL OR FAKE - the talk: a customer at your counter, or a thing on a market stall.
	Left the Guidebook, in the middle the item, right what you can do. Shows State.deal (deal:view() of the server) and sends the wish "deal".
	Who has kept a fake finds SEND TO AUCTION! on the receipt (wish "send").

	CounterScreen.start()     opens by itself when a talk begins
	CounterScreen.parts       buttons and rows by name, for the hand of the lesson: guide, buy, offers (the whole row), less, offer, more, no, fake, tools, send, cheap, auction, exit,
	                          and on the receipt: next, fast, normal, slow, tonight (SEND TO AUCTION!)
	CounterScreen.wait({ "buy" } or nil)     lesson and hints: these buttons are not there yet, nil = all of them again
	view.only = { "count", "fake", "send" } (tutorial): only these can be pressed. The names: the rows count, color, label, seams, worn and tools, fake, no, offer, buy, send, cheap
	view.hide = { "offer", "tools" } (the two arranged guests): these are not there. The same names without the rows, and "hearts". Only for the eyes, the server refuses nothing because of it
]]
local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local Game = game:GetService("ReplicatedStorage"):WaitForChild("Game")
local Config, Rules, Lines = require(Game:WaitForChild("Config")), require(Game:WaitForChild("Rules")), require(Game:WaitForChild("Lines"))
local Ui, State, Screens, Bench, Inspector = require(script.Parent.Ui), require(script.Parent.State), require(script.Parent.Screens), require(script.Parent.Bench), require(script.Parent.Inspector)
local Folk, Toasts, Hud = require(script.Parent.Folk), require(script.Parent.Toasts), require(script.Parent.Hud)
local Counter = { name = "Counter", mode = true, parts = {}, DEEP = 8 } -- DEEP = studs: no camera further behind the item. In the first small shop a beam lies over the open back, 9.7 behind it
local parts = Counter.parts
local LEFT, RIGHT = Bench.LEFT, Bench.RIGHT
local gui = {}
local bench, view, busy = nil, nil, false
local offer = 0
local CALM = 0.6 -- seconds: so long a new page does not listen. BUY lies where NEXT was, and an impatient second tap would buy something that nobody has seen
local AFTER = 0.35 -- seconds after the stamp: the sound that says how it went
local QUIET = 1.7 -- seconds after the end of a talk without any message: first he sees what it was, then a new Eye Rank may come
local BLIND = 6 -- seconds: before he can see the thing he cannot buy it. After this time he may, whatever keeps it away
local calm = 0 -- until then no button listens
local seen = false -- the thing is there
local away = nil -- { folder with the light copies on my mat, where it belongs }. While the big one floats there nobody needs them
local asks = nil -- the uid of the fake that is on its way to the auction: the server has not answered yet

local later = {} -- buttons that are not there yet (Counter.wait)
local function hidden(name) return view.hide ~= nil and table.find(view.hide, name) ~= nil end
local function has(name) return (view.only == nil or table.find(view.only, name) ~= nil) and not hidden(name) end -- is there such a button in this talk?
local function may(name) return has(name) and not table.find(later, name) end -- and is it there already?
local function trades() return not (State.me.extra and State.me.extra.trades == false) end -- Roblox does not let everybody trade: who may not cannot bring a fake to the auction

---------------------------------------------------------------- talking to the server
local function act(what, more)
	if busy or not view or view.over then return end
	busy = true
	local data = more or {}
	data.act = what
	Toasts.hush(6)
	local ok, answer = State.ask("deal", data)
	Toasts.hush(view and view.over and QUIET or 0)
	busy = false
	return ok, answer
end
local function wrong(what)
	local before = view and view.hearts
	local ok, reason = act("wrong", { what = what })
	if not ok then if reason == "again" then gui.guide:shake(what) end return end
	local lost = view and before and view.hearts < before
	if lost or view and view.tried[what] then -- nothing is wrong there. It costs a heart, only the two arranged guests take it easy
		Ui.sound(lost and "heart" or "no")
		if bench.look then bench.look:shake() end
		if lost then Ui.shake(gui.hearts.gui) end
		return
	end
	local n = 0
	for _ in view and view.found or {} do n += 1 end
	Ui.sound("find", { step = n }) -- every further mistake one note higher
end

---------------------------------------------------------------- building
local function button(page, name, o)
	for _, key in { "click", "refused" } do
		local fn = o[key]
		o[key] = fn and function(me) if (me and me.at or os.clock()) >= calm then fn(me) end end -- at: a finger counts from the moment it came down
	end
	parts[name] = Ui.button(page, o)
	return parts[name]
end

function Counter.build(root)
	gui.root = root
	-- what he says
	local mid = Ui.box(root, { name = "Middle", at = { LEFT, 0 }, box = UDim2.new(1, -LEFT - RIGHT, 1, 0), z = 2 })
	gui.bubble = Ui.plate(mid, { color = "cream", studs = 0.1, round = 18, at = { 14, 8 }, box = UDim2.new(1, -106, 0, 66), name = "Bubble", ink = 3.5 })
	gui.say = Ui.text(gui.bubble, { text = "", size = 24, color = "ink", ink = false, wrap = true, at = { 14, 4 }, box = UDim2.new(1, -28, 1, -8), line = 0.9, fit = true })
	-- the way out, always. Made before NO THANKS, so the key X means that one as long as it is there
	button(mid, "exit", { icon = "cross", isize = 40, color = "gray", at = UDim2.new(1, -14, 0, 8), pin = { 1, 0 }, box = { 72, 66 }, key = Enum.KeyCode.X, pad = Enum.KeyCode.ButtonB, hint = false, click = function()
		if view and view.over then Screens.close("Counter") else act("aside") end
	end })
	local low = Ui.box(mid, { at = UDim2.new(0.5, 0, 0, 79), pin = { 0.5, 0 }, box = { 300, 30 }, name = "Low" })
	gui.low = low
	Ui.list(low, { side = "x", gap = 12 })
	gui.time = Ui.bar(low, { box = { 120, 20 }, color = "yellow", order = 2 })
	-- the bell rings while you talk: he waits, you go
	button(mid, "auction", { text = "AUCTION", small = "he will wait for you", icon = "hammer", isize = 52, size = 25, color = "royal", at = UDim2.new(0.5, 0, 1, -12), pin = { 0.5, 1 }, box = { 300, 70 }, key = Enum.KeyCode.T, click = function()
		if Hud.stand() and view and view.over then Screens.close("Counter") end -- an open talk is closed by the server, but this page would stay
	end })
	parts.auction.gui.Visible = false

	-- what you can do
	local side = Ui.box(root, { name = "Side", at = UDim2.new(1, -12, 0, 12), pin = { 1, 0 }, box = UDim2.new(0, RIGHT - 14, 1, -24), z = 3 })
	bench = Bench.new(root, side, { wrong = wrong, test = function(tool) return act("test", { what = tool }) end })
	Counter.bench = bench
	gui.guide, parts.guide, parts.tools = bench.guide, bench.guide, bench.buttons

	-- page 1: talking
	local talk = Ui.box(side, { name = "Talk" })
	gui.talk = talk
	button(talk, "fake", { text = "FAKE!", icon = "stamp", isize = 56, size = 36, color = "red", at = UDim2.new(0, 0, 1, -216), pin = { 0, 1 }, box = UDim2.new(1, 0, 0, 78), key = Enum.KeyCode.F, pad = Enum.KeyCode.ButtonY, click = function()
		local ok, reason = act("stamp")
		if not ok and reason == "proof" then Ui.sound("no"); Ui.shake(parts.fake.gui); State.say("Find a mistake first!", "info", "glass") end
	end })
	button(talk, "no", { text = "NO THANKS", size = 23, color = "gray", at = UDim2.new(0, 0, 1, -154), pin = { 0, 1 }, box = UDim2.new(1, 0, 0, 56), key = Enum.KeyCode.X, pad = Enum.KeyCode.ButtonB, click = function() act("refuse") end })
	gui.offers = Ui.box(talk, { name = "Offers", at = UDim2.new(0, 0, 1, -80), pin = { 0, 1 }, box = UDim2.new(1, 0, 0, 68) })
	parts.offers = { gui = gui.offers }
	button(gui.offers, "less", { text = "-", size = 36, color = "blue", box = UDim2.new(0, 48, 1, 0), hint = false, click = function() Counter.step(-1) end })
	button(gui.offers, "offer", { text = "", small = "OFFER", size = 27, color = "blue", at = { 53, 0 }, box = UDim2.new(1, -106, 1, 0), key = Enum.KeyCode.R, pad = Enum.KeyCode.ButtonX, hint = false, click = function()
		if gui.no == offer and os.clock() < gui.rest then return end -- a double tap is one offer. The same price once more would only cost him another heart
		local hearts, price = view and view.hearts, offer
		if act("offer", { price = price }) and view and not view.over then
			gui.no, gui.rest = price, os.clock() + 0.8
			if view.hearts < (hearts or 0) then Ui.sound("heart") end
		end
	end, refused = function() State.say("One moment! Here it comes.", "info", "glass") end })
	button(gui.offers, "more", { text = "+", size = 36, color = "blue", at = UDim2.new(1, 0, 0, 0), pin = { 1, 0 }, box = UDim2.new(0, 48, 1, 0), hint = false, click = function() Counter.step(1) end })
	local function poor()
		if not seen then State.say("One moment! Here it comes.", "info", "glass") return end
		State.say(view and view.full and "Your back room is full!" or "Not enough coins!", "bad", view and view.full and "box" or "coin")
	end
	button(talk, "buy", { text = "BUY", size = 34, color = "green", icon = "coin", isize = 50, at = UDim2.new(0, 0, 1, 0), pin = { 0, 1 }, box = UDim2.new(1, 0, 0, 74), key = Enum.KeyCode.E, click = function() act("buy") end, refused = poor })

	-- page 2: he is caught
	local caught = Ui.box(side, { name = "Caught", hide = true })
	gui.caught = caught
	button(caught, "send", { text = "SEND AWAY", small = "", size = 25, color = "green", at = UDim2.new(0, 0, 1, -96), pin = { 0, 1 }, box = UDim2.new(1, 0, 0, 86), key = Enum.KeyCode.E, click = function() act("send") end })
	button(caught, "cheap", { text = "", small = "to fool the auction", size = 23, color = "purple", at = UDim2.new(0, 0, 1, 0), pin = { 0, 1 }, box = UDim2.new(1, 0, 0, 86), key = Enum.KeyCode.R, pad = Enum.KeyCode.ButtonX, click = function() act("cheap") end, refused = poor })

	-- page 3: it is over
	local over = Ui.box(side, { name = "Over", hide = true })
	gui.over = over
	gui.receipt = Ui.paper(over, { at = { 0, 0 }, box = UDim2.new(1, 0, 0, 176) })
	gui.overtitle = Ui.text(gui.receipt, { text = "", size = 27, color = "ink", ink = false, font = "sign", wrap = true, line = 0.9, at = { 10, 8 }, box = UDim2.new(1, -20, 0, 58), fit = true })
	gui.overtext = Ui.text(gui.receipt, { text = "", size = 21, color = "ink", ink = false, wrap = true, line = 0.95, at = { 10, 68 }, box = UDim2.new(1, -20, 0, 56), fit = true, valign = "top" })
	gui.gains = Ui.box(gui.receipt, { at = UDim2.new(0, 6, 1, -6), pin = { 0, 1 }, box = UDim2.new(1, -12, 0, 40) })
	Ui.list(gui.gains, { side = "x", gap = 8 })
	gui.prices = Ui.box(over, { name = "Prices", at = UDim2.new(0, 0, 1, -82), pin = { 0, 1 }, box = UDim2.new(1, 0, 0, 208) })
	for i, q in { { "fast", "FAST", "green" }, { "normal", "NORMAL", "blue" }, { "slow", "SLOW", "orange" } } do
		button(gui.prices, q[1], { text = "", small = q[2] .. " SALE", size = 27, color = q[3], at = UDim2.new(0, 0, 0, (i - 1) * 70), box = UDim2.new(1, 0, 0, 64), key = Enum.KeyCode[({ "One", "Two", "Three" })[i]], click = function()
			local uid = view.over.uid
			if State.ask("shelve", { uid = uid, price = Counter.price(uid, i) }) then Ui.sound("shelf"); Counter.next() end
		end })
	end
	button(over, "next", { text = "NEXT", size = 30, color = "green", at = UDim2.new(0, 0, 1, 0), pin = { 0, 1 }, box = UDim2.new(1, 0, 0, 74), key = Enum.KeyCode.E, click = function() Counter.next() end })
	-- the fake that he has just kept goes to the auction from here. When it is sent a plate lies in the same place
	local place = { at = UDim2.new(0, 0, 1, -84), pin = { 0, 1 }, box = UDim2.new(1, 0, 0, 86) }
	button(over, "tonight", { text = "SEND TO AUCTION!", icon = "hammer", isize = 52, size = 23, wrap = true, color = "purple", at = place.at, pin = place.pin, box = place.box, hide = true, key = Enum.KeyCode.R, pad = Enum.KeyCode.ButtonX, click = function() Counter.send() end })
	gui.sent = Ui.plate(over, { name = "Sent", color = "royal", studs = 0.16, at = place.at, pin = place.pin, box = place.box, hide = true })
	Ui.icon(gui.sent, "check", { at = UDim2.new(0, 14, 0.5, 0), pin = { 0, 0.5 }, box = { 52, 52 }, z = 2 })
	Ui.text(gui.sent, { text = "Sent!", size = 30, at = { 70, 0 }, box = UDim2.new(1, -84, 1, 0), fit = true, z = 2 })
end

---------------------------------------------------------------- numbers
local function limits()
	local ask = view.ask
	return Rules.round(ask * 0.35), math.max(ask - Rules.step(ask), 1)
end
function Counter.step(by)
	local least, most = limits()
	offer = math.clamp(offer + by * Rules.step(offer), least, most)
	parts.offer:set({ text = Rules.money(offer) })
end
function Counter.price(uid, i) -- FAST, NORMAL, SLOW
	local item = State.items[uid]
	return Rules.round((item and item.worth or Rules.price(view.id)) * Config.PRICE.choices[i])
end

---------------------------------------------------------------- show the talk
local function say(text, me) -- me: I say it myself
	if gui.said == text then return end
	gui.said = text
	if text and text ~= "" and not me then
		local guest = view.kind == "counter" and Folk.at(State.me.plot)
		Ui.sound("talk", { who = view.who or guest and guest:GetAttribute("Look") or "dog", text = text, mood = view.mood })
	end
	gui.say.Text = text or ""
	gui.say.MaxVisibleGraphemes = 0
	Ui.tween(gui.say, math.clamp(#(text or "") * 0.022, 0.1, 0.7), { MaxVisibleGraphemes = utf8.len(text or "") or 0 }, "Linear").Completed:Once(function() gui.say.MaxVisibleGraphemes = -1 end)
	Ui.pop(gui.bubble, 1.06)
end
local function stamp(word, done)
	if gui.stamp then gui.stamp:Destroy() end
	gui.stamp = word and Bench.slam(gui.root, word, bench, { done = done }) or nil
end

local function mat(clear) -- takes the light copies on the counter away, only on this device: also the one the next customer brings while the result still stands here
	if away then pcall(function() away[1].Parent = away[2] end); away = nil end -- pcall: the server may have deleted the folder meanwhile
	local w = clear and view and view.kind == "counter" and workspace:FindFirstChild("GameWorld")
	local f = w and w:FindFirstChild("Counters") and w.Counters:FindFirstChild(tostring(State.me.plot))
	if f then away = { f, f.Parent }; f.Parent = nil end
end
local function place() -- where the item floats, seen from behind the counter
	if view.kind ~= "counter" then return nil end
	local plot = State.me.plot
	local map = workspace:FindFirstChild("Map")
	local shop = map and plot and map.Shops:FindFirstChild("Shop " .. plot)
	local mat, mine, his = shop and shop:FindFirstChild("InspectSpot", true), shop and shop:FindFirstChild("OwnerSpot", true), shop and shop:FindFirstChild("CustomerSpot", true)
	if not (mat and mine and his) then return nil end
	return CFrame.lookAlong(mat.Position + Vector3.new(0, 2.3, 0), (mine.Position - his.Position) * Vector3.new(1, 0, 1))
end
local render
local function bring() -- the model of this talk. It can take a moment until it is here
	local key, late = view.key, os.clock() + BLIND
	local function mine() return view ~= nil and view.key == key and Screens.now == "Counter" end
	while mine() do
		local gui = Players.LocalPlayer and Players.LocalPlayer.PlayerGui
		local drawer = gui and gui:FindFirstChild("Looks") or Counter.drawer
		local model = drawer and drawer:FindFirstChild(key)
		if model and Inspector.ready(model) and mine() then
			mat(true)
			local at = place()
			bench:open({ key = key, id = view.id, model = model, at = at, deep = at and Counter.DEEP, room = view.kind == "counter" and 40 or 0 })
			Ui.sound("lay")
			seen = true
			render()
			return
		end
		if not seen and os.clock() > late then seen = true; render() end
		task.wait(0.1)
	end
end

local function gain(icon, text, good)
	local f = Ui.plate(gui.gains, { color = good and "real" or "fake", round = 9, ink = 2.5, box = { 34 + #text * 12, 34 }, studs = 0.4, stud = 14 })
	Ui.icon(f, icon, { at = { 2, 1 }, box = { 30, 30 }, z = 3 })
	Ui.text(f, { text = text, size = 19, at = { 30, 0 }, box = UDim2.new(1, -34, 1, 0), z = 3 })
end
local OVER = { -- title and text. r = it was real
	bought = function() return "IT IS YOURS!", "Paid " .. Rules.money(view.over.price) .. ". Is it real? Time will tell!" end,
	cheap = function() return "A FAKE FOR " .. Rules.money(view.over.price), "Send it to the auction and fool them all!" end,
	sent = function() return "FAKE CAUGHT!", "Well spotted. The market says thanks." end,
	refused = function(r) return r and "IT WAS REAL" or "IT WAS FAKE!", r and "You can't buy everything." or "Good thing you said no!" end,
	left = function(r) return "GONE!", r and "It was REAL. Look closer next time!" or "It was FAKE!" end,
	time = function(r) return "TOO SLOW!", r and "It was REAL." or "It was FAKE!" end,
	offended = function() return "FACTORY ERROR!", "It came like that from the factory. It was real and worth a fortune!" end,
}
local SOUND = { bought = "pay", cheap = "pay", sent = "win", left = "bad", time = "bad", offended = "bad" } -- how it went, as a sound. After "no thanks": good if it was a fake, and nothing if it was real
local LATER = { "MAYBE LATER", "It stays here. Real or fake? Nobody tells you!" }
local STALL = { refused = LATER, time = LATER, left = { "NOT TODAY!", "This keeper sells you nothing until tomorrow." }, sent = { "FAKE CAUGHT!", "Into the bin with it! You get a reward." } } -- here nobody tells the truth, the thing is still for sale
local function choose() -- where a controller starts: on a button that is there. In the lesson and with the two guests some are missing, or they come later
	local rows = bench.guide.rows
	local row = rows[view.only and view.only[1] or view.tip] or rows.count -- without BUY he first has to look: WRONG! of this line
	for _, b in gui.page == "talk" and { parts.buy, row.button, parts.fake, parts.no } or gui.page == "caught" and { parts.send, parts.cheap } or { parts.tonight, parts.next, parts.normal } do
		if b.gui.Visible then Ui.choose(b) return end
	end
end
local function refind() -- is what he had chosen with his controller gone now? If not, nothing moves: he may be about to press it
	local x = GuiService.SelectedObject
	if not (x and Ui.seen(x)) then choose() end
end
local function tonight() -- may the fake that he has just kept go to the auction? The bell, the clock and his own press change it, so it is looked at again and again
	local o = view and view.over
	if not o then return end
	local uid = o.how == "cheap" and o.uid or false
	local item = uid and State.items[uid]
	local can = item and not State.me.send and (State.phase == "Shop" or State.phase == "Bell") and trades() and Rules.sendable(item)
	gui.sent.Visible = uid and State.me.send == uid and asks ~= uid
	parts.tonight.gui.Visible = uid and (can == true or asks == uid)
end
function Counter.send()
	local uid = view.over.uid
	asks = uid
	parts.tonight:set({ on = false }) -- one press is enough
	local ok = State.ask("send", { uid = uid })
	asks = nil
	parts.tonight:set({ on = true })
	if ok then
		Ui.sound("send")
		if State.phase == "Shop" then State.say(Lines.hints.sent, "good", "hammer") end -- it says that he has to wait for the bell. When the bell rings already he has the button to the auction
	end
	tonight()
	if not (view and view.over and view.over.uid == uid) then return end -- he is somewhere else already
	if gui.sent.Visible then Ui.pop(gui.sent, 0.6) end
	refind()
end
local function finish()
	local o = view.over
	local title, text
	if view.kind == "stall" and STALL[o.how] then title, text = STALL[o.how][1], STALL[o.how][2]
	else title, text = OVER[o.how](o.truth == "real" or o.truth == "odd") end
	local first = view.only ~= nil and o.how == "bought" -- the card of the lesson: he knows that it is real, and he shall sell it
	if first then text = "You paid " .. Rules.money(o.price) .. "." end
	if view.tip == "worn" and o.how == "bought" then text = "You paid " .. Rules.money(o.price) .. ". Real, but old!" end -- the help has said it already, so no question about it now
	gui.overtitle.Text, gui.overtext.Text = title, text
	Ui.clear(gui.gains)
	if (o.coins or 0) ~= 0 then gain("coin", (o.coins > 0 and "+" or "-") .. Rules.money(math.abs(o.coins)), o.coins > 0) end
	if (o.eye or 0) > 0 then gain("eye", "+" .. o.eye, true) end
	if (o.rep or 0) ~= 0 then gain("star", (o.rep > 0 and "+" or "") .. o.rep, o.rep > 0) end
	local sell = o.how == "bought" and o.uid and o.slot
	gui.prices.Visible = sell and true or false
	if sell then for i, n in { "fast", "normal", "slow" } do parts[n]:set({ text = Rules.money(Counter.price(o.uid, i)) }) end end
	parts.next:set({ text = sell and "KEEP IT" or view.kind == "counter" and "NEXT" or "DONE", color = sell and "gray" or "green" })
	parts.next.gui.Visible = not (first and sell)
	tonight()
	local sound = SOUND[o.how] or not o.truth and "page" or o.truth == "fake" and "good" or "none"
	if o.truth and bench.look then bench.look:home() end
	if o.truth and not gui.stamped then -- first the stamp, then the music
		stamp(o.truth == "fake" and "FAKE" or "REAL", function() task.delay(AFTER, function() if view and view.over == o then Ui.sound(sound) end end) end)
	else Ui.sound(sound) end -- he has stamped it himself already
end

local function page(name)
	if gui.page == name then return end
	gui.page, calm = name, os.clock() + CALM
	for _, n in { "talk", "caught", "over" } do gui[n].Visible = false end
	Ui.show(gui[name], true)
	bench:tools(name == "talk" and may("tools"))
	choose()
end

function render()
	local v = view
	if bench.key ~= v.key then
		gui.page, gui.stamped, gui.finished, gui.lastask, offer, seen = nil, false, false, nil, 0, false
		stamp(nil)
		bench:open({ key = v.key, id = v.id }) -- the Guidebook is there at once
		task.spawn(bring)
	end
	bench:set({ found = v.found, tried = v.tried, tests = v.tests, book = v.book, flaws = v.over and v.over.flaws, off = v.over ~= nil or v.stamped, only = v.only })
	say(v.say)
	-- hearts and time
	if not gui.hearts or gui.hearts.n ~= v.most then
		if gui.hearts then gui.hearts.gui:Destroy() end
		gui.hearts = Ui.row(gui.low, { n = v.most, icon = "heart", empty = "heartempty", size = 30, order = 1 })
		gui.hearts.n = v.most
	end
	gui.hearts:set(v.hearts)
	gui.hearts.gui.Visible = not hidden("hearts")
	gui.low.Visible = v.over == nil
	gui.time.gui.Visible = v.ends ~= nil
	for _, name in { "fake", "no", "buy", "send", "cheap" } do parts[name].gui.Visible = may(name) end
	local keep = has("cheap") and trades() and (State.me.coins or 0) >= v.cheap and not v.full
	if not trades() then parts.cheap.gui.Visible = false end
	if not keep and hidden("send") then parts.send.gui.Visible = not table.find(later, "send") end -- who cannot keep the fake can always send it away
	parts.exit.gui.Visible = v.only == nil -- tutorial: this customer has to be served
	bench.bar.Visible = gui.page == "talk" and may("tools")
	-- what you can do
	if v.over and not gui.finished then gui.finished = true; finish() end -- before the page opens: a controller starts on a button that is there
	page(v.over and "over" or v.stamped and "caught" or "talk")
	if v.over then return end
	if v.stamped then
		if not gui.stamped then gui.stamped = true; stamp("FAKE") end
		parts.send:set({ small = "+" .. Rules.money(v.reward) .. " reward" })
		parts.cheap:set({ text = "KEEP " .. Rules.money(v.cheap), on = keep })
		return
	end
	if gui.lastask ~= v.ask then
		if gui.lastask then
			Ui.count(parts.buy.label, gui.lastask, v.ask, function(n) return "BUY " .. Rules.money(n) end, 0.5)
			if v.ask > gui.lastask then Ui.shake(parts.buy.gui) else Ui.pop(parts.buy.gui, 1.08) end -- you pointed at something that is fine: more expensive now
			task.delay(0.25, Ui.sound, v.ask > gui.lastask and "dearer" or "cheaper") -- first the heart or the mistake
		else parts.buy:set({ text = "BUY " .. Rules.money(v.ask) }) end
		gui.lastask = v.ask
		local least, most = limits()
		if offer == 0 or offer > most then offer = math.clamp(Rules.round(v.ask * 0.85), least, most) end
		Counter.step(0)
	end
	parts.buy:set({ on = seen and (State.me.coins or 0) >= v.ask and not v.full })
	parts.offer:set({ on = seen })
	local offers = not v.fixed and has("offer") -- without this row the others stand lower. Not when it only comes later: nothing moves under his finger
	gui.offers.Visible = offers and may("offer")
	parts.no.gui.Position = UDim2.new(0, 0, 1, offers and -154 or -80)
	parts.fake.gui.Position = UDim2.new(0, 0, 1, offers and -216 or -142)
	local proof = false
	for what in v.found do if what ~= "worn" then proof = true end end
	parts.fake:set({ glow = proof, text = proof and "STAMP IT!" or "FAKE!" })
end

function Counter.wait(list)
	list = list or {}
	if table.concat(list, " ") == table.concat(later, " ") then return end
	local before = later
	later = table.clone(list)
	if not view or Screens.now ~= "Counter" then return end
	render()
	for _, name in before do -- what comes now jumps in
		local b = name == "offer" and parts.offers or parts[name]
		if b and b.gui and not table.find(later, name) and Ui.seen(b.gui) then Ui.pop(b.gui, 0.6) end
	end
	refind()
end

---------------------------------------------------------------- open, close, next
local function bell() -- the way to the auction
	local on = view ~= nil and view.only == nil and State.stage()
	if parts.auction.gui.Visible ~= on then
		parts.auction.gui.Visible = on
		bench:room("bell", on and 92 or nil)
		if on then Ui.pop(parts.auction.gui, 0.6) end
	end
	if on then parts.auction:set({ text = State.phase == "Bell" and "AUCTION " .. Rules.clock(State.left()) or "AUCTION IS ON!", small = view.kind == "counter" and "he will wait for you" or "it may be gone then", glow = true }) end -- on a stall everybody can buy it meanwhile
end
function Counter.open()
	view = State.deal
	if not view then Screens.close("Counter") return end
	render()
	if not gui.clock then
		local slow = 0
		gui.clock = RunService.Heartbeat:Connect(function()
			if os.clock() > slow then slow = os.clock() + 0.25; bell(); tonight() end
			if view and view.ends and not view.over then
				local left = math.max(view.ends - State.now(), 0)
				gui.time:set(left / Config.CUSTOMERS.talk, left < Config.CUSTOMERS.talk * 0.2 and "red" or "yellow")
				local s = math.ceil(left)
				if s ~= gui.second then gui.second = s; if s > 0 and s < 4 then Ui.sound("hurry", { step = 4 - s }) end end
			end
		end)
	end
end
function Counter.close()
	if gui.clock then gui.clock:Disconnect(); gui.clock = nil end
	mat(false)
	bench:close()
	stamp(nil)
	view, gui.page, gui.said = nil, nil, nil
end

function Counter.next() -- the next customer comes up while you stay at the counter
	if view and view.kind ~= "counter" then Screens.close("Counter") return end
	local mine = view
	gui.over.Visible = false
	stamp(nil)
	say("Next, please!", true)
	for _ = 1, 9 do
		if view ~= mine or Screens.now ~= "Counter" then return end
		local ok, reason = State.ask("serve")
		if ok then return end
		if reason == "nobody" then break end
		task.wait(0.4)
	end
	if view == mine then Screens.close("Counter") end
end

function Counter.start()
	local function news() if Screens.now == "Counter" and view and not view.over then render() end end
	State.on("coins", news) -- something was sold while he talks: now he can pay
	State.on("extra", news) -- Roblox has said if he may trade
	State.on("send", tonight)
	State.on("deal", function(v)
		if not v then if Screens.now == "Counter" and view and not view.over then Screens.close("Counter") end return end
		view = v
		if Screens.now == "Counter" then render() elseif not v.over then Screens.open("Counter") end
	end)
end

return Counter
