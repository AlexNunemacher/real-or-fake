-- What has left the market for ever leaves the memory of the device too. Nobody sees such a mistake: the game only takes more and more memory, until a weak phone closes it after some hours.
-- Client/World and Scripts/ItemIdle listen to tags. Here each of them has a CollectionService of its own, so nothing of the real map is touched
local Http, ReplicatedStorage = game:GetService("HttpService"), game:GetService("ReplicatedStorage")
local Client = game:GetService("StarterPlayer").StarterPlayerScripts.Game

return function(t)
	local place = workspace.GameTest
	local function file(name) return Http:GetAsync("http://localhost:8766/Studio/Scripts/" .. name .. ".luau", true) end
	local function run(text, name, ...) local fn, err = loadstring("local game, script, require = ...; " .. text, name); assert(fn, err); return fn(...) end
	local function services(own) return { GetService = function(_, name) return own[name] or game:GetService(name) end } end
	local function tags() -- here(tag, thing): it comes into the world. gone(tag, thing): it leaves it
		local lists = { here = {}, gone = {} }
		local function signal(kind) return function(_, tag) return { Connect = function(_, fn) lists[kind][tag] = lists[kind][tag] or {}; table.insert(lists[kind][tag], fn) end } end end
		local function tell(kind) return function(tag, x) for _, fn in lists[kind][tag] or {} do task.spawn(fn, x) end end end
		return { GetTagged = function() return {} end, GetInstanceAddedSignal = signal("here"), GetInstanceRemovedSignal = signal("gone") }, tell("here"), tell("gone")
	end
	local function weak() return setmetatable({}, { __mode = "k" }) end
	local function left(alive) -- so much garbage that the collector comes round. How many are in the memory then? The test itself can still hold the last one
		local till, n = os.clock() + 8, 0
		repeat
			for _ = 1, 24 do table.create(25000, 0) end
			t.breathe(); task.wait()
			n = 0
			for _ in alive do n += 1 end
		until n < 3 or os.clock() > till
		return n
	end

	t.test("an old building leaves the memory, and a pigeon that comes back is heard once", function()
		local service, here, gone = tags()
		local Ui, heard = require(Client.Ui), {}
		Ui.sound = function(name) table.insert(heard, name) end
		run(t.text(Client.World), "World", services({ CollectionService = service, Players = { LocalPlayer = {} }, -- he has left already: the loop that writes the signs ends at once
			ReplicatedStorage = { WaitForChild = function(_, name) return name == "Live" and {} or ReplicatedStorage:WaitForChild(name) end } }), Client.World, require).start()
		local function thing() local m = Instance.new("Model"); Instance.new("Part", m).Anchored = true; m.Parent = place; return m end
		local pigeon, alive = thing(), weak()
		for i = 1, 3 do here("Pigeon", pigeon); pigeon:SetAttribute("Flying", i); task.wait(); gone("Pigeon", pigeon) end
		t.equal(heard, { "wings", "wings", "wings" }); pigeon:SetAttribute("Flying", 4); task.wait(); t.equal(#heard, 3, "nobody hears what is out of sight")
		for _ = 1, 10 do
			local m = thing()
			alive[m] = true
			here("ShopBuilding", m); gone("ShopBuilding", m)
			m.Parent = nil -- the server has put it into its store room. On a device it is only nowhere any more, nobody destroys it
		end
		t.ok(left(alive) < 3, "old buildings stay in the memory")
	end)

	t.test("a thing that was sold leaves the memory, and one that comes back still moves", function()
		local service, here, gone = tags()
		local step, loaded, eye = nil, {}, workspace.CurrentCamera.CFrame * CFrame.new(0, 0, -8)
		local own = services({ CollectionService = service, RunService = { PreRender = { Connect = function(_, fn) step = fn end } }, ReplicatedStorage = { WaitForChild = function(_, name) return name end } })
		run(file("ItemIdle.client"), "ItemIdle", own, nil, function(name) loaded[name] = loaded[name] or run(file(name), name, own); return loaded[name] end)
		local function thing() -- with a hand that turns round and round
			local m, hand = Instance.new("Model"), Instance.new("Model")
			local function part(parent, cf) local p = Instance.new("Part"); p.Anchored, p.Size, p.CFrame, p.Parent = true, Vector3.one, cf, parent; return p end
			m.PrimaryPart = part(m, eye)
			local finger = part(hand, eye * CFrame.new(1, 0, 0))
			hand.WorldPivot = eye
			hand:SetAttribute("Idle", "spin y 1.7")
			hand.Parent, m.Parent = m, place
			return m, finger
		end
		local function moves(finger) local was = finger.CFrame; for _ = 1, 4 do task.wait(0.05); step() end; return finger.CFrame ~= was end
		local one, finger = thing()
		here("Item", one); task.wait(1.2); t.ok(moves(finger), "it stands still")
		gone("Item", one); one.Parent = nil; t.no(moves(finger), "nobody moves what is out of sight")
		one.Parent = place; here("Item", one); task.wait(1.2); t.ok(moves(finger), "it came back and stands still")
		local alive = weak()
		for _ = 1, 20 do local m = thing(); alive[m] = true; here("Item", m) end
		task.wait(1.2); step()
		for m in alive do gone("Item", m); m:Destroy() end
		t.ok(left(alive) < 3, "sold things stay in the memory")
	end)
end
