-- MY ITEMS and BIGGER SHOP in every shop level on every kind of screen: no place is missing, everything can be read and pressed. What a press does: ItemScreens_Test
local Server = game:GetService("ServerScriptService").Game
local Game = game:GetService("ReplicatedStorage").Game
local Device, Walls = require(script.Parent.Device), require(script.Parent.Walls)

return function(t)
	local Config, Catalog, Rules = require(Game.Config), require(Game.Catalog), require(Game.Rules)
	local Forge, Profiles, Stock = require(Server.Forge), require(Server.Profiles), require(Server.Stock)
	local dice = Random.new(4)
	local d = Device.new(t, { screens = { "Stock", "Item", "Upgrade" }, start = { Stock } })
	local me, Ui, Screens, soon = d.me, d.Ui, d.Screens, d.soon
	local walls = Walls.new(d)
	function Ui.show(x, is) x.Visible = is end -- without the little jump: only the finished window can be measured

	local function fresh(level) -- an empty shop of this level
		Screens.close()
		for uid in table.clone(Stock.items(me)) do Stock.remove(me, uid) end
		Profiles.get(me).shop = level
		Profiles.tell(me, { shop = level })
	end
	local function places(level) -- every place of this shop once, side by side and inside of the window
		local info, box = Config.SHOP[level], Ui.home.StockScreen.Root.Panel.Body.Top
		local found, all = {}, {}
		for _, x in box:GetDescendants() do
			local slot = tonumber(string.match(x.Name, "^Place(%d+)$"))
			if slot then found[slot] = (found[slot] or 0) + 1; table.insert(all, { slot, walls.area(x) }) end
		end
		local want = {}
		for i = 1, info.slots do want[i] = 1 end
		for i = 1, info.stands do want[Config.STAND + i] = 1 end
		t.equal(found, want, "level " .. level)
		local body, low = walls.area(Ui.home.StockScreen.Root.Panel.Body), walls.area(Ui.home.StockScreen.Root.Panel.Body.BackRoom)
		for i, a in all do
			t.ok(walls.inside(a[2], body, 1), "place " .. a[1] .. " is outside of the window")
			t.no(walls.touch(a[2], low, 1), "place " .. a[1] .. " lies on the back room")
			for k = i + 1, #all do t.no(walls.touch(a[2], all[k][2], 0.5), "two places in one: " .. a[1] .. ", " .. all[k][1]) end
		end
		return low[4] - low[2]
	end

	for name, size in Walls.sizes do
		t.test("everything can be read and pressed on " .. name, function()
			local bad, rooms = {}, {}
			walls.screen(size)
			for level, info in Config.SHOP do
				fresh(level)
				Screens.open("Stock"); task.wait(); task.wait()
				rooms[level] = math.round(places(level) / Ui.scale)
				walls.tidy("Stock", "level " .. level .. ", empty", bad)
				Screens.close("Stock")
				-- a full shop: something on every place, long prices, the back room is full too
				local n = 0
				local function add(at, more)
					n += 1
					local item = Forge.make(dice, { id = Catalog.launch[n % #Catalog.launch + 1], fake = more ~= nil })
					for k, v in more or {} do item[k] = v end
					Stock.add(me, item)
					if at then local ok, why = Stock.move(me, item.uid, at, at < Config.STAND and Rules.round(Rules.worth(item) * Config.PRICE.most) or nil); assert(ok, why) end
				end
				for i = 1, info.slots do add(i) end
				for i = 1, info.stands do add(Config.STAND + i, { state = "fake", trophy = true, fooled = 12 }) end
				for i = 1, info.back do add(nil, i % 3 == 0 and { state = "fake" } or nil) end
				Screens.open("Stock")
				local pile = Screens.get("Stock").pile
				soon(function() local k = 0; for _ in pile.cards do k += 1 end return k == n end, "all " .. n .. " cards", 6)
				task.wait(); task.wait()
				places(level)
				walls.tidy("Stock", "level " .. level .. ", full", bad)
				Screens.close("Stock")
				Screens.open("Upgrade"); task.wait(); task.wait()
				walls.tidy("Upgrade", "from level " .. level, bad)
				Screens.close("Upgrade")
			end
			t.log(name .. ": so high is the back room in each level", rooms)
			for level, high in rooms do t.ok(high >= 134, "room for the button and more than one row in level " .. level .. ": " .. high) end
			t.equal(bad, {})
		end)
	end
	t.test("no message told him more than he may know", function() t.equal(d.secret, nil) end)
end
