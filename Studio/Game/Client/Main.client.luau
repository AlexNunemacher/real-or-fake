--[[
	REAL OR FAKE - starts everything on the player's device. One broken part does not stop the others.
	The order: what draws on its own first, then the answer of the server (State.start waits for it), then the rest.
]]
local Folder = script.Parent
local Ui = require(Folder:WaitForChild("Ui"))
local State, Screens = require(Folder:WaitForChild("State")), require(Folder:WaitForChild("Screens"))

local function get(name)
	local m = Folder:FindFirstChild(name)
	if not m then return nil end
	local ok, x = xpcall(require, function(e) return debug.traceback(tostring(e), 2) end, m)
	if ok then return x end
	warn("client " .. name .. ": " .. tostring(x))
	return nil
end
local function start(x, name)
	if not x or not x.start then return end
	local ok, err = xpcall(x.start, function(e) return debug.traceback(tostring(e), 2) end)
	if not ok then warn("client " .. name .. ": " .. tostring(err)) end
end

Ui.keys()
-- screens: they are built when they open for the first time
for _, name in { "CounterScreen", "AuctionScreen", "LookScreen", "StockScreen", "ItemScreen", "TonightScreen", "BookScreen", "ToolsScreen", "UpgradeScreen", "DailyScreen", "ResultsScreen", "SettingsScreen", "TravelScreen", "OffersScreen", "OpenScreen", "BackScreen" } do
	local x = get(name)
	if x then Screens.add(x) end
	if x and x.card then Screens.add(x.card) end
end
for _, name in { "Sounds", "Hud", "Corners", "Line", "Toasts", "Folk", "Prompts", "World", "Stage", "Throws", "View" } do start(get(name), name) end
for _, name in { "CounterScreen", "AuctionScreen", "ResultsScreen", "DailyScreen", "OffersScreen", "OpenScreen", "BackScreen" } do start(get(name), name) end
for _, name in { "Coach", "Tutorial", "Hints" } do start(get(name), name) end
local all = State.start()
local World = get("World")
if all.tut and World then pcall(World.home, 8) end -- the lesson begins in his own shop. Everybody else arrives at the gate and does not see his shop from there. Seconds, at most. With a good connection it is a third of one
game:GetService("Players").LocalPlayer:SetAttribute("Ready", true) -- now the first picture goes away (Scripts/Loading)
