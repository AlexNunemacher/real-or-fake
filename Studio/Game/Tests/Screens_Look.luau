--[[
	REAL OR FAKE - a quick look at the windows for my items, without the game and without a server. A helper, no test.
	In Edit, through execute_luau (how it works: Tools/ScreenLab.luau):
	    local function get(path) return game:GetService("HttpService"):GetAsync("http://localhost:8766/Studio/" .. path, true) end
	    local Lab = loadstring(get("Tools/ScreenLab.luau"))()
	    Lab.show(function(Ui, load) load("Tests/Screens_Look").open(load, "Stock", "full") end)      now take a picture
	    Lab.clear()

	Look.open(load, name, how, args) -> screen      name: Stock, Item, Look, Tonight, Upgrade      how: "empty" (a new player), "normal", "full" (24 things, long names, high prices)
	                                                args: what Screens.open gets. The things are called "u1", "u2" ... in the order of the lists below
	Look.press(screen.parts.fill)                   does what a finger does. In the first 0.3 seconds after opening the windows do not listen
	Look.fill(load, how)                            only the example data
]]
local GuiService = game:GetService("GuiService")
local ServerStorage = game:GetService("ServerStorage")
local Look = {}
local BAR = 58 -- pixels. The bar with the buttons of Roblox pushes every window down, but Edit does not show it

-- id, where, what else its owner knows
local NORMAL = {
	{ "boltbot", 1, { paid = 60 } }, { "winklo", 2, { paid = 55, state = "real" } }, { "yeti350", 3, { paid = 240, wear = "dirty" } },
	{ "rubaduck", "back", { paid = 62 } }, { "aibark", "back", { paid = 250, sticker = "REAL" } }, { "bleepo", "back", { paid = 5, state = "fake", flaws = { count = "There are 3 buttons", label = "BLEEP0", weight = "110 g instead of 150 g" } } },
	{ "skyhoopster1", "back", { paid = 58, sticker = "FAKE", wear = "scratched" } }, { "tamagotcha", "auction", { paid = 70 } },
}
local FULL = {
	{ "tincrownoflombardo", 1, { paid = 260 } }, { "goldenboltbot", 2, { paid = 3900, state = "real" } }, { "captainduckworth", 3, { paid = 61, wear = "dirty" } }, { "yeti350", 4, { paid = 240, state = "odd", flaws = { count = "Only 5 arms" } } },
	{ "grimjaw", 5, { paid = 920 } }, { "patrickgrandmaster", 6, { paid = 14500 } }, { "winklo", 7, { paid = 55 } }, { "bleepogrape", 8, { paid = 270, sticker = "REAL" } },
	{ "machinoman", 101, { paid = 15000, state = "real" } }, { "rollschoicezero", 102, { paid = 1000, state = "fake", trophy = true, fooled = 12, flaws = { count = "Only 10 bars" } } },
	{ "henryslostcrown", "back", { paid = 13250 } }, { "bugnottinoir", "back", { paid = 4100, sticker = "FAKE" } }, { "rubaduck", "back", { paid = 48, state = "odd", flaws = { color = "Red beak" } } },
	{ "tincrownoflombardo", "back", { paid = 20, state = "fake", flaws = { count = "Only 3 flowers", color = "Pink stones", label = "LOMBARDI", seams = "All flowers are the same", weight = "140 g instead of 200 g", uv = "The hidden mark is wrong", serial = "The number starts with IC" } } },
	{ "splashtle", "back", { paid = 230, state = "real" } }, { "discoducky", "back", { paid = 870, state = "fake", trophy = true, fooled = 7, flaws = { count = "Only 7 mirrors" } } }, { "snappo", "auction", { paid = 66 } },
	{ "seagull300", "back", { paid = 4300, wear = "scratched" } }, { "empresseugenia", "back", { paid = 900 } }, { "bleepo", "back", { paid = 5, state = "fake", flaws = { count = "There are 3 buttons" } } },
	{ "walthum", "back", { paid = 250, sticker = "REAL" } }, { "boltbot", "back", { paid = 5, state = "fake", trophy = true, flaws = { count = "Only 5 big rivets" } } }, { "manxter", "back", { from = "gift" } }, { "gameandclock", "back", { paid = 980 } },
}
local ME = {
	empty = { coins = 300, shop = 1, tools = {} },
	normal = { coins = 1250, shop = 1, tools = { scale = true, lamp = true }, send = "u8" },
	full = { coins = 1250000, shop = 2, tools = { scale = true, lamp = true, book = true }, send = "u17" },
}

