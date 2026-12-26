--[[
	REAL OR FAKE - a child in front of the test device (Device.luau, the whole server). It reads the sentence on the plate as slowly as a 9 year old and then does what the hand shows.
	Where nothing shows him anything he waits: if the game does not help him then, the test says where he is stuck. A helper, no test.

	local c = Child.new(t, { fast = 5, seed = 1 })     the time of the server runs 5 times faster than ours, and so do the reading and the patience of the hand
	c.d                                                the device
	c.how = { call = "fake",                           he presses this in the small auction where the hand shows REAL. "none": nothing at all
	          wild = 0.3,                              with this chance he presses any button that he sees instead of the right one
	          street = false }                         he does not press the big button with the goal
	c:live(300, till) -> bool                          lives at most 300 seconds of the server, until till() is true. Otherwise the test fails and says where he is stuck
	c:again(change)                                    he leaves and comes back on the same device. change(data) = what is different in his saved game meanwhile
	c:words() -> text                                  the sentence that stands there now        c.hand, c.side, c.place        the button under the hand, the marker under the big arrow
	c.log = { sentence, ... }    c:heard("SERVE!")     everything he has read, one after the other, and [Name] for every window       c.did = { [name of the button] = n }
	c:diary() -> text                                  what he has read and > pressed, with the time of the server in seconds since the beginning
	c:turned()                                         he turns the thing in front of him
]]
local Server, Game = game:GetService("ServerScriptService").Game, game:GetService("ReplicatedStorage").Game
local Client = game:GetService("StarterPlayer").StarterPlayerScripts.Game
local Device = require(script.Parent.Device)
local Child = {}
Child.__index = Child
local SCREENS = { "Counter", "Auction", "Look", "Stock", "Item", "Tonight", "Book", "Tools", "Upgrade", "Daily", "Results", "Settings", "Travel", "Offers", "Open", "Back" }
local TIMES = { "act", "think", "word", "stuck", "seen", "rest", "calm", "life" } -- of Config.COACH: seconds of our clock
local NEXT = 0.3 -- seconds of ours between two things he does
local NOT = { SKIP = true, ["SURE?"] = true } -- what the wild one leaves alone: it would be the end of the lesson

function Child.new(t, o)
	local Config = require(Game.Config)
	local c = setmetatable({ t = t, fast = o.fast or 5, how = {}, log = {}, story = {}, did = {}, rng = Random.new(o.seed or 1), late = 0, lost = 0, idle = os.clock(), said = "", clock = 0 }, Child)
	for _, k in TIMES do Config.COACH[k] /= c.fast end
	local function before(d) -- not earlier: State takes the functions of Net when it is loaded, and Device has its own ones
		c.d, c.Config = d, Config
		local Arrow, View = require(Client.Arrow), require(Client.View)
		function Arrow.ui(gui, side) c.hand, c.side = gui, side end
		function Arrow.world(x) c.place = x end
		function View.show() end -- it would take the camera of Studio
		c.start = d.now
		d.Screens.on(function(name, mode) if name and not mode then c:note("[" .. name .. "]") end end)
		d.never = Instance.new("BindableEvent").Event
		function d.Ui.choose(b) c.chosen = b end -- where a controller starts: the main button of a window
		local Inspector = require(Client.Inspector)
		Inspector.ready = function() return true end
		c.Counter, c.Auction, c.Coach, c.Folk = d.Screens.get("Counter"), d.Screens.get("Auction"), require(Client.Coach), require(Client.Folk)
		-- in the game the server puts the things there. Here nothing is drawn, only something has to be there
		local function thing(name)
			if d.drawer:FindFirstChild(name) then return end
			local x = Instance.new("Model")
			x.Name, x.Parent = name, d.drawer
		end
		for _, s in { c.Counter, c.Auction, d.Screens.get("Daily"), d.Screens.get("Look") } do s.drawer = d.drawer end
		thing("Lot")
		d.State.on("deal", function(v) if v and v.key then thing(v.key) end end)
		d.State.on("lotMe", function(v) if v and v.key then thing(v.key) end end)
		d.Screens.add(d.Screens.get("Offers").card)
		-- as in Main.client, without what draws in the world
		for _, name in { "Hud", "Line", "Toasts", "Prompts", "CounterScreen", "AuctionScreen", "ResultsScreen", "DailyScreen", "OffersScreen", "OpenScreen", "BackScreen", "Coach", "Tutorial", "Hints" } do
			local x = require(Client[name])
			if name == "DailyScreen" then x.start({ CharacterAdded = d.never, CharacterRemoving = d.never }) elseif x.start then x.start() end -- there is no player with a body here
		end
	end
	Device.new(t, { screens = SCREENS, start = "all", before = before })
	return c
