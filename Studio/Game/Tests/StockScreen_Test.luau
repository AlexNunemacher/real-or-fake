-- MY ITEMS, the big buttons of one thing and BIGGER SHOP in every shop level on every kind of screen: no place is missing, everything can be read and pressed. What a press does: ItemScreens_Test
local TextService = game:GetService("TextService")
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
	local measured = {} -- so big are these words. Every question costs a picture, so each is asked only once
	local function fits(x) -- is there room for its words in letters of 21 units? Then it shows them that big or bigger: such a label takes the biggest letters that fit, and never breaks a word
		local function measure(words, width)
			local key = table.concat({ words, width, Ui.scale, tostring(x.FontFace) }, "/")
			if not measured[key] then
				local q = Instance.new("GetTextBoundsParams")
				q.Text, q.Font, q.Size, q.Width = words, x.FontFace, 21 * Ui.scale, width
				measured[key] = TextService:GetTextBoundsAsync(q)
			end
			return measured[key]
		end
		local room, all, longest = x.AbsoluteSize + Vector2.one, measure(x.Text, x.TextWrapped and x.AbsoluteSize.X or 1e4), ""
		for word in string.gmatch(x.Text, "%S+") do if #word > #longest then longest = word end end
		return all.X <= room.X and all.Y <= room.Y and (not x.TextWrapped or measure(longest, 1e4).X <= room.X)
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
		t.test("one thing: two or three big buttons side by side, and what is proven about it, on " .. name, function()
			walls.screen(size)
			local FAKE = { state = "fake", fooled = 1234 }
			for level, n in { 2, 3 } do -- without and with show stands
				for i, q in { { {} }, { { ran = game.JobId } }, { FAKE }, { {}, 1 } } do
					fresh(level)
					local item, note, row = Forge.make(dice, { id = "boltbot", fake = q[1] == FAKE }), "level " .. level .. ", thing " .. i, {}
					for k, v in q[1] do item[k] = v end
					Stock.add(me, item)
					if q[2] then Stock.move(me, item.uid, q[2]) end
					Screens.open("Item", { uid = item.uid }); task.wait(); task.wait()
					local body = Ui.home.ItemScreen.Root.Panel.Body
					for _, part in { "look", "send", "back", "show" } do
						local b = Screens.get("Item").parts[part]
						if not Ui.seen(b.gui) then continue end
						local a, high, wide = walls.area(b.gui), b.gui.AbsoluteSize.Y / Ui.scale, b.gui.AbsoluteSize.X / Ui.scale
						t.ok(high >= 65.5 and wide >= 65.5, note .. ": " .. part .. " is too small for a finger")
						t.ok(walls.inside(a, walls.area(body), 1), note .. ": " .. part .. " is outside of the window")
						t.ok(fits(b.label), note .. ": too small to read: " .. b.label.Text)
						for _, other in row do t.no(walls.touch(a, other, 0.5), note .. ": " .. part .. " lies on another button") end
						table.insert(row, a)
					end
					t.equal(#row, q[2] and 3 or n, note)
					local known = body.Right.Facts.Known
					t.ok(fits(known), note .. ": too small to read: " .. known.Text)
					Screens.close("Item")
				end
			end
			-- one sentence instead of the prices: there is no place on the shelf, or he keeps it as a trophy
			fresh(1)
			local function add(at, more)
				local item = Forge.make(dice, { id = "boltbot", fake = more ~= nil })
				for k, v in more or {} do item[k] = v end
				Stock.add(me, item)
				if at then Stock.move(me, item.uid, at) end
				return item.uid
			end
			for slot = 1, Config.SHOP[1].slots do add(slot) end
			for uid, words in { [add()] = "Your shelf is full!\nIt sells day and night.", [add(nil, { state = "fake", trophy = true })] = "You keep it as a trophy!" } do
				Screens.open("Item", { uid = uid }); task.wait(); task.wait()
				local info = Ui.home.ItemScreen.Root.Panel.Body.Right.Middle.Info
				t.equal(info.Text.Text, words); t.ok(Ui.seen(info) and fits(info.Text), "too small to read: " .. words)
				Screens.close("Item")
			end
		end)
	end
	t.test("no message told him more than he may know", function() t.equal(d.secret, nil) end)
end
