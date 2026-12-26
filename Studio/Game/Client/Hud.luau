--[[
	REAL OR FAKE - what is always on the screen while you walk around: coins, reputation, the clock of the market day, the big buttons and the goal.
	Coins, stars and clock lie in the bar of the Roblox buttons, so a phone keeps its whole picture.

	WHAT IS THERE   A beginner does not get everything at once. During the lesson there are only his coins. After it: ITEMS, gear, the goal, and MY SHOP whenever he is far away from it.
	                AUCTION and BOOK come after his first two customers (AUCTION earlier when the auction can be reached now), EXTRAS after his first real auction.
	                A button that is there stays for this visit. One that comes later jumps in, and never behind a window: he shall see it.
	THE CORNERS     with fingers the big buttons stand in the upper half, the thumbs are at the bottom. With a mouse or a controller they stand in the lower corners, because Roblox puts the chat and the list
	                of all players into the upper ones, over everything of ours. With one player the list ends just above AUCTION, with three it lies on it.
	THE GOAL        what he could do next (me.goal, Server/Progress). A tap leads there. When it is about the auction it is purple.
	                His first real auction goes before all other goals as long as he can still go there, and AUCTION leads straight to the stage then.

	Hud.start()
	Hud.parts          coins, stars, clock, stock, book, extras, shop, auction, gear, goal: for the hand of the Coach and for flying coins
	Hud.hush(bool)     true: the goal is away, a sentence of the Coach stands in its place
	Hud.corners()      puts the big buttons where they belong now
	Hud.auction()      what AUCTION does
	Hud.left()         seconds until the next auction begins. 0 when it is on
	Hud.soon()         only beginners are here, so the shop time stands still (Server/Clock). Nobody can say when the auction comes: write SOON! instead of a time
	Hud.where()        where he stands, nil = nowhere yet
	Hud.far()          is he far away from his shop?          Hud.home(plot) -> the middle of a shop
	Hud.stand()        the wish: bring me to my place at the auction -> bool, why not
	Hud.waits()        he has got his place, and the bell still rings. Only the answer to that wish says so: whoever just walks there has none
]]
local Game = game:GetService("ReplicatedStorage"):WaitForChild("Game")
local Players = game:GetService("Players")
local RunService, UserInputService = game:GetService("RunService"), game:GetService("UserInputService")
local Config, Rules = require(Game:WaitForChild("Config")), require(Game:WaitForChild("Rules"))
local Ui, State, Screens, Folk = require(script.Parent.Ui), require(script.Parent.State), require(script.Parent.Screens), require(script.Parent.Folk)
local Hud = { parts = {} }
local parts = Hud.parts
local GUESTS, NIGHTS = 2, 1 -- so many of his first customers have to be over for AUCTION and BOOK, so many real auctions for EXTRAS
local FAR = 60 -- studs: further away from his shop MY SHOP is there
local EVERY = 0.5 -- seconds between two looks where he is
local WIDE = 100 -- the big buttons at the edge: the longest word (MY SHOP) has room without shrinking
local WORDS = { Shop = "AUCTION IN", Bell = "BELL!", Auction = "AUCTION", Results = "RESULTS" }
local FIRST = { text = "Go to the auction!", icon = "hammer", go = "stand" } -- his first real auction
local top, side, left, right
local hushed = false

---------------------------------------------------------------- where he is
local function spot(plot, name) -- a marker of a shop
	local map = workspace:FindFirstChild("Map")
	local shop = map and map:FindFirstChild("Shops") and map.Shops:FindFirstChild("Shop " .. plot)
	local x = shop and shop:FindFirstChild(name, true)
	return x and x.Position
end
local function away(name) -- studs from this marker of his own shop. 0 when nobody knows where he is. A shop that this device has not loaded is far away: a weak phone keeps only what is near
	local at, plot = Hud.where(), State.me.plot
	if not at or not plot then return 0 end
	local home = spot(plot, name)
	return home and (at - home).Magnitude or math.huge
end
function Hud.where()
	local body = Players.LocalPlayer and Players.LocalPlayer.Character
	return body and body:GetPivot().Position
