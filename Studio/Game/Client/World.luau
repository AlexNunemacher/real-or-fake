--[[
	REAL OR FAKE - writes what everybody may see onto the signs of the market: names over the shops, leaderboards, the next items, the newspaper,
	SOLD and the special thing on the stalls, who hosts next. The server only keeps the facts (ReplicatedStorage.Live), every device writes its own signs.
	Whoever has bought it gets an OPEN sign at his shop, or a golden frame round his name. Over a fake on a show stand floats how many people it has fooled,
	at the name of a shop how many golden eyes its owner has: so many cards of the Fake of the Day were full.

	World.start()
	World.fooled(Live)            the signs over the show stands: PedestalSlot_1 .. 4 of a shop and Fooled1 .. Fooled4 of its folder in Live.Shops
	World.eyes(Live)              the golden eyes: OwnerName of a shop and Cards of its folder
	World.score(sign, fooled)     the sign at the tent of the Fake of the Day: how many were wrong today (State.daily.fooled)
	World.home(seconds) -> bool   waits until his own shop is there and all its shapes are loaded, but not longer than that. In the lesson the first picture of the game stays until then
	World.mythics({ part, ... })  the name plates in the show windows of the auction hall: parts with the tag MythicName, their attribute Item is the short name of the thing
	Looks once a second. So it does not matter when a sign arrives, or when a shop is built anew.
]]
local CollectionService, ContentProvider = game:GetService("CollectionService"), game:GetService("ContentProvider")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Game = ReplicatedStorage:WaitForChild("Game")
local Catalog, Config, Rules = require(Game:WaitForChild("Catalog")), require(Game:WaitForChild("Config")), require(Game:WaitForChild("Rules"))
local Ui, State, Screens = require(script.Parent.Ui), require(script.Parent.State), require(script.Parent.Screens)
local Offers = require(script.Parent.OffersScreen)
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
local extra = {} -- ["1Open"] = { at = the place, model }
local function hang(key, name, at) -- a sign from GameAssets.Show (MapBuilder.ShowThings) hangs at this place. at = nil: away with it. A shop that was built anew has a new place
	local had = extra[key]
	if had and (had.at ~= at or had.name ~= name) then had.model:Destroy(); extra[key], had = nil, nil end
	local show = at and not had and ReplicatedStorage:FindFirstChild("GameAssets")
	local pattern = show and show:FindFirstChild("Show") and show.Show:FindFirstChild(name)
	if not pattern then return end
	local m = pattern:Clone()
	m:PivotTo(at.CFrame * CFrame.Angles(0, math.pi, 0)) -- the front of a place is -Z, the front of a sign +Z
	m.Parent = workspace
	extra[key] = { at = at, name = name, model = m }
end
local WHITE, GOLD = Color3.fromRGB(255, 252, 246), Color3.fromRGB(255, 214, 90)
local function shops(live)
	local plot = State.me.plot
	for i = 1, Config.PLOTS do
		local s, q = at("Shops", "Shop " .. i), live.Shops:FindFirstChild(tostring(i))
		local gold = q and q:GetAttribute("Gold") == true
		local plate = s and s:FindFirstChild("OwnerName", true)
		if s and q then
			local name = q:GetAttribute("Name")
			write(plate, i == plot and "MY SHOP" or name and name ~= "" and owner(name) or "OPENING SOON")
			local label = plate and plate:FindFirstChildWhichIsA("TextLabel", true)
			if label then
				label.TextColor3 = gold and GOLD or WHITE
				label.AutoLocalize = i == plot or not name or name == "" -- the name of a person is no word
			end
		end
		hang(i .. "Open", "OpenSign", q and q:GetAttribute("Open") and s and s:FindFirstChild("OpenSpot", true) or nil)
		hang(i .. "Gold", "GoldName" .. math.min(s and s:GetAttribute("Level") or 1, 2), gold and plate or nil) -- from the Corner Shop on the board with the name is always the same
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
local prices = {} -- what Roblox says: [id of an offer] = text
local function price(id) -- never waits
	if prices[id] == nil then
		prices[id] = false
		for _, q in Config.OFFERS do
			if q.id == id then task.spawn(function() prices[id] = Offers.price(q) or false; task.delay(prices[id] and 300 or 15, function() prices[id] = nil end) end) end -- no answer: asks again soon
		end
	end
	return prices[id]
end
local function extras(live) -- the stand THROW STUFF!
	local stand, me = at("Boards", "Auction extras"), State.me.extra
	if not stand then return end
	local host = live.Boards:GetAttribute("Host")
	write(stand:FindFirstChild("NextHost", true), "NEXT HOST: " .. (host and string.upper(host) or "YOU?"))
	write(stand:FindFirstChild("HostState", true), me and me.hosts > 0 and "YOURS!" or price("host") or "SOON!")
	write(stand:FindFirstChild("ThrowOffer", true), me and me.throws > 0 and "YOU HAVE " .. me.throws or price("throws5") and "5 FOR " .. price("throws5") or "SOON!")
