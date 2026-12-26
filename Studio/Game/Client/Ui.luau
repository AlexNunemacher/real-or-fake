--[[
	REAL OR FAKE - everything a screen is made of. Studded plates, buttons that press down, paper, stamps. Our own style, see Style Guide.md section 5.

	SIZES   All sizes are design units. A phone shows about 960 x 540 of them, a computer more (Ui.size). The kit scales everything by itself.
	        Smallest text 21, smallest button 66 high, so a phone shows 14 px letters and 44 px buttons.
	        Never build for one screen size: hang things on the edges with at = UDim2 and pin.
	        In layers with "device" the buttons of Roblox lie in the top left corner: Ui.top() = so far down everything on the left has to start.
	COMMON  Every element takes a table with
	        at = UDim2 or { x, y }      box = UDim2 or { w, h }      pin = { 0..1, 0..1 } (which point of the element sits at "at")
	        order = place in a list     z = ZIndex                   name       hide = true (starts invisible)

	local root = Ui.layer("Hud", 5)                                    a new screen layer. "core" (default) stays below the Roblox buttons, "device" avoids only
	                                                                   the camera hole, "top" is the free part of the bar with the Roblox buttons, "none" covers everything
	Ui.layer("CounterScreen", 20, "device", true)                      small: the windows around an item. A bit smaller than everything else, on a phone not. Their screen is Ui.size / Ui.small big
	local root, gui = Ui.board("Prompt", part, { box = { w, h }, lift = 2, far = 60 })      a small screen that floats over a thing in the world
	Ui.text(p, { text, size = 21, color, ink = 3 or false, font = "ui" / "sign", align = "left" / "center" / "right", wrap = true })   -> TextLabel
	        fit = true: shrinks until it fits.      raw = true: Roblox never translates it (a name whose letters are a clue, the name of a person, the number of a thing)
	Ui.icon(p, "coin", { box = { 40, 40 } })                                                                                          -> ImageLabel
	Ui.plate(p, { color = "navy", studs = 0..1, round = 14, clear = 0.1, ink = 3 })            a flat plate                           -> Frame
	Ui.panel(p, { title, icon, color = "blue", close = fn, also = KeyCode })     dark plate with a coloured header    -> { gui, body, title }  put things into body. also = the key that opened it closes it too
	Ui.paper(p, { })                                             cream paper for the Guidebook, receipts, price tags                 -> Frame
	Ui.button(p, { text, color = "green", icon, click = fn, key = Enum.KeyCode.E, pad = Enum.KeyCode.ButtonX, small = "under the text", size = text size, listen = false: only shows the key })
	        -> { gui, set = function(self, { text, color, icon, small, on, glow }) }   on = false: gray, says nothing when pressed (or calls refused = fn). from = who has pressed it: "key" (also a controller button), or the finger or the mouse (an InputObject).
	           at = when it was pressed (os.clock): a finger counts from the moment it came down, not when it is lifted. held = a finger lies on it, finger = its input.
	           began(input), ended(input), fire(input or "key") = what Roblox calls, a test can call them too
	Ui.bar(p, { color, back })                                   -> { gui, set = function(self, 0..1) }
	Ui.level(p, "Epic", { })                                     the coloured word tag of a level       -> Frame
	Ui.row(p, { n = 5, icon = "star", empty = "starempty", step = 26, size = 30 })     stars, hearts    -> { gui, set = function(self, 3.5) }
	Ui.thumb(p, "boltbot", { spin = true, dark = true })         a small 3D picture of an item          -> { gui, set = function(self, id) }
	Ui.stamp(p, "FAKE", { box, look, frame })                    the big stamp                          -> CanvasGroup      look = "kit" (a star, needs a high box) or "gold"
	        frame = color of the frame, only for the usual stamp (nothing = like the word). The word is always green or red, so everybody sees at once what it says
	Ui.list(p, { gap = 8, side = "x" / "y", align, wrap = true })   Ui.grid(p, { cell = { w, h }, gap })   Ui.scroll(p, { })          -> ScrollingFrame
	Ui.pad(p, { left, top, right, bottom } or n)

	MOVES   Ui.tween(x, seconds, { Property = value }, "Back", "Out") -> Tween    Ui.pop(x)   Ui.shake(x)   Ui.count(label, from, to, fn)
	        Ui.show(x, bool)   slides or pops in and out
	Ui.sound = fn(name)   Main sets it to Sounds.play. Buttons say "tap", "no"
]]
local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")
local Ui = {}

local rgb = Color3.fromRGB
Ui.C = {
	real = rgb(66, 208, 92), fake = rgb(242, 60, 70), green = rgb(66, 208, 92), red = rgb(242, 60, 70),
	blue = rgb(58, 132, 255), orange = rgb(255, 138, 44), yellow = rgb(255, 196, 46), teal = rgb(32, 196, 188), purple = rgb(146, 90, 242), pink = rgb(255, 112, 182),
	royal = rgb(112, 66, 204), gold = rgb(244, 166, 42), golddark = rgb(200, 116, 28),
	navy = rgb(46, 48, 86), navylight = rgb(74, 80, 134), navydark = rgb(32, 33, 62), ink = rgb(30, 28, 48),
	cream = rgb(255, 243, 220), paper = rgb(255, 238, 206), paperdark = rgb(228, 196, 146), white = rgb(255, 252, 246), gray = rgb(150, 156, 172), brown = rgb(150, 92, 52),
	Common = rgb(150, 156, 172), Rare = rgb(58, 132, 255), Epic = rgb(146, 90, 242), Legendary = rgb(244, 166, 42), Mythic = rgb(255, 112, 182),
}
Ui.FONT = {
	ui = Font.new("rbxasset://fonts/families/Montserrat.json", Enum.FontWeight.Heavy),
	sign = Font.new("rbxasset://fonts/families/FredokaOne.json", Enum.FontWeight.Bold),
}
Ui.PICTURES = { stud = "rbxassetid://113942572941408", rays = "rbxassetid://90120523748204", glow = "rbxassetid://127844260038113", stripes = "rbxassetid://130523700868152", star = "rbxassetid://92122313670759" }
Ui.ICONS = require(script.Parent.Icons)
Ui.scale, Ui.size, Ui.phone = 1, Vector2.new(960, 540), false
Ui.small = 1 -- the windows around an item are drawn this much smaller than all others, so there is more room for it. Not on a phone, there nobody could read them any more
local reader = Players.LocalPlayer
local function other(x) return x ~= nil and x.LocaleId ~= "" and string.lower(string.sub(x.LocaleId, 1, 2)) ~= "en" end -- not English
Ui.foreign = other(reader) -- Roblox translates our words for him, and in most languages they get longer: for him every text may shrink
Ui.sound = function(_) end

