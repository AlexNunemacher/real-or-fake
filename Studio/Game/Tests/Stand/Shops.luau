-- stand-in for Shops: the first free shop, everything stands at simple places
local Config = require(game:GetService("ReplicatedStorage").Game.Config)
local Bus, Profiles = require(script.Parent.Bus), require(script.Parent.Profiles)
local Shops = { nearInTests = true, wents = {} }
local owners = {}
function Shops.start()
	Bus.on("ready", function(p) for i = 1, Config.PLOTS do if not owners[i] then owners[i] = p; p:SetAttribute("Plot", i); break end end end)
	Bus.on("leaving", function(p) for i, q in owners do if q == p then owners[i] = nil end end end)
	Bus.hello("me.plot", Shops.plot)
end
function Shops.step() end
function Shops.plot(p) for i = 1, Config.PLOTS do if owners[i] == p then return i end end end
function Shops.owner(plot) return owners[plot] end
function Shops.spot(plot) return owners[plot] and CFrame.new(plot * 50, 5, 0) or nil end
function Shops.level(p) return Profiles.get(p).shop end
function Shops.info(p) return Config.SHOP[Profiles.get(p).shop] end
function Shops.near() return Shops.nearInTests end
function Shops.go(p, where) table.insert(Shops.wents, { p, where }); return true end
function Shops.put(p, cf) table.insert(Shops.wents, { p, cf }) end
return Shops
