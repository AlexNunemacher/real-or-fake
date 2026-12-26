--[[
	REAL OR FAKE - what is always on the screen while you walk around: coins, reputation, the clock of the market day, and the big buttons.
	Coins, stars and clock lie in the bar of the Roblox buttons, so a phone keeps its whole picture.

	Hud.start()
	Hud.parts          coins, stars, clock, stock, book, extras, shop, auction, gear, goal: for the arrow of the tutorial and for flying coins
	Hud.only({ "stock" } or nil)      tutorial: show only these buttons, nil = all of them. The goal is not there during the tutorial: its place belongs to the hint
]]
local Game = game:GetService("ReplicatedStorage"):WaitForChild("Game")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local Config, Rules = require(Game:WaitForChild("Config")), require(Game:WaitForChild("Rules"))
local Ui, State, Screens = require(script.Parent.Ui), require(script.Parent.State), require(script.Parent.Screens)
local Hud = { parts = {} }
local parts = Hud.parts
local top, side, only
local WORDS = { Shop = "AUCTION IN", Bell = "BELL!", Auction = "AUCTION", Results = "RESULTS" }

local function pill(parent, o) -- a dark plate with an icon that sticks out
	local f = Ui.plate(parent, { color = "navy", clear = 0.12, round = 14, ink = 3, studs = 0.12, stud = 16, shine = false, at = o.at, box = o.box, pin = o.pin, name = o.name, order = o.order })
	if o.icon then Ui.icon(f, o.icon, { at = UDim2.new(0, -6, 0.5, 0), pin = { 0, 0.5 }, box = { 50, 50 }, z = 3 }) end
	return f
end