local C = Ui.C
local function col(c) return typeof(c) == "Color3" and c or C[c] or error("no colour " .. tostring(c)) end
Ui.color = col
local function shade(c, k) return k >= 0 and c:Lerp(rgb(255, 255, 250), k) or c:Lerp(rgb(30, 24, 60), -k) end -- lighter / darker, never gray
Ui.shade = shade

---------------------------------------------------------------- one scale for everything
local layers, scaled = {}, {} -- [UIScale of a layer] = is it a small one
local THICK, MOST = "Thick", "Most" -- Roblox does not scale outlines and the limit of a text by itself. How big they should be is written on them
	-- (attributes, no list: a weak table forgets an Instance as soon as no script holds it, also when it is still on the screen)
local function scale(x) -- of the layer in which x lies
	if Ui.small < 1 then
		while x and x:IsA("GuiObject") do if x:GetAttribute("Small") then return Ui.scale * Ui.small end; x = x.Parent end
	end
	return Ui.scale
end
local function most(size, k) return math.max(math.round(size * k), 8) end
local function measure(all) -- all = size of the screen in pixels. Only previews and tests say it, otherwise the camera knows
	local cam = workspace.CurrentCamera
	all = all or cam and cam.ViewportSize or Vector2.new(960, 540)
	if all.X < 10 then return end
	local fit = math.min(all.X / 960, all.Y / 560)
	Ui.scale = fit <= 1 and fit or 1 + (fit - 1) * 0.42
	Ui.small = math.clamp(0.87 / Ui.scale, 0.85, 1)
	Ui.size = all / Ui.scale
	Ui.phone = all.Y < 520
	for s, small in layers do
		local k = Ui.scale * (small and Ui.small or 1)
		s.Scale = k
		for _, x in s.Parent:GetDescendants() do
			local thick, size = x:GetAttribute(THICK), x:GetAttribute(MOST)
			if thick then x.Thickness = thick * k elseif size then x.MaxTextSize = most(size, k) end
		end
	end
	for fn in scaled do task.spawn(fn) end
end
Ui.measure = measure
function Ui.top(small) -- height of the bar with the buttons of Roblox, in design units (of a small layer)
	local bar = GuiService.TopbarInset
	return (math.max(bar.Max.Y, 44) / Ui.scale + 6) / (small and Ui.small or 1)
end
function Ui.resized(fn) scaled[fn] = true; return function() scaled[fn] = nil end end -- fn runs whenever the size of the screen changes
do
	local con
	local function watch()
		if con then con:Disconnect() end
		local cam = workspace.CurrentCamera
		if cam then con = cam:GetPropertyChangedSignal("ViewportSize"):Connect(measure) end
		measure()
	end
	workspace:GetPropertyChangedSignal("CurrentCamera"):Connect(watch)
	watch()
end

Ui.home = nil -- where the layers go. Nothing = the player's PlayerGui
function Ui.layer(name, order, edge, small) -- small = one of the windows around an item: its screen is Ui.size / Ui.small big
	local g = Instance.new("ScreenGui")
	g.Name, g.DisplayOrder, g.ResetOnSpawn, g.ZIndexBehavior = name, order or 0, false, Enum.ZIndexBehavior.Sibling
	g.ScreenInsets = Enum.ScreenInsets[edge == "none" and "None" or edge == "device" and "DeviceSafeInsets" or edge == "top" and "TopbarSafeInsets" or "CoreUISafeInsets"]
	local root = Instance.new("Frame")
	root.Name, root.BackgroundTransparency, root.Size = "Root", 1, UDim2.fromScale(1, 1)
	local s = Instance.new("UIScale")
	small = small == true
	if small then root:SetAttribute("Small", true) end
	s.Scale = Ui.scale * (small and Ui.small or 1)
	s.Parent = root
	-- the scale makes the frame smaller, so the frame itself has to be bigger by the same amount
	local function fit() root.Size = UDim2.fromScale(1 / s.Scale, 1 / s.Scale) end
	fit()
	layers[s] = small
	local stop = Ui.resized(fit)
	g.Destroying:Once(function() layers[s] = nil; stop() end)
	root.Parent = g
	g.Parent = Ui.home or Players.LocalPlayer:WaitForChild("PlayerGui")
	return root, g
end

function Ui.board(name, adornee, o)
	local g = Instance.new("BillboardGui")
	g.Name, g.Adornee, g.AlwaysOnTop, g.LightInfluence, g.ResetOnSpawn, g.Active = name, adornee, true, 0, false, true
	g.MaxDistance, g.StudsOffsetWorldSpace, g.ZIndexBehavior, g.ClipsDescendants = o.far or 60, Vector3.new(0, o.lift or 0, 0), Enum.ZIndexBehavior.Sibling, false
	local root = Instance.new("Frame")
	root.Name, root.BackgroundTransparency = "Root", 1
	local s = Instance.new("UIScale")
	s.Scale = Ui.scale
	s.Parent = root
	local function fit()
		g.Size = UDim2.fromOffset(o.box[1] * Ui.scale, o.box[2] * Ui.scale)
		root.Size = UDim2.fromScale(1 / Ui.scale, 1 / Ui.scale)
	end
	fit()
	layers[s] = false
	local stop = Ui.resized(fit)
	g.Destroying:Once(function() layers[s] = nil; stop() end)
	root.Parent = g
	g.Parent = Ui.home or Players.LocalPlayer:WaitForChild("PlayerGui")
	return root, g