function Look.fill(load, how)
	local State, Rules = load("Client/State"), load("Shared/Rules")
	State.me = table.clone(ME[how])
	State.me.plot, State.me.rep, State.me.eye, State.me.found, State.me.stats, State.me.safe = 1, 60, 40, {}, {}, true
	State.items = {}
	for i, q in how == "normal" and NORMAL or how == "full" and FULL or {} do
		local o = q[3]
		local v = { uid = "u" .. i, id = q[1], at = q[2], paid = o.paid, from = o.from or "customer", sticker = o.sticker, state = o.state, flaws = o.flaws, trophy = o.trophy, fooled = o.fooled, tests = {} }
		v.wear = o.wear and { kind = o.wear } or nil
		v.worth = Rules.worth({ id = v.id, state = v.state, wear = o.wear and { k = 0.8 } })
		if type(v.at) == "number" and v.at <= 8 then v.price = v.worth end
		State.items[v.uid] = v
	end
	State.phase, State.ends, State.ready = "Shop", State.now() + 95, true
end

local function model(id) -- the finished item with every detail
	for _, m in ServerStorage.Collectibles.Full:GetDescendants() do if m:IsA("Model") and m:GetAttribute("Item") == id then return m end end
	return nil
end
local function phone(Ui) -- a window in the game: the size comes from the whole screen, not only from the part that Edit shows
	local all = GuiService:GetInsetArea(Enum.ScreenInsets.None)
	local size = Vector2.new(all.Width, all.Height)
	local k = math.min(size.X / 960, size.Y / 560)
	Ui.scale = k <= 1 and k or 1 + (k - 1) * 0.42
	Ui.size, Ui.phone = size / Ui.scale, size.Y < 520
end

function Look.press(b) if b.on then b.o.click(b) elseif b.o.refused then b.o.refused() end end
function Look.open(load, name, how, args)
	local Ui, State, Screens = load("Client/Ui"), load("Client/State"), load("Client/Screens")
	local button = Ui.button
	Ui.button = function(p, o) -- remembers what it does, for Look.press
		local b = button(p, o)
		b.o = o
		return b
	end
	if name ~= "Look" then phone(Ui) end
	Look.fill(load, how or "normal")
	local drawer = Instance.new("Folder")
	drawer.Name, drawer.Parent = "Looks", Ui.home
	function State.ask(wish, data) -- nobody is there to answer
		if wish ~= "look" then return true end
		local item = State.items[data.uid]
		local m = model(item.id):Clone()
		m.Name, m.Parent = "k1", drawer
		return true, { key = "k1", item = item }
	end
	State.tell = function() end
	for _, n in { "Stock", "Item", "Look", "Tonight", "Upgrade", "Book", "Tools", "Travel", "Daily", "Results", "Settings" } do
		local ok, screen = pcall(load, "Client/" .. n .. "Screen") -- some may not be written yet
		if ok then Screens.add(screen) elseif n == name then error(screen) end
	end
	Screens.get("Look").drawer = drawer
	Ui.home.Destroying:Once(function() Screens.close() end) -- Lab.clear() and the next Lab.show(): LookScreen has to give the camera back, or it holds the view of Studio for ever
	Screens.open(name, args)
	local g = Ui.home:FindFirstChild(name .. "Screen")
	if g and name ~= "Look" then
		local k = Ui.scale
		g.Root.Position, g.Root.Size = UDim2.fromOffset(0, BAR), UDim2.new(1 / k, 0, 1 / k, -BAR / k)
	end
	return Screens.get(name)
end

return Look
