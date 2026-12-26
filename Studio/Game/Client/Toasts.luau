--[[
	REAL OR FAKE - small messages at the top, coins that fly, and the big moments (rank up).
	Toasts.start()
	Toasts.show({ text, kind = "good" / "bad" / "info", icon, coins, long = true, sound, click = fn })      click: a tap on it does this
	Toasts.hush(seconds)                 so long nothing comes: a stamp is about to fall, and no message may tell what it will show. Everything waits and comes afterwards. 0 = go on
	Toasts.fly(n, from)                  n coins fly from a point on the screen (Vector2 in pixels, nothing = the middle) to the coin counter
	Toasts.big({ title, text, icon, color, sound })     covers the middle for a moment, with rays behind it. text: one or two lines. sound: nothing = the fanfare
	A message of the server with later = true (Progress: new in your Guidebook) waits until nothing else is shown: together with "Sold ..." it would cover twice as much.
	At the auction all of them wait until the stamp has had its moment, and while the winners are shown. Only the answer to a tap (State.say) comes at once.
]]
local Game = game:GetService("ReplicatedStorage"):WaitForChild("Game")
local Catalog, Config, Rules = require(Game:WaitForChild("Catalog")), require(Game:WaitForChild("Config")), require(Game:WaitForChild("Rules"))
local Ui, State, Hud, Screens = require(script.Parent.Ui), require(script.Parent.State), require(script.Parent.Hud), require(script.Parent.Screens)
local Toasts = {}
local COLORS = { good = "real", bad = "fake", info = "navylight" }
local MOST = 3
local BEHIND, PATIENCE = 0.3, 10 -- seconds. A message that waits for the others: what was sent in the same moment may arrive after it. And when there is no end to the others it comes anyway
local COINS = 3 -- so many of the flying coins can be heard, however many there are
local root, list, count = nil, nil, 0
local shown = {}
local hushed = 0 -- until then nothing comes
local truth = {} -- the last thing on the stage whose truth we know: its key, and since when

function Toasts.show(o)
	if not root then return end
	-- the same words again: only a little jump
	for _, q in shown do if q.text == o.text and q.gui.Parent then Ui.pop(q.gui, 1.08); q.till = os.clock() + 2.4; return end end
	count += 1
	local width = math.clamp(#o.text * 12.5 + 90, 220, 560)
	local lines = #o.text * 12.5 > 460 and 2 or 1
	local f = Ui.plate(list, { color = COLORS[o.kind or "info"], round = 14, studs = 0.45, ink = 3.5, box = { width, lines == 2 and 74 or 52 }, order = -count, name = "Toast" })
	Ui.icon(f, o.icon or o.kind == "good" and "check" or o.kind == "bad" and "cross" or "bell", { at = UDim2.new(0, -4, 0.5, 0), pin = { 0, 0.5 }, box = { 56, 56 }, z = 3 })
	Ui.text(f, { text = o.text, size = 22, at = { 54, 2 }, box = UDim2.new(1, -66, 1, -4), z = 3, wrap = true, fit = true, line = 0.92 })

	Ui.pop(f, 0.6)
	local q = { gui = f, text = o.text, till = os.clock() + (o.long and 5.5 or 2.4) }
	table.insert(shown, q)
	if o.click then
		local b = Ui.make("TextButton", f, { Name = "Tap", Text = "", BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), AutoButtonColor = false, ZIndex = 6 })
		b.Activated:Once(function() Ui.sound("tap"); q.till = 0; o.click() end)
	end
	for i = 1, #shown - MOST do shown[i].till = 0 end
	Ui.sound(o.sound or o.kind == "bad" and "careful" or "news")
	if o.coins and o.coins > 0 then Toasts.fly(math.clamp(math.floor(o.coins / 40) + 3, 4, 14)) end
	task.spawn(function()
		repeat task.wait(0.1) until os.clock() > q.till
		local i = table.find(shown, q)
		if i then table.remove(shown, i) end
		Ui.show(f, false)
		task.wait(0.15)
		f:Destroy()
	end)
end