end

---------------------------------------------------------------- small helpers
local function udim(v, default)
	if v == nil then return default end
	if typeof(v) == "UDim2" then return v end
	return UDim2.fromOffset(v[1], v[2])
end
local function place(x, o)
	if o.at then x.Position = udim(o.at) end
	if o.box then x.Size = udim(o.box) end
	if o.pin then x.AnchorPoint = Vector2.new(o.pin[1], o.pin[2]) end
	if o.order then x.LayoutOrder = o.order end
	if o.z then x.ZIndex = o.z end
	if o.name then x.Name = o.name end
	if o.hide then x.Visible = false end
	return x
end
local function make(class, parent, props)
	local x = Instance.new(class)
	for k, v in props or {} do x[k] = v end
	x.Parent = parent
	return x
end
Ui.make = make
function Ui.round(x, r) return make("UICorner", x, { CornerRadius = type(r) == "number" and UDim.new(0, r) or r or UDim.new(0, 12) }) end
function Ui.ink(x, thick, color, clear) -- outline around a plate or around letters. Grows with the screen
	local s = make("UIStroke", nil, { Color = color and col(color) or C.ink, Transparency = clear or 0, LineJoinMode = Enum.LineJoinMode.Round,
		ApplyStrokeMode = x:IsA("TextLabel") and Enum.ApplyStrokeMode.Contextual or Enum.ApplyStrokeMode.Border })
	s:SetAttribute(THICK, thick or 3)
	s.Thickness = (thick or 3) * scale(x)
	s.Parent = x
	return s
end
function Ui.pad(p, n)
	local l, t, r, b
	if type(n) == "table" then l, t, r, b = n[1], n[2], n[3] or n[1], n[4] or n[2] else l, t, r, b = n, n, n, n end
	return make("UIPadding", p, { PaddingLeft = UDim.new(0, l), PaddingTop = UDim.new(0, t), PaddingRight = UDim.new(0, r), PaddingBottom = UDim.new(0, b) })
end
function Ui.box(p, o) -- an invisible frame to put things into
	o = o or {}
	return place(make("Frame", p, { BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), Name = "Box" }), o)
end
local ALIGN = { left = Enum.TextXAlignment.Left, center = Enum.TextXAlignment.Center, right = Enum.TextXAlignment.Right }
local VALIGN = { top = Enum.TextYAlignment.Top, center = Enum.TextYAlignment.Center, bottom = Enum.TextYAlignment.Bottom }

---------------------------------------------------------------- words and pictures
function Ui.large() return GuiService.PreferredTextSize ~= Enum.PreferredTextSize.Medium end -- he has chosen bigger letters in the settings of Roblox. Then the engine draws every text of a fixed size bigger, but our boxes do not grow
function Ui.calm() return GuiService.ReducedMotionEnabled end -- he has switched on Reduce Motion in the settings of Roblox: nothing shakes, spins, jumps or flies around. What has to be seen (a stamp comes down, a number runs) stays
local function fits(t, size, p) -- this text shrinks when it is too long
	t.TextScaled = true
	make("UITextSizeConstraint", t, { MaxTextSize = most(size, scale(p)), MinTextSize = 8 }):SetAttribute(MOST, size)
end
function Ui.tame() -- he has just chosen them, or another language, in the middle of the game: the texts that are there already
	if not Ui.large() and not Ui.foreign then return end
	for s in layers do
		for _, t in s.Parent:GetDescendants() do if t:IsA("TextLabel") and not t.TextScaled and (t.AutoLocalize or Ui.large()) then fits(t, t.TextSize, t.Parent) end end
	end
end
GuiService:GetPropertyChangedSignal("PreferredTextSize"):Connect(function() Ui.tame() end)
if reader then task.spawn(function() -- a language that he has chosen only for this game comes a moment after the start, and in the menu of Roblox he can change it at any time
	local his -- his Translator. The pages of Roblox name only this one for it, and nobody says whether the player himself tells it too. So we listen to both, and in doubt the texts may shrink
	local function new() Ui.foreign = other(reader) or other(his); Ui.tame() end
	reader:GetPropertyChangedSignal("LocaleId"):Connect(new)
	local ok, x = pcall(function() return game:GetService("LocalizationService"):GetTranslatorForPlayerAsync(reader) end) -- waits until the words of his language are there
	if not ok or not x then return end
	his = x
	his:GetPropertyChangedSignal("LocaleId"):Connect(new)
	new()
end) end
function Ui.text(p, o)
	local t = make("TextLabel", p, {
		Name = "Text", BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), Text = o.text or "", TextSize = o.size or 21, FontFace = Ui.FONT[o.font or "ui"],
		TextColor3 = col(o.color or "white"), TextXAlignment = ALIGN[o.align or "center"], TextYAlignment = VALIGN[o.valign or "center"], TextWrapped = o.wrap or false,
		RichText = o.rich or false, LineHeight = o.line or 1,
	})
	if o.raw then t.AutoLocalize = false end
	if o.fit or Ui.foreign and not o.raw or Ui.large() then fits(t, o.size or 21, p) end
	if o.ink ~= false and (o.ink or col(o.color or "white").R * 0.3 + col(o.color or "white").G * 0.6 > 0.45) then Ui.ink(t, o.ink or 3, o.inkcolor) end
	return place(t, o)