end
local SHOW = { Richest = Rules.short, Bluff = Rules.commas, Collectors = Rules.commas, Eyes = Rules.commas }
local MARKS = { "teal", "pink", "orange", "blue", "gold" }
function World.score(sign, fooled) -- a big word, and a small one under it: that is the other plate with letters
	local big, small = Rules.fooled(fooled)
	for _, x in sign and sign:GetChildren() or {} do
		if x.Name == "FooledText" then write(x, big) elseif x:FindFirstChildWhichIsA("SurfaceGui") then write(x, (string.gsub(string.upper(small), " WERE", "\nWERE"))) end
	end
end
local function boards(live)
	for name, show in SHOW do
		local b, q = at("Boards", "Leaderboard " .. name, "ListPlate", "List"), live.Boards:FindFirstChild(name)
		for i = 1, b and q and 8 or 0 do
			local row = b:FindFirstChild("Row" .. i)
			if row then
				local who, n = q:GetAttribute("Name" .. i), q:GetAttribute("Value" .. i)
				local label = row:FindFirstChild("PlayerName")
				if label then label.AutoLocalize = who == nil end -- the name of a person is no word
				put(label, who or "Be the first!")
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
				put(f:FindFirstChild("Item"), level and string.upper(level) or "?") -- the word SPECIAL stands beside it already
				put(f:FindFirstChild("Seller"), "from the market")
			elseif f then
				local who, label = q:GetAttribute("Name" .. i), f:FindFirstChild("Seller")
				if label then label.AutoLocalize = who == nil end
				put(f:FindFirstChild("Item"), who and "from" or "free place")
				put(label, who or "send yours!")
			end
		end
	end
	local news = live.Boards:GetAttribute("Headline")
	if news then write(at("Arrival", "Arrival gate", "The Daily Fake", "Headline"), news) end
	World.score(at("FakeOfDay", "Fake of the Day", "Score"), State.daily and State.daily.fooled)
	extras(live)
end

---------------------------------------------------------------- signs that float over a thing: only from near, and never in front of something that stands before them
local function float(signs, spot, text, o) -- signs = all of this kind: [marker] = { gui, label }
	local had = signs[spot]
	if not had or not had.gui.Parent then
		local root, gui = Ui.board(o.name, spot, o)
		gui.AlwaysOnTop = false
		local f, high = Ui.plate(root, { color = o.color, round = 13, studs = 0.5, ink = 3, box = UDim2.fromScale(1, 1) }), o.box[2] - 4
		Ui.icon(f, o.icon, { at = UDim2.new(0, 1, 0.5, 0), pin = { 0, 0.5 }, box = { high, high }, z = 3 })
		had = { gui = gui, label = Ui.text(f, { size = o.size, at = { high - 2, 0 }, box = UDim2.new(1, -high - 4, 1, 0), z = 3, fit = true, line = 0.9 }) }
		signs[spot] = had
	end
	put(had.label, text)
end
local function sweep(signs, seen) -- away with all that nobody needs any more
	for spot, q in signs do if not seen[spot] then q.gui:Destroy(); signs[spot] = nil end end
end

-- the one special thing on the stalls
local SPECIAL, stars = { name = "Special", icon = "spark", color = "gold", size = 19, box = { 132, 44 }, far = 95, lift = 3.6 }, {}
local function stalls(live)
	local seen = {}
	for _, s in live.Stalls:GetChildren() do
		local stall = at("Stalls", "Stall " .. s.Name)
		for i = 1, stall and 6 or 0 do
			local q, spot = s:FindFirstChild(tostring(i)), stall:FindFirstChild("PickSlot_" .. i)
			if q and spot and q:GetAttribute("Special") and not q:GetAttribute("Sold") then
				seen[spot] = true
				float(stars, spot, "SPECIAL", SPECIAL)
			end
		end
	end
	sweep(stars, seen)
end