end
function Hud.home(plot) return spot(plot, "OwnerSpot") end
function Hud.far() return away("OwnerSpot") > FAR end
function Hud.left() return math.max((workspace:GetAttribute("NextAuction") or State.ends or 0) - State.now(), 0) end
function Hud.soon() return State.phase == "Shop" and workspace:GetAttribute("Waits") == true end

---------------------------------------------------------------- what is there now
local function guests() return State.me.first and State.me.first.guests or GUESTS end -- nobody has told us anything about him: he knows the game
local function nights() return State.me.extra and State.me.extra.nights or NIGHTS end
local function first() return State.stage() and nights() == 0 and not State.lotMe end -- his first real auction can be reached, and he does not take part yet
local came -- the market day on which he has got his place at the auction
function Hud.waits() return came ~= nil and came == State.day and not State.lotMe end
local function aim() -- the goal. nil = nothing: he waits for his first auction, then no other goal shall lead him away
	if State.me.first and State.me.first.open == false then return nil end -- the lesson is over, and the window YOUR SHOP IS OPEN comes in a moment. Nothing else to press before it
	if nights() == 0 and Hud.waits() then return nil end
	return first() and FIRST or State.me.goal
end
local NEEDS = {
	stock = function() return true end,
	gear = function() return true end,
	auction = function() return guests() >= GUESTS or State.stage() end,
	book = function() return guests() >= GUESTS end,
	extras = function() return nights() >= NIGHTS end,
}
local there = {} -- the buttons that he has got on this visit
local begun = false -- what is there from the start does not jump in
local said -- the words of the goal
local function look()
	local lesson = State.learning() or not State.ready
	if State.lotMe then came = nil end -- it has begun. Whoever leaves it in the middle needs a new place
	parts.stars.Visible, parts.clock.Visible = not lesson, not lesson
	if lesson then table.clear(there) end
	local new = false
	for name, needs in NEEDS do
		if not lesson and not there[name] and needs() and not (begun and Screens.now) then
			there[name] = true
			if begun then new = true; Ui.pop(parts[name].gui, 0.4) end
		end
		parts[name].gui.Visible = there[name] == true
	end
	if new then Ui.sound("pop") end
	begun = begun or State.ready
	parts.shop.gui.Visible = not lesson and Hud.far()
	-- the goal
	local goal, g = parts.goal, aim()
	goal.gui.Visible = g ~= nil and not lesson and not hushed
	if not g then said = nil return end
	local royal = g.go == "stand" or g.go == "tonight"
	goal:set({ color = royal and "royal" or "cream" })
	goal.words.Text, goal.words.TextColor3, goal.ink.Enabled = g.text, royal and Ui.C.white or Ui.C.ink, royal
	goal.picture.Image = Ui.ICONS[g.icon] or Ui.ICONS.star
	local counts = g.have ~= nil and g.need ~= nil and g.need > 0
	goal.meter.gui.Visible = counts
	goal.words.Size = UDim2.new(1, -72, 1, counts and -30 or -8)
	if counts then goal.meter:set(math.clamp(g.have / g.need, 0, 1)) end
	if said and said ~= g.text then Ui.pop(goal.gui, 1.08) end
	said = g.text
end
function Hud.hush(on)
	if hushed == on then return end
	hushed = on
	if parts.goal then look() end
end

---------------------------------------------------------------- where the buttons lead
local function home() State.ask("go", { to = "shop" }) end
function Hud.stand()
	local ok, why = State.ask("stand")
	if ok then
		came = State.day
		if parts.goal then look() end
	end
	return ok, why
end
function Hud.auction() -- from the bell on: go there. Before that, or when nothing is sent in yet: first choose something for tonight. But not for his first real auction, that one he only has to see
	local something = false
	for _, item in State.items do something = something or Rules.sendable(item) end
	if State.stage() and (first() or State.phase ~= "Bell" or State.me.send or not something) then Hud.stand() else Screens.toggle("Tonight") end
end
local WAYS = { -- the goals
	shop = function() if away("InspectSpot") < Config.CUSTOMERS.near and Folk.waiting(State.me.plot) then State.ask("serve") else home() end end, -- the server measures it in the same way
	daily = function() State.ask("go", { to = "daily" }) end,
	tools = function() State.ask("go", { to = "tools" }) end,
	stock = function() Screens.open("Stock") end,
	upgrade = function() Screens.open("Upgrade") end,
	book = function() Screens.open("Book") end,
	tonight = function() Screens.open("Tonight") end,
	stand = function() Hud.auction() end,
}