end
function Ui.icon(p, name, o)
	o = o or {}
	local x = make("ImageLabel", p, { Name = "Icon", BackgroundTransparency = 1, Size = UDim2.fromOffset(40, 40), ScaleType = Enum.ScaleType.Fit, Image = Ui.ICONS[name] or "" })
	if not Ui.ICONS[name] then -- no picture yet: the first letters in a coin
		local c = make("Frame", x, { Name = "Stand", Size = UDim2.fromScale(0.86, 0.86), Position = UDim2.fromScale(0.07, 0.07), BackgroundColor3 = C.gold })
		Ui.round(c, UDim.new(0.3, 0)); Ui.ink(c, 2)
		make("TextLabel", c, { BackgroundTransparency = 1, Size = UDim2.fromScale(0.9, 0.7), Position = UDim2.fromScale(0.05, 0.15), TextScaled = true, FontFace = Ui.FONT.ui, TextColor3 = C.ink, Text = string.sub(name, 1, 3) })
	end
	if o.clear then x.ImageTransparency = o.clear end
	return place(x, o)
end
local function studs(p, r, strength, size)
	local x = make("ImageLabel", p, { Name = "Studs", BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), Image = Ui.PICTURES.stud, ScaleType = Enum.ScaleType.Tile,
		TileSize = UDim2.fromOffset(size or 22, size or 22), ImageTransparency = 1 - strength, ZIndex = 0 })
	if r then Ui.round(x, r) end
	return x
end
Ui.studs = studs

---------------------------------------------------------------- plates
function Ui.plate(p, o)
	o = o or {}
	local c, r = col(o.color or "navy"), o.round or 14
	local f = make("Frame", p, { Name = "Plate", BackgroundColor3 = c, BackgroundTransparency = o.clear or 0, Size = UDim2.fromScale(1, 1), BorderSizePixel = 0 })
	Ui.round(f, r)
	if o.ink ~= false then Ui.ink(f, o.ink or 3, o.inkcolor) end
	if (o.studs or 0) > 0 then studs(f, r, o.studs, o.stud) end
	if o.shine ~= false then make("UIGradient", f, { Rotation = 90, Color = ColorSequence.new(rgb(255, 255, 255), rgb(214, 210, 228)) }) end
	return place(f, o)
end
function Ui.paper(p, o)
	o = o or {}
	local f = Ui.plate(p, { color = o.color or "paper", studs = o.studs or 0.28, round = o.round or 10, ink = o.ink or 3, at = o.at, box = o.box, pin = o.pin, order = o.order, z = o.z, name = o.name or "Paper", hide = o.hide })
	return f
end
function Ui.panel(p, o)
	o = o or {}
	local gui = Ui.box(p, { at = o.at, box = o.box or { 600, 420 }, pin = o.pin or { 0.5, 0.5 }, name = o.name or "Panel", hide = o.hide, z = o.z })
	if not o.at then gui.Position = UDim2.fromScale(0.5, 0.5) end
	local back = Ui.plate(gui, { color = "navy", clear = 0.06, round = 18, studs = 0.10, stud = 30, shine = false, name = "Back", ink = 4 })
	back.Active = true -- taps do not go through to the world
	-- in the first person view and with Shift Roblox holds the mouse in the middle of the screen. As long as a button with Modal can be seen it is free, otherwise nobody could press anything in here
	make("TextButton", gui, { Name = "Glass", Text = "", BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), ZIndex = 0, AutoButtonColor = false, Selectable = false, Modal = true })
	local c = col(o.color or "blue")
	local head = Ui.box(gui, { name = "Head", at = { 0, -18 }, box = UDim2.new(1, 0, 0, 62), z = 3 })
	Ui.plate(head, { name = "Lip", color = shade(c, -0.42), round = 16, ink = 4, at = { -6, 0 }, box = UDim2.new(1, 12, 1, 0) })
	Ui.plate(head, { name = "Face", color = c, round = 15, studs = 0.85, ink = false, at = { -6, 0 }, box = UDim2.new(1, 12, 1, -7) })
	local x = 18
	if o.icon then Ui.icon(head, o.icon, { at = { -14, -20 }, box = { 84, 84 }, z = 4 }).Rotation = -8; x = 78 end
	local title = Ui.text(head, { text = o.title or "", size = 32, align = "left", at = { x, 0 }, box = UDim2.new(1, -x - 80, 1, -7), z = 3, ink = 4, name = "Title", fit = true })
	if o.close then
		Ui.button(head, { name = "Close", text = "X", color = "red", size = 30, at = UDim2.new(1, 14, 0, -10), pin = { 1, 0 }, box = { 66, 66 }, z = 5, click = o.close, key = o.key ~= false and Enum.KeyCode.X or nil, pad = Enum.KeyCode.ButtonB, also = o.also, hint = false })
	end
	local body = Ui.box(gui, { name = "Body", at = { 16, 56 }, box = UDim2.new(1, -32, 1, -72), z = 2 })
	return { gui = gui, body = body, title = title, head = head }
end

---------------------------------------------------------------- buttons
local pressable, made = {}, 0 -- keys of the buttons: [button] = { key, pad, fire, n = the how manieth button it is, also = one more key }
local function seen(x) -- really on the screen?
	while x do
		if x:IsA("GuiObject") and not x.Visible or x:IsA("LayerCollector") and not x.Enabled then return false end
		if x:IsA("LayerCollector") then return true end
		x = x.Parent
	end
	return false
