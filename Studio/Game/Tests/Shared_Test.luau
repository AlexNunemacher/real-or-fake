-- the shared modules: numbers, item list, small rules, messages
local Game = game:GetService("ReplicatedStorage").Game
return function(t)
	local Config, Catalog, Rules, Net = require(Game.Config), require(Game.Catalog), require(Game.Rules), require(Game.Net)
	t.test("47 items, the same as in the item builder", function()
		t.equal(#Catalog.order, 47)
		t.equal(#Catalog.launch, 30)
		local n = {}
		for _, id in Catalog.launch do local q = Catalog.items[id]; n[q.level] = (n[q.level] or 0) + 1 end
		t.ok(n.Common >= 7, "too few Common things for the customers")
		local mb = game:GetService("ServerStorage"):FindFirstChild("MapBuilder")
		if mb then
			local Items = require(mb.Collection)
			t.equal(#Items.names, 47)
			for _, id in Items.names do
				local a, b = Items.info[id], Catalog.items[id]
				t.ok(b, id .. " is missing")
				t.equal({ a.name, a.family, a.level }, { b.name, b.family, b.level }, id)
			end
		end
	end)
	t.test("texts fit", function()
		for id, q in Catalog.items do
			for _, k in Config.SEEN do
				t.ok(#q[k][1] <= 32 and #q[k][2] <= 32, id .. " " .. k .. " is too long")
				t.ok(q[k][1] ~= q[k][2], id .. " " .. k)
			end
			t.ok(#q.uv.wrong >= 1, id .. " uv")
			t.ok(q.weight[1] ~= q.weight[2] and q.serial[1] ~= q.serial[2], id)
			for _, w in q.uv.wrong do t.ok(w[1] ~= q.uv.mark or w[2] ~= q.uv.at, id .. " the wrong mark is the right one") end
		end
	end)
	t.test("numbers as words", function()
		t.equal(Rules.money(1500), "$1,500")
		t.equal(Rules.money(-20), "-$20")
		t.equal(Rules.money(999), "$999")
		t.equal(Rules.money(1234567), "$1,234,567")
		t.equal(Rules.short(9999), "$9,999")
		t.equal(Rules.short(15300), "$15.3K")
		t.equal(Rules.short(20000), "$20K")
		t.equal(Rules.short(2450000), "$2.4M")
		t.equal(Rules.clock(95), "1:35")
		t.equal(Rules.weight(120), "120 g")
		t.equal(Rules.weight(2400), "2.4 kg")
		t.equal(Rules.weight(3200), "3.2 kg")
		t.equal(Rules.weight(2000), "2 kg")
	end)
	t.test("worth", function()
		t.equal(Rules.price("boltbot"), 100)
		t.equal(Rules.value({ id = "boltbot", fake = { tier = "Lazy" } }), 5)
		t.equal(Rules.value({ id = "boltbot", odd = "count" }), 2000)
		t.equal(Rules.value({ id = "boltbot", wear = { k = 0.8 } }), 80)
		t.equal(Rules.looks({ id = "boltbot", fake = {} }), 100)
	end)
	t.test("bids go up and stop", function()
		for _, id in { "boltbot", "aibark", "grimjaw", "goldenboltbot", "machinoman" } do
			local top, n = nil, 0
			while true do
				local small, big = Rules.nextBids(id, top)
				if not small then break end
				t.ok(small > (top or 0), id); t.ok(big >= small, id); t.ok(big <= Rules.mostBid(id), id)
				top = small; n += 1
				t.ok(n < 60, "never ends")
			end
			t.equal(top, Rules.mostBid(id))
		end
	end)
	t.test("ranks and stars", function()
		t.equal((Rules.rank(0)), 1)
		t.equal((Rules.rank(Config.RANKS[5].at + 5)), 5)
		t.equal(Rules.stars(40), 2)
		t.equal(Rules.stars(100), 5)
	end)
	t.test("chance follows the weights", function()
		local rng, n = Random.new(1), { a = 0, b = 0 }
		for _ = 1, 4000 do local k = Rules.pick(rng, { a = 3, b = 1, c = 0 }); n[k] += 1 end
		t.near(n.a / 4000, 0.75, 0.03)
	end)
	t.test("everybody has something to say", function()
		local Lines = require(Game.Lines)
		local rng = Random.new(2)
		for key, list in Lines.all do
			t.ok(#list >= 1, key)
			for _, s in list do t.ok(#s <= 60, key .. " is too long: " .. s) end
			t.no(string.find(Lines.say(rng, key, { name = "Boltbot", price = "$80" }), "[{}]"), key)
		end
		local a, rest = Lines.three(rng, "pitch")
		t.ok(a[1] ~= a[2] and a[2] ~= a[3] and a[1] ~= a[3])
		t.equal({ #a, #a + #rest }, { 3, #Lines.all.pitch }); for _, s in a do t.no(table.find(rest, s), s) end
	end)
	t.test("the sentences that one player shows to others keep the rules of Roblox for ready-made ones", function()
		local list = require(Game.Lines).all.pitch
		t.ok(#list <= 12, "at most 12 in the whole game"); t.ok(#list >= 6)
		for i, s in list do
			local _, words = string.gsub(s, "%S+", "")
			t.ok(#s <= 40 and words <= 8, "too long: " .. s)
			t.no(string.find(s, "[%.!%?{}]"), "no end marks, no questions, nothing to fill in: " .. s)
			for _, w in { "mom", "dad", "mother", "father", "grandma", "grandpa", "brother", "sister", "uncle", "aunt", "cousin", "family", "friend", "trust", "please", "hurry", "quick", "last", "you " } do t.no(string.find(" " .. string.lower(s) .. " ", "%f[%a]" .. w .. (string.find(w, " ") and "" or "s?%f[%A]")), w .. ": " .. s) end
			t.equal(table.find(list, s), i, "twice: " .. s)
		end
	end)
	t.test("what the game says to a beginner can be read at once: at most 8 words and 40 letters", function()
		local Lines = require(Game.Lines)
		local long = { price = "$100", paid = "$70", name = "Serial Book" }
		for _, part in { "lesson", "hints" } do
			for key, s in Lines[part] do
				local text = Lines.fill(s, long)
				local _, words = string.gsub(text, "%S+", "")
				t.ok(words <= 8 and #text <= 40, part .. "." .. key .. " is too long: " .. text)
				t.no(string.find(text, "[{}]") or string.find(text, "%f[%a]it%f[%A] it"), text)
			end
		end
		for key in Lines.all do -- every moment of a talk with a customer has its short form
			if Lines.short[key] then
				local _, words = string.gsub(Lines.short[key], "%S+", "")
				t.ok(words <= 2, key); t.equal(Lines.say(Random.new(1), key, {}, true), Lines.short[key])
			end
		end
		for _, key in { "hello", "wait", "tool", "nervous", "fine", "worn", "low", "rude", "deal", "cheapdeal", "panic", "sent", "offended", "bye", "gone", "time", "later" } do t.ok(Lines.short[key], key) end
		for _, id in Config.HINTS do t.ok(id == "bell" or Lines.hints[id], id) end
	end)
	t.test("the Fake of the Day: no number that nobody has counted", function()
		local few = Config.DAILY.few
		t.equal({ Rules.fooled(false) }, { "?", "" }); t.equal({ Rules.fooled(nil) }, { "?", "" })
		t.equal({ Rules.fooled({ n = 0, wrong = 0 }) }, { "?", "Be the first!" })
		t.equal({ Rules.fooled({ n = 5, wrong = 3 }) }, { "3 OF 5", "were fooled" })
		t.equal({ Rules.fooled({ n = few - 1, wrong = 0 }) }, { "0 OF " .. few - 1, "were fooled" })
		t.equal({ Rules.fooled({ n = 1240, wrong = 769 }) }, { "62%", "of 1,240 players were fooled" })
	end)
	t.test("what may go to the auction", function()
		for _, at in { "back", 1, 16 } do t.ok(Rules.sendable({ at = at, state = "fake" })); t.ok(Rules.sendable({ at = at })) end
		for _, v in { { at = "auction" }, { at = 101 }, { at = "back", trophy = true }, { at = "back", ran = true }, { at = "back", state = "odd" } } do t.no(Rules.sendable(v)) end
	end)
	t.test("messages are checked", function()
		Net.handle("probe", { a = "int", b = "word?", c = "bool?" }, function(_, d) return true, d end)
		t.equal({ Net.call("probe", {}, { a = 5, b = "x", c = true, evil = 1 }) }, { true, { a = 5, b = "x", c = true } })
		for _, bad in { {}, { a = -1 }, { a = 1.5 }, { a = 0 / 0 }, { a = 1e13 }, { a = "1" }, { a = 1, b = 5 }, { a = 1, b = string.rep("x", 41) }, { a = 1, b = "a b" }, { a = 1, b = "\255" }, { a = 1, c = 1 } } do
			t.equal((Net.call("probe", {}, bad)), false)
		end
		t.equal({ Net.call("nothing", {}, {}) }, { false, "unknown" })
		for _, bad in { { [5] = true }, { said = { [1234] = "fake" } }, { 1, 2, name = "x" }, { list = { 1, nil, 3 } }, { fn = print } } do t.no((pcall(Net.all, "probe", bad)), "this would arrive in another way") end
		t.ok((pcall(Net.all, "probe", { 1, 2, { a = { "x" }, b = false } }))); t.ok((pcall(Net.all, "probe", false)))
	end)
end