---------------------------------------------------------------- building
local function pill(parent, o) -- a dark plate with an icon that sticks out
	local f = Ui.plate(parent, { color = "navy", clear = 0.12, round = 14, ink = 3, studs = 0.12, stud = 16, shine = false, at = o.at, box = o.box, pin = o.pin, name = o.name, order = o.order })
	if o.icon then Ui.icon(f, o.icon, { at = UDim2.new(0, -6, 0.5, 0), pin = { 0, 0.5 }, box = { 50, 50 }, z = 3 }) end
	return f
end
local function buildTop() -- the bar
	local gui
	top, gui = Ui.layer("HudTop", 3, "top")
	local row = Ui.box(top, { name = "Bar", at = { 8, 0 }, box = UDim2.new(1, -16, 1, 0) })
	Ui.make("UISizeConstraint", row, { MaxSize = Vector2.new(5000, 96) })
	Ui.list(row, { side = "x", gap = 16, align = "left" })
	local coins = pill(row, { name = "Coins", icon = "coin", box = { 176, 46 }, order = 1 })
	parts.coins = coins
	local money = Ui.text(coins, { text = "...", size = 28, align = "center", at = { 42, 0 }, box = UDim2.new(1, -50, 1, 0), fit = true, z = 3 })
	local last
	State.on("coins", function(n)
		if last and n ~= last then
			Ui.count(money, last, n, Rules.short)
			Ui.pop(coins, n > last and 1.15 or 0.92)
			money.TextColor3 = n > last and Ui.shade(Ui.C.real, 0.45) or Ui.shade(Ui.C.fake, 0.5)
			Ui.tween(money, 0.9, { TextColor3 = Ui.C.white }, "Quad", "In")
		else money.Text = Rules.short(n) end
		last = n
	end)
	local stars = pill(row, { name = "Stars", box = { 138, 46 }, order = 2 })
	parts.stars = stars
	local five = Ui.row(stars, { n = 5, icon = "star", empty = "starempty", size = 26, step = 25, at = UDim2.fromScale(0.5, 0.5), pin = { 0.5, 0.5 } })
	State.on("rep", function(rep) five:set(Rules.stars(rep)) end)
	local clock = pill(row, { name = "Clock", icon = "hammer", box = { 240, 46 }, order = 3 })
	parts.clock = clock
	local word = Ui.text(clock, { text = "", size = 21, align = "center", at = { 42, 0 }, box = UDim2.new(1, -124, 1, 0), fit = true, z = 3, wrap = true, line = 0.85, color = "cream" })
	local time = Ui.text(clock, { text = "", size = 27, align = "center", at = UDim2.new(1, -76, 0, 0), box = UDim2.new(0, 70, 1, 0), z = 3, color = "yellow", fit = true })
	local shown
	RunService.Heartbeat:Connect(function()
		local phase = State.phase
		if not phase then return end
		local t, title = nil, WORDS[phase] or phase
		if Hud.soon() then t, title = "SOON!", "AUCTION"
		elseif phase == "Shop" then t = Rules.clock(Hud.left())
		elseif phase == "Auction" then
			local lot = State.lot
			if lot and lot.stage == "wait" then t, title = Rules.clock(lot.ends - State.now()), "TAKE PART!" -- it begins with the first player who comes
			else t = lot and lot.n .. " / " .. lot.of or "" end
		else t = Rules.clock(State.left()) end
		if word.Text ~= title then word.Text = title end
		if t ~= shown then
			shown = t
			time.Text = t
			if phase == "Bell" then Ui.pop(clock, 1.1) end
		end
	end)
	Screens.on(function(_, mode) gui.Enabled = not mode end)
end
function Hud.corners()
	local touch = Ui.touch()
	for i, f in { left, right } do
		f.AnchorPoint = Vector2.new(i - 1, touch and 0 or 1)
		f.Position = UDim2.new(i - 1, i == 1 and 14 or -14, touch and 0.14 or 1, touch and 0 or -14)
	end
