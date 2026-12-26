-- stand-in for Profiles: saved games only in memory, loaded at once
local Game = game:GetService("ReplicatedStorage").Game
local Config, Net = require(Game.Config), require(Game.Net)
local Bus = require(script.Parent.Bus)
local Profiles = { time = os.time, saves = 0, kick = function(p, text) p:Kick(text) end }
local all, unsafe = {}, {}
function Profiles.new()
	return { v = 1, coins = Config.START.coins, rep = Config.REP.start, eye = 0, shop = 1, tools = {}, items = {}, found = {}, refunds = 0, saved = 0, waited = 0,
		stats = { days = 0, sold = 0, caught = 0, fooled = 0, calls = 0, right = 0, best = 0 },
		settings = { music = Config.SETTINGS.music, sound = Config.SETTINGS.sound, voice = Config.SETTINGS.voice, buzz = Config.SETTINGS.buzz },
		tut = 0, first = { lot = 0, gift = false, open = false, guests = 0, believed = false }, hints = {}, card = { marks = {}, full = 0 },
		buys = {}, news = {}, lost = {}, joined = os.time(), extra = { throws = 0, hosts = 0, visits = 0, nights = 0, sales = 0, look = {}, seen = {}, paid = {} } }
end
function Profiles.learned(data)
	data.tut, data.first, data.hints = Config.LEARNED, { lot = 2, gift = true, open = true, guests = 2, believed = true }, {}
	for _, id in Config.HINTS do data.hints[id] = true end
	return data
end
function Profiles.start()
	Bus.hello("me", function(p)
		local d = all[p]
		return { coins = d.coins, rep = d.rep, eye = d.eye, shop = d.shop, tools = d.tools, found = d.found, stats = d.stats, settings = d.settings,
			tut = d.tut, first = d.first, hints = d.hints, snacks = d.snacks, safe = not unsafe[p] }
	end)
end
function Profiles.step() end
function Profiles.get(p) return all[p] end
function Profiles.all() return all end
function Profiles.save(p) Profiles.saves += 1; return all[p] ~= nil and not unsafe[p] end
function Profiles.tell(p, part) Net.send(p, "me", part) end
function Profiles.safe(p) return all[p] ~= nil and not unsafe[p] end
function Profiles.enter(p, data) all[p] = data or Profiles.new(); Bus.fire("ready", p, all[p]) end
function Profiles.leave(p) if all[p] then Bus.fire("leaving", p, all[p]); all[p] = nil end end
function Profiles.crash() all = {} end
function Profiles.unsafe(p, is) unsafe[p] = is or nil end -- only here: this player could not be loaded
return Profiles
