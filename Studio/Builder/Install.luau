--[[
	REAL OR FAKE - everything around the bricks: outer walls, camera and streaming settings, light, the market's scripts, the game code.
	local Install = require(ServerStorage.MapBuilder.Install)
	Install.run()          after Build.run()
	Scripts come from Studio/Scripts through the file server. Without the server they come from the folder MapBuilder.Scripts, where Reload keeps a copy of each text.
]]
local dir = script.Parent
local Layout = require(dir.Layout)
local HttpService = game:GetService("HttpService")
local Install = {}

-- invisible walls so nobody walks out of the market. They stop players, not the camera or clicks.
-- map and off are only needed for a test copy of the market (Studio/Tools/Lab.luau)
function Install.walls(map, off)
	if not map then
		map = workspace:FindFirstChild("Map") or Instance.new("Folder")
		map.Name = "Map"; map.Parent = workspace
	end
	off = off or Vector3.zero
	local old = map:FindFirstChild("Walls"); if old then old:Destroy() end
	local f = Instance.new("Folder"); f.Name = "Walls"; f.Parent = map
	local P = Layout.PLAY
	local H, T = 70, 4
	local function wall(name, x0, z0, x1, z1, low)
		low = low or -4
		local p = Instance.new("Part")
		p.Name, p.Anchored, p.CanCollide, p.CanTouch, p.CanQuery, p.CastShadow = name, true, true, false, false, false
		p.Transparency = 1
		p.Size = Vector3.new(math.max(math.abs(x1 - x0), 1), H - 4 - low, math.max(math.abs(z1 - z0), 1))
		p.CFrame = CFrame.new((x0 + x1) / 2, (H - 4 + low) / 2, (z0 + z1) / 2) + off
		p.Parent = f
	end
	wall("West", P.x0 - T, P.z0 - 20, P.x0, P.z1 + T)
	wall("East", P.x1, P.z0 - 20, P.x1 + T, P.z1 + T)
	wall("South", P.x0 - T, P.z1, P.x1 + T, P.z1 + T)
	-- the stage closes the middle of the north side itself: both walls run 1 stud into its deck, so there is no gap
	wall("NorthWest", P.x0 - T, P.z0 - T, -28, P.z0)
	wall("NorthEast", 28, P.z0 - T, P.x1 + T, P.z0)
	local S, X = Layout.STAGE.Z, Layout.SHOP_X
	wall("NorthBack", -34, S - 30, 34, S - 26)
	for _, s in { -1, 1 } do
		-- the lane behind the shops and the ways behind the stage wings are closed. Everywhere stands a hedge or a wall you can see (Decor, Gardens).
		-- "Roofs" keeps players off the shop roofs. Never leave it out: whoever fell down behind the shops would be locked in there
		for _, z in Layout.CROSS do wall("Garden", s * (X + 11.5), z - 14, s * (X + 13), z + 14) end
		wall("Roofs", s * (X - 10.5), -86, s * (X + 13), 98, 16)
		for _, z in { -87.5, 99.5 } do wall("Lane", s * (X + 13), z - 1.5, s * P.x1, z + 1.5) end
		wall("Wing", s * 50, P.z0, s * 53, P.z0 + 3)
	end
end

local function put(class, name, parent, source)
	local old = parent:FindFirstChild(name); if old then old:Destroy() end
	local s = Instance.new(class)
	s.Name, s.Source, s.Parent = name, source, parent
end

