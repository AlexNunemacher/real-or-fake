-- Looking closely: all of an item stays in the free part of the screen, however the player turns and tips it, and it is not smaller than it has to be. Every item, every kind of screen.
-- And what a tap on a line of the Guidebook does: it shows the place, and for LIKE NEW? the thing turns slowly once around
local ServerStorage = game:GetService("ServerStorage")
local Client = game:GetService("StarterPlayer").StarterPlayerScripts.Game
local Game = game:GetService("ReplicatedStorage").Game

return function(t)
	local Ui, Inspector, Bench, Catalog, Spots = require(Client.Ui), require(Client.Inspector), require(Client.Bench), require(Game.Catalog), require(Game.Spots)
	local SCREENS = { { "small phone", 667, 375 }, { "phone", 844, 390 }, { "big phone", 956, 440 }, { "tablet", 1024, 768 }, { "small window", 960, 560 }, { "laptop", 1366, 700 }, { "computer", 1920, 1080 }, { "wide", 2560, 1080 } }
	local ROOMS = { { "counter", { room = 40 } }, { "sentence below", { room = 40, low = 96 } }, { "auction", { low = 100, top = 138 } }, { "my item", { top = 88 } } }
	local TILTS = { -0.115, 0, -0.5, 0.5, -1, 1, -1.55, 1.55 } -- the first one: nobody has touched it

	local sizes, n = {}, 0 -- of the finished models, in studs
	for _, m in ServerStorage.Collectibles.Full:GetDescendants() do
		if m:IsA("Model") and m:GetAttribute("Item") then sizes[m:GetAttribute("Item")] = select(2, m:GetBoundingBox()); n += 1 end
	end

	local home = Ui.home
	Ui.home = Instance.new("Folder", workspace.GameTest)
	local root = Ui.layer("Looking", 1, "device", true)
	local now, did = nil, {} -- did: what the bench has asked the look to do
	local open = Inspector.open
	function Inspector.open(o) -- the real one would take the camera of Studio away
		now = o
		local look = { model = o.model }
		for _, name in { "sign", "dark", "shake", "close" } do look[name] = function() end end
		function look.spot(_, point) table.insert(did, tostring(point)) end
		function look.home(_, round) table.insert(did, round and "once around" or "home") end
		return look
	end
	local bench = Bench.new(root, Ui.box(root, { box = UDim2.new(0, Bench.RIGHT - 14, 1, -24) }), {})

	-- where the corners of a box are seen: left, top, right, bottom in parts of the screen. The camera stands where Look:step puts it
	local function seen(size, yaw, pitch, D, u, v, aspect)
		local tan, eye = math.tan(math.rad(Inspector.FOV / 2)), Vector3.new(0, 0, -1)
		local cam = CFrame.lookAt(eye * D, Vector3.zero) * CFrame.new(-u * D, -v * D, 0)
		local turn = CFrame.lookAt(Vector3.zero, eye) * CFrame.Angles(pitch, 0, 0) * CFrame.Angles(0, yaw, 0)
		local a, b, c, d = 9, 9, -9, -9
		for i = 0, 7 do
			local p = cam:PointToObjectSpace(turn * (size * (Vector3.new(i % 2, i // 2 % 2, i // 4) - Vector3.one / 2)))
			local x, y = (p.X / -p.Z / tan / aspect + 1) / 2, (1 - p.Y / -p.Z / tan) / 2
			a, b, c, d = math.min(a, x), math.min(b, y), math.max(c, x), math.max(d, y)
		end
		return a, b, c, d
	end

	t.test("there is a model of every item", function()
		for _, id in Catalog.order do t.ok(sizes[id], id) end
	end)
	t.test("every item fits, on every screen, turned to every side", function()
		local out, small = {}, {}
		for _, screen in SCREENS do
			Ui.measure(Vector2.new(screen[2], screen[3]))
			local aspect = screen[2] / screen[3]
			for i, room in ROOMS do
				local o = table.clone(room[2])
				o.key, o.id, o.model = screen[1] .. i, Catalog.order[1], workspace.GameTest
				bench:open(o)
				local x0, y0, x1, y1 = now.free()
				t.ok(x1 - x0 > 0.3 and y1 - y0 > 0.5, screen[1] .. ", " .. room[1] .. ": the panels leave nearly nothing for the item")
				for id, size in sizes do
					for _, pitch in TILTS do
						local D, u, v = Inspector.fit(size, pitch, x0, y0, x1, y1, aspect)
						local most = 0 -- so much of the free part it needs, at the side where it needs most
						for yaw = 0, 355, 5 do
							local a, b, c, d = seen(size, math.rad(yaw), pitch, D, u, v, aspect)
							if a < x0 or b < y0 or c > x1 or d > y1 then table.insert(out, `{id} on a {screen[1]}, {room[1]}, {yaw} / {pitch}`) break end
							most = math.max(most, (c - a) / (x1 - x0), (d - b) / (y1 - y0))
						end
						if most < 0.8 then table.insert(small, `{id} on a {screen[1]}, {room[1]}, {pitch}: only {math.floor(most * 100)} %`) end
					end
				end
			end
			task.wait()
		end
		t.equal({ #out, out[1] }, { 0 })
		t.equal({ #small, small[1] }, { 0 })
	end)
	t.test("the windows around the item are smaller on a computer, never on a phone", function()
		Ui.measure(Vector2.new(844, 390))
		t.equal(Ui.small, 1)
		local scale = root:FindFirstChildOfClass("UIScale")
		t.ok(math.abs(scale.Scale - Ui.scale) < 1e-4)
		Ui.measure(Vector2.new(1920, 1080))
		t.equal(Ui.small, 0.85)
		t.ok(math.abs(scale.Scale - Ui.scale * 0.85) < 1e-4)
		local line = Ui.ink(Ui.box(root), 4)
		t.ok(math.abs(line.Thickness - 4 * Ui.scale * 0.85) < 1e-3, "an outline follows its layer")
		Ui.measure(Vector2.new(844, 390))
		t.ok(math.abs(line.Thickness - 4 * Ui.scale) < 1e-3)
		for _, screen in SCREENS do -- letters are never smaller than on the smallest phone
			Ui.measure(Vector2.new(screen[2], screen[3]))
			t.ok(21 * Ui.scale * Ui.small >= 21 * 375 / 560 - 0.01, screen[1])
		end
	end)

	---------------------------------------------------------------- a tap on a line
	t.test("a tap on LIKE NEW? turns the thing once around, until something is found there", function()
		bench:open({ key = "old shoe", id = "skyhoopster1", model = workspace.GameTest }); t.equal({ bench.asked, bench:turned() }, { {}, false })
		local function tap(what) table.clear(did); bench.guide.o.look(what); return did[1] end
		bench.busy = os.clock() - 50; t.ok(bench:idle() > 49); t.equal(tap("worn"), "once around"); t.ok(bench:idle() < 1); t.no(bench:turned(), "he has not turned it himself")
		for _, what in { "count", "color", "label", "seams" } do t.equal(tap(what), tostring(Spots.get("skyhoopster1", what).point), what) end
		bench:set({ found = {}, tried = { worn = true } }); t.equal(tap("worn"), "once around"); t.equal(bench.asked, { worn = 2, count = 1, color = 1, label = 1, seams = 1 })
		bench:set({ found = { worn = "scratched" } }); t.equal(tap("worn"), "home", "he knows it"); bench:set({ flaws = { worn = "dirty" } }); t.equal(tap("worn"), "home", "and here everybody knows it")
		bench.look.moved = os.clock(); t.ok(bench:turned()); bench:open({ key = "another shoe", id = "skyhoopster1", model = workspace.GameTest }); t.equal({ bench.asked, bench:turned() }, { {}, false }, "all of it begins anew")
	end)
	t.test("the space below the thing: the largest one counts", function()
		local low = bench.low
		bench:room("bell", 92); bench:room("coach", 150); t.equal(bench.low, 150); bench:room("coach", nil); t.equal(bench.low, 92); bench:room("bell", nil); t.equal(bench.low, low)
	end)
	t.test("once around: slowly, one time, and never against his hand", function()
		local cam = workspace.CurrentCamera
		local before = { cam.CameraType, cam.CFrame, cam.FieldOfView }
		local model = Instance.new("Model", workspace.GameTest)
		Ui.make("Part", model, { Anchored = true, Size = Vector3.new(4, 3, 5) })
		local look = open({ model = model }) -- the real one. No pause until it is closed again, so nobody sees that the camera was away
		local ok, err = pcall(function()
			local function go(seconds) for _ = 1, math.round(seconds * 30) do look:step(1 / 30) end end
			local function tap() look:home(true) end
			local function way() return math.deg(look.to.yaw - look.start) end -- so far it has come
			go(1); tap(); go(1); t.ok(way() > 30 and way() < 90, "slowly"); tap(); go(1); t.near(way(), 120, 1, "a second tap does not begin anew")
			go(10); t.near(way(), 360, 0.01); t.near(math.deg(look.is.yaw - look.start), 360, 0.1); t.equal({ look.moved, look.to.zoom }, { false, 1 }); go(2); t.near(way(), 360, 0.01, "it stands still")
			for name, hand in { held = true, closer = 1, stick = Vector2.new(0, 1) } do
				tap(); go(1); look[name] = hand; look:step(1 / 30); look[name] = nil
				local yaw = look.to.yaw; go(1); t.equal(look.to.yaw, yaw, name .. ": it stays as he has left it")
			end
			tap(); go(1); look:spot(Vector3.new(0, 1, 2), Vector3.new(0, 0, -1), 2); local yaw = look.to.yaw; go(1); t.equal({ look.to.yaw, look.to.zoom }, { yaw, 2 }, "he has tapped another line")
			tap(); go(1); look:home(); go(3); t.near(math.cos(look.is.yaw - look.start), 1, 1e-4, "found: it looks to him again")
		end)
		look:close(); cam.CameraType, cam.CFrame, cam.FieldOfView = table.unpack(before)
		if not ok then error(err, 0) end
	end)
	Ui.home = home
	Ui.measure()
end
