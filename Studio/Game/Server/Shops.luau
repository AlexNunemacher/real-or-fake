--[[
	REAL OR FAKE - who owns which shop, which building stands there and what stands on its shelves. It also brings players from place to place.

	Shops.start()                        Shops.step()
	Shops.plot(player) -> 1..8 or nil    Shops.owner(plot) -> player or nil
	Shops.spot(plot, "InspectSpot") -> CFrame or nil      a marker of the building that stands there now. Ask every time, a bigger shop is another building
	Shops.level(player) -> 1 to 4        Shops.info(player) -> Config.SHOP[level]
	Shops.near(player) -> bool           is he in his own shop? Without a character: Shops.nearInTests
	Shops.go(player, "stalls") -> bool   brings him to "shop", "auction", "stalls", "tools" or "daily". Everybody gets his own spot there
	Shops.put(player, cf)                brings him exactly there. cf lies on the floor
	Shops.build(plot, level)             a new building, and the devices show how it falls into place

	A free shop is a Corner Shop with example goods and "$?" on its price tags. As soon as somebody lives there only his own things stand in it.
	The shelves are always drawn from what Stock says, nobody has to tell this file what to show.
	Everybody arrives at the gate, only the first day (as long as he is learning) begins at his own counter.
	Wishes: upgrade, go, look, lookTest, lookDone. It writes Owner, Name, Level, Stars and Fooled1 .. Fooled4 (so many people believed the fake on
	this show stand) into Live and the attribute Plot onto the player.
	The sign over the door is written by every device from Live (Client/World), so nothing has to be cleared there when somebody leaves.
]]
local ServerStorage = game:GetService("ServerStorage")
local Game = game:GetService("ReplicatedStorage").Game
local Config, Rules, Net = require(Game.Config), require(Game.Rules), require(Game.Net)
local Bus, Live = require(script.Parent.Bus), require(script.Parent.Live)
local Profiles, Stock, Models = require(script.Parent.Profiles), require(script.Parent.Stock), require(script.Parent.Models)
local Shops = { nearInTests = true }