end

---------------------------------------------------------------- eyes
function Child:words()
	local p = self.Coach.parts
	return p.plate and p.plate.Visible and self.d.Ui.seen(p.plate) and p.words.Text or ""
end
function Child:tell(text) table.insert(self.story, string.format("%d %s", self.d.now - self.start, text)) end
function Child:note(text) table.insert(self.log, text); self:tell(text) end
function Child:diary() return table.concat(self.story, " | ") end
function Child:heard(text) for _, x in self.log do if string.find(x, text, 1, true) then return true end end return false end
function Child:pointing() -- the button under the hand, when it can be seen
	local x = self.hand
	if type(x) == "function" then x = x() end
	return x and x.Parent and self.d.Ui.seen(x) and x or nil
end
function Child:where() -- for the message when he is stuck
	local d, x = self.d, self:pointing()
	local deal, lot, mine = d.State.deal, d.State.lot, d.State.lotMe
	return string.format("words %q, hand on %s, arrow over %s, screen %s, step %s, talk %s, lot %s, phase %s, day %s", self:words(), x and x:GetFullName() or "nothing", tostring(self.place), tostring(d.Screens.now),
		tostring(d.State.me.tut), deal and (deal.id .. (deal.over and " over" or "") .. (deal.tip and " " .. deal.tip or "")) or "none",
		lot and (lot.run .. " " .. lot.n .. " " .. lot.stage .. (mine and mine.mine and " mine" or mine and mine.call and " call " .. mine.call or "")) or "none", tostring(d.State.phase), tostring(d.State.day))
end

---------------------------------------------------------------- hands
local function name(b) return b.label and b.label.Text ~= "" and b.label.Text or b.gui.Name end -- what stands on it now
function Child:press(b)
	local k = name(b)
	self.did[k] = (self.did[k] or 0) + 1
	self:tell("> " .. k)
	self.d.press(b)
end
function Child:turned()
	for _, s in { self.Counter, self.Auction } do if s.bench and s.bench.look then s.bench.look.moved = os.clock() end end
	self.did["turn"] = (self.did["turn"] or 0) + 1
end
function Child:tap(x) -- what the hand points at
	local d, parts, how = self.d, self.Auction.parts, self.how
	if self.side == "over" then self:turned() return true end
	local b = d.buttons[x]
	if b then
		if parts.real and b == parts.real and how.call == "fake" then b = parts.fake end
		if parts.real and b == parts.real and how.call == "none" then return false end
		if not b.on then return false end -- not ready yet, he looks again
		self:press(b)
		return true
	end
	for _, s in { self.Counter, self.Auction } do -- a line of the Guidebook
		for what, row in s.bench and s.bench.guide.rows or {} do
			if row.gui == x or row.gui:FindFirstChild("Tap") == x then
				s.bench.guide.o.look(what)
				self.did["line " .. what] = (self.did["line " .. what] or 0) + 1
				return true
			end
		end
	end
	local row = self.Counter.parts.offers
	if row and row.gui == x then self:press(self.Counter.parts.offer) return true end
	self.t.ok(false, "the hand points at something that nobody can press: " .. x:GetFullName())
	return false
end
function Child:walk() -- the big arrow
	local x, d = self.place, self.d
	local prompts = workspace:FindFirstChild("GamePrompts")
	local function there(kind) for _, q in prompts and prompts:GetChildren() or {} do if q.Name == kind and q:FindFirstChildWhichIsA("ProximityPrompt").Enabled then return true end end return false end
	if x.Name == "InspectSpot" then
		if not self.Folk.waiting(d.State.me.plot) or not there("serve") then return false end
		self.did["SERVE!"] = (self.did["SERVE!"] or 0) + 1
		return d.State.ask("serve")
	end
	local slot = string.match(x.Name, "^PickSlot_(%d+)$")
	if slot then return d.State.ask("stall", { stall = string.gsub(x.Parent.Name, "^Stall ", ""), slot = tonumber(slot) }) end
	return false
