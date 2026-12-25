-- (work in progress: looks at the ground of the market, changes nothing)
return function(t)
	local map = workspace.Map
	local function r(v) return string.format("%.1f %.1f %.1f", v.X, v.Y, v.Z) end
	local function show(name, x) t.log(name, x and (r(x.CFrame.Position) .. "  looks " .. r(x.CFrame.LookVector)) or "MISSING") end
	show("ItemSlot", map.Stage:FindFirstChild("ItemSlot", true))
	for _, n in { 1, 4, 5, 8 } do show("BidSpot_" .. n, map.Yard:FindFirstChild("BidSpot_" .. n, true)) end
	for _, n in { "Toys", "Lost", "Antiques", "Gadgets", "Tools", "Snacks" } do
		local s = map.Stalls["Stall " .. n]
		show(n .. " Vendor", s:FindFirstChild("VendorSpot", true)); show(n .. " Pick2", s:FindFirstChild("PickSlot_2", true)); show(n .. " Pick5", s:FindFirstChild("PickSlot_5", true))
	end
	for _, n in { "DailyItem", "VoteReal", "VoteFake" } do show(n, map.FakeOfDay:FindFirstChild(n, true)) end
	for i = 1, 8 do
		local s = map.Shops["Shop " .. i]
		show("shop " .. i .. " level " .. tostring(s:GetAttribute("Level")) .. " BuiltAt " .. tostring(s:GetAttribute("BuiltAt")) .. " Shop" .. i .. " " .. tostring(workspace:GetAttribute("Shop" .. i)) .. " Samples " .. tostring(s:FindFirstChild("Samples")), s:FindFirstChild("OwnerSpot"))
	end
	for _, x in game:GetService("ServerStorage").ShopLevels:GetChildren() do t.log("spare", x.Name, x:GetAttribute("Level"), tostring(x:FindFirstChild("Samples")), tostring(x:GetAttribute("BuiltAt"))) end
	local params = OverlapParams.new()
	params.RespectCanCollide = true
	local ray = RaycastParams.new()
	ray.RespectCanCollide = true
	local function look(name, x0, x1, z0, z1, step) -- a picture of the free ground: . = free, # = something stands there, the height when it is not 0
		t.log(name .. ": x " .. x0 .. " to " .. x1 .. ", every line one z")
		for z = z0, z1, step do
			local line = {}
			for x = x0, x1, step do
				local hit = workspace:Raycast(Vector3.new(x, 9, z), Vector3.new(0, -12, 0), ray)
				local y = hit and hit.Position.Y or -99
				local full = #workspace:GetPartBoundsInBox(CFrame.new(x, math.min(y, 3) + 3.6, z), Vector3.new(3, 5.6, 3), params) > 0
				table.insert(line, full and "####" or string.format("%4.1f", y))
			end
			t.log(string.format("z %6.1f  ", z) .. table.concat(line, " "))
			t.breathe()
		end
	end
	look("yard", -14, 14, -64, -40, 2)
	look("fountain south", -24, 24, 34, 50, 2)
	look("tools south", 22, 44, 72, 90, 2)
	look("daily west", 60, 84, 126, 150, 2)
	look("shop 2", -92, -66, 22, 42, 2)
end
