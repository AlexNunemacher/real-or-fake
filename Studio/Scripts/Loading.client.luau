--[[
	REAL OR FAKE - the first picture: the name of the game, as long as everything loads and the saved game is opened.
	Lies in ReplicatedFirst, so it is there before anything else. It hides the walk from the gate to your own shop.
	Client/Main writes the attribute Ready on the player when all is there, then this goes away. After 40 seconds it goes in any case: nobody may get stuck here.
	Everything is drawn here by hand, because the UI kit has not arrived yet.
]]
local ContentProvider = game:GetService("ContentProvider")
local Players = game:GetService("Players")
local ReplicatedFirst = game:GetService("ReplicatedFirst")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local player = Players.LocalPlayer
local LONGEST, LEAST = 40, 2.6 -- seconds
local CALM = game:GetService("GuiService").ReducedMotionEnabled -- he has switched on Reduce Motion in the settings of Roblox: the letters just stand there
local STUD, GLASS = "rbxassetid://113942572941408", "rbxassetid://127018934855953"
local INK, CREAM, GREEN, RED, GOLD, BLUE = Color3.fromRGB(30, 28, 48), Color3.fromRGB(255, 243, 220), Color3.fromRGB(66, 208, 92), Color3.fromRGB(242, 60, 70), Color3.fromRGB(255, 196, 46), Color3.fromRGB(58, 132, 255)
local FONT = Font.new("rbxasset://fonts/families/Montserrat.json", Enum.FontWeight.Heavy)
local TIPS = { "Look twice before you buy!", "Count the rivets. Fakes often miss one.", "Read the name. Every letter!", "The right color? Look into the book.", "Too cheap? Then look again!", "Buy cheap. Sell on your shelf.", "Fool them all at the auction!", "Your shop sells while you are away!", "You can stop any time. Nothing gets lost!" }

local function make(class, parent, props)
	local x = Instance.new(class)
	for k, v in props do x[k] = v end
	x.Parent = parent
	return x
end
local function round(x, r) make("UICorner", x, { CornerRadius = UDim.new(0, r) }) end
local function studs(x, size, clear, r)
	local s = make("ImageLabel", x, { BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), Image = STUD, ScaleType = Enum.ScaleType.Tile, TileSize = UDim2.fromOffset(size, size), ImageTransparency = clear })
	if r then round(s, r) end
end

local gui = make("ScreenGui", nil, { Name = "Loading", ScreenInsets = Enum.ScreenInsets.None, DisplayOrder = 1000, ResetOnSpawn = false, ZIndexBehavior = Enum.ZIndexBehavior.Sibling })
local all = make("CanvasGroup", gui, { Size = UDim2.fromScale(1, 1), BackgroundColor3 = BLUE, BorderSizePixel = 0 })
make("UIGradient", all, { Rotation = 90, Color = ColorSequence.new(Color3.fromRGB(255, 255, 255), Color3.fromRGB(120, 96, 214)) })
studs(all, 64, 0.72)
local stage = make("Frame", all, { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.45), Size = UDim2.fromOffset(960, 560), BackgroundTransparency = 1 })
local scale = make("UIScale", stage, {})

-- the name, every letter on a brick of its own
local letters = {}
local function brick(letter, x, y, size, color, turn)
	local lip = make("Frame", stage, { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(x, y), Size = UDim2.fromOffset(size, size + 10), BackgroundColor3 = color:Lerp(INK, 0.45), Rotation = turn, BorderSizePixel = 0 })
	round(lip, 16)
	make("UIStroke", lip, { Color = INK, Thickness = 5 })
	local face = make("Frame", lip, { Size = UDim2.new(1, 0, 1, -10), BackgroundColor3 = color, BorderSizePixel = 0 })
	round(face, 16)
	make("UIGradient", face, { Rotation = 90, Color = ColorSequence.new(Color3.new(1, 1, 1), Color3.fromRGB(206, 200, 226)) })
	studs(face, size / 4, 0.2, 16)
	local t = make("TextLabel", face, { BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), Text = letter, FontFace = FONT, TextSize = size * 0.74, TextColor3 = CREAM, ZIndex = 2, AutoLocalize = false }) -- one letter is no word that Roblox could translate
	make("UIStroke", t, { Color = INK, Thickness = 6, LineJoinMode = Enum.LineJoinMode.Round })
	table.insert(letters, { gui = lip, x = x, y = y, turn = turn })
	return t
