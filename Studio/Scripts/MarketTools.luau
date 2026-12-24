--[[
	REAL OR FAKE - small helpers for the market's client scripts (MarketLife, MarketFolk)
]]
local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local Tools = {}

-- calls added(x) for everything with this tag, now and later (far parts can load late)
function Tools.each(tag, added, removed)
	for _, x in CollectionService:GetTagged(tag) do task.spawn(added, x) end
	CollectionService:GetInstanceAddedSignal(tag):Connect(added)
	if removed then CollectionService:GetInstanceRemovedSignal(tag):Connect(removed) end
end

-- with streaming a model can arrive before its parts: wait until their number stops growing
function Tools.here(model)
	local n, same = -1, 0
	while model.Parent do
		local c = 0
		for _, d in model:GetDescendants() do if d:IsA("BasePart") then c += 1 end end
		if c > 0 and c == n then same += 1 else same, n = 0, c end
		if same >= 2 then return true end
		task.wait(0.3)
	end
	return false
end

-- all parts of a model with their place relative to its pivot
function Tools.rig(model)
	local r = { model = model, home = model:GetPivot(), parts = {}, rel = {} }
	for _, d in model:GetDescendants() do
		if d:IsA("BasePart") then table.insert(r.parts, d); table.insert(r.rel, r.home:ToObjectSpace(d.CFrame)) end
	end
	return r
end

-- collects moves and does them all in one call
function Tools.mover()
	local parts, to = {}, {}
	local M = {}
	function M.place(r, cf)
		for i, p in r.parts do table.insert(parts, p); table.insert(to, cf * r.rel[i]) end
	end
	function M.part(p, cf) table.insert(parts, p); table.insert(to, cf) end
	function M.flush()
		if #parts > 0 then workspace:BulkMoveTo(parts, to, Enum.BulkMoveMode.FireCFrameChanged) end
		table.clear(parts)
		table.clear(to)
	end
	return M
end

-- the player closest to a point: position and distance
function Tools.closest(pos)
	local best, dist = nil, 1e9
	for _, plr in Players:GetPlayers() do
		local root = plr.Character and plr.Character:FindFirstChild("HumanoidRootPart")
		if root then
			local d = (root.Position - pos).Magnitude
			if d < dist then best, dist = root.Position, d end
		end
	end
	return best, dist
end

return Tools