local function build()
	-- the bar at the top
	local gui
	top, gui = Ui.layer("HudTop", 3, "top")
	local bar = Ui.box(top, { name = "Bar", at = { 8, 0 }, box = UDim2.new(1, -16, 1, 0) })
	Ui.make("UISizeConstraint", bar, { MaxSize = Vector2.new(5000, 96) })
	Ui.list(bar, { side = "x", gap = 16, align = "left" })
	local coins = pill(bar, { name = "Coins", icon = "coin", box = { 176, 46 }, order = 1 })
	parts.coins = coins
	local money = Ui.text(coins, { text = "$0", size = 28, align = "center", at = { 42, 0 }, box = UDim2.new(1, -50, 1, 0), fit = true, z = 3 })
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
	local stars = pill(bar, { name = "Stars", box = { 138, 46 }, order = 2 })
	parts.stars = stars
	local row = Ui.row(stars, { n = 5, icon = "star", empty = "starempty", size = 26, step = 25, at = UDim2.fromScale(0.5, 0.5), pin = { 0.5, 0.5 } })
	State.on("rep", function(rep) row:set(Rules.stars(rep)) end)
	local clock = pill(bar, { name = "Clock", icon = "hammer", box = { 240, 46 }, order = 3 })
	parts.clock = clock
	local word = Ui.text(clock, { text = "", size = 17, align = "center", at = { 42, 0 }, box = UDim2.new(1, -124, 1, 0), fit = true, z = 3, wrap = true, line = 0.85, color = "cream" })
	local time = Ui.text(clock, { text = "", size = 27, align = "center", at = UDim2.new(1, -76, 0, 0), box = UDim2.new(0, 70, 1, 0), z = 3, color = "yellow", fit = true })
	local shownText
	RunService.Heartbeat:Connect(function()
		local phase = State.phase
		if not phase then return end
		local t, title = nil, WORDS[phase] or phase
		if phase == "Shop" then t = Rules.clock((workspace:GetAttribute("NextAuction") or State.ends or 0) - State.now())
		elseif phase == "Auction" then
			local lot = State.lot
			if lot and lot.stage == "wait" then t, title = Rules.clock(lot.ends - State.now()), "TAKE PART!" -- it begins with the first player who comes
			else t = lot and lot.n .. " / " .. lot.of or "" end
		else t = Rules.clock(State.left()) end
		if word.Text ~= title then word.Text = title end
		if t ~= shownText then
			shownText = t
			time.Text = t
			if phase == "Bell" then Ui.pop(clock, 1.1) end
		end
	end)
	State.on("phase", function(phase)
		clock.BackgroundColor3 = (phase == "Bell" or phase == "Auction") and Ui.C.royal or Ui.C.navy
		if parts.auction then parts.auction:set({ glow = phase == "Bell" or phase == "Auction" }) end
	end)
	Screens.on(function(_, mode) gui.Enabled = not mode end)

	-- the buttons left and right
	local gui2
	side, gui2 = Ui.layer("HudSide", 2)
	local left = Ui.box(side, { name = "Left", at = UDim2.new(0, 14, 0.14, 0), box = { 84, 290 } })
	Ui.list(left, { gap = 14 })
	local right = Ui.box(side, { name = "Right", at = UDim2.new(1, -14, 0.14, 0), pin = { 1, 0 }, box = { 84, 290 } })
	Ui.list(right, { gap = 14 })
	local function big(parent, name, o)
		parts[name] = Ui.button(parent, { name = name, icon = o.icon, isize = 56, small = o.word, color = o.color, box = { 84, 84 }, order = o.order, key = o.key, click = o.click })
		return parts[name]
	end
	big(left, "stock", { icon = "box", word = "ITEMS", color = "orange", order = 1, key = Enum.KeyCode.Q, click = function() Screens.toggle("Stock") end })
	big(left, "book", { icon = "guide", word = "BOOK", color = "teal", order = 2, key = Enum.KeyCode.G, click = function() Screens.toggle("Book") end })
	big(left, "extras", { icon = "gift", word = "EXTRAS", color = "pink", order = 3, key = Enum.KeyCode.B, click = function() Screens.toggle("Offers", "looks") end })
	big(right, "auction", { icon = "hammer", word = "AUCTION", color = "royal", order = 1, key = Enum.KeyCode.T, click = function() Hud.auction() end })
	big(right, "shop", { icon = "shop", word = "MY SHOP", color = "blue", order = 2, key = Enum.KeyCode.H, click = function() State.ask("go", { to = "shop" }) end })
	big(right, "gear", { icon = "gear", word = "", color = "gray", order = 3, click = function() Screens.toggle("Settings") end })
	parts.gear.gui.Size = UDim2.fromOffset(66, 62)
	Screens.on(function(now) gui2.Enabled = now == nil end)
	-- what to do next: bottom centre. A tap opens it
	local goal = Ui.button(side, { name = "Goal", color = "cream", at = UDim2.new(0.5, 0, 1, -14), pin = { 0.5, 1 }, box = { 430, 66 }, hide = true, hint = false, click = function()
		local g = State.me.goal
		if not g then return end
		if g.go == "stock" then Screens.open("Stock")
		elseif g.go == "daily" then State.ask("go", { to = "daily" })
		elseif g.go == "tools" then State.ask("go", { to = "tools" })
		elseif g.go == "upgrade" then Screens.open("Upgrade")
		elseif g.go == "book" then Screens.open("Book")
		elseif g.go == "tonight" then Screens.open("Tonight")
		elseif g.go == "stand" then Hud.auction() end
	end })
	parts.goal = goal
	local picture = Ui.icon(goal.face, "star", { at = UDim2.new(0, -4, 0.5, 0), pin = { 0, 0.5 }, box = { 60, 60 }, z = 4 })
	local words = Ui.text(goal.face, { text = "", size = 23, color = "ink", ink = false, fit = true, align = "left", at = { 60, 4 }, box = UDim2.new(1, -72, 1, -8), z = 4 })
	local meter = Ui.bar(goal.face, { color = "green", at = UDim2.new(0, 60, 1, -8), pin = { 0, 1 }, box = UDim2.new(1, -72, 0, 15), z = 4 })
	local said
	State.on("goal", function(g)
		goal.gui.Visible = g and not only and true or false
		if not g then said = nil return end
		words.Text = g.text
		picture.Image = Ui.ICONS[g.icon] or Ui.ICONS.star
		local bar = g.have ~= nil and g.need ~= nil and g.need > 0
		meter.gui.Visible = bar and true or false
		words.Size = UDim2.new(1, -72, 1, bar and -30 or -8)
		if bar then meter:set(math.clamp(g.have / g.need, 0, 1)) end
		if said and said ~= g.text then Ui.pop(goal.gui, 1.08) end
		said = g.text
	end)
	-- how many things are in the back room
	local dot = Ui.plate(parts.stock.gui, { color = "red", round = 13, ink = 2.5, at = { -6, -8 }, box = { 30, 26 }, z = 7, name = "Dot", hide = true })
	local n = Ui.text(dot, { text = "", size = 17, z = 8, ink = false })
	State.on("items", function(items)
		local c = 0
		for _, it in items do if it.at == "back" then c += 1 end end
		n.Text = tostring(c)
		dot.Visible = c > 0
	end)
	-- MY SHOP only when you are far away from it
	task.spawn(function()
		while true do
			task.wait(0.5)
			local plot = State.me.plot
			local c = Players.LocalPlayer and Players.LocalPlayer.Character
			local at = c and c.PrimaryPart
			local home = plot and Hud.home(plot)
			local far = at and home and (at.Position - home).Magnitude > 60
			if not only then parts.shop.gui.Visible = far and true or false end
		end
	end)
end

function Hud.home(plot) -- the middle of a shop
	local map = workspace:FindFirstChild("Map")
	local shop = map and map:FindFirstChild("Shops") and map.Shops:FindFirstChild("Shop " .. plot)
	local spot = shop and shop:FindFirstChild("OwnerSpot", true)
	return spot and spot.Position
end
function Hud.auction() -- from the bell on: go there. Before that, or when nothing is sent in yet: choose your item for tonight
	local something = false
	for _, it in State.items do
		local shown = type(it.at) == "number" and it.at > Config.STAND
		if it.at ~= "auction" and not shown and not it.trophy and not it.ran and it.state ~= "odd" then something = true end -- the same things that TONIGHT shows
	end
	if State.stage() and (State.phase ~= "Bell" or State.me.send or not something) then State.ask("stand") else Screens.toggle("Tonight") end
end
function Hud.only(list)
	only = list
	for _, name in { "stock", "book", "extras", "auction", "shop", "gear" } do
		if parts[name] then parts[name].gui.Visible = list == nil or table.find(list, name) ~= nil end
	end
	if parts.goal then parts.goal.gui.Visible = list == nil and State.me.goal and true or false end
end
function Hud.start() build(); if only then Hud.only(only) end end

return Hud
