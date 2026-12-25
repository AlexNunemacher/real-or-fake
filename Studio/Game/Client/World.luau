--[[
	REAL OR FAKE - writes what everybody may see onto the signs of the market: names over the shops, leaderboards, the next items, the newspaper,
	SOLD and the special thing on the stalls. The server only keeps the facts (ReplicatedStorage.Live), every device writes its own signs.

	World.start()
	Looks once a second. So it does not matter when a sign arrives, or when a shop is built anew.
]]
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Game = ReplicatedStorage:WaitForChild("Game")
local Config, Rules = require(Game:WaitForChild("Config")), require(Game:WaitForChild("Rules"))
local Ui, State, Screens, Toasts = require(script.Parent.Ui), require(script.Parent.State), require(script.Parent.Screens), require(script.Parent.Toasts)
local World = {}

local function at(...) -- a thing of the map, if it has been streamed in
	local x = workspace:FindFirstChild("Map")
	for _, name in { ... } do x = x and x:FindFirstChild(name) end
	return x
end
local function write(part, text) -- part with SurfaceGui.Label
	local label = part and part:FindFirstChildWhichIsA("TextLabel", true)
	if label and label.Text ~= text then label.Text = text end
end
local function put(label, text) if label and label.Text ~= text then label.Text = text end end

---------------------------------------------------------------- shops
local function owner(name) return string.upper(name) .. (string.sub(name, -1) == "s" and "' SHOP" or "'S SHOP") end
local mine -- the sign over my own shop
local function shops(live)
	local plot = State.me.plot
	for i = 1, Config.PLOTS do
		local s, q = at("Shops", "Shop " .. i), live.Shops:FindFirstChild(tostring(i))
		if s and q then
			local name = q:GetAttribute("Name")
			write(s:FindFirstChild("OwnerName", true), i == plot and "MY SHOP" or name and name ~= "" and owner(name) or "OPENING SOON")
		end
	end
	-- far away a small sign shows where home is
	local spot = plot and at("Shops", "Shop " .. plot)
	spot = spot and spot:FindFirstChild("OwnerSpot", true)
	if mine and (mine.spot ~= spot or not mine.gui.Parent) then mine.gui:Destroy(); mine = nil end
	if spot and not mine then
		local root, gui = Ui.board("Home", spot, { box = { 170, 60 }, far = 700, lift = 30 })
		local f = Ui.plate(root, { color = "blue", round = 16, studs = 0.4, ink = 3, box = UDim2.fromScale(1, 1) })
		Ui.icon(f, "shop", { at = UDim2.new(0, 2, 0.5, 0), pin = { 0, 0.5 }, box = { 54, 54 }, z = 3 })
		Ui.text(f, { text = "MY SHOP", size = 22, at = { 54, 0 }, box = UDim2.new(1, -60, 1, 0), z = 3, fit = true })
		mine = { spot = spot, gui = gui }
	end
	if mine then
		local far = (workspace.CurrentCamera.CFrame.Position - mine.spot.Position).Magnitude
		mine.gui.Enabled = far > 75 and not Screens.busy()
	end
end

---------------------------------------------------------------- boards
local SHOW = { Richest = Rules.short, Bluff = Rules.commas, Collectors = Rules.commas, Eyes = Rules.commas }
local MARKS = { "teal", "pink", "orange", "blue", "gold" }
local function boards(live)
	for name, show in SHOW do
		local b, q = at("Boards", "Leaderboard " .. name, "ListPlate", "List"), live.Boards:FindFirstChild(name)
		for i = 1, b and q and 8 or 0 do
			local row = b:FindFirstChild("Row" .. i)
			if row then
				local who, n = q:GetAttribute("Name" .. i), q:GetAttribute("Value" .. i)
				put(row:FindFirstChild("PlayerName"), who or "Be the first!")
				put(row:FindFirstChild("Value"), n and show(n) or "-")
			end
		end
	end
	-- what comes tonight: only who sent something in, never what
	local lots, q = at("Boards", "Next items", "LotPlate", "Lots"), live.Boards:FindFirstChild("Next")
	if lots and q then
		local last = lots:FindFirstChild("Lot5") and 5 or 4
		for i = 1, last do
			local f = lots:FindFirstChild("Lot" .. i)
			if f and i == 5 then
				local level = workspace:GetAttribute("Special")
				put(f:FindFirstChild("Item"), level and string.upper(level) or "SPECIAL")
				put(f:FindFirstChild("Seller"), "from the market")
			elseif f then
				local who = q:GetAttribute("Name" .. i)
				put(f:FindFirstChild("Item"), who and "from" or "free place")
				put(f:FindFirstChild("Seller"), who or "send yours!")
			end
		end
	end
	local news = live.Boards:GetAttribute("Headline")
	if news then write(at("Arrival", "Arrival gate", "The Daily Fake", "Headline"), news) end
	local fooled = State.daily and State.daily.fooled
	write(at("FakeOfDay", "Fake of the Day", "Score", "FooledText"), fooled and fooled .. "%" or "?")
end

---------------------------------------------------------------- stalls: what is sold, and the one special thing
local stars = {} -- [marker] = sign
local function stalls(live)
	local seen = {}
	for _, s in live.Stalls:GetChildren() do
		local stall = at("Stalls", "Stall " .. s.Name)
		for i = 1, stall and 6 or 0 do
			local q, spot = s:FindFirstChild(tostring(i)), stall:FindFirstChild("PickSlot_" .. i)
			if q and spot and q:GetAttribute("Special") and not q:GetAttribute("Sold") then
				seen[spot] = true
				if not stars[spot] or not stars[spot].Parent then
					local root, gui = Ui.board("Special", spot, { box = { 132, 44 }, far = 95, lift = 3.6 })
					gui.AlwaysOnTop = false
					local f = Ui.plate(root, { color = "gold", round = 13, studs = 0.5, ink = 3, box = UDim2.fromScale(1, 1) })
					Ui.icon(f, "spark", { at = UDim2.new(0, 1, 0.5, 0), pin = { 0, 0.5 }, box = { 40, 40 }, z = 3 })
					Ui.text(f, { text = "SPECIAL", size = 19, at = { 38, 0 }, box = UDim2.new(1, -44, 1, 0), z = 3, fit = true })
					stars[spot] = gui
				end
			end
		end
	end
	for spot, gui in stars do if not seen[spot] then gui:Destroy(); stars[spot] = nil end end
end

---------------------------------------------------------------- while you were away
local function back(v)
	local n = #(v.sold or {})
	if n == 0 and #(v.back or {}) == 0 then return end
	local text = n > 0 and "You sold " .. n .. (n == 1 and " thing for " or " things for ") .. Rules.money(v.coins or 0) .. "!" or "Look at your shelves!"
	Toasts.big({ title = "WELCOME BACK!", text = text, icon = "gift", color = "yellow" })
	if n > 0 then Toasts.fly(12) end
	local bad = #(v.back or {})
	if bad > 0 then task.delay(3, function() State.say(bad .. (bad == 1 and " fake came" or " fakes came") .. " back while you were away.", "bad", "angry") end) end
end

function World.start()
	State.on("away", function(v) task.delay(1.2, back, v) end)
	task.spawn(function()
		local live = ReplicatedStorage:WaitForChild("Live")
		while Players.LocalPlayer.Parent do
			shops(live); boards(live); stalls(live)
			task.wait(1)
		end
	end)
end

return World
