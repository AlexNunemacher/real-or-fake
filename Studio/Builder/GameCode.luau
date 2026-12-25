--[[
	REAL OR FAKE - puts the game code (Studio/Game) and the things it needs into the place.
	local GameCode = require(ServerStorage.MapBuilder.GameCode)
	GameCode.assets()     ReplicatedStorage.GameAssets: Figures (24 customers), Items (a light copy of every collectible for the pictures in the menus)
	                      and Show (what people throw at the auction, the OPEN sign and the golden frame for a shop: ShowThings).
	                      Needs ServerStorage.Collectibles (Items.library, part of every full build)
	GameCode.scripts()    all files that Studio/Game/files.txt names, through the file server. Only in the local file.
	                      The Roblox version gets the finished folders by copy and paste
	GameCode.run()        both, called by Install.run()
]]
local dir = script.Parent
local ReplicatedStorage, ServerStorage = game:GetService("ReplicatedStorage"), game:GetService("ServerStorage")
local HttpService = game:GetService("HttpService")
local GameCode = {}
local BASE = "http://localhost:8766/Studio/"
GameCode.HOMES = { Shared = ReplicatedStorage, Server = game:GetService("ServerScriptService"), Client = game:GetService("StarterPlayer").StarterPlayerScripts }

local function quiet(m) -- a pattern to copy from: no tags, or the market's scripts would move it
	for _, x in m:GetDescendants() do
		for _, tag in x:GetTags() do x:RemoveTag(tag) end
		if x:IsA("BasePart") then x.CanCollide, x.CanQuery, x.CanTouch, x.CastShadow, x.Anchored = false, false, false, false, true end
	end
	for _, tag in m:GetTags() do m:RemoveTag(tag) end
	return m
end

function GameCode.assets()
	local Kit, Visitors = require(dir.Kit), require(dir.Visitors)
	local root = Instance.new("Folder")
	root.Name = "GameAssets"
	local figures, items = Instance.new("Folder"), Instance.new("Folder")
	figures.Name, items.Name = "Figures", "Items"
	figures.Parent, items.Parent = root, root
	local b = Kit.new("Workbench", nil, CFrame.new())
	for _, kind in { "bear", "cat", "dog", "pig", "sheep", "panda" } do
		for seed = 1, 4 do
			local m = quiet(Visitors.make(b, CFrame.new(), { kind = kind, seed = seed }).model)
			m.Name, m.Parent = kind .. "_" .. seed, figures
		end
	end
	b.model:Destroy()
	local n = 0
	for _, family in ServerStorage.Collectibles.Shelf:GetChildren() do
		for _, m in family:GetChildren() do
			local id = m:GetAttribute("Item")
			local copy = quiet(m:Clone()) -- its part "Far" is the whole thing in one piece, for people who carry it far away
			copy.Name, copy.Parent = id, items
			n += 1
		end
	end
	for _, m in require(dir.ShowThings).all(root):GetChildren() do quiet(m) end
	local old = ReplicatedStorage:FindFirstChild("GameAssets")
	if old then old:Destroy() end
	root.Parent = ReplicatedStorage
	return string.format("game assets: %d figures, %d items", #figures:GetChildren(), n)
end

function GameCode.scripts()
	local ok, list = pcall(HttpService.GetAsync, HttpService, BASE .. "Game/files.txt", true)
	if not ok then return "game code: no file server, so it stayed as it was" end
	local folders, n = {}, 0
	for kind in GameCode.HOMES do local f = Instance.new("Folder"); f.Name = "Game"; folders[kind] = f end
	for path in string.gmatch(list, "[^\r\n]+") do
		local kind, name = string.match(path, "^Game/(%a+)/(.+)%.luau$")
		if folders[kind] then
			local class = "ModuleScript"
			if string.sub(name, -7) == ".server" then class, name = "Script", string.sub(name, 1, -8)
			elseif string.sub(name, -7) == ".client" then class, name = "LocalScript", string.sub(name, 1, -8) end
			local s = Instance.new(class)
			s.Name, s.Source, s.Parent = name, HttpService:GetAsync(BASE .. path, true), folders[kind]
			n += 1
		end
	end
	for kind, home in GameCode.HOMES do
		local old = home:FindFirstChild("Game")
		if old then old:Destroy() end
		folders[kind].Parent = home
	end
	return "game code: " .. n .. " scripts"
end

function GameCode.run() return GameCode.assets() .. "\n" .. GameCode.scripts() end

return GameCode