end
Ui.seen = seen
local KEYNAME = { [Enum.KeyCode.Space] = "SPACE", [Enum.KeyCode.Return] = "ENTER", [Enum.KeyCode.One] = "1", [Enum.KeyCode.Two] = "2", [Enum.KeyCode.Three] = "3", [Enum.KeyCode.Four] = "4", [Enum.KeyCode.Five] = "5" }
local function hint(face, o)
	if o.hint == false or not (o.key or o.pad) then return end
	local cap = make("Frame", face, { Name = "Key", AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, 7, 0, -9), Size = UDim2.fromOffset(26, 24), BackgroundColor3 = C.cream, ZIndex = 6 })
	Ui.round(cap, 6); Ui.ink(cap, 2)
	local word = make("TextLabel", cap, { BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), FontFace = Ui.FONT.ui, TextSize = 16, TextColor3 = C.ink, Text = "", AutoLocalize = false })
	if Ui.large() then fits(word, 16, cap) end
	local pic = make("ImageLabel", cap, { BackgroundTransparency = 1, Size = UDim2.new(1, 4, 1, 4), Position = UDim2.fromOffset(-2, -2), ScaleType = Enum.ScaleType.Fit })
	local function look()
		local with = UserInputService.PreferredInput
		if with == Enum.PreferredInput.KeyboardAndMouse and o.key then
			local n = KEYNAME[o.key] or UserInputService:GetStringForKeyCode(o.key)
			if n == "" then n = o.key.Name end
			word.Text, pic.Image, cap.Visible, cap.BackgroundTransparency = n, "", true, 0
			cap.Size = UDim2.fromOffset(#n > 1 and 14 + #n * 10 or 26, 24)
		elseif with == Enum.PreferredInput.Gamepad and o.pad then
			word.Text, pic.Image, cap.Visible, cap.BackgroundTransparency = "", UserInputService:GetImageForKeyCode(o.pad), true, 1
		else cap.Visible = false end
	end
	look()
	local con = UserInputService:GetPropertyChangedSignal("PreferredInput"):Connect(look)
	cap.Destroying:Once(function() con:Disconnect() end)
end

function Ui.button(p, o)
	local c, r = col(o.color or "green"), o.round or 14
	local b = make("TextButton", p, { Name = "Button", Text = "", AutoButtonColor = false, BackgroundTransparency = 1, Size = UDim2.fromOffset(200, 66), ClipsDescendants = false })
	place(b, o)
	local lip = make("Frame", b, { Name = "Lip", Size = UDim2.fromScale(1, 1), BackgroundColor3 = shade(c, -0.45), BorderSizePixel = 0 })
	Ui.round(lip, r); Ui.ink(lip, 3.5)
	local face = make("Frame", b, { Name = "Face", Size = UDim2.new(1, 0, 1, -7), BackgroundColor3 = c, BorderSizePixel = 0, ZIndex = 2 })
	Ui.round(face, r)
	make("UIGradient", face, { Rotation = 90, Color = ColorSequence.new(rgb(255, 255, 255), rgb(206, 200, 226)) })
	studs(face, r, 0.8)
	local line = make("Frame", face, { Name = "Light", BackgroundColor3 = rgb(255, 255, 250), BackgroundTransparency = 0.45, Position = UDim2.new(0, r * 0.7, 0, 3), Size = UDim2.new(1, -r * 1.4, 0, 3), BorderSizePixel = 0, ZIndex = 1 })
	Ui.round(line, UDim.new(1, 0))
	local inside = Ui.box(face, { name = "Inside", z = 3 })
	local isize = o.isize or 44
	local icon = o.icon and Ui.icon(inside, o.icon, { box = { isize, isize }, z = 3 })
	local label = Ui.text(inside, { text = o.text or "", size = o.size or 26, z = 4, ink = 3.5, name = "Label", fit = true, wrap = o.wrap })
	local small = Ui.text(inside, { text = o.small or "", size = 21, z = 4, name = "Small", ink = 3, fit = true, color = o.smallcolor or "cream" })
	local function layout()
		local s, t = small.Text ~= "", label.Text ~= ""
		local left = icon and icon.Visible and t and isize + 10 or 8
		if icon then
			icon.AnchorPoint = Vector2.new(t and 0 or 0.5, 0.5)
			icon.Position = t and UDim2.new(0, 8, 0.5, 0) or UDim2.new(0.5, 0, s and 0.4 or 0.5, 0)
		end
		label.Position = UDim2.new(0, left, 0, s and 4 or 0)
		label.Size = UDim2.new(1, -left - 8, s and 0.62 or 1, s and -4 or 0)
		small.Position = UDim2.new(0, t and left or 4, s and (t and 0.6 or 0.68) or 1, 0)
		small.Size = UDim2.new(1, t and -left - 8 or -8, s and (t and 0.34 or 0.32) or 0, 0)
		small.Visible = s
	end
	layout()
	hint(face, o)
	local me = { gui = b, face = face, label = label, on = o.on ~= false, color = c, held = false }
	local function press(is)
		if me.held == is then return end
		me.held = is
		TweenService:Create(face, TweenInfo.new(0.06), { Position = UDim2.fromOffset(0, is and 5 or 0) }):Play()
	end
	local function paint()
		local q = me.on and me.color or C.gray
		face.BackgroundColor3, lip.BackgroundColor3 = q, shade(q, -0.45)
		label.TextTransparency = me.on and 0 or 0.25
	end
	local last, down = 0, nil -- down: when the finger, the mouse button or the A of a controller came down
	local function tip(i) return i.UserInputType == Enum.UserInputType.Touch or i.UserInputType == Enum.UserInputType.MouseButton1 end
	function me.began(i) -- a finger that only slides over the button comes here too, with the state Change: whoever turns an item crosses many buttons and presses none of them
		if i.UserInputState ~= Enum.UserInputState.Begin then return end
		if tip(i) then down, me.finger = os.clock(), i; press(true) elseif i.KeyCode == Enum.KeyCode.ButtonA then down = os.clock() end
	end
	function me.ended(i) if tip(i) then press(false) end end
	function me.fire(from)
		local now = os.clock()
		if now - last < 0.12 then return end -- a double tap is one tap
		last, me.from, me.at = now, from, from and from ~= "key" and (tip(from) or from.KeyCode == Enum.KeyCode.ButtonA) and down or now
		if not me.on then Ui.sound("no"); Ui.shake(b); if o.refused then o.refused() end return end
		Ui.sound(o.sound or "tap")
		if o.click then o.click(me) end
	end
	b.InputBegan:Connect(me.began); b.InputEnded:Connect(me.ended)
	b.MouseEnter:Connect(function() if UserInputService.PreferredInput == Enum.PreferredInput.KeyboardAndMouse then TweenService:Create(face, TweenInfo.new(0.1), { Position = UDim2.fromOffset(0, me.held and 5 or -2) }):Play() end end)
	b.MouseLeave:Connect(function() me.held = false; TweenService:Create(face, TweenInfo.new(0.1), { Position = UDim2.new() }):Play() end)
	b.Activated:Connect(me.fire)
	local ring = make("Frame", b, { Name = "Chosen", BackgroundTransparency = 1, Position = UDim2.fromOffset(-5, -5), Size = UDim2.new(1, 10, 1, 10), Visible = false })
	Ui.round(ring, r + 5); Ui.ink(ring, 5, "yellow")
	b.SelectionImageObject = make("Frame", nil, { BackgroundTransparency = 1 })
	b.SelectionGained:Connect(function() ring.Visible = UserInputService.PreferredInput == Enum.PreferredInput.Gamepad end)
	b.SelectionLost:Connect(function() ring.Visible = false end)
	if (o.key or o.pad) and o.listen ~= false then
		made += 1
		pressable[b] = { o.key, o.pad, function() press(true); task.delay(0.08, press, false); me.fire("key") end, n = made, also = o.also }
		b.Destroying:Once(function() pressable[b] = nil end)
	end
	local glow
	function me:set(n)
		if n.text and n.text ~= label.Text then label.Text = n.text; layout() end
		if n.small and n.small ~= small.Text then small.Text = n.small; layout() end
		if n.icon ~= nil and icon then icon.Visible = n.icon ~= false; icon.Image = Ui.ICONS[n.icon] or icon.Image; layout() end -- false: no icon now
		if n.color then me.color = col(n.color) end
		if n.on ~= nil then me.on = n.on end
		if n.glow ~= nil and n.glow ~= (glow ~= nil) then -- "press me": breathes
			if glow then glow:Cancel(); glow = nil; face.Rotation, b.Rotation = 0, 0; ring.Visible = false
			else
				ring.Visible = true
				glow = TweenService:Create(ring, TweenInfo.new(0.45, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true), { Position = UDim2.fromOffset(-10, -10), Size = UDim2.new(1, 20, 1, 20) })
				glow:Play()
			end
		end
		paint()
		return me
	end
	paint()
	return me
end

-- keys and controller buttons. A key presses the button on the highest layer that is on the screen now, of two on the same layer the one that was made last.
-- ButtonA is never a pad: Roblox presses the chosen button with it (Ui.choose), and two buttons at once would be pressed
local started = false
function Ui.keys()
	if started then return end
	started = true
	local writes = game:GetService("TextChatService"):FindFirstChildOfClass("ChatInputBarConfiguration") -- the line of the chat where he writes
	local context = make("InputContext", nil, { Name = "ScreenButtons", Priority = 2000 })
	local known = {}
	local function listen(code)
		if known[code] then return end
		known[code] = true
		local action = make("InputAction", context, { Name = code.Name, Type = Enum.InputActionType.Bool })
		make("InputBinding", action, { KeyCode = code })
		action.Pressed:Connect(function()
			if UserInputService:GetFocusedTextBox() or writes and writes.IsFocused then return end -- he writes in the chat: an E in a word shall not buy anything
			local best
			for b, q in pressable do
				if (q[1] == code or q[2] == code or q.also == code) and seen(b) then
					local g = b:FindFirstAncestorWhichIsA("ScreenGui")
					local n = g and g.DisplayOrder or 0
					if not best or n > best[1] or n == best[1] and q.n > best[3] then best = { n, q[3], q.n } end
				end
			end
			if best then best[2]() end
		end)
	end
	RunService.Heartbeat:Connect(function() for _, q in pressable do if q[1] then listen(q[1]) end; if q[2] then listen(q[2]) end; if q.also then listen(q.also) end end end)
	context.Parent = ReplicatedStorage
end

---------------------------------------------------------------- small finished things
function Ui.bar(p, o)
	o = o or {}
	local f = Ui.plate(p, { color = o.back or "navydark", round = o.round or 10, ink = 3, shine = false, at = o.at, box = o.box or { 200, 26 }, pin = o.pin, order = o.order, z = o.z, name = o.name or "Bar" })
	local clip = make("CanvasGroup", f, { Name = "Fill", BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1) })
	Ui.round(clip, o.round or 10)
	local fill = make("Frame", clip, { BackgroundColor3 = col(o.color or "green"), Size = UDim2.fromScale(1, 1), BorderSizePixel = 0 })
	make("UIGradient", fill, { Rotation = 90, Color = ColorSequence.new(rgb(255, 255, 255), rgb(200, 192, 220)) })
	studs(fill, nil, 0.7, o.stud or 18)
	local me = { gui = f, value = 1 }
	function me:set(v, color, seconds)
		me.value = math.clamp(v, 0, 1)
		if color then fill.BackgroundColor3 = col(color) end
		local size = UDim2.fromScale(me.value, 1)
		if seconds then TweenService:Create(fill, TweenInfo.new(seconds, Enum.EasingStyle.Quad), { Size = size }):Play() else fill.Size = size end
		return me
	end
	return me
