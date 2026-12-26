--[[
	REAL OR FAKE - a player's device for tests: the real screens on one side, the real server modules on the other, and the wire between them. A helper, no test.

	local d = Device.new(t, { screens = { "Stock", "Item" }, start = { Stock } })
		starts these server modules, then Profiles, lets the player d.me in and builds the device. Wishes that belong to a module you do not start: answer them with
		Net.handle before you call it (without `hello`, Device does that)
	Device.new(t, { screens = ..., start = "all" })     the whole server, on its own clock:  d.m.Stock = a server module, d.now = the time, d.run(5) = five seconds go by
	before = fn(d)                            right before the device asks the server for the first time: here more of its modules can start, as in Main.client
	d.me, d.Ui, d.State, d.Screens, d.Toasts
	d.open("Stock", args) -> screen.parts     opens it and waits: in the first 0.3 seconds a window does not listen
	d.press(button)                           what a finger does. An error when the button is not on the screen
	d.words("Stock") -> text                  everything that can be read there now             d.reads("Stock", "16 / 16") -> bool
	d.asked = { { name, data }, ... }         every wish since the last d.quiet()               d.wishes("price") -> { data, ... }
	d.told, d.big                             the small messages, the big moments               d.said("Not enough") -> bool
	d.soon(fn, note)                          waits up to 2 seconds until fn() is true
	d.slow = true                             the wishes are still on their way to the server
	d.secret                                  where a message says more than the player may know. nil = nowhere, that has to stay so
	d.buttons[gui] -> button     d.sound = the last sound     d.pictures = how many 3D pictures were made     d.drawer = what PlayerGui.Looks is in the game
]]
local Server = game:GetService("ServerScriptService").Game
local Client = game:GetService("StarterPlayer").StarterPlayerScripts.Game
local Game = game:GetService("ReplicatedStorage").Game
local Device = {}
local ORDER = { "Live", "Drops", "Stock", "Boards", "Stats", "Progress", "Models", "Shops", "Desk", "Extras", "Offers", "Counter", "Shoppers", "Stalls", "Auction", "Daily", "Tutorial", "Clock" } -- as in Main. Profiles is the last one

local function copy(v) -- a message is never the same table on both sides
	if type(v) ~= "table" then return v end
	local out = {}
	for k, x in v do out[k] = copy(x) end
	return out
end

function Device.new(t, o)
	local Net, Bus, Profiles = require(Game.Net), require(Server.Bus), require(Server.Profiles)
	local Fake, Show = require(script.Parent.Fake), require(script.Parent.Screens_Look)
	local place = workspace.GameTest
	local d = { me = Fake.player("Ann"), asked = {}, told = {}, big = {}, buttons = {}, pictures = 0, slow = false, drawer = Instance.new("Folder", place) }

	---------------------------------------------------------------- the wire
	local hears = {}
	function Net.on(name, fn)
		hears[name] = hears[name] or {}
		hears[name][fn] = true
		return function() hears[name][fn] = nil end
	end
	local keep = Net.send -- the one for tests: it looks if everything in the message will arrive as it was sent
	function Net.send(player, name, data)
		keep(player, name, data)
		d.secret = d.secret or Fake.secret(data)
		for fn in player == d.me and hears[name] or {} do task.spawn(fn, copy(data)) end
	end
	function Net.all(name, data) Net.send(d.me, name, data) end
	function Net.ask(name, data)
		table.insert(d.asked, { name, copy(data) or {} })
		while d.slow do task.wait() end
		local ok, answer = Net.call(name, d.me, data)
		d.secret = d.secret or Fake.secret(answer)
		return ok, copy(answer)
	end
	Net.tell = Net.ask

	---------------------------------------------------------------- the server
	Net.handle("hello", {}, function(player) return true, Bus.helloFor(player) end)
	if o.start == "all" then
		require(Server.Store).memory()
		d.m, d.now = { Profiles = Profiles }, workspace:GetServerTimeNow()
		for i, name in ORDER do
			d.m[name] = require(Server[name])
			if d.m[name].rng then d.m[name].rng = Random.new(100 + i) end
		end
		d.m.Models.off = true
		function d.m.Offers.policy() return {} end -- nobody asks Roblox about somebody who is not there
		function d.m.Auction.passes() return true end
		for _, name in ORDER do d.m[name].start(d.now) end
		function d.run(seconds)
			while seconds > 0 do
				d.now += math.min(seconds, 0.2)
				seconds -= 0.2
				for _, name in ORDER do if d.m[name].step then d.m[name].step(d.now) end end
				if Profiles.step then Profiles.step(d.now) end
				t.breathe()
			end
		end
	else for _, module in o.start or {} do module.start() end end
	Profiles.start()
	Profiles.enter(d.me)

	---------------------------------------------------------------- the device
	local Ui = require(Client.Ui)
	Ui.home = Instance.new("Folder", place)
	local button, thumb = Ui.button, Ui.thumb
	function Ui.button(p, q)
		local b = button(p, q)
		b.o, d.buttons[b.gui] = q, b
		return b
	end
	function Ui.thumb(...) d.pictures += 1; return thumb(...) end
	function Ui.sound(name) d.sound = name end
	local Inspector = require(Client.Inspector)
	function Inspector.open(q) -- the real one would take the camera of Studio away
		local look = { model = q.model }
		for _, name in { "spot", "home", "sign", "dark", "shake", "close" } do look[name] = function() end end
		return look
	end
	local State, Screens, Toasts = require(Client.State), require(Client.Screens), require(Client.Toasts)
	d.Ui, d.State, d.Screens, d.Toasts = Ui, State, Screens, Toasts
	if d.m then function State.now() return d.now end end
	function State.learning() return d.me:GetAttribute("Learning") == true end
	function Toasts.big(q) table.insert(d.big, q) end
	for _, name in o.screens do Screens.add(require(Client[name .. "Screen"])) end
	if o.before then o.before(d) end
	State.start()
	State.on("toast", function(v) table.insert(d.told, v) end)

	---------------------------------------------------------------- hands and eyes
	function d.quiet() table.clear(d.asked); table.clear(d.told); table.clear(d.big) end
	function d.open(name, args)
		Screens.open(name, args)
		task.wait(0.32)
		return Screens.get(name).parts
	end
	function d.press(b)
		if not b or not Ui.seen(b.gui) then error((b and b.gui.Name or "this button") .. " is not on the screen", 2) end
		task.spawn(Show.press, b)
	end
	function d.wishes(name)
		local out = {}
		for _, q in d.asked do if q[1] == name then table.insert(out, q[2]) end end
		return out
	end
	function d.soon(fn, note, seconds)
		local till, frames = os.clock() + (seconds or 2), 0
		while not fn() and (os.clock() < till or frames < 30) do task.wait(); frames += 1 end -- when Studio stood still for a moment, everything that was due comes in the frames after it
		t.ok(fn(), note)
	end
	function d.words(name)
		local out = {}
		for _, x in Ui.home[name .. "Screen"]:GetDescendants() do
			if x:IsA("TextLabel") and x.Text ~= "" and Ui.seen(x) and not x:FindFirstAncestorWhichIsA("ViewportFrame") then table.insert(out, x.Text) end -- not the letters on the 3D items
		end
		return table.concat(out, "\n")
	end
	function d.reads(name, text) return string.find(d.words(name), text, 1, true) ~= nil end
	function d.said(text) for _, v in d.told do if string.find(v.text, text, 1, true) then return true end end return false end
	return d
end

return Device