end
function Child:show() -- a real auction: nobody shows him everything
	local State, p, how = self.d.State, self.Auction.parts, self.how
	local lot, mine = State.lot, State.lotMe
	local Ui = self.d.Ui
	local function go(b) if b and b.on and Ui.seen(b.gui) then self:press(b) return true end return false end
	if lot.stage == "inspect" then
		if mine.mine then return go(p.line1) end
		if not mine.call then return go(how.call == "fake" and p.fake or how.call == "real" and p.real or self.rng:NextNumber() < 0.5 and p.real or p.fake) end
		return go(p.skip)
	elseif lot.stage == "bid" then
		if mine.mine or mine.lead then return false end
		if mine.call == "real" and self.rng:NextNumber() < 0.6 and go(p.bid) then return true end
		return go(p.skip)
	elseif lot.stage == "reveal" then return go(p.next) end
	return false
end
function Child:poke() -- the wild one: anything
	local list = {}
	for gui, b in self.d.buttons do
		if gui.Parent and b.on and not NOT[name(b)] and b.o.click and self.d.Ui.seen(gui) then table.insert(list, b) end
	end
	if #list == 0 then return false end
	table.sort(list, function(a, b) return a.gui:GetFullName() < b.gui:GetFullName() end)
	self:press(list[self.rng:NextInteger(1, #list)])
	return true
end

---------------------------------------------------------------- one thing after the other
function Child:act()
	local d, now = self.d, os.clock()
	local State, Screens, Ui = d.State, d.Screens, d.Ui
	local text = self:words()
	if text ~= self.said then -- a child reads first
		self.said = text
		if text ~= "" then
			local _, n = string.gsub(text, "%S+", "")
			self:note(text)
			self.late = now + n * self.Config.COACH.word
		end
	end
	if now < self.late then return end
	self.late = now + NEXT
	local did = false
	if self.how.wild and self.rng:NextNumber() < self.how.wild then did = self:poke()
	else
		local x = self:pointing()
		local practice = State.lot and State.lot.run == "practice"
		if self.hand and not x then -- while a window opens or closes that is fine
			self.lost += 1
			if self.lost > 12 then self.t.ok(false, "the hand points at a button that is not there. " .. self:where()); self.lost = 0 end
			return
		end
		self.lost = 0
		if x then did = self:tap(x)
		elseif self.chosen and self.chosen.gui.Parent and self.chosen.on and Ui.seen(self.chosen.gui) and not Screens.busy() then did = true; self:press(self.chosen) -- the main button of a window
		elseif Screens.now == "Auction" and State.lot and State.lotMe and not practice then did = self:show()
		elseif Screens.now == nil and self.place then did = self:walk()
		elseif Screens.now == nil and self.how.street ~= false then
			local goal, g = require(Client.Hud).parts.goal, State.me.goal
			if goal and g and (g.go == "shop" or g.go == "stand") and Ui.seen(goal.gui) then did = true; self:press(goal) end
		elseif Screens.now == "Counter" and State.deal and State.deal.over and now - self.idle > 1.5 and Ui.seen(self.Counter.parts.next.gui) then did = true; self:press(self.Counter.parts.next) -- an ordinary customer is gone
		end
	end
	if did then self.idle = now end
end
function Child:live(seconds, till)
	local d, t = self.d, self.t
	local stop, last = d.now + seconds, os.clock()
	while not till() do
		task.wait(); t.breathe()
		local dt = math.min(os.clock() - last, 0.25) -- when Studio stood still, the day did too
		last = os.clock()
		local lot, me = d.State.lot, d.State.me
		local speed = lot and lot.run ~= "practice" and d.State.lotMe and 2 or self.fast -- the real auction waits for nobody
		if me.first and not me.first.open and (me.tut or 0) >= self.Config.LEARNED then speed = 1 end -- the window at the end of the lesson waits for a second of OUR clock. No customer may overtake it
		d.run(dt * speed)
		if d.now > stop then t.ok(false, "he is stuck. " .. self:where()) return false end
		self:act()
	end
	return true
end

---------------------------------------------------------------- he leaves and comes back
function Child:again(change)
	local d = self.d
	local Net, Store, Profiles = require(Game.Net), require(Server.Store), d.m.Profiles
	Profiles.leave(d.me)
	d.Screens.close()
	Net.send(d.me, "tut", false)
	if change then Store.open("Players_v1"):update("User_" .. d.me.UserId, function(old) local data = old or Profiles.new(); return change(data) or data end) end
	Profiles.enter(d.me)
	local _, all = Net.ask("hello")
	d.State.items = all.items
	for _, k in { "me", "deal", "lot", "lotMe", "daily", "results" } do d.State.set(k, all[k] or nil) end
	for _, k in { "tut", "open", "away" } do if all[k] then Net.send(d.me, k, all[k]) end end -- things that happen once
	self.said, self.chosen = "", nil
	return all
end

return Child