end
for i, letter in { "R", "E", "A", "L" } do brick(letter, 129 + (i - 1) * 118, 178 - (i % 2) * 8, 110, GREEN, (i % 2) * 6 - 4) end
brick("OR", 668, 196, 92, GOLD, 8)
for i, letter in { "F", "A", "K", "E", "?" } do
	local t = brick(letter, 325 + (i - 1) * 118, 332 + (i % 2) * 8, 110, RED, 4 - (i % 2) * 7)
	if letter == "E" then t.Rotation = 180 end -- one of these letters is a fake
end
local glass = make("ImageLabel", stage, { AnchorPoint = Vector2.new(0.42, 0.42), Size = UDim2.fromOffset(190, 190), BackgroundTransparency = 1, Image = GLASS, ZIndex = 6, Rotation = -8 })
local tip = make("TextLabel", all, { AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -34), Size = UDim2.new(0.94, 0, 0, 44), BackgroundTransparency = 1, Text = "", FontFace = FONT, TextScaled = true, TextColor3 = CREAM, ZIndex = 4 })
make("UITextSizeConstraint", tip, { MaxTextSize = 30 })
local line = make("UIStroke", tip, { Color = INK, Thickness = 4, LineJoinMode = Enum.LineJoinMode.Round })

local function fit()
	local size = gui.AbsoluteSize
	if size.X < 10 then return end
	scale.Scale = math.min(size.X / 960, size.Y / 560)
	line.Thickness = 4 * math.min(scale.Scale, 1)
end
gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(fit)
gui.Parent = player:WaitForChild("PlayerGui")
fit()
ReplicatedFirst:RemoveDefaultLoadingScreen()
task.spawn(function() ContentProvider:PreloadAsync({ STUD, GLASS }) end)

local t0 = os.clock()
local nextTip, n = 0, math.random(#TIPS)
local moving = RunService.RenderStepped:Connect(function()
	local t = os.clock() - t0
	for i, q in letters do -- they drop in one after the other, then they sway a little
		if CALM then break end
		local k = math.clamp((t - i * 0.07) / 0.45, 0, 1)
		local fall = (1 - k) ^ 3
		q.gui.Position = UDim2.fromOffset(q.x, q.y - fall * 620 + math.sin(t * 1.7 + i * 0.8) * 4)
		q.gui.Rotation = q.turn + fall * 40 + math.sin(t * 1.3 + i) * 1.6
	end
	local a = CALM and 0.573 or t * 0.75 -- the magnifying glass wanders over the letters. 0.573 = it stays on the one that stands on its head
	glass.Position = UDim2.fromOffset(500 + math.sin(a) * 330, 262 + math.sin(a * 2) * 92)
	glass.Visible = t > 1.1
	if t >= nextTip then
		nextTip = t + 3
		n = n % #TIPS + 1
		tip.Text = TIPS[n]
	end
end)

repeat task.wait(0.1) until os.clock() - t0 > LONGEST or player:GetAttribute("Ready") and os.clock() - t0 > LEAST
TweenService:Create(all, TweenInfo.new(0.45, Enum.EasingStyle.Quad), { GroupTransparency = 1 }):Play()
if not CALM then TweenService:Create(scale, TweenInfo.new(0.45, Enum.EasingStyle.Back, Enum.EasingDirection.In), { Scale = scale.Scale * 1.25 }):Play() end
task.wait(0.5)
moving:Disconnect()
gui:Destroy()
