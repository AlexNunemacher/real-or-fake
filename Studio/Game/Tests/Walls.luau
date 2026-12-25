--[[
	REAL OR FAKE - hangs the windows of a test on walls in the world (SurfaceGui): there the engine really lays them out, so a test can measure letters, buttons and gaps. A helper, no test.

	local walls = Walls.new(d)                  d = Device.new(...). Before the first window opens
	walls.screen(Walls.PHONE)                   so big is the screen from now on. Also SQUARE and COMPUTER. It begins as a small phone
	walls.tidy("Book", "book empty", bad, { letter = 21, finger = 66 })       looks at the whole window as it stands there now, and writes everything that is not good into the list bad.
	                                            letter, finger = the smallest letters and buttons, in units. These are the ones of a window. The narrow sides around an item may be smaller
	walls.area(gui) -> { left, top, right, bottom } in pixels      walls.inside(a, b, by), walls.touch(a, b, by) -> bool
	Before you measure: Ui.show without its little jump (function Ui.show(x, is) x.Visible = is end), and one task.wait(), the engine counts the sizes once in every frame
]]
local BAR = 58 -- pixels: the bar with the buttons of Roblox pushes every window down
local Walls = { PHONE = { 667, 375 }, SQUARE = { 960, 640 }, COMPUTER = { 1920, 1080 } } -- a small phone, the narrowest window that Ui can make, a computer
Walls.sizes = { ["a small phone"] = Walls.PHONE, ["a narrow window"] = Walls.SQUARE, ["a computer"] = Walls.COMPUTER }

