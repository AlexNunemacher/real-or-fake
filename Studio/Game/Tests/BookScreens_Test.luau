-- The Guidebook, the two small shops and the map against the real server: a press does what it says, once, and everything can be read on a phone.
-- The windows hang on walls in the world (SurfaceGui): there the engine really lays them out, so this test can measure letters, buttons and gaps.
-- What Auction answers to `stand` is played by a few lines here, as the contract says
local Server = game:GetService("ServerScriptService").Game
local Client = game:GetService("StarterPlayer").StarterPlayerScripts.Game
local Game = game:GetService("ReplicatedStorage").Game
local Device = require(script.Parent.Device)
local BAR = 58 -- pixels: the bar with the buttons of Roblox pushes every window down
local PHONE, SQUARE, COMPUTER = { 667, 375 }, { 960, 640 }, { 1920, 1080 } -- a small phone, the narrowest window that Ui can make, a computer
local DARK = Color3.fromRGB(34, 34, 62) -- the color of a picture that shows only the shape

return function(t)
	local Config, Catalog, Marks, Rules, Net = require(Game.Config), require(Game.Catalog), require(Game.Marks), require(Game.Rules), require(Game.Net)
	local Live, Stock, Progress, Shops, Extras = require(Server.Live), require(Server.Stock), require(Server.Progress), require(Server.Shops), require(Server.Extras)
	local Clock, Profiles = require(Server.Clock), require(Server.Profiles)
	require(Server.Models).off = true
	local no -- what the auction answers: nil = yes, or a reason
	Net.handle("stand", {}, function() return no == nil, no end)
	local d = Device.new(t, { screens = { "Book", "Tools", "Travel" }, start = { Live, Stock, Progress, Shops, Extras } })
	local me, Ui, State, Screens, home = d.me, d.Ui, d.State, d.Screens, d.Ui.home
	local open, press, wishes, soon, said, quiet = d.open, d.press, d.wishes, d.soon, d.said, d.quiet
	local show = Screens.open -- without the pause that a finger needs
	local function labels(name) -- everything that can be read there now, without the letters on the things in the pictures
		local out = {}
		for _, x in home[name .. "Screen"]:GetDescendants() do
			if x:IsA("TextLabel") and x.Text ~= "" and Ui.seen(x) and not x:FindFirstAncestorWhichIsA("ViewportFrame") then table.insert(out, x) end
		end
		return out
	end
	local function reads(name, text)
		local out = {}
		for i, x in labels(name) do out[i] = x.Text end
		return string.find(table.concat(out, "\n"), text, 1, true) ~= nil
	end

	---------------------------------------------------------------- the walls, and how big the screen is
	local walls, now = {}, nil -- walls[root] = its SurfaceGui
	local function fit(root, face)
		face.CanvasSize = Vector2.new(now[1], now[2] - BAR)
		root:FindFirstChildOfClass("UIScale").Scale = Ui.scale
		root.Size = UDim2.fromScale(1 / Ui.scale, 1 / Ui.scale)
	end
	local function screen(size)
		now = size
		Ui.measure(Vector2.new(size[1], size[2]))
		for root, face in walls do fit(root, face) end
	end
	screen(PHONE)
	local layer = Ui.layer
	function Ui.layer(name, ...)
		local root, gui = layer(name, ...)
		local wall, face = Instance.new("Part"), Instance.new("SurfaceGui")
		wall.Anchored, wall.CFrame, wall.Size, wall.Transparency, wall.Parent = true, CFrame.new(0, 3000, 0), Vector3.new(16, 9, 1), 1, workspace.GameTest
		face.Name, face.SizingMode, face.ZIndexBehavior, face.Adornee = name, Enum.SurfaceGuiSizingMode.FixedSize, Enum.ZIndexBehavior.Sibling, wall
		root.Parent = face
		gui.Parent = nil -- not destroyed: Ui.measure still knows the layer
		face.Parent = home
		walls[root] = face
		fit(root, face)
		return root, face
	end
	local made = 0 -- so many 3D pictures were filled
	local thumb = Ui.thumb
	function Ui.thumb(...)
		local q = thumb(...)
		local set = q.set
		function q.set(self, id, dark) if id then made += 1 end return set(self, id, dark) end
		return q
	end

	---------------------------------------------------------------- can it be read and pressed? Everything in pixels: left, top, right, bottom
	local ALIGN = { [Enum.TextXAlignment.Left] = 0, [Enum.TextXAlignment.Center] = 0.5, [Enum.TextXAlignment.Right] = 1, [Enum.TextYAlignment.Top] = 0, [Enum.TextYAlignment.Center] = 0.5, [Enum.TextYAlignment.Bottom] = 1 }
	local function area(x) return { x.AbsolutePosition.X, x.AbsolutePosition.Y, x.AbsolutePosition.X + x.AbsoluteSize.X, x.AbsolutePosition.Y + x.AbsoluteSize.Y } end
	local function letters(x) -- only where the letters are
		local a, b = area(x), x.TextBounds
		local left, top = a[1] + (a[3] - a[1] - b.X) * ALIGN[x.TextXAlignment], a[2] + (a[4] - a[2] - b.Y) * ALIGN[x.TextYAlignment]
		return { left, top, left + b.X, top + b.Y }
	end
	local function inside(a, b, by) return a[1] >= b[1] - by and a[2] >= b[2] - by and a[3] <= b[3] + by and a[4] <= b[4] + by end
	local function touch(a, b, by) return math.min(a[3], b[3]) - math.max(a[1], b[1]) > by and math.min(a[4], b[4]) - math.max(a[2], b[2]) > by end
	local function readable(x) -- is it all there, with 21 units or more? What shrinks until it fits is measured as it stands there now
		if x.TextScaled then return x.TextBounds.Y > 21 * math.min(Ui.scale, 1) - 1 end
		return x.TextSize >= 21 and x.TextFits
	end
	local SOLID = { Icon = true, Lock = true, Level = true, Family = true, Done = true, Bar = true, Sign = true, Mark = true, Clock = true, Have = true } -- nothing may be written under these, and nothing under a button
	local function tidy(name, note, bad) -- looks at the whole window as it stands there now, and writes everything that is not good into bad
		local root, k = home[name .. "Screen"].Root, Ui.scale
		local all, window, texts, solids = area(root), area(root.Panel.Back), {}, {}
		local function wrong(...) table.insert(bad, note .. ": " .. table.concat({ ... }, " ")) end
		if not inside(window, all, 0) then wrong("the window is bigger than the screen") end
		for _, x in root:GetDescendants() do
			local text, button = x:IsA("TextLabel") and x.Text ~= "" and x.Parent.Name ~= "Key", x:IsA("TextButton")
			if not text and not button and not (x:IsA("GuiObject") and SOLID[x.Name]) or not Ui.seen(x) or x:FindFirstAncestorWhichIsA("ViewportFrame") then continue end
			local a, scroll = text and letters(x) or area(x), x:FindFirstAncestorWhichIsA("ScrollingFrame")
			if button and (x.AbsoluteSize.X < 66 * k - 0.6 or x.AbsoluteSize.Y < 66 * k - 0.6) then wrong(x.Name, "is too small for a finger:", tostring(x.AbsoluteSize / k)) end
			if scroll and not inside(a, area(scroll), 1) then continue end -- only a part of it can be seen, he has to scroll
			if not inside(a, all, 0) then wrong(text and x.Text or x.Name, "is outside of the screen") end
			if not text then table.insert(solids, { x, a, button }) continue end
			if x.Parent.Name == "Stand" then wrong("a picture is missing:", x.Text) end
			if not readable(x) then wrong("too small or cut off:", x.Text) end
			if not inside(a, area(x.Parent), 3 * k) then wrong("sticks out:", x.Text, tostring(x.TextBounds / k), "in", tostring(x.Parent.AbsoluteSize / k)) end
			for _, q in texts do if touch(a, q[2], 1.5 * k) then wrong("in one place:", x.Text, "and", q[1].Text) end end
			table.insert(texts, { x, a })
		end
		for i, q in solids do
			for _, p in texts do if touch(p[2], q[2], 1.5 * k) and not p[1]:IsDescendantOf(q[1]) then wrong(q[1].Name, "in", q[1].Parent.Name, "covers", p[1].Text) end end
			for j = i + 1, #solids do if q[3] and solids[j][3] and touch(q[2], solids[j][2], 1) then wrong("two buttons in one place:", q[1].Name, solids[j][1].Name) end end
		end
		if #texts < 3 then wrong("there is nothing to read") end
	end

	---------------------------------------------------------------- the player and his day
	local function fresh(coins, tools, found) -- all windows closed, and he owns only this
		d.slow, no = false, nil
		Screens.close()
		local data = Profiles.get(me)
		data.tools, data.found, data.snacks, data.eye = tools or {}, found or {}, nil, 0
		Stock.hold(me, "auction", nil)
		Stock.pay(me, Stock.coins(me), "test")
		if (coins or 0) > 0 then Stock.earn(me, coins, "test") end
		Profiles.tell(me, { tools = data.tools, found = data.found, snacks = false, eye = 0 })
		State.set("lot", false)
		quiet()
	end
	local function eye(n) Profiles.get(me).eye = n; Profiles.tell(me, { eye = n }) end
	Clock.busy = function() return false end -- the show on the stage is over at once
	local function till(phase) -- the market day goes on until this part of it begins, right now
		for _ = 1, 4 do
			Clock.skip()
			Clock.step(State.now())
			if Clock.phase == phase then break end
		end
		soon(function() return State.phase == phase and State.day == Clock.day end, "the device knows it")
	end
	Clock.start(State.now())
	soon(function() return State.phase == "Shop" end, "the first day has begun")
	local function everything() local all = {}; for _, id in Catalog.order do all[id] = true end return all end
	local function upper(...) return string.upper(...) end

	---------------------------------------------------------------- the Guidebook
	local Book, biggest = Screens.get("Book"), 0 -- biggest = the most cards at one time
	local function body() return home.BookScreen.Root.Panel.Body end
	local function list() return body().All.Scroll end
	local function fact(what) return body().Page.Right.Facts[what] end
	local function dark(picture) -- nil: it shows nothing at all
		for _, x in picture:GetDescendants() do if x:IsA("BasePart") then return x.Color == DARK end end
		return nil
	end
	local function settled() -- waits until no more pictures come. -> the most that came in a moment
		local last, same, most = made, 0, 0
		for _ = 1, 90 do
			task.wait()
			most, same, last = math.max(most, made - last), made == last and same + 1 or 0, made
			if same == 3 then return most end
		end
		error("the pictures never stop")
	end
	local function through(mine, note) -- scrolls through the whole list and looks at every card. -> how many different things there are
		local seen, n = {}, 0
		for _ = 1, 60 do
			settled()
			t.breathe()
			local view, many = area(list()), 0
			for id, c in Book.cards do
				if not seen[id] then seen[id] = true; n += 1 end
				many += 1
				local pic, item = c.thumb.gui, Catalog.items[id]
				t.equal({ c.thumb.id, dark(pic), pic.Ambient == Color3.new(1, 1, 1), c.gui.Icon.Visible, c.gui.Parent.Parent.Name }, { id, not mine[id], not mine[id], mine[id] == true, item.family }, note .. " " .. id)
				t.ok(touch(area(c.gui), view, -14 * Ui.scale), id .. " is not on the screen, but it needs a picture")
			end
			biggest = math.max(biggest, many)
			for _, row in list():GetChildren() do
				if row:IsA("GuiObject") and touch(area(row.Cards), view, 1) then
					for _, id in Catalog.families[row.Name] do if Catalog.items[id].launch or mine[id] then t.ok(Book.cards[id], "an empty place: " .. id) end end
				end
			end
			local before = list().CanvasPosition.Y
			list().CanvasPosition += Vector2.new(0, 70)
			if list().CanvasPosition.Y == before then return n end
		end
		error("the list never ends")
	end

	local function onScreen(id) settled(); local c = Book.cards[id]; return c ~= nil and Ui.seen(c.gui) and inside(area(c.gui), area(list()), 2) end
	local first, last = Catalog.launch[1], Catalog.launch[#Catalog.launch]
	t.test("the book: the very first look goes right to a page, and from there into the list, where its family is", function()
		fresh()
		press(open("Book", { id = last }).all)
		t.ok(onScreen(last)); t.no(Book.cards[first])
	end)
	t.test("the book: every thing has a card in its family, only what I have found is in color, and the pictures come little by little", function()
		local mine = { boltbot = true, winklo = true, splashtle = true }
		fresh(0, {}, mine)
		made = 0
		show("Book")
		t.ok(list().AbsoluteWindowSize.Y > 50, "without a layout this test is worth nothing")
		t.ok(made <= 4 and settled() <= 4, "too many pictures in one moment")
		t.ok(reads("Book", "3 OF " .. #Catalog.launch)); t.equal({ list().Robots.Count.Text, list().Cards.Count.Text }, { "1 OF 5", "2 OF 5" })
		t.equal(through(mine, "3 found"), #Catalog.launch)
	end)
	t.test("the book: what I found earlier stays in it, and 47 things need only as many pictures as fit on the screen", function()
		fresh(0, {}, everything())
		show("Book")
		t.equal(list().CanvasPosition.Y, 0, "it opens at the beginning")
		t.equal(through(everything(), "all found"), #Catalog.order)
		t.ok(biggest < #Catalog.order and d.pictures <= biggest + 1, "one for every card and one for the page, not " .. d.pictures)
	end)
	t.test("the book: my Eye Rank, and what is missing for the next one", function()
		fresh()
		show("Book")
		local function part() return body().All.Rank.Inside.Bar.Fill.Frame.Size.X.Scale end
		for i, r in Config.RANKS do
			local new = Config.RANKS[i + 1]
			eye(r.at)
			t.ok(reads("Book", "EYE RANK\n" .. upper(r.name)))
			t.near(part(), new and 0 or 1, 1e-6, r.name)
			if new then
				t.ok(reads("Book", "NEXT: " .. upper(new.name) .. "\n" .. Rules.commas(new.at - r.at) .. " points to go\n" .. Rules.money(new.gift)), r.name)
				eye(new.at - 1)
				t.ok(reads("Book", upper(r.name) .. "\nNEXT")); t.ok(reads("Book", "\n1 point to go"))
				t.ok(part() > 0.9 and part() < 1)
			else t.ok(reads("Book", "You are the best!")); t.no(reads("Book", "NEXT:")); t.no(reads("Book", "to go")) end
		end
	end)
	t.test("the book: news while I read. A family that is complete, without its Mythic, sells better", function()
		fresh()
		show("Book")
		settled()
		local tag = "+" .. math.floor(Config.FAMILY_BONUS * 100 + 0.5) .. "% PRICE"
		t.ok(reads("Book", "0 OF " .. #Catalog.launch)); t.ok(reads("Book", "Sell real ones in your shop!")); t.no(reads("Book", tag))
		local before = made
		for i, id in Catalog.families.Robots do
			if Catalog.items[id].level == "Mythic" then continue end
			t.no(reads("Book", tag))
			Progress.found(me, id)
			t.equal(list().Robots.Count.Text, i .. " OF 5", id)
		end
		t.ok(reads("Book", tag))
		settled()
		t.equal({ made - before, dark(Book.cards.boltbot.gui), dark(Book.cards.machinoman.gui) }, { 4, false, true }, "only what is new gets a new picture")
		t.ok(reads("Book", "A whole family sells for")); t.no(reads("Book", "You found them all!"))
		for _, id in Catalog.launch do Progress.found(me, id) end
		t.ok(reads("Book", #Catalog.launch .. " OF " .. #Catalog.launch)); t.ok(reads("Book", "You found them all!"))
		Progress.eye(me, Config.RANKS[2].at) -- a new rank
		t.ok(reads("Book", "EYE RANK\n" .. upper(Config.RANKS[2].name)))
	end)

	local function mark() -- the picture of the hidden mark, read back from its blocks
		local grid = {}
		for y = 1, 9 do grid[y] = string.rep(".", 9) end
		for _, x in body().Page.Picture.Mark.Grid:GetChildren() do
			local left, y, n = math.floor(x.Position.X.Scale * 9 + 0.5), math.floor(x.Position.Y.Scale * 9 + 0.5) + 1, math.floor(x.Size.X.Scale * 9 + 0.5)
			grid[y] = string.sub(grid[y], 1, left) .. string.rep("#", n) .. string.sub(grid[y], left + n + 1)
		end
		return grid
	end
	t.test("the book: all 47 pages say the same as the counter, nothing is missing, and no word about a fake", function()
		fresh(0, { scale = true, lamp = true, book = true })
		local bench = require(Client.Bench).new(Ui.box(home), Ui.box(home), { test = function() return true end })
		show("Book")
		for _, id in Catalog.order do
			t.breathe()
			local item = Catalog.items[id]
			show("Book", { id = id })
			bench:open({ key = id, id = id })
			bench:set({ tests = { weight = "1 g", uv = { mark = "star", at = "nowhere" }, serial = "1" } })
			for what, row in bench.guide.rows do t.equal({ fact(what).Word.Text, fact(what).Text.Text }, { row.word, row.text.Text }, id) end
			for tool, what in Config.FINDS do
				bench:tool(tool)
				t.equal({ fact(what).Word.Text, "Book: " .. fact(what).Text.Text }, { bench.title.Text, bench.should.Text }, id)
			end
			local texts = {}
			for _, x in labels("Book") do
				texts[x.Text] = true
				t.no(string.find(x.Text, "nil") or string.find(x.Text, "table") or string.find(x.Text, "  ") or string.find(x.Text, "[^%w%p%s]"), id .. ": " .. x.Text)
			end
			for _, s in { upper(item.name), upper(item.family), upper(item.level), item.about, bench.guide.price.Text } do t.ok(#s > 1 and texts[s], id .. ": " .. s) end
			local lies = { Rules.weight(item.weight[2]), "starts with " .. item.serial[2] }
			for _, what in Config.SEEN do table.insert(lies, item[what][2]) end
			for _, q in item.uv.wrong do if q.mark then table.insert(lies, q.mark .. ", " .. q.at) end end
			for _, s in lies do t.no(texts[s], id .. " says how a fake looks: " .. s) end
			t.equal({ dark(body().Page.Picture.Thumb), mark() }, { false, Marks[item.uv.mark] }, id)
		end
	end)
	t.test("the book: a hidden fact stands there only for the owner of the tool. The others read which tool they need", function()
		local NAMES = {}
		for _, q in Config.TOOLS do NAMES[q.id] = q.name end
		local function look(mine, note)
			for tool, what in Config.FINDS do
				local row = fact(what)
				t.equal({ row.Text.Text == "The " .. NAMES[tool] .. " shows this", row:FindFirstChild("Lock").Visible }, { not mine[tool], not mine[tool] }, note .. " " .. what)
			end
			t.equal(body().Page.Picture.Mark.Visible, mine.lamp == true, note)
			for _, what in Config.SEEN do t.equal(fact(what).Text.Text, Catalog.items.aibark[what][1]) end
		end
		for _, mine in { {}, { scale = true }, { lamp = true }, { book = true } } do
			fresh(150, mine)
			show("Book", { id = "aibark" })
			look(mine, "with " .. tostring(next(mine)))
		end
		t.equal({ Net.call("tool", me, { id = "scale" }) }, { true }) -- while he reads
		look({ book = true, scale = true }, "bought")
		t.ok(reads("Book", "NOT FOUND YET")); t.no(reads("Book", "FOUND!"))
		Progress.found(me, "aibark")
		t.ok(reads("Book", "FOUND!")); t.no(reads("Book", "NOT FOUND YET"))
	end)
	t.test("the book: a tap opens a page, ALL ITEMS goes back to the same place in the list", function()
		fresh()
		local function card(id) return d.buttons[Book.cards[id].gui] end
		show("Book")
		press(card(first)) -- in the moment it opens: that was the press before
		t.ok(reads("Book", "GUIDEBOOK"))
		task.wait(0.32)
		list().CanvasPosition = Vector2.new(0, 1e5)
		t.ok(onScreen(last)); t.no(Book.cards[first])
		local at = list().CanvasPosition.Y
		press(card(last))
		t.ok(reads("Book", upper(Catalog.items[last].name))); t.no(reads("Book", "GUIDEBOOK"))
		press(Book.parts.all)
		t.ok(reads("Book", "GUIDEBOOK")); t.ok(onScreen(last)); t.equal(list().CanvasPosition.Y, at)
		-- from another window right to a page, and from there into the list
		Screens.close()
		show("Book")
		press(open("Book", { id = last }).all)
		t.ok(onScreen(last), "its family is on the screen")
		show("Book", { id = "nobody knows this" })
		t.ok(reads("Book", "GUIDEBOOK")); t.ok(onScreen(first))
		t.equal(d.asked, {}, "the book asks nobody")
	end)

	---------------------------------------------------------------- the two small shops
	local tools = Screens.get("Tools").parts
	local function line(page, id) return home.ToolsScreen.Root.Panel.Body[page][id] end
	local function price(id) local f = tools[id].face; return f.Can.Visible and f.Can.Price.Text or f.Cannot.Price.Text end
	t.test("the small shops: the words and prices of Config, and one tap from one to the other", function()
		fresh(5000)
		local p = open("Tools", "tools")
		local function look(page, other)
			for _, q in Config[upper(page)] do
				local words = line(page, q.id).Words
				t.equal({ words.Title.Text, words.Does.Text, price(q.id), p[q.id].on, Ui.seen(p[q.id].gui) }, { upper(q.name), q.text, Rules.money(q.price), true, true })
			end
			for _, q in Config[upper(other)] do t.no(Ui.seen(p[q.id].gui), q.id) end
			t.equal(home.ToolsScreen.Root.Panel.Head.Title.Text, page == "tools" and "DIGBY'S TOOLS" or "CHILLY'S SNACKS")
		end
		look("tools", "snacks")
		press(p.snacks); look("snacks", "tools")
		press(p.snacks); look("snacks", "tools")
		press(p.tools); look("tools", "snacks")
		show("Tools", "snacks"); look("snacks", "tools")
		Screens.close()
		show("Tools"); look("tools", "snacks")
		t.equal(d.asked, {})
	end)
	t.test("the small shops: two quick presses buy one thing, also when the window was closed in between", function()
		fresh(1000)
		show("Tools", "tools")
		press(tools.scale) -- in the moment it opens
		local p = open("Tools", "tools")
		t.equal(d.asked, {})
		d.slow = true
		press(p.scale); press(p.scale)
		t.equal({ p.scale.on, p.book.on }, { false, true })
		press(p.book) -- something else may be bought meanwhile
		Screens.close()
		open("Tools", "tools")
		press(p.scale); press(p.book)
		t.equal(d.asked, { { "tool", { id = "scale" } }, { "tool", { id = "book" } } })
		t.equal({ p.scale.on, #d.told }, { false, 0 })
		d.slow = false
		soon(function() return line("tools", "scale").Place.Have.Visible and line("tools", "book").Place.Have.Visible end, "both are mine")
		t.equal({ Stock.coins(me), Profiles.get(me).tools, Ui.seen(p.scale.gui), Ui.seen(p.lamp.gui), d.sound }, { 450, { scale = true, book = true }, false, true, "coins" })
		t.ok(reads("Tools", "YOU HAVE IT!")); t.no(reads("Tools", "You have every tool!"))
		Stock.earn(me, 5000, "test")
		press(p.lamp)
		soon(function() return reads("Tools", "You have every tool!") end)
		show("Tools", "snacks")
		t.no(reads("Tools", "You have every tool!"))
	end)
	t.test("the small shops: without enough coins the button is gray and says how much is missing", function()
		fresh(100)
		local p = open("Tools", "tools")
		for _, q in Config.TOOLS do t.equal({ p[q.id].on, price(q.id), p[q.id].face.Cannot.Need.Text }, { false, Rules.money(q.price), "NEED " .. Rules.money(q.price - 100) .. " MORE" }) end
		press(p.scale)
		t.equal({ #d.asked, #d.told, said("Not enough coins!") }, { 0, 1, true })
		Stock.earn(me, 50, "test")
		t.equal({ p.scale.on, p.book.on }, { true, false }); t.no(Ui.seen(p.scale.face.Cannot))
		Stock.hold(me, "auction", 100) -- his bid on the stage. He still sees these coins, so the server has to say it
		quiet()
		press(p.scale)
		t.equal({ #wishes("tool"), #d.told, said("busy"), p.scale.on, Profiles.get(me).tools }, { 1, 1, true, true, {} })
	end)
	t.test("the small shops: a snack works for one market day, then I can buy it again", function()
		fresh(1000)
		local p = open("Tools", "snacks")
		for i, q in Config.SNACKS do
			t.no(reads("Tools", "You had every snack today!"))
			press(p[q.id])
			t.equal({ #wishes("snack"), wishes("snack")[i], Extras.has(me, q.id), Ui.seen(p[q.id].gui) }, { i, { id = q.id }, true, false })
		end
		t.ok(reads("Tools", "YOURS TODAY!")); t.ok(reads("Tools", "You had every snack today!"))
		till("Bell")
		t.no(Ui.seen(p.cup.gui), "the day is not over")
		till("Shop")
		for _, q in Config.SNACKS do t.ok(Ui.seen(p[q.id].gui), q.id .. " on a new day") end
		t.no(reads("Tools", "YOURS TODAY!"))
		Profiles.tell(me, { snacks = { day = "x/" .. Clock.day - 1, cup = true } })
		t.ok(Ui.seen(p.cup.gui), "eaten yesterday")
		Profiles.tell(me, { snacks = { day = "x/" .. Clock.day, cup = true } }) -- in a playtest in Studio the server has another number than the window knows
		t.no(Ui.seen(p.cup.gui), "eaten today")
	end)

	---------------------------------------------------------------- the map
	local PLACES = { "shop", "auction", "stalls", "tools", "daily" }
	t.test("the map: every place sends one wish, and the server knows them all", function()
		fresh()
		show("Travel")
		press(Screens.get("Travel").parts.shop) -- in the moment it opens
		local p, real = open("Travel"), Shops.go
		t.equal(d.asked, {})
		Shops.go = function() return false end -- so the window stays open
		for i, name in PLACES do
			d.slow = true
			press(p[name]); press(p[name]); press(p[PLACES[i % 5 + 1]])
			t.equal({ d.asked, p[name].on }, { { { "go", { to = name } } }, false })
			d.slow = false
			soon(function() return p[name].on end, name)
			quiet()
		end
		Shops.go = real
		for _, name in PLACES do t.equal({ Net.call("go", me, { to = name }) }, { true }, name) end
	end)
	t.test("the map: the window closes when I am there, and a new one has not forgotten that I am on my way", function()
		fresh()
		local p = open("Travel")
		d.slow = true
		press(p.stalls)
		Screens.close()
		p = open("Travel")
		press(p.stalls); press(p.tools)
		t.equal({ d.asked, p.stalls.on }, { { { "go", { to = "stalls" } } }, false })
		d.slow = false
		soon(function() return Screens.now == nil end, "closed")
		t.equal(#d.told, 0)
		show("Travel")
		for name, b in p do t.ok(b.on, name) end
	end)
	t.test("the map: when the answer is no it stays open, and one short sentence says it", function()
		fresh()
		local p, real, ask = open("Travel"), Shops.go, Net.ask
		local function try(name, text)
			quiet()
			press(p[name])
			t.equal({ Screens.now, p[name].on, #d.told, said(text) }, { "Travel", true, 1, true }, text)
		end
		Shops.go = function() return false end
		try("daily", "Try again in a moment!")
		Shops.go = real
		Net.ask = function() return false, "offline" end
		try("shop", "No answer. Try again!")
		Net.ask = ask
		till("Bell")
		no = "Too late for tonight!"
		try("auction", no)
	end)
	t.test("the map: from the bell on until the last item comes, the big button brings me to my bid stand", function()
		fresh()
		local p, real = open("Travel"), Shops.go
		Shops.go, no = function() return false end, "Not now!" -- so the window stays open
		local function goes(to, note)
			quiet()
			t.equal({ reads("Travel", "GO TO THE STAGE"), reads("Travel", "AUCTION\nSTARTS IN") or reads("Travel", "AUCTION\nTHE AUCTION") }, { to == "stand", to ~= "stand" }, note)
			press(p.auction)
			t.equal(d.asked, { to == "stand" and { "stand", {} } or { "go", { to = "auction" } } }, note)
		end
		till("Bell"); goes("stand", "bell")
		till("Auction"); goes("go", "nobody has told me about a lot")
		for note, q in { stand = { stage = "wait", n = 1, of = 1 }, go = { stage = "over", n = 2, of = 5 } } do State.set("lot", q); goes(note, note) end
		State.set("lot", { stage = "bid", n = 4, of = 5 }); goes("stand", "one more item")
		State.set("lot", { stage = "inspect", n = 5, of = 5 }); goes("go", "the last item")
		State.set("lot", false)
		till("Results"); goes("go", "results")
		till("Shop"); goes("go", "shop")
		Shops.go, no = real, nil
		till("Bell")
		press(p.auction)
		t.equal(Screens.now, nil)
		till("Shop")
	end)
	t.test("the map: when the auction begins, and how far it is", function()
		fresh()
		show("Travel")
		local clock = home.TravelScreen.Root.Panel.Body.Ground.auction.Face.Clock
		local function seconds() local m, s = string.match(clock.Time.Text, "^(%d+):(%d%d)$"); return m and m * 60 + s end
		t.equal(clock.When.Text, "STARTS IN"); t.near(seconds(), Config.DAY.SHOP + Config.DAY.BELL, 1.6)
		workspace:SetAttribute("NextAuction", State.now() + 47) -- the clock goes on while the window is open
		soon(function() return math.abs(seconds() - 47) < 1.6 end, "it does not tick")
		till("Bell")
		t.equal(clock.When.Text, "THE BELL RINGS!"); t.near(seconds(), Config.DAY.BELL, 1.6)
		till("Auction")
		t.equal({ clock.When.Text, clock.Time.Text }, { "THE AUCTION IS ON!", "NOW!" })
		State.set("lot", { stage = "inspect", n = 2, of = 5 })
		t.equal(clock.Time.Text, "ITEM 2 OF 5")
		State.set("lot", false)
		till("Results")
		t.equal(clock.When.Text, "STARTS IN"); t.near(seconds(), Config.DAY.RESULTS + Config.DAY.SHOP + Config.DAY.BELL, 1.6)
		till("Shop")
		Screens.close()
		local text = clock.Time.Text
		workspace:SetAttribute("NextAuction", State.now() + 47)
		task.wait(0.25)
		t.equal(clock.Time.Text, text, "it ticks in a closed window")
		Clock.start(State.now())
	end)

	---------------------------------------------------------------- all three
	t.test("opening and closing leaves nothing behind, and a closed window draws nothing", function()
		fresh(100)
		local ways = { { "Book" }, { "Book", { id = "aibark" } }, { "Tools", "tools" }, { "Tools", "snacks" }, { "Travel" } }
		local function round() for _, q in ways do show(q[1], q[2]); settled(); Screens.close() end end
		round()
		local n = #home:GetDescendants()
		round(); round()
		t.equal({ #home:GetDescendants(), d.asked }, { n, {} })
		for i, other in { false, "Book", "Tools", "Travel" } do -- no window is open, or another one
			if other then show(other); settled() end
			local function closed() -- every word in the windows that are closed
				local out = { made }
				for _, name in { "Book", "Tools", "Travel" } do
					for _, x in name ~= other and home[name .. "Screen"]:GetDescendants() or {} do if x:IsA("TextLabel") then table.insert(out, x.Text) end end
				end
				return table.concat(out, "|")
			end
			local before = closed()
			Progress.eye(me, 5); Stock.pay(me, 5, "test")
			if i == 1 then Progress.found(me, "boltbot"); Net.call("snack", me, { id = "cup" }); till("Bell") elseif i == 2 then till("Auction") end
			t.ok(closed() == before, "a closed window was drawn. Open: " .. tostring(other))
		end
		show("Book"); t.ok(reads("Book", "1 OF 5"))
		show("Tools", "snacks"); t.ok(reads("Tools", "YOURS TODAY!")); t.ok(reads("Tools", "NEED " .. Rules.money(Config.SNACKS[2].price - Stock.coins(me)) .. " MORE"))
		show("Travel"); t.ok(reads("Travel", "THE AUCTION IS ON!"))
		till("Shop")
	end)
	t.test("a controller always stands on a button that is there", function()
		local controller, choose, on = Ui.controller, Ui.choose, nil
		function Ui.controller() return true end
		function Ui.choose(x) on = x and (x.gui or x) end
		local ok, why = pcall(function()
			fresh(500)
			open("Book")
			settled()
			t.equal(on, Book.cards[Catalog.launch[1]].gui, "the first card")
			local low = area(list())[4] + 80 * Ui.scale -- he can only go to a card that exists, so the next row is there before it can be seen
			for _, row in list():GetChildren() do if row:IsA("GuiObject") and area(row.Cards)[2] < low then t.ok(#row.Cards:GetChildren() > 0, row.Name) end end
			show("Book", { id = last })
			t.equal(on, Book.parts.all.gui)
			task.wait(0.32)
			press(Book.parts.all)
			settled()
			t.equal(on, Book.cards[last].gui, "where he came from")
			show("Book", { id = "yeti350" })
			Screens.close()
			local p = open("Tools", "tools")
			t.equal(on, p.scale.gui)
			press(p.scale); t.equal(on, p.lamp.gui == on and on or p.tools.gui, "he has " .. Stock.coins(me))
			press(p.snacks); t.equal(on, p.cup.gui)
			show("Travel"); t.equal(on, Screens.get("Travel").parts.shop.gui)
			till("Bell")
			show("Travel"); t.equal(on, Screens.get("Travel").parts.auction.gui)
			till("Shop")
		end)
		Ui.controller, Ui.choose = controller, choose
		if not ok then error(why, 0) end
	end)

	local longest = {} -- [id] = true: nothing has a longer name, sentence or fact than this one
	for _, long in { function(q) return q.name end, function(q) return q.family end, function(q) return q.level end, function(q) return q.about end, function(q) return q.count[1] end, function(q) return q.color[1] end,
		function(q) return q.label[1] end, function(q) return q.seams[1] end, function(q) return q.uv.mark .. q.uv.at end, function(q) return Rules.weight(q.weight[1]) end, function(q) return q.serial[1] end } do
		local best = Catalog.order[1]
		for _, id in Catalog.order do if #long(Catalog.items[id]) > #long(Catalog.items[best]) then best = id end end
		longest[best] = true
	end
	function Ui.show(x, is) x.Visible = is end -- from here on without the little jump: only the finished window can be measured
	for name, size in { ["a small phone"] = PHONE, ["a narrow window"] = SQUARE, ["a computer"] = COMPUTER } do
		t.test("everything can be read and pressed on " .. name, function()
			local bad = {}
			fresh(0)
			screen(size)
			-- the book: nothing, everything, and the highest rank, at the top and at the end of the list
			show("Book")
			for _, q in { { 0, {}, "empty" }, { Config.RANKS[4].at, everything(), "full" }, { 123456, everything(), "Master" } } do
				Profiles.get(me).found = q[2]
				Profiles.tell(me, { found = q[2] })
				eye(q[1])
				for _, y in { 0, 1e5 } do
					list().CanvasPosition = Vector2.new(0, y)
					settled()
					tidy("Book", "book " .. q[3], bad)
				end
			end
			for _, tool in { false, true } do
				Profiles.tell(me, { tools = { scale = tool, lamp = tool, book = tool }, found = tool and everything() or {} })
				for i, id in Catalog.order do
					if i > 1 and not tool or size ~= PHONE and not longest[id] then continue end -- without tools all pages look the same
					show("Book", { id = id })
					task.wait() -- the engine counts the sizes once in every frame
					tidy("Book", id .. (tool and "" or " without tools"), bad)
				end
			end
			-- the small shops: no coins, very rich, everything bought
			for _, page in { "tools", "snacks" } do
				show("Tools", page)
				for _, q in { { 0, false }, { 1250000, false }, { 1250000, true } } do
					Profiles.tell(me, { coins = q[1], tools = { scale = q[2], lamp = q[2], book = q[2] }, snacks = { day = game.JobId .. "/" .. Clock.day, cup = q[2], popcorn = q[2], icecream = q[2] } })
					task.wait()
					tidy("Tools", page .. " with " .. q[1] .. (q[2] and " and everything" or ""), bad)
				end
			end
			-- the map on a whole market day
			show("Travel")
			for _, phase in { "Shop", "Bell", "Auction", "Results" } do
				till(phase)
				for _, lot in phase == "Auction" and { { stage = "wait", n = 1, of = 5 }, { stage = "bid", n = 4, of = 5 }, { stage = "bid", n = 5, of = 5 } } or { false } do
					State.set("lot", lot)
					task.wait()
					tidy("Travel", "map " .. phase, bad)
				end
			end
			State.set("lot", false)
			till("Shop")
			t.equal(bad, {})
		end)
	end
	t.test("no message told him more than he may know", function() t.equal(d.secret, nil) end)
end