end
local function buildSides() -- the big buttons left and right
	local gui
	side, gui = Ui.layer("HudSide", 2)
	left = Ui.box(side, { name = "Left", box = { WIDE, 280 } }) -- three big ones
	Ui.list(left, { gap = 14 })
	right = Ui.box(side, { name = "Right", box = { WIDE, 262 } }) -- two big ones and the gear
	Ui.list(right, { gap = 14 })
	Hud.corners()
	UserInputService:GetPropertyChangedSignal("PreferredInput"):Connect(Hud.corners)
	local function big(parent, name, o)
		parts[name] = Ui.button(parent, { name = name, icon = o.icon, isize = 56, small = o.word, color = o.color, box = { WIDE, 84 }, order = o.order, key = o.key, click = o.click, hide = true })
		return parts[name]
	end
	big(left, "stock", { icon = "box", word = "ITEMS", color = "orange", order = 1, key = Enum.KeyCode.Q, click = function() Screens.toggle("Stock") end })
	big(left, "book", { icon = "guide", word = "BOOK", color = "teal", order = 2, key = Enum.KeyCode.G, click = function() Screens.toggle("Book") end })
	big(left, "extras", { icon = "gift", word = "EXTRAS", color = "pink", order = 3, key = Enum.KeyCode.B, click = function() Screens.toggle("Offers", "looks") end })
	big(right, "auction", { icon = "hammer", word = "AUCTION", color = "royal", order = 1, key = Enum.KeyCode.T, click = function() Hud.auction() end })
	big(right, "shop", { icon = "shop", word = "MY SHOP", color = "blue", order = 2, key = Enum.KeyCode.H, click = home })
	big(right, "gear", { icon = "gear", word = "", color = "gray", order = 3, click = function() Screens.toggle("Settings") end })
	parts.gear.gui.Size = UDim2.fromOffset(66, 66)
	State.on("phase", function(phase)
		local now = phase == "Bell" or phase == "Auction"
		parts.clock.BackgroundColor3 = now and Ui.C.royal or Ui.C.navy
		parts.auction:set({ glow = now })
	end)
	-- how many things are in the back room. His trophies stay there, they are nothing to do
	local dot = Ui.plate(parts.stock.gui, { color = "red", round = 13, ink = 2.5, at = { -6, -10 }, box = { 36, 30 }, z = 7, name = "Dot", hide = true })
	local n = Ui.text(dot, { text = "", size = 21, z = 8, ink = false })
	State.on("items", function(items)
		local c = 0
		for _, item in items do if item.at == "back" and not item.trophy then c += 1 end end
		n.Text = tostring(c)
		dot.Visible = c > 0
	end)
	return gui
end
local function buildGoal() -- bottom centre
	local b = Ui.button(side, { name = "Goal", color = "cream", at = UDim2.new(0.5, 0, 1, -14), pin = { 0.5, 1 }, box = { 430, 66 }, hide = true, hint = false, click = function()
		local g = aim()
		if g and WAYS[g.go] then WAYS[g.go]() end
	end })
	parts.goal = b
	b.picture = Ui.icon(b.face, "star", { at = UDim2.new(0, -4, 0.5, 0), pin = { 0, 0.5 }, box = { 60, 60 }, z = 4 })
	b.words = Ui.text(b.face, { text = "", size = 23, color = "ink", ink = 3, fit = true, align = "left", at = { 60, 4 }, box = UDim2.new(1, -72, 1, -8), z = 4 })
	b.ink = b.words:FindFirstChildOfClass("UIStroke")
	b.meter = Ui.bar(b.face, { color = "green", at = UDim2.new(0, 60, 1, -8), pin = { 0, 1 }, box = UDim2.new(1, -72, 0, 15), z = 4 })
end

function Hud.start()
	buildTop()
	local gui = buildSides()
	buildGoal()
	Screens.on(function(now) gui.Enabled = now == nil; look() end)
	for _, key in { "me", "phase", "lot", "lotMe" } do State.on(key, look) end
	task.spawn(function() -- he walks, and the lesson ends
		while gui.Parent do task.wait(EVERY); look() end
	end)
end

return Hud