-- the scripts of the game: kind, name, where it lives, file in Studio/Scripts
Install.FILES = {
	{ "ModuleScript", "MarketTools", "shared", "MarketTools.luau" },
	{ "LocalScript", "MarketLife", "player", "MarketLife.client.luau" },
	{ "LocalScript", "MarketFolk", "player", "MarketFolk.client.luau" },
	{ "LocalScript", "ShopCamera", "player", "ShopCamera.client.luau" },
	{ "ModuleScript", "ItemMotion", "shared", "ItemMotion.luau" },
	{ "LocalScript", "ItemIdle", "player", "ItemIdle.client.luau" },
	{ "LocalScript", "Loading", "first", "Loading.client.luau" },
}
Install.GONE = { "MarketClock", "ShopLevels" } -- their work belongs to the game code now (Clock, Shops). An older copy of the place may still have them
function Install.scripts()
	local shared, server = game:GetService("ReplicatedStorage"), game:GetService("ServerScriptService")
	local player = game:GetService("StarterPlayer"):WaitForChild("StarterPlayerScripts")
	put("ModuleScript", "MarketLight", shared, dir.Light.Source)
	put("ModuleScript", "MarketLayout", shared, dir.Layout.Source)
	for _, name in Install.GONE do local old = server:FindFirstChild(name); if old then old:Destroy() end end
	local kept, packed = {}, 0
	for _, q in Install.FILES do
		local home = q[3] == "shared" and shared or q[3] == "server" and server or q[3] == "first" and game:GetService("ReplicatedFirst") or player
		local ok, source = pcall(HttpService.GetAsync, HttpService, "http://localhost:8766/Studio/Scripts/" .. q[4], true)
		if not ok then -- the Roblox version may not read the file server: there the texts lie in MapBuilder.Scripts, Reload put them in
			local copy = dir:FindFirstChild("Scripts") and dir.Scripts:FindFirstChild(q[2])
			if copy then ok, source = true, copy.Value; packed += 1 end
		end
		if ok then put(q[1], q[2], home, source) else table.insert(kept, q[2]) end
	end
	if packed > 0 then return packed .. " scripts taken from MapBuilder.Scripts" .. (#kept > 0 and ", these stayed as they were: " .. table.concat(kept, ", ") or "") end
	return #kept == 0 and "scripts: all loaded from Studio/Scripts" or "scripts: no file server, so these stayed as they were: " .. table.concat(kept, ", ")
end

-- things that move as one must also arrive as one on the player's device. Visitors and the moon always stay loaded:
-- each device moves them far away from the place where the server thinks they are, so they would vanish next to you
function Install.moving()
	local CollectionService, n = game:GetService("CollectionService"), 0
	for _, tag in { "Pigeon", "Cat", "Drift", "BeltRobot", "FakeMoon", "Folk", "Visitor", "Cutout", "ShopBuilding", "Item" } do
		local mode = (tag == "Visitor" or tag == "FakeMoon") and Enum.ModelStreamingMode.Persistent or Enum.ModelStreamingMode.Atomic
		for _, m in CollectionService:GetTagged(tag) do if m:IsA("Model") then m.ModelStreamingMode = mode; n += 1 end end
	end
	return n
end

--[[ Roblox's camera only stops at solid parts. A big soft plate (curtain, door picture, awning) let the camera slip behind it and the
	screen went one flat colour. So every plate that could fill the screen becomes solid. Left out: everything that moves, see-through parts,
	things below 2.6 studs (nobody should trip over them) and models with the attribute Soft.
	The houses behind the hedges count too: the camera hangs 16 studs behind a player, so at the edge it would be inside a living room. ]]
function Install.solids(map, off)
	off = off or Vector3.zero
	local CollectionService, n = game:GetService("CollectionService"), 0
	local skip = {}
	for _, tag in { "Pigeon", "Cat", "Drift", "BeltRobot", "FakeMoon", "Folk", "Visitor", "Cutout", "ClockHand", "MysteryItem", "Item" } do
		for _, m in CollectionService:GetTagged(tag) do skip[m] = true end
	end
	local function walk(x)
		for _, p in x:GetChildren() do
			if not (skip[p] or p:GetAttribute("Soft")) then
				if p:IsA("BasePart") and not p.CanCollide and p.Transparency < 0.25 then
					local s = { p.Size.X, p.Size.Y, p.Size.Z }
					table.sort(s)
					local size = p.Size
					local up = math.abs(p.CFrame.RightVector.Y) * size.X + math.abs(p.CFrame.UpVector.Y) * size.Y + math.abs(p.CFrame.LookVector.Y) * size.Z
					if s[2] >= 1.8 and s[3] >= 2.4 and p.Position.Y + up / 2 > 2.6 and math.abs(p.Position.X - off.X) < Layout.PLAY.x1 + 30 and math.abs(p.Position.Z - off.Z) < 190 then
						p.CanCollide, p.CanQuery = true, true
						n += 1
					end
				end
				walk(p)
			end
		end
	end
	walk(map or workspace.Map)
	if map then return n .. " big plates made solid" end
	local levels = game:GetService("ServerStorage"):FindFirstChild("ShopLevels")
	if levels then walk(levels) end
	return n .. " big plates made solid for the camera"
end

-- tiny parts and parts flat on the ground: nobody sees their shadow, so it should not cost anything.
-- The giant collectibles on the roofs only throw it on their own roof, and drawing it took 100,000 triangles
function Install.shadows()
	local off, left = 0, 0
	for _, root in { workspace.Map, game:GetService("ServerStorage"):FindFirstChild("ShopLevels") } do
		for _, m in game:GetService("CollectionService"):GetTagged("Item") do
			if m:IsDescendantOf(root) and m:GetPivot().Position.Y > 18 then
				for _, p in m:GetDescendants() do if p:IsA("BasePart") and p.CastShadow then p.CastShadow = false; off += 1 end end
			end
		end
		for _, p in root:GetDescendants() do
			if p:IsA("BasePart") and p.CastShadow then
				local s = p.Size
				if s.X * s.Y * s.Z < 2.1 or p.Transparency > 0.9 and p.Name ~= "Far" or p.Position.Y + s.Y / 2 < 0.8 then p.CastShadow = false; off += 1
				elseif root == workspace.Map then left += 1 end
			end
		end
	end
	return string.format("shadows: %d switched off, %d parts on the map cast one", off, left)
end

function Install.settings()
	local notes = {}
	local function set(obj, key, value)
		local ok, err = pcall(function() obj[key] = value end)
		local ok2, now = pcall(function() return obj[key] end)
		table.insert(notes, string.format("%s = %s%s", key, ok2 and tostring(now) or "?", ok and "" or "  (could not set: " .. tostring(err) .. ")"))
	end
	set(workspace, "StreamingEnabled", true)
	set(workspace, "StreamingMinRadius", 128)
	set(workspace, "StreamingTargetRadius", 1024)
	set(workspace, "FallenPartsDestroyHeight", -120)
	local sp = game:GetService("StarterPlayer")
	set(sp, "CameraMaxZoomDistance", 48) -- farther out the camera would look over the cliffs
	set(sp, "CameraMinZoomDistance", 0.5)
	set(sp, "CharacterWalkSpeed", 24) -- the market is wide: with this speed the longest walk (shop 8 to the paint shop) takes 14 seconds, every shop reaches the auction in 10.5. Roblox's normal speed is 16
	return table.concat(notes, "\n")
end

function Install.run()
	Install.walls()
	local Kit = require(dir.Kit)
	Kit.installMaterials()
	local pictures = Kit.tidyMaterials() .. " stud pictures are used"
	local scripts = Install.scripts()
	Install.moving()
	local Light = require(dir.Light)
	Light.install()
	Light.apply("Day")
	local report = pictures .. "\n" .. scripts .. "\n" .. require(dir.GameCode).run() .. "\n" .. Install.settings() .. "\n" .. Install.solids() .. "\n" .. Install.shadows() .. "\n"
	-- against flicker. The shops of level 1, 3 and 4 wait in ServerStorage: house by house, because all levels of one plot stand in the same place
	local store, bad = game:GetService("ServerStorage"):FindFirstChild("ShopLevels"), 0
	for _, house in store and store:GetChildren() or {} do
		if not string.find(require(dir.Check).repair(house), "0 found, 0 moved$") then bad += 1 end
	end
	return report .. bad .. " waiting shops still flicker\n" .. require(dir.Check).repair(workspace.Map)
end

return Install