local ORDER = { 2, 6, 3, 7, 1, 5, 4, 8 } -- the shops in the middle first, so people live close together
local FREE = 2 -- the level of a shop without an owner
local EXAMPLE = "$?" -- stands on the price tags of the example goods
local TRIPS = { -- so many studs in front of this marker he stands and looks at it
	auction = { 60, "Stage", "Auction stage", "ItemSlot" }, -- on the carpet in front of the yard
	stalls = { 23, "Landmark", "Wishing fountain", "LandmarkTop" }, -- between the four stalls with collectibles
	tools = { 6, "Stalls", "Stall Tools", "PickSlot_2" },
	daily = { 20, "FakeOfDay", "Fake of the Day", "DailyItem" },
}
local SIDE, ROW = 5, 4 -- studs between two people there, an avatar is about 4 wide. Two rows of four, everybody has the spot with the number of his shop
local LIFT = 3.5 -- studs from the floor to the middle of a character, and a little more
local PATIENCE = 2 -- seconds to wait for the place he goes to. With an old phone he would fall through a floor that is not there yet
local SETTLE = 0.1 -- seconds: Roblox puts a new character onto the arrival a moment after it has come into the world
local DRESSING = 300 -- so many times we look (every 0.1 seconds) whether it has come. Its clothes are loaded first, and that can take a while
local STANDS = Config.SHOP[#Config.SHOP].stands -- no shop has more show stands

local plots, owners = {}, {} -- [player] = plot, [plot] = player
local samples = {} -- [plot] = the example goods of both buildings
local shelves = {} -- [plot] = { [slot] = { cf, room, tag, and what stands there: uid, model } }
local looks = {} -- [player] = the key of the model he looks at
local trips = setmetatable({}, { __mode = "k" }) -- [player] = his newest trip
local wires = {} -- [player] = the connection that waits for his next character

function Shops.plot(player) return plots[player] end
function Shops.owner(plot) return owners[plot] end
function Shops.level(player)
	local data = Profiles.get(player)
	return data and data.shop or 1
end
function Shops.info(player) return Config.SHOP[Shops.level(player)] end

---------------------------------------------------------------- the building
local function map(...) -- a thing of the map
	local x = workspace:FindFirstChild("Map")
	for _, name in { ... } do x = x and x:FindFirstChild(name) end
	return x
end
local function building(plot) return map("Shops", "Shop " .. plot) end
function Shops.spot(plot, name)
	local marker = map("Shops", "Shop " .. plot, name)
	return marker and marker.CFrame
end
local function waiting(plot, level) -- the building of that level which waits for this plot
	for _, house in ServerStorage.ShopLevels:GetChildren() do
		if house.Name == "Shop " .. plot and house:GetAttribute("Level") == level then return house end
	end
	return nil
end
local function swap(plot, level, new)
	local old = building(plot)
	if Models.off or not old or old:GetAttribute("Level") == level then return end
	local house = waiting(plot, level)
	if not house then warn("Shops: there is no building of level " .. level .. " for plot " .. plot) return end
	house:SetAttribute("BuiltAt", new and workspace:GetServerTimeNow() or nil)
	house.Parent, old.Parent = old.Parent, ServerStorage.ShopLevels
	workspace:SetAttribute("Shop" .. plot, level) -- ShopCamera on the devices reads it
end

---------------------------------------------------------------- what stands in it
local function places(plot) -- all shelves and stands of the building that is there now
	local house, out, tags = building(plot), {}, {}
	if not house then return out end
	local level = house:GetAttribute("Level")
	for _, x in house:GetDescendants() do if x:HasTag("PriceTag") then table.insert(tags, x) end end
	for slot = 1, Config.SHOP[level].slots do
		local cf = Shops.spot(plot, "ShelfSlot_" .. slot)
		table.sort(tags, function(a, b) return (a.Position - cf.Position).Magnitude < (b.Position - cf.Position).Magnitude end)
		out[slot] = { cf = cf, room = Config.ROOM.shelf[level], tag = tags[1] }
	end
	for i = 1, Config.SHOP[level].stands do out[Config.STAND + i] = { cf = Shops.spot(plot, "PedestalSlot_" .. i), room = Config.ROOM.stand } end
	return out
end
local function draw(plot) -- only what has changed. Everything else stays where it is
	local owner, items = owners[plot], {}
	for _, item in owner and Stock.items(owner) or {} do items[item.at] = item end -- slot numbers, and "back" that nobody asks for
	for slot, q in shelves[plot] do
		local item = items[slot]
		if q.model and (not item or item.uid ~= q.uid) then
			q.model:Destroy()
			q.model = nil
		end
		if item and not q.model then
			q.uid, q.model = item.uid, Models.light(item, Models.world("Shelves", plot), q.cf, q.room[1], q.room[2], q.room[3])
			q.model.Name = tostring(slot)
		end
		if q.tag then Models.tag(q.tag, not owner and EXAMPLE or item and item.price or nil) end
	end
	for i = 1, STANDS do -- only for a proven fake. The stamp of the auction writes this number, so before the truth is out there is none
		local item = items[Config.STAND + i]
		Live.set(Live.shop(plot), { ["Fooled" .. i] = item and (item.state == "fake" or item.trophy) and (item.fooled or 0) > 0 and item.fooled or false })
	end
end
local function settle(plot, level, new) -- everything anew. new = it was just built, and everybody shall see that
	for _, q in shelves[plot] do if q.model then q.model:Destroy() end end
	for _, thing in samples[plot] do Models.hide(thing, owners[plot] ~= nil) end
	swap(plot, level, new)
	shelves[plot] = places(plot)
	draw(plot)
end
function Shops.build(plot, level) settle(plot, level, true) end

---------------------------------------------------------------- going somewhere
function Shops.near(player)
	local plot, body = plots[player], player.Character
	if not plot then return false end
	local counter = body and Shops.spot(plot, "InspectSpot")
	if not counter then return Shops.nearInTests end
	return (body:GetPivot().Position - counter.Position).Magnitude < Config.CUSTOMERS.near
end
function Shops.put(player, cf)
	local trip = {}
	trips[player] = trip
	if not player.Character then return end
	task.spawn(function()
		pcall(player.RequestStreamAroundAsync, player, cf.Position, PATIENCE)
		local body = player.Character
		if trips[player] ~= trip or not body then return end -- he is gone, or already on his way to another place
		local human = body:FindFirstChildOfClass("Humanoid")
		local weld = human and human.SeatPart and human.SeatPart:FindFirstChild("SeatWeld")
		if weld then -- or the bench he sits on would come along
			weld:Destroy()
			human.Sit = false
		end
		body:PivotTo(cf + Vector3.yAxis * LIFT)
	end)
end
function Shops.go(player, where)
	local plot, trip, cf = plots[player], TRIPS[where], nil
	if not plot then return false end
	if where == "shop" then cf = Shops.spot(plot, "OwnerSpot")
	elseif trip then
		local marker, nr = map(table.unpack(trip, 2)), plot - 1
		if marker then
			cf = marker.CFrame * CFrame.new((nr % 4 - 1.5) * SIDE, 0, -trip[1] - nr // 4 * ROW) * CFrame.Angles(0, math.pi, 0)
			cf -= Vector3.yAxis * cf.Y -- the ground of the market is at 0
		end
	end
	if cf then Shops.put(player, cf) end
	return cf ~= nil
end
local function arrive(player, body) -- a new character of somebody who is learning: his lessons happen at his own counter
	local data = Profiles.get(player)
	if not data or data.tut >= Config.LEARNED then return end
	for _ = 1, DRESSING do
		if player.Character ~= body or body:IsDescendantOf(workspace) then break end
		task.wait(SETTLE)
	end
	task.wait(SETTLE)
	if player.Character == body then Shops.go(player, "shop") end
end

---------------------------------------------------------------- coming and leaving
local function putBack(player) -- what he looks at
	if looks[player] then Models.drop(player, looks[player]) end
	looks[player] = nil
end
local function come(player, data)
	local plot
	for _, n in ORDER do plot = plot or not owners[n] and n or nil end
	if not plot then return Profiles.kick(player, "This market is full. Please join another one!") end
	plots[player], owners[plot] = plot, player
	player:SetAttribute("Plot", plot)
	Live.set(Live.shop(plot), { Owner = player.UserId, Name = player.DisplayName, Level = data.shop, Stars = Rules.stars(data.rep) })
	settle(plot, data.shop)
	local added = player.CharacterAdded -- most stand-ins of the tests have none
	if added then wires[player] = added:Connect(function(body) arrive(player, body) end) end
	if player.Character then task.spawn(arrive, player, player.Character) end
end
local function leave(player)
	putBack(player)
	if wires[player] then wires[player]:Disconnect() end
	local plot = plots[player]
	trips[player], wires[player], plots[player] = nil, nil, nil
	if not plot then return end
	owners[plot] = nil
	player:SetAttribute("Plot", nil)
	Live.set(Live.shop(plot), { Owner = 0, Name = false, Level = false, Stars = false })
	Live.shop(plot).Folk:ClearAllChildren() -- his last customers are still walking away, the next owner must not find them in his shop
	settle(plot, FREE)
end

function Shops.start()
	for plot = 1, Config.PLOTS do
		shelves[plot], samples[plot] = {}, {}
		for _, street in { map("Shops"), ServerStorage:FindFirstChild("ShopLevels") } do
			for _, house in street:GetChildren() do
				local goods = house.Name == "Shop " .. plot and house:FindFirstChild("Samples")
				if goods then table.insert(samples[plot], goods) end
			end
		end
	end
	Bus.hello("me.plot", Shops.plot)
	Bus.on("ready", come)
	Bus.on("leaving", leave)
	local function changed(player) if plots[player] then draw(plots[player]) end end
	Bus.on("stock", changed)
	Bus.on("price", changed)
	Bus.on("level", function(player, level)
		local plot = plots[player]
		if not plot then return end
		Live.set(Live.shop(plot), { Level = level })
		Shops.build(plot, level)
		if Shops.near(player) then Shops.go(player, "shop") end -- the walls of the new building may stand where he stands now
	end)

	Net.handle("upgrade", {}, function(player)
		local data = Profiles.get(player)
		if not data then return false, "loading" end
		local level = data.shop + 1
		local shop = Config.SHOP[level]
		if not shop then return false, "You have the biggest shop already!" end
		if not Models.off and plots[player] and not waiting(plots[player], level) then return false, "This shop is not ready yet!" end -- nobody pays for a building that this version of the market does not have
		if not Stock.pay(player, shop.price, "upgrade") then return false, Stock.why(player, shop.price) end
		data.shop = level
		Profiles.tell(player, { shop = level })
		Bus.fire("level", player, level)
		return true
	end)
	Net.handle("go", { to = "word" }, function(player, q)
		if not plots[player] then return false, "loading" end
		if not Shops.go(player, q.to) then return false, "unknown" end
		return true
	end)
	Net.handle("look", { uid = "word" }, function(player, q)
		if not Profiles.get(player) then return false, "loading" end
		local item = Stock.get(player, q.uid)
		if not item then return false, "gone" end
		putBack(player)
		looks[player] = Models.give(player, item)
		return true, { key = looks[player], item = Stock.view(item) }
	end)
	Net.handle("lookTest", { uid = "word", tool = "word" }, function(player, q)
		local data = Profiles.get(player)
		if not data then return false, "loading" end
		local item, what = Stock.get(player, q.uid), Config.FINDS[q.tool]
		if not item then return false, "gone" end
		if not what then return false, "unknown" end
		if not data.tools[q.tool] then return false, "You do not have this tool yet!" end
		item.tested[what] = true
		Stock.touch(player, item)
		return true, Stock.view(item)
	end)
	Net.handle("lookDone", {}, function(player)
		putBack(player)
		return true
	end)
end
function Shops.step()
	for plot, player in owners do
		local data = Profiles.get(player)
		if data then Live.set(Live.shop(plot), { Stars = Rules.stars(data.rep) }) end
	end
end

return Shops