function Toasts.fly(n, from)
	if not root or not Hud.parts.coins then return end
	local goal = Hud.parts.coins
	local s = Ui.scale
	local to = (goal.AbsolutePosition + Vector2.new(24, goal.AbsoluteSize.Y / 2) - root.AbsolutePosition) / s
	local start = from and (from - root.AbsolutePosition) / s or Vector2.new(Ui.size.X / 2, Ui.size.Y * 0.55)
	for i = 1, n do
		task.delay(i * 0.045, function()
			local a = math.random() * 6.28
			local c = Ui.icon(root, "coin", { at = { start.X, start.Y }, pin = { 0.5, 0.5 }, box = { 40, 40 }, z = 20 })
			local side = start + Vector2.new(math.cos(a), math.sin(a)) * (40 + math.random() * 60)
			Ui.tween(c, 0.22, { Position = UDim2.fromOffset(side.X, side.Y) }, "Quad")
			task.wait(0.22)
			Ui.tween(c, 0.4, { Position = UDim2.fromOffset(to.X, to.Y), Size = UDim2.fromOffset(28, 28) }, "Quad", "In").Completed:Once(function()
				c:Destroy()
				if i % math.max(n // COINS, 1) == 0 then Ui.sound("coin") end
			end)
		end)
	end
end

function Toasts.big(o)
	if not root then return end
	local f = Ui.box(root, { at = UDim2.fromScale(0.5, 0.42), pin = { 0.5, 0.5 }, box = { 520, 300 }, name = "Big", z = 10 })
	local rays = Ui.make("ImageLabel", f, { BackgroundTransparency = 1, Image = Ui.PICTURES.rays, ImageColor3 = Ui.color(o.color or "yellow"), ImageTransparency = 0.25, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.4), Size = UDim2.fromOffset(620, 620), ZIndex = 1 })
	Ui.tween(rays, 4, { Rotation = 90 }, "Linear")
	Ui.icon(f, o.icon or "star", { at = UDim2.fromScale(0.5, 0.3), pin = { 0.5, 0.5 }, box = { 170, 170 }, z = 3 })
	Ui.text(f, { text = o.title, size = 54, font = "sign", ink = 6, at = UDim2.fromScale(0, 0.56), box = UDim2.new(1, 0, 0, 60), z = 4, fit = true })
	Ui.text(f, { text = o.text or "", size = 27, ink = 4, valign = "top", at = UDim2.fromScale(0, 0.79), box = UDim2.new(1, 0, 0, 60), z = 4, fit = true })
	Ui.pop(f, 0.3)
	Ui.sound(o.sound or "fanfare")
	task.delay(2.8, function() Ui.show(f, false); task.wait(0.15); f:Destroy() end)
end

function Toasts.hush(seconds) hushed = os.clock() + seconds end
local function keyOf(lot) return (lot.run or "") .. (lot.n or 0) end
local function quiet() -- not now?
	if os.clock() < hushed or Screens.now == "Results" then return true end -- it would cover the title of the winners
	local lot = State.lot
	if not State.lotMe or not lot or lot.stage ~= "reveal" then return false end
	return truth.key ~= keyOf(lot) or os.clock() < truth.at + Config.LOT.FALL + Config.LOT.REST -- the news comes together with the truth, when the stamp only begins to fall
end
local function calm() while quiet() do task.wait(0.1) end end
local function alone() -- until nothing else is shown any more
	local till = os.clock() + PATIENCE
	while (list:FindFirstChild("Toast") or root:FindFirstChild("Big")) and os.clock() < till do task.wait(0.1) end
end

function Toasts.start()
	root = Ui.layer("Toasts", 60)
	list = Ui.box(root, { name = "List", at = UDim2.new(0.5, 0, 0, 74), pin = { 0.5, 0 }, box = { 580, 240 } })
	Ui.list(list, { gap = 8 })
	State.on("lot", function(lot)
		if lot and (lot.truth or lot.ran) and truth.key ~= keyOf(lot) then truth = { key = keyOf(lot), at = os.clock() } end
	end)
	State.on("toast", function(v)
		if not v.now then calm() end
		if v.later then task.wait(BEHIND); calm(); alone() end
		Toasts.show(v)
	end)
	State.on("sold", function(v)
		calm()
		Toasts.show({ text = "Sold: " .. Catalog.items[v.id].name .. " for " .. Rules.money(v.price), kind = "good", icon = "coin", coins = v.price, sound = "sale" })
	end)
	State.on("back", function(v)
		calm()
		local text = v.text or "Your " .. Catalog.items[v.id].name .. " was a FAKE!" .. (v.price > 0 and " You paid " .. Rules.money(v.price) .. " back." or "")
		local see = Screens.get("Item") ~= nil and v.uid ~= nil and not Screens.busy() -- the item is in the back room again. A tap shows what was wrong with it, but not in the middle of a talk
		Toasts.show({ text = text .. (see and " Tap to see why!" or ""), kind = "bad", icon = "angry", long = true, click = see and function()
			if not Screens.open("Item", { uid = v.uid, look = true }) then State.say("Finish this first! It is in your back room.", "info", "box") end -- he has started to talk since then
		end or nil })
	end)
	local told -- can his game be saved? What he knows. nil = nothing yet, at the start the news of the server tell him
	State.on("safe", function(is)
		is = is ~= false
		if told ~= nil and is ~= told then
			Toasts.show(is and { text = "Saving works again!", kind = "good", icon = "check" } or { text = "Roblox can't save your game right now. We keep trying!", kind = "bad", icon = "lock", long = true })
		end
		told = is
	end)
	State.on("rank", function(v)
		local r, gets = Config.RANKS[v.n], {}
		if v.gift and v.gift > 0 then table.insert(gets, Rules.money(v.gift)) end
		if r.stamp then table.insert(gets, "a new stamp color") end
		calm()
		Toasts.big({ title = string.upper(r.name) .. "!", text = "New Eye Rank!" .. (gets[1] and " You get " .. table.concat(gets, "\nand ") .. "!" or ""), icon = "eye", color = r.stamp or "yellow", sound = "rank" }) -- the rays show the new color
		if v.gift and v.gift > 0 then Toasts.fly(12) end
	end)
end

return Toasts
