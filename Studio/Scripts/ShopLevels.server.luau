--[[
	REAL OR FAKE - shows every shop at its level: 1 = Stall, 2 = Corner Shop.

	Game code (or you, while testing) sets an attribute on Workspace: Shop1 ... Shop8 = 1 or 2.
	Without the attribute the big shop stands there. The buildings that are not on the street wait in ServerStorage.ShopLevels.
	MarketLife plays the "builds itself" effect on every player's screen.
]]
local ServerStorage = game:GetService("ServerStorage")
local shops = workspace:WaitForChild("Map"):WaitForChild("Shops")
local store = ServerStorage:WaitForChild("ShopLevels")
local DEFAULT = 2

local function level(model) return model:GetAttribute("Level") or DEFAULT end

local function show(n)
	local name, want = "Shop " .. n, workspace:GetAttribute("Shop" .. n) or DEFAULT
	local now = shops:FindFirstChild(name)
	if now and level(now) == want then return end
	for _, other in store:GetChildren() do
		if other.Name == name and level(other) == want then
			-- the owner's name moves along
			local from, to = now and now:FindFirstChild("OwnerName", true), other:FindFirstChild("OwnerName", true)
			local a, b = from and from:FindFirstChildWhichIsA("TextLabel", true), to and to:FindFirstChildWhichIsA("TextLabel", true)
			if a and b then b.Text = a.Text end
			if now then now.Parent = store end
			other:SetAttribute("BuiltAt", workspace:GetServerTimeNow())
			other.Parent = shops
			return
		end
	end
	warn("ShopLevels: no building for " .. name .. " at level " .. tostring(want))
end

for n = 1, 8 do
	workspace:GetAttributeChangedSignal("Shop" .. n):Connect(function() show(n) end)
	show(n)
end