end
function Ui.level(p, level, o)
	o = o or {}
	local f = Ui.plate(p, { color = level, round = 8, ink = 2.5, studs = 0.6, stud = 14, at = o.at, box = o.box or { #level * 12 + 26, 28 }, pin = o.pin, order = o.order, z = o.z, name = "Level" })
	Ui.text(f, { text = string.upper(level), size = o.size or 17, ink = 2.5, z = 3 })
	return f
end
function Ui.row(p, o)
	local size, step = o.size or 30, o.step or (o.size or 30) * 0.9
	local f = Ui.box(p, { at = o.at, box = { step * (o.n - 1) + size, size }, pin = o.pin, order = o.order, z = o.z, name = o.name or "Row" })
	local fulls = {}
	for i = 1, o.n do
		Ui.icon(f, o.empty, { at = { (i - 1) * step, 0 }, box = { size, size } })
		local cut = make("Frame", f, { Name = "Cut" .. i, BackgroundTransparency = 1, ClipsDescendants = true, Position = UDim2.fromOffset((i - 1) * step, 0), Size = UDim2.fromOffset(size, size), ZIndex = 2 })
		Ui.icon(cut, o.icon, { box = { size, size } })
		fulls[i] = cut
	end
	local me = { gui = f, value = nil }
	function me:set(v)
		for i, cut in fulls do cut.Size = UDim2.fromOffset(size * math.clamp(v - i + 1, 0, 1), size) end
		if me.value and v < me.value then Ui.shake(f) elseif me.value and v > me.value then Ui.pop(f) end
		me.value = v
		return me
	end
	return me
end

-- a small 3D picture of an item. The light models lie in ReplicatedStorage.GameAssets.Items
function Ui.thumb(p, id, o)
	o = o or {}
	local v = make("ViewportFrame", p, { Name = "Thumb", BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), LightColor = rgb(255, 246, 228), LightDirection = Vector3.new(-0.5, -1, -0.7) })
	place(v, o)
	local cam = make("Camera", v, { FieldOfView = 24 })
	v.CurrentCamera = cam
	local me, model, con = { gui = v }, nil, nil
	function me:set(new, dark)
		if model then model:Destroy(); model = nil end
		me.id, v.Ambient = new, rgb(206, 200, 222)
		local store = ReplicatedStorage:FindFirstChild("GameAssets")
		local from = new and store and store.Items:FindFirstChild(new)
		if not from then return me end
		model = from:Clone()
		if model:FindFirstChild("Far") then model.Far:Destroy() end -- the simple copy for people who carry it
		for _, tag in model:GetTags() do model:RemoveTag(tag) end
		local cf, size = model:GetBoundingBox()
		if dark or o.dark then for _, q in model:GetDescendants() do if q:IsA("BasePart") then q.Color = rgb(34, 34, 62); if q:IsA("MeshPart") then q.TextureID = "" end; q.Material = Enum.Material.SmoothPlastic end end v.Ambient = rgb(255, 255, 255) end
		model.Parent = v
		-- the corner of the box that is farthest away has to fit
		local yaw = math.rad(o.yaw or 24)
		local dir = Vector3.new(math.sin(yaw), 0.3, math.cos(yaw)).Unit
		local r = 0
		for _, sx in { -0.5, 0.5 } do for _, sy in { -0.5, 0.5 } do for _, sz in { -0.5, 0.5 } do
			local q = Vector3.new(size.X * sx, size.Y * sy, size.Z * sz)
			local side = (q - dir * q:Dot(dir))
			r = math.max(r, math.abs(side.Y) , (side - Vector3.yAxis * side.Y).Magnitude)
		end end end
		cam.CFrame = CFrame.lookAt(cf.Position + dir * (r / math.tan(math.rad(12)) * 1.04), cf.Position)
		return me
	end
	if o.spin then
		local a = 0
		con = RunService.RenderStepped:Connect(function(dt)
			if model and seen(v) and not Ui.calm() then a += dt * 0.8; model:PivotTo(CFrame.new(model:GetPivot().Position) * CFrame.Angles(0, a, 0)) end
		end)
		v.Destroying:Once(function() con:Disconnect() end)
	end
	return me:set(id)
end

-- the big stamp: a crooked frame and a word, like rubber on paper
function Ui.stamp(p, word, o)
	o = o or {}
	local c = col(o.color or (word == "REAL" and "real") or "fake")
	local g = place(make("CanvasGroup", p, { Name = "Stamp", BackgroundTransparency = 1, Size = UDim2.fromOffset(300, 120), Rotation = o.turn or -8 }), o)
	if o.look == "kit" then -- a big star, the word on a band across it
		make("ImageLabel", g, { Name = "Star", BackgroundTransparency = 1, Image = Ui.PICTURES.star, ImageColor3 = c, Size = UDim2.fromScale(1, 1), ScaleType = Enum.ScaleType.Fit })
		local band = make("Frame", g, { Name = "Band", BackgroundColor3 = c, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.55), Size = UDim2.new(1, -24, 0.34, 0), ZIndex = 2 })
		Ui.round(band, 14); Ui.ink(band, 5, "white")
		Ui.text(band, { text = word, size = o.size or 66, ink = 4, font = "sign", fit = true, at = { 10, 0 }, box = UDim2.new(1, -20, 1, 0), z = 3 })
		return g
	elseif o.look == "gold" then -- the usual one in a golden frame, with a star at both ends
		local frame = make("Frame", g, { Name = "Gold", BackgroundColor3 = col("gold"), BackgroundTransparency = 0.45, Position = UDim2.fromOffset(12, 12), Size = UDim2.new(1, -24, 1, -24) })
		Ui.round(frame, 16); Ui.ink(frame, 11, "gold")
		local inner = make("Frame", frame, { BackgroundTransparency = 1, Position = UDim2.fromOffset(7, 7), Size = UDim2.new(1, -14, 1, -14) })
		Ui.round(inner, 10); Ui.ink(inner, 3, "cream")
		Ui.text(inner, { text = word, size = o.size or 68, color = c, ink = 5, inkcolor = "cream", font = "sign", fit = true, at = { 40, 0 }, box = UDim2.new(1, -80, 1, 0), z = 3 })
		for x = 0, 1 do Ui.icon(inner, "star", { at = UDim2.new(x, x == 0 and 22 or -22, 0.5, 0), pin = { 0.5, 0.5 }, box = { 42, 42 }, z = 3 }) end
		return g
	end
	local inner = make("Frame", g, { BackgroundColor3 = c, BackgroundTransparency = 0.82, Position = UDim2.new(0, 8, 0, 8), Size = UDim2.new(1, -16, 1, -16) })
	Ui.round(inner, 14); Ui.ink(inner, 8, o.frame or c)
	Ui.text(inner, { text = word, size = o.size or 72, color = c, ink = false, font = "sign", fit = true, at = { 10, 0 }, box = UDim2.new(1, -20, 1, 0) })
	return g
end

---------------------------------------------------------------- lists
function Ui.list(p, o)
	o = o or {}
	local side = o.side == "x"
	return make("UIListLayout", p, { FillDirection = side and Enum.FillDirection.Horizontal or Enum.FillDirection.Vertical, Padding = UDim.new(0, o.gap or 8), SortOrder = Enum.SortOrder.LayoutOrder, Wraps = o.wrap or false,
		HorizontalAlignment = o.align == "left" and Enum.HorizontalAlignment.Left or o.align == "right" and Enum.HorizontalAlignment.Right or Enum.HorizontalAlignment.Center,
		VerticalAlignment = o.valign == "top" and Enum.VerticalAlignment.Top or o.valign == "bottom" and Enum.VerticalAlignment.Bottom or side and Enum.VerticalAlignment.Center or Enum.VerticalAlignment.Top })
end
function Ui.grid(p, o)
	return make("UIGridLayout", p, { CellSize = UDim2.fromOffset(o.cell[1], o.cell[2]), CellPadding = UDim2.fromOffset(o.gap or 10, o.gap or 10), SortOrder = Enum.SortOrder.LayoutOrder,
		HorizontalAlignment = o.align == "left" and Enum.HorizontalAlignment.Left or Enum.HorizontalAlignment.Center })
end
function Ui.scroll(p, o)
	o = o or {}
	local s = make("ScrollingFrame", p, { Name = "Scroll", BackgroundTransparency = 1, BorderSizePixel = 0, Size = UDim2.fromScale(1, 1), CanvasSize = UDim2.new(), AutomaticCanvasSize = o.side == "x" and Enum.AutomaticSize.X or Enum.AutomaticSize.Y,
		ScrollingDirection = o.side == "x" and Enum.ScrollingDirection.X or Enum.ScrollingDirection.Y, ScrollBarThickness = 10, ScrollBarImageColor3 = C.cream, ElasticBehavior = Enum.ElasticBehavior.WhenScrollable })
	return place(s, o)
end

---------------------------------------------------------------- moves
function Ui.tween(x, seconds, props, style, dir)
	local t = TweenService:Create(x, TweenInfo.new(seconds, Enum.EasingStyle[style or "Quad"], Enum.EasingDirection[dir or "Out"]), props)
	t:Play()
	return t
end
local function scaler(x) return x:FindFirstChild("Move") or make("UIScale", x, { Name = "Move" }) end
function Ui.pop(x, from) -- jumps a little
	local s = scaler(x)
	s.Scale = Ui.calm() and 1 or from or 1.18
	return Ui.tween(s, 0.28, { Scale = 1 }, "Back")
end
function Ui.shake(x)
	if Ui.calm() then return end
	local s = x:GetAttribute("Shaking")
	if s and os.clock() - s < 0.3 then return end
	x:SetAttribute("Shaking", os.clock())
	local r = x.Rotation
	task.spawn(function()
		for _, a in { 4, -4, 3, -2, 0 } do Ui.tween(x, 0.045, { Rotation = r + a }, "Sine"); task.wait(0.045) end
	end)
end
function Ui.show(x, is, seconds) -- pops in, shrinks away
	local s = scaler(x)
	if is then
		if not x.Visible then x.Visible = true; s.Scale = Ui.calm() and 1 or 0.6 end
		return Ui.tween(s, seconds or 0.22, { Scale = 1 }, "Back")
	elseif x.Visible then
		local t = Ui.tween(s, seconds or 0.12, { Scale = Ui.calm() and 1 or 0.6 }, "Quad", "In")
		t.Completed:Once(function(state) if state == Enum.PlaybackState.Completed then x.Visible = false; s.Scale = 1 end end)
		return t
	end
	return nil
end
local counting = setmetatable({}, { __mode = "k" })
function Ui.count(label, from, to, fn, seconds) -- a number that runs
	local id = {}
	counting[label] = id
	task.spawn(function()
		local t0, d = os.clock(), seconds or 0.6
		while counting[label] == id do
			local k = math.min((os.clock() - t0) / d, 1)
			label.Text = fn(math.floor(from + (to - from) * (1 - (1 - k) ^ 3) + 0.5))
			if k >= 1 then break end
			RunService.Heartbeat:Wait()
		end
	end)
end
function Ui.clear(p) -- empties a list, keeps its layout
	for _, x in p:GetChildren() do if x:IsA("GuiObject") then x:Destroy() end end
end
function Ui.controller() return UserInputService.PreferredInput == Enum.PreferredInput.Gamepad end
function Ui.touch() return UserInputService.PreferredInput == Enum.PreferredInput.Touch end
function Ui.choose(x) if Ui.controller() then GuiService.SelectedObject = x and (x.gui or x) end end -- controller: start here
function Ui.chosen() return GuiService.SelectedObject end -- where the controller stands now, nil = nowhere

return Ui