function Walls.new(d)
	local Ui, home, out = d.Ui, d.Ui.home, {}
	local walls, now = {}, nil -- walls[root] = { its SurfaceGui, pixels that are missing at the top }
	local function unit(root) return Ui.scale * (root:GetAttribute("Small") and Ui.small or 1) end -- pixels
	local function fit(root, w)
		local k = unit(root)
		w[1].CanvasSize = Vector2.new(now[1], now[2] - w[2])
		root:FindFirstChildOfClass("UIScale").Scale = k
		root.Size = UDim2.fromScale(1 / k, 1 / k)
	end
	local function screen(size)
		now = size
		Ui.measure(Vector2.new(size[1], size[2]))
		for root, w in walls do fit(root, w) end
	end
	screen(Walls.PHONE)
	local layer = Ui.layer
	function Ui.layer(name, ...)
		local root, gui = layer(name, ...)
		local wall, face = Instance.new("Part"), Instance.new("SurfaceGui")
		wall.Anchored, wall.CFrame, wall.Size, wall.Transparency, wall.Parent = true, CFrame.new(0, 3000, 0), Vector3.new(16, 9, 1), 1, workspace.GameTest
		face.Name, face.SizingMode, face.ZIndexBehavior, face.Adornee = name, Enum.SurfaceGuiSizingMode.FixedSize, Enum.ZIndexBehavior.Sibling, wall
		root.Parent = face
		gui.Parent = nil -- not destroyed: Ui.measure still knows the layer
		face.Parent = home
		walls[root] = { face, gui.ScreenInsets == Enum.ScreenInsets.CoreUISafeInsets and BAR or 0 }
		fit(root, walls[root])
		return root, face
	end

	---------------------------------------------------------------- can it be read and pressed? Everything in pixels: left, top, right, bottom
	local ALIGN = { [Enum.TextXAlignment.Left] = 0, [Enum.TextXAlignment.Center] = 0.5, [Enum.TextXAlignment.Right] = 1, [Enum.TextYAlignment.Top] = 0, [Enum.TextYAlignment.Center] = 0.5, [Enum.TextYAlignment.Bottom] = 1 }
	local function area(x) return { x.AbsolutePosition.X, x.AbsolutePosition.Y, x.AbsolutePosition.X + x.AbsoluteSize.X, x.AbsolutePosition.Y + x.AbsoluteSize.Y } end
	local function letters(x) -- only where the letters are
		local a, b = area(x), x.TextBounds
		local left, top = a[1] + (a[3] - a[1] - b.X) * ALIGN[x.TextXAlignment], a[2] + (a[4] - a[2] - b.Y) * ALIGN[x.TextYAlignment]
		return { left, top, left + b.X, top + b.Y }
	end
	local function inside(a, b, by) return a[1] >= b[1] - by and a[2] >= b[2] - by and a[3] <= b[3] + by and a[4] <= b[4] + by end
	local function touch(a, b, by) return math.min(a[3], b[3]) - math.max(a[1], b[1]) > by and math.min(a[4], b[4]) - math.max(a[2], b[2]) > by end
	local function readable(x, letter) -- is it all there, and big enough? What shrinks until it fits is measured as it stands there now
		if x.TextScaled then return x.TextBounds.Y > letter * math.min(Ui.scale, 1) - 1 end
		return x.TextSize >= letter and x.TextFits
	end
	local SOLID = { Icon = true, Lock = true, Level = true, Family = true, Done = true, Bar = true, Sign = true, Mark = true, Clock = true, Have = true } -- nothing may be written under these, and nothing under a button
	local function tidy(name, note, bad, o) -- looks at the whole window as it stands there now, and writes everything that is not good into bad
		local letter, finger = o and o.letter or 21, o and o.finger or 66
		local root = home[name .. "Screen"].Root
		local all, panel, k, texts, solids = area(root), root:FindFirstChild("Panel"), unit(root), {}, {}
		local function wrong(...) table.insert(bad, note .. ": " .. table.concat({ ... }, " ")) end
		if panel and not inside(area(panel.Back), all, 0) then wrong("the window is bigger than the screen") end
		for _, x in root:GetDescendants() do
			local text, button = x:IsA("TextLabel") and x.Text ~= "" and x.Parent.Name ~= "Key", x:IsA("TextButton") and x.Name ~= "Glass" -- Glass = the whole screen behind everything, to turn the item
			if not text and not button and not (x:IsA("GuiObject") and SOLID[x.Name]) or not Ui.seen(x) or x:FindFirstAncestorWhichIsA("ViewportFrame") then continue end
			local a, scroll = text and letters(x) or area(x), x:FindFirstAncestorWhichIsA("ScrollingFrame")
			if button and (x.AbsoluteSize.X < finger * k - 0.6 or x.AbsoluteSize.Y < finger * k - 0.6) then wrong(x.Name, "is too small for a finger:", tostring(x.AbsoluteSize / k)) end
			if scroll and not inside(a, area(scroll), 1) then continue end -- only a part of it can be seen, he has to scroll
			if not inside(a, all, 0) then wrong(text and x.Text or x.Name, "is outside of the screen") end
			if not text then table.insert(solids, { x, a, button }) continue end
			if x.Parent.Name == "Stand" then wrong("a picture is missing:", x.Text) end
			if not readable(x, letter) then wrong("too small or cut off:", x.Text) end
			if not inside(a, area(x.Parent), 3 * k) then wrong("sticks out:", x.Text, tostring(x.TextBounds / k), "in", tostring(x.Parent.AbsoluteSize / k)) end
			for _, q in texts do if touch(a, q[2], 1.5 * k) then wrong("in one place:", x.Text, "and", q[1].Text) end end
			table.insert(texts, { x, a })
		end
		for i, q in solids do
			for _, p in texts do if touch(p[2], q[2], 1.5 * k) and not p[1]:IsDescendantOf(q[1]) then wrong(q[1].Name, "in", q[1].Parent.Name, "covers", p[1].Text) end end
			for j = i + 1, #solids do if q[3] and solids[j][3] and touch(q[2], solids[j][2], 1) then wrong("two buttons in one place:", q[1].Name, solids[j][1].Name) end end
		end
		if #texts < 3 then wrong("there is nothing to read") end
	end
	out.screen, out.tidy, out.area, out.inside, out.touch = screen, tidy, area, inside, touch
	return out
end

return Walls