-- the fakes on the show stands of all shops
local FOOLED, proud = { name = "Fooled", icon = "trophy", color = "royal", size = 21, box = { 200, 56 }, far = 60, lift = 4.8 }, {}
function World.fooled(live)
	local seen = {}
	for i = 1, Config.PLOTS do
		local s, q = at("Shops", "Shop " .. i), live.Shops:FindFirstChild(tostring(i))
		for k = 1, s and q and Config.SHOP[#Config.SHOP].stands or 0 do
			local n, spot = q:GetAttribute("Fooled" .. k), s:FindFirstChild("PedestalSlot_" .. k)
			if n and spot then
				seen[spot] = true
				float(proud, spot, "FOOLED\n" .. Rules.commas(n) .. (n == 1 and " BIDDER!" or " BIDDERS!"), FOOLED) -- people and bots
			end
		end
	end
	sweep(proud, seen)
end

--[[
	The golden eyes: right of the name, where the number of the shop stands a second time. Above the name are the big letters of the roof and the crown of the Gold Card, below it hangs the awning.
	They are as big as a thing of the world. A plate that always keeps its size on the screen would be bigger than the shop from far away.
]]
local WIDE, HIGH, eyes = 4.4, 2.1, {} -- studs
local function eye(spot, text)
	local had = eyes[spot]
	if not had or not had.gui.Parent then
		local gui = Ui.make("BillboardGui", nil, {
			Name = "Eyes", Adornee = spot, Size = UDim2.new(WIDE, 14, HIGH, 7), SizeOffset = Vector2.new(0.5, 0), LightInfluence = 0, MaxDistance = 140, ResetOnSpawn = false,
			StudsOffsetWorldSpace = Vector3.new(-spot.Size.X / 2 - 0.1, 0, -0.9), -- whatever its name says: it counts along the edges of its thing. People see the front of the plate, that is -Z, so their right side is -X
		})
		local f = Ui.make("Frame", gui, { Name = "Plate", Size = UDim2.fromScale(1, 1), BackgroundColor3 = Ui.C.gold })
		Ui.make("UICorner", f, { CornerRadius = UDim.new(0.25, 0) })
		Ui.make("UIStroke", f, { Color = Ui.C.ink, StrokeSizingMode = Enum.StrokeSizingMode.ScaledSize, Thickness = 0.06 })
		local studs = Ui.make("ImageLabel", f, { Name = "Studs", BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), Image = Ui.PICTURES.stud, ScaleType = Enum.ScaleType.Tile, TileSize = UDim2.fromScale(0.25, 0.5), ImageTransparency = 0.5, ZIndex = 0 })
		Ui.make("UICorner", studs, { CornerRadius = UDim.new(0.25, 0) })
		Ui.icon(f, "eye", { at = UDim2.fromScale(0.04, 0.5), pin = { 0, 0.5 }, box = UDim2.fromScale(0.44, 0.92), z = 3 })
		local label = Ui.make("TextLabel", f, { Name = "Text", BackgroundTransparency = 1, Position = UDim2.fromScale(0.49, 0.1), Size = UDim2.fromScale(0.46, 0.8), FontFace = Ui.FONT.ui, TextScaled = true, TextColor3 = Ui.C.white, Text = "", ZIndex = 3 })
		Ui.make("UIStroke", label, { Color = Ui.C.ink, StrokeSizingMode = Enum.StrokeSizingMode.ScaledSize, Thickness = 0.07 })
		gui.Parent = Ui.home or Players.LocalPlayer:WaitForChild("PlayerGui")
		had = { gui = gui, label = label }
		eyes[spot] = had
	end
	put(had.label, text)
end
function World.eyes(live)
	local seen = {}
	for i = 1, Config.PLOTS do
		local s, q = at("Shops", "Shop " .. i), live.Shops:FindFirstChild(tostring(i))
		local n, spot = q and q:GetAttribute("Cards") or 0, s and s:FindFirstChild("OwnerName", true)
		if n > 0 and spot then
			seen[spot] = true
			eye(spot, Rules.commas(n))
		end
	end
	sweep(eyes, seen)
end

---------------------------------------------------------------- the first moment
function World.home(seconds) -- on his very first visit the phone has to fetch every shape. Nobody has to watch how his shop comes together
	local till, shop, loaded = os.clock() + seconds, nil, false
	repeat
		shop = State.me.plot and at("Shops", "Shop " .. State.me.plot)
		if not shop then task.wait(0.1) end
	until shop or os.clock() > till
	if not shop then return false end
	task.spawn(function() pcall(ContentProvider.PreloadAsync, ContentProvider, { shop }); loaded = true end)
	while not loaded and os.clock() < till do task.wait() end
	return loaded
end

---------------------------------------------------------------- the show windows of the Mythics. Some of them come only with a weekly drop (Config.DROPS, State switches them on)
function World.mythics(plates)
	for _, x in plates do
		local item = Catalog.items[x:GetAttribute("Item")]
		if item then write(x, item.launch and string.upper(item.name) or "COMING SOON") end
	end
end

local NOISE = { ShopBuilding = { "Falling", "build" }, Pigeon = { "Flying", "wings" } } -- what Scripts/MarketLife moves on this device can be heard: a new shop falls into place, a pigeon flies up. tag = { attribute, sound }
function World.start()
	local known = setmetatable({}, { __mode = "k" }) -- the same pigeon goes out of sight and comes back: it is heard once, not twice
	for tag, q in NOISE do
		local function listen(m)
			if known[m] then return end
			known[m] = m:GetAttributeChangedSignal(q[1]):Connect(function() if m:GetAttribute(q[1]) then Ui.sound(q[2], { at = m:GetPivot().Position }) end end)
		end
		CollectionService:GetInstanceAddedSignal(tag):Connect(listen)
		CollectionService:GetInstanceRemovedSignal(tag):Connect(function(m) -- it is gone, or out of sight. The connection would hold it for ever, a weak table does not help
			if known[m] then known[m]:Disconnect() end
			known[m] = nil
		end)
		for _, m in CollectionService:GetTagged(tag) do listen(m) end
	end
	task.spawn(function()
		local live = ReplicatedStorage:WaitForChild("Live")
		while Players.LocalPlayer.Parent do
			shops(live); boards(live); stalls(live); World.fooled(live); World.eyes(live)
			World.mythics(CollectionService:GetTagged("MythicName"))
			task.wait(1)
		end
	end)
end

return World
