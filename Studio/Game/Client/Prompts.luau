--[[
	REAL OR FAKE - the buttons that float over things in the market: SERVE, LOOK, TOOLS ... They exist only on this device.
	The engine's ProximityPrompt decides which one is the nearest and listens to the key, we only draw our own button.

	Prompts.start()
	Prompts.only({ "serve" } or nil)      the lesson: only these, nil = all of them again. In the steps at his counter there is only SERVE, in the small auction nothing: {}
	Names: serve, shelf, upgrade, stall, tools, snacks, tonight, stand, extras, book, travel, daily
]]
local ProximityPromptService = game:GetService("ProximityPromptService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Game = ReplicatedStorage:WaitForChild("Game")
local Config, Rules = require(Game:WaitForChild("Config")), require(Game:WaitForChild("Rules"))
local Ui, State, Screens, Folk, Hud = require(script.Parent.Ui), require(script.Parent.State), require(script.Parent.Screens), require(script.Parent.Folk), require(script.Parent.Hud)
local Prompts = {}
local KEY, PAD = Enum.KeyCode.E, Enum.KeyCode.ButtonX
local points = {} -- { name, find = fn -> position or nil, look = fn -> text, small, icon, color  or nil when it is off, act = fn, range, prompt, part }
local folder, only, wait4 = nil, nil, false

---------------------------------------------------------------- places
local function map() return workspace:FindFirstChild("Map") end
local function myShop()
	local m, plot = map(), State.me.plot
	return m and plot and m:FindFirstChild("Shops") and m.Shops:FindFirstChild("Shop " .. plot)
end
local function marker(where, name)
	local x = where and where:FindFirstChild(name, true)
	return x and x.Position
end
local function at(...) -- a marker of the market. Only along this way: a far part of the map is often not loaded, and looking through all the rest takes too long
	local way = { ... }
	return function()
		local x = map()
		for _, name in way do x = x and x:FindFirstChild(name) end
		return x and x.Position
	end
end
local function stall(name) local m = map(); return m and m:FindFirstChild("Stalls") and m.Stalls:FindFirstChild("Stall " .. name) end

local function add(name, find, look, act, o)
	o = o or {}
	table.insert(points, { name = name, find = find, look = look, act = act, range = o.range or 10, up = o.up or 0, moving = o.moving })
end
local function open(name, args) return function() Screens.open(name, args) end end

local function points_()
	-- my own shop
	add("serve", function() return marker(myShop(), "InspectSpot") end, function()
		if State.deal and not State.deal.over then return nil end
		if Folk.waiting(State.me.plot) then return "SERVE!", nil, "hand", "green" end
	end, function() State.ask("serve") end, { range = 11, up = 1.6, moving = true })
	add("shelf", function()
		local s = myShop()
		local a, b = marker(s, "ShelfSlot_2"), marker(s, "ShelfSlot_3")
		return a and b and (a + b) / 2
	end, function()
		local n = 0
		for _, q in State.items do if q.at == "back" and not q.trophy then n += 1 end end -- a trophy may stay there, as for the red number on ITEMS
		return "MY SHELF", n > 0 and n .. " in the back room" or nil, "box", "orange"
	end, open("Stock"), { range = 9, up = 1.5, moving = true })
	add("upgrade", function()
		local s = myShop()
		local x = s and s:FindFirstChild("Blueprint", true)
		return x and (x:IsA("Model") and x:GetPivot().Position or x:IsA("BasePart") and x.Position)
	end, function() if (State.me.shop or 1) < #Config.SHOP then return "BIGGER SHOP", nil, "arrow", "blue" end end, open("Upgrade"), { range = 9, up = 3, moving = true })
	-- the stalls
	for _, name in { "Toys", "Lost", "Antiques", "Gadgets" } do
		for i = 1, 6 do
			add("stall", function() return marker(stall(name), "PickSlot_" .. i) end, function()
				local live = ReplicatedStorage:FindFirstChild("Live")
				local s = live and live.Stalls:FindFirstChild(name)
				local x = s and s:FindFirstChild(tostring(i))
				if x and x:GetAttribute("Id") and not x:GetAttribute("Sold") then return "LOOK", Rules.money(x:GetAttribute("Price") or 0), "glass", x:GetAttribute("Special") and "royal" or "teal" end
			end, function() State.ask("stall", { stall = name, slot = i }) end, { range = 8, up = 2 })
		end
	end
	add("tools", function() return marker(stall("Tools"), "VendorSpot") end, function() return "TOOLS", nil, "scale", "blue" end, open("Tools", "tools"), { range = 12, up = 4 })
	add("snacks", function() return marker(stall("Snacks"), "VendorSpot") end, function() return "SNACKS", nil, "popcorn", "pink" end, open("Tools", "snacks"), { range = 12, up = 4 })
	-- the auction
	add("tonight", at("Boards", "Next items", "TonightSpot"), function() return "TONIGHT", "send your item", "hammer", "royal" end, open("Tonight"), { range = 10, up = 5 })
	for i = 1, 8 do
		add("stand", at("Yard", "Auction yard", "Bid stand " .. i, "BidSpot_" .. i), function()
			if State.phase == "Auction" and State.stage() and not Hud.waits() then return "TAKE PART", nil, "hammer", "royal" end -- waits: he has his place already
		end, Hud.stand, { range = 8, up = 4 })
	end
	add("extras", at("Boards", "Auction extras", "ExtrasSpot"), function()
		local n = State.me.extra and State.me.extra.throws or 0
		return "THROW STUFF!", n > 0 and "you have " .. n or nil, "tomato", "pink"
	end, open("Offers", "show"), { range = 10, up = 5 })
	-- the rest
	add("book", at("Boards", "Guidebook", "GuideSpot"), function() return "GUIDEBOOK", nil, "guide", "teal" end, open("Book"), { range = 9, up = 5 })
	add("travel", at("Boards", "Market map", "MapSpot"), function() return "MAP", nil, "pin", "green" end, open("Travel"), { range = 9, up = 5 })
	for desk, name in { ["Vote REAL"] = "VoteReal", ["Vote FAKE"] = "VoteFake" } do
		add("daily", at("FakeOfDay", "Fake of the Day", desk, name), function() return "FAKE OF THE DAY", nil, "eye", "purple" end, open("Daily"), { range = 14, up = 5 })
	end
end

---------------------------------------------------------------- one prompt
local function trigger(q)
	if wait4 then return end
	wait4 = true
	task.delay(0.35, function() wait4 = false end)
	Ui.sound("tap")
	task.spawn(q.act)
end
local function draw(q) -- the button over it
	local text, small, icon, color = q.look()
	if not text then return end
	local w = math.clamp(math.max(#text * 19, small and #small * 12 or 0) + 84, 170, 330)
	local root, gui = Ui.board("Prompt", q.part, { box = { w + 24, 98 }, far = 70 })
	local b = Ui.button(root, { text = text, small = small, icon = icon, isize = 52, color = color, size = 27, at = UDim2.fromScale(0.5, 0.5), pin = { 0.5, 0.5 }, box = { w, 74 }, key = KEY, pad = PAD, listen = false, sound = "none", click = function() trigger(q) end })
	Ui.pop(b.gui, 0.5)
	q.gui, q.button = gui, b
end
local function hide(q) if q.gui then q.gui:Destroy(); q.gui, q.button = nil, nil end end

local function make(q)
	q.part = Ui.make("Part", folder, { Name = q.name, Anchored = true, CanCollide = false, CanQuery = false, CanTouch = false, Transparency = 1, Size = Vector3.new(0.4, 0.4, 0.4) })
	q.prompt = Ui.make("ProximityPrompt", nil, {
		Style = Enum.ProximityPromptStyle.Custom, KeyboardKeyCode = KEY, GamepadKeyCode = PAD, HoldDuration = 0, RequiresLineOfSight = false,
		MaxActivationDistance = q.range, Exclusivity = Enum.ProximityPromptExclusivity.OneGlobally, Enabled = false, ActionText = q.name,
	})
	q.prompt.PromptShown:Connect(function() hide(q); draw(q) end)
	q.prompt.PromptHidden:Connect(function() hide(q) end)
	q.prompt.Triggered:Connect(function() trigger(q) end)
	q.prompt.Parent = q.part
end
local function refresh(q)
	if not q.at or q.moving then
		local p = q.find()
		if p and p ~= q.at then q.at = p; q.part.CFrame = CFrame.new(p + Vector3.new(0, q.up, 0)) end
		if not p then q.at = nil end
	end
	local text, small, icon, color = nil, nil, nil, nil
	if q.at and State.ready and (not only or table.find(only, q.name)) then text, small, icon, color = q.look() end
	local on = text ~= nil
	if q.prompt.Enabled ~= on then q.prompt.Enabled = on end
	if on and q.button then q.button:set({ text = text, small = small or "", color = color, icon = icon }) end
end

function Prompts.only(list)
	only = list
	for _, q in points do if q.prompt then refresh(q) end end
end
function Prompts.start()
	folder = Ui.make("Folder", workspace, { Name = "GamePrompts" })
	points_()
	for _, q in points do make(q) end
	Screens.on(function(now) ProximityPromptService.Enabled = now == nil end)
	task.spawn(function()
		while folder.Parent do
			for i, q in points do refresh(q); if i % 12 == 0 then task.wait() end end
			task.wait(0.3)
		end
	end)
end

return Prompts
