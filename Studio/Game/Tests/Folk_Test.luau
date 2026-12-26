-- The customers as a device draws them: they come in time, step aside for the talk, say their words and go away again, and nothing of them stays behind.
-- It moves the camera of Studio for a minute: nobody may take pictures in the meantime
local Server, Game = game:GetService("ServerScriptService").Game, game:GetService("ReplicatedStorage").Game
local Client = game:GetService("StarterPlayer").StarterPlayerScripts.Game

return function(t)
	local Config, Live = require(Game.Config), require(Server.Live)
	local Ui, State, Screens, Folk = require(Client.Ui), require(Client.State), require(Client.Screens), require(Client.Folk)
	local WALK = Config.CUSTOMERS.walk
	local place = workspace.GameTest
	Ui.home = Instance.new("Folder", place)
	local sounds = {}
	function Ui.sound(name) table.insert(sounds, name) end
	State.me, State.ready = { plot = 1 }, true
	Live.start()
	local function now() Live.step(State.now()) end
	local camera = workspace.CurrentCamera
	local was = camera.CFrame
	local owner = workspace.Map.Shops["Shop 1"]:FindFirstChild("OwnerSpot", true)
	local shop = owner.CFrame * CFrame.Angles(0, math.pi, 0) * CFrame.new(-4, -1.2, -0.5) -- x right, z to the street
	camera.CFrame = CFrame.lookAt(shop * Vector3.new(4, 9, 24), shop * Vector3.new(4, 4, 0))
	local stop = Folk.start()
	local drawn = workspace.GameFolk
	local function where(m) -- the middle of his body in the space of the shop
		local b = m:FindFirstChild("Body")
		return shop:PointToObjectSpace((b:GetBoundingBox()).Position)
	end
	local function soon(fn, seconds, note)
		local till = os.clock() + seconds
		while not fn() and os.clock() < till do task.wait(); now() end
		t.ok(fn(), note)
	end
	local function wait(seconds) local till = os.clock() + seconds; while os.clock() < till do task.wait(); now() end end
	local function gui(name) local n = 0; for _, x in Ui.home:GetChildren() do if x.Name == name and x.Enabled then n += 1 end end; return n end
	now()

	local f
	t.test("he comes to the counter in time, and the bell on the door rings", function()
		f = Live.figure(1, { role = "seller", look = "bear_1", item = "boltbot" })
		f:go("counter")
		soon(function() return #drawn:GetChildren() == 1 end, 1.5, "he is drawn")
		t.equal(Folk.waiting(1), nil, "he is still walking")
		soon(function() return Folk.waiting(1) == f.folder end, WALK + 1, "he has arrived")
		local at = where(drawn:GetChildren()[1])
		t.near(at.X, 4, 0.8, "x"); t.near(at.Z, 8.5, 0.8, "z")
		soon(function() return table.find(sounds, "door") end, 1, "the bell")
	end)
	t.test("he says his words, but not into a window", function()
		f:say("One careful owner!", "happy")
		soon(function() return gui("Talk") == 1 end, 1, "a bubble")
		local busy = Screens.busy
		function Screens.busy() return true end
		soon(function() return gui("Talk") == 0 end, 1, "no bubble over the counter window")
		Screens.busy = busy
		wait(0.3); t.equal(gui("Talk"), 0, "what was read already does not come back")
		f:say("So, what do you say?", "normal")
		soon(function() return gui("Talk") == 1 end, 1, "new words do")
		soon(function() return gui("Talk") == 0 end, 5, "gone after some seconds")
		t.equal(#Ui.home:GetChildren(), 1, "only the empty bubble is left")
	end)
	t.test("he steps aside when the talk begins, so nobody stands behind the thing", function()
		local busy = Screens.busy
		function Screens.busy() return false end -- there is no real window here
		Screens.now, State.deal = "Counter", { kind = "counter" }
		wait(1.5)
		local at = where(drawn:GetChildren()[1])
		t.near(at.X, 1.5, 0.8, "x"); t.near(at.Z, 10.1, 0.8, "z")
		Screens.now, State.deal = nil, nil
		Screens.busy = busy
		wait(1.5); t.near(where(drawn:GetChildren()[1]).X, 4, 0.8, "back again")
	end)
	t.test("he goes away, and nothing of him stays", function()
		f:leave("angry")
		soon(function() return gui("Feeling") == 1 end, 1, "he is angry")
		soon(function() return #drawn:GetChildren() == 0 end, 8, "gone")
		soon(function() return #Ui.home:GetChildren() == 0 end, 2, "no bubble, no feeling")
	end)
	t.test("a full street: never more than 16 are drawn, and every kind of animal is complete", function()
		local n, all = 0, {}
		for plot = 1, 8 do for i, spot in { "counter", "line1", "line2" } do
			n += 1
			local x = Live.figure(plot, { look = Live.looks[n], item = "winklo" })
			x:go(spot); table.insert(all, x)
		end end
		wait(1.2); t.ok(#drawn:GetChildren() <= 16, "not too many"); t.ok(#drawn:GetChildren() >= 3, "those of the near shops are there")
		for _, name in Live.looks do
			local m = game:GetService("ReplicatedStorage").GameAssets.Figures:FindFirstChild(name)
			t.ok(m, name)
			for _, limb in { "Body", "Head", "ArmL", "ArmR", "LegL", "LegR" } do t.ok(m:FindFirstChild(limb), name .. " " .. limb) end
		end
		for _, x in all do x:leave("normal") end
		soon(function() return #drawn:GetChildren() == 0 end, 10, "all of them are gone")
	end)
	stop:Disconnect()
	camera.CFrame = was
	drawn:Destroy()
end
