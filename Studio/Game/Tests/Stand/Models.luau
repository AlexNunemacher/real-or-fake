-- stand-in for Models: answers, builds nothing
local Models = { off = true, given = {} }
local n = 0
local function model() local m = Instance.new("Model"); m.Name = "Item"; return m end
function Models.start() end
function Models.light() return model() end
function Models.full() return model() end
function Models.give(p, item) n += 1; local key = "k" .. n; Models.given[key] = { p, item }; return key end
function Models.drop(_, key) Models.given[key] = nil end
function Models.world(name, sub)
	local w = workspace:FindFirstChild("GameWorld") or Instance.new("Folder"); w.Name, w.Parent = "GameWorld", workspace
	for _, k in { name, sub and tostring(sub) } do local f = w:FindFirstChild(k) or Instance.new("Folder"); f.Name, f.Parent = k, w; w = f end
	return w
end
function Models.ready() return true end
function Models.hide() end
function Models.tag() end
return Models
