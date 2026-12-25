-- stand-in for Shops: the first free shop, everything stands at simple places. It has no wishes, writes nothing into Live and never touches the map
local Config = require(game:GetService("ReplicatedStorage").Game.Config)
local Bus, Profiles = require(script.Parent.Bus), require(script.Parent.Profiles)
local Shops = { nearInTests = true, wents = {}, builds = {} } -- what somebody asked for: { player, "auction" or CFrame }, { plot, level }
local PLACES = { shop = true, auction = true, stalls = true, tools = true, daily = true }
local owners = {}
function Shops.start()
	Bus.on("ready", function(p)
		for i = 1, Config.PLOTS do if not owners[i] then owners[i] = p; p:SetAttribute("Plot", i); return end end
		Profiles.kick(p, "This market is full. Please join another one!")
	end)
	Bus.on("leaving", function(p) local i = Shops.plot(p); if i then owners[i] = nil; p:SetAttribute("Plot", nil) end end)
	Bus.on("level", function(p, level) local i = Shops.plot(p); if i then Shops.build(i, level) end end)
	Bus.hello("me.plot", Shops.plot)
end
function Shops.step() end
function Shops.plot(p) for i = 1, Config.PLOTS do if owners[i] == p then return i end end return nil end
function Shops.owner(plot) return owners[plot] end
function Shops.spot(plot) return plot >= 1 and plot <= Config.PLOTS and CFrame.new(plot * 50, 5, 0) or nil end
function Shops.level(p) local data = Profiles.get(p); return data and data.shop or 1 end
function Shops.info(p) return Config.SHOP[Shops.level(p)] end
function Shops.near(p) return Shops.nearInTests and Shops.plot(p) ~= nil end
function Shops.go(p, where)
	if not PLACES[where] or not Shops.plot(p) then return false end
	table.insert(Shops.wents, { p, where })
	return true
end
function Shops.put(p, cf) table.insert(Shops.wents, { p, cf }) end
function Shops.build(plot, level) table.insert(Shops.builds, { plot, level }) end
return Shops
