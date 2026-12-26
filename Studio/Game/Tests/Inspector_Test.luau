-- Looking closely: all of an item stays in the free part of the screen, however the player turns and tips it, and it is not smaller than it has to be. Every item, every kind of screen.
-- And what a tap on a line of the Guidebook does: it shows the place, and for LIKE NEW? the thing turns slowly once around
local ServerStorage = game:GetService("ServerStorage")
local Client = game:GetService("StarterPlayer").StarterPlayerScripts.Game
local Game = game:GetService("ReplicatedStorage").Game

return function(t)
	local Ui, Inspector, Bench, Catalog, Spots = require(Client.Ui), require(Client.Inspector), require(Client.Bench), require(Game.Catalog), require(Game.Spots)
	local SCREENS = { { "small phone", 667, 375 }, { "phone", 844, 390 }, { "big phone", 956, 440 }, { "tablet", 1024, 768 }, { "small window", 960, 560 }, { "laptop", 1366, 700 }, { "computer", 1920, 1080 }, { "wide", 2560, 1080 } }
	local DEEP = require(Client.CounterScreen).DEEP
	local ROOMS = { { "counter", { room = 40, deep = DEEP } }, { "sentence below", { room = 40, low = 96, deep = DEEP } }, { "auction", { low = 100, top = 138 } }, { "my item", { top = 88 } } }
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
	local function seen(size, yaw, pitch, D, u, v, aspect, tan)
		local eye = Vector3.new(0, 0, -1)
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
						local D, u, v, wide = Inspector.fit(size, pitch, x0, y0, x1, y1, aspect, nil, now.deep)
						if now.deep and D > now.deep * 1.01 then table.insert(out, `{id} on a {screen[1]}, {room[1]}: the camera is {D} studs away, there is the wall`) end
						if not now.deep then t.near(wide, math.tan(math.rad(Inspector.FOV / 2)), 1e-6) end
						local most = 0 -- so much of the free part it needs, at the side where it needs most
						for yaw = 0, 355, 5 do
							local a, b, c, d = seen(size, math.rad(yaw), pitch, D, u, v, aspect, wide)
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
	t.test("in all shops there is room for the camera behind the counter", function()
		local houses, bad, n = {}, {}, 0
		for _, root in { workspace.Map.Shops, ServerStorage.ShopLevels } do for _, h in root:GetChildren() do if h.Name == "Shop 2" or h.Name == "Shop 7" then table.insert(houses, h) end end end
		for _, h in houses do
			local mat, mine, his = h:FindFirstChild("InspectSpot", true), h:FindFirstChild("OwnerSpot", true), h:FindFirstChild("CustomerSpot", true)
			local back = ((mine.Position - his.Position) * Vector3.new(1, 0, 1)).Unit
			local item = mat.Position + Vector3.new(0, 2.3, 0)
			local cam = CFrame.lookAt(item + back + Vector3.yAxis * 0.26, item)
			local eye = -cam.LookVector -- from the item to the camera
			for _, p in h:GetDescendants() do
				if not p:IsA("BasePart") or p.Transparency > 0.9 then continue end
				n += 1
				local half, d = p.Size / 2, p.CFrame:VectorToObjectSpace(eye)
				for x = -3, 3 do for y = -2, 2 do -- it stands a little higher or beside him, when he looks at an edge of the thing
					local o = p.CFrame:PointToObjectSpace(item + cam.RightVector * x + cam.UpVector * y)
					local from, to = 2.5, DEEP + 0.5
					for _, k in { "X", "Y", "Z" } do
						local a, b = (-half[k] - o[k]) / d[k], (half[k] - o[k]) / d[k] -- d = 0: plus or minus endless, and that is right
						from, to = math.max(from, math.min(a, b)), math.min(to, math.max(a, b))
					end
					if from < to then bad[`{h.Name}, level {h:GetAttribute("Level")}: {p.Parent.Name}.{p.Name}`] = math.round(from * 10) / 10 end
				end end
				if n % 400 == 0 then t.breathe() end
			end
		end
		t.ok(#houses == 8 and n > 500, #houses .. " houses, " .. n .. " parts"); t.equal(bad, {})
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
	t.test("a friend in front of the camera cannot be seen, and he can be seen again as soon as he goes away", function()
		local body, head, face = Instance.new("Model"), Instance.new("Part"), Instance.new("Decal")
		head.Parent, face.Parent, body.PrimaryPart = body, head, head
		local look = setmetatable({ hidden = {} }, Inspector.Look)
		local function at(studs) head.Position = Vector3.new(0, 5, -studs); look:hide(Vector3.new(0, 5, 0), { { Character = body }, {} }); return head.LocalTransparencyModifier + face.LocalTransparencyModifier end
		t.equal({ at(30), at(13), at(15), at(17), at(15), at(3) }, { 0, 2, 2, 0, 0, 2 }, "at the edge nothing flickers")
		look:show(body); t.equal({ head.LocalTransparencyModifier, next(look.hidden) }, { 0, nil }); body:Destroy()
	end)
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
	t.test("a wall behind him: the camera stays before it, and what he looks at is as big as without the wall", function()
		local cam = workspace.CurrentCamera
		local before = { cam.CameraType, cam.CFrame, cam.FieldOfView }
		local model = Instance.new("Model", workspace.GameTest)
		Ui.make("Part", model, { Anchored = true, Size = Vector3.new(3, 5, 2) })
		local point, seen = Vector3.new(0.4, 1.9, -1), {}
		local body, head, me, asked = Instance.new("Model"), Instance.new("Part"), { NameDisplayDistance = 100 }, 0 -- a friend beside him, and he himself
		head.Parent, body.PrimaryPart, Inspector.me = body, head, me
		local ok, err = pcall(function()
			for i, deep in { false, DEEP } do
				local look = open({ model = model, at = CFrame.new(300, 60, 300), up = 0.26, deep = deep or nil, free = function() return 0.35, 0.12, 0.69, 0.7 end })
				function look.hide(self, from) asked += 1; head.Position = from + Vector3.new(0, 0, 5); Inspector.Look.hide(self, from, { { Character = body } }) end
				look.is.yaw = look.to.yaw
				for _, zoom in { 0, 1.8, 3.4 } do -- 0 = the whole thing
					if zoom == 0 then look:home() else look:spot(point, -Vector3.zAxis, zoom) end
					for _ = 1, 60 do look:step(1 / 30) end
					local far = (cam.CFrame.Position - look.at.Position):Dot(look.eye)
					if deep then t.ok(far < deep * 1.01, "so far away: " .. far) else t.ok(far > DEEP + 1, "the wall counts here: " .. far) end
					local a, b = cam:WorldToViewportPoint(look.model:GetPivot() * Vector3.new(0.4, 2.4, -1)), cam:WorldToViewportPoint(look.model:GetPivot() * Vector3.new(0.4, 1.4, -1))
					local tall = (Vector2.new(a.X, a.Y) - Vector2.new(b.X, b.Y)).Magnitude
					if i == 1 then seen[zoom] = tall else t.ok(tall > seen[zoom] * 0.94 and tall < seen[zoom] * 1.2, `{zoom} times: {tall} instead of {seen[zoom]}`) end -- a little smaller: from close by its front corners need more room
				end
				t.equal({ head.LocalTransparencyModifier, me.NameDisplayDistance }, { 1, 0 }, "while he looks: no friend in the picture, and no name")
				look:close()
				t.equal({ head.LocalTransparencyModifier, next(look.hidden), me.NameDisplayDistance }, { 0, nil, game:GetService("StarterPlayer").NameDisplayDistance }, "afterwards all of them are back")
			end
		end)
		if Inspector.now then Inspector.now:close() end
		Inspector.me = nil; body:Destroy()
		cam.CameraType, cam.CFrame, cam.FieldOfView = table.unpack(before)
		if not ok then error(err, 0) end
		t.ok(asked >= 360, "looked for people in every picture: " .. asked)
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
