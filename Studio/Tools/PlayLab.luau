--[[
	REAL OR FAKE - eyes for somebody who plays through the tools of Studio: the screen as text, how loud it is, what a picture costs. A tool, nothing of it is in the game.

	In Edit, before Play. NEVER save the place while it is in there:
		local m = Instance.new("ModuleScript"); m.Name = "PlayLab"
		m.Source = game:GetService("HttpService"):GetAsync("http://localhost:8766/Studio/Tools/PlayLab.luau", true); m.Parent = game:GetService("ReplicatedStorage")
	Then Play. Every call on the device (datamodel Client) begins with
		local P = require(game:GetService("ReplicatedStorage").PlayLab)

	return P.see("Counter")     what can be read now, from above: x,y of the middle, width x height, words. CUT = the words do not fit, OUT = outside of the screen,
	                            UNDER X = something else lies over it. Nothing: all layers. Pixels as user_mouse_input wants them: y counts from below the bar of Roblox, and on a phone
	                            x and y count from the corner of the glass (on a simulated iPhone 17 Pro that is 62 and 20 more than AbsolutePosition)
	return P.buttons()          what can be pressed: x,y and the words in it
	return P.help(10)           what the plate of the lesson says and where the hand points: x,y of the button to click. Waits up to so many seconds until the hand comes
	P.diary()   return P.diary(true)   writes down by itself, ten times a second, when the plate, the hand, the window, a message or the part of the day changes. true gives it back
	return P.state()            where I stand, the part of the day, what is saved on my player, which layers are there
	return P.near(40)           the buttons that float in the market, and what stands around me
	P.listen()   return P.loud()      the highest peak and the loudest 0.4 seconds of the groups sound, voice and music since P.listen(), in dB. Also when workspace.Quiet is on
	return P.cost(3)            pictures per second, the slowest picture, draw calls and triangles of these seconds
	return P.tour()             the same for the seven places of the table in Map.md, chapter 5. Takes about a minute. Play for half a minute first: Studio raises its graphics level slowly
	return P.scene()            how many things are there, which scripts hold the most memory, and which things lie in the memory although they are nowhere in the game (leftovers).
	                            Also on the Server. Twice with some minutes of play between them: what grows?
	P.film(from, to, 34, 20)    for pictures and videos: holds the camera there for 20 seconds, looks at to, 34 = field of view, and hides all our windows. P.film() ends it at once
	P.film(from, to, 34, 20, { from = , to = , view = , over = 6, keep = true })    the camera glides to the second place within 6 seconds. keep = our windows stay
	P.mute()                    the noises that Roblox itself makes for my character
]]
local GuiService, Players, RunService, Stats = game:GetService("GuiService"), game:GetService("Players"), game:GetService("RunService"), game:GetService("Stats")
local me = Players.LocalPlayer
local P = {}

local function screen() -- as big as the picture, without the bar of Roblox
	local bar = GuiService:GetGuiInset()
	local v = workspace.CurrentCamera.ViewportSize
	return v.X, v.Y - bar.Y, bar.Y
end
local function slip() -- the mouse tool counts from the corner of the glass, the screens only from where no hole for the camera and no round corner is
	return GuiService:GetInsetArea(Enum.ScreenInsets.DeviceSafeInsets).Min - GuiService:GetInsetArea(Enum.ScreenInsets.None).Min
end
local function shown(x) -- can it be seen? what cuts it off counts too
	if x.AbsoluteSize.X < 1 or x.AbsoluteSize.Y < 1 then return false end
	local p, s = x.AbsolutePosition, x.AbsoluteSize
	local at = p + s / 2
	local up = x
	while up and not up:IsA("LayerCollector") do
		if up:IsA("GuiObject") then
			if not up.Visible then return false end
			if up:IsA("CanvasGroup") and up.GroupTransparency > 0.9 then return false end
			if up ~= x and up.ClipsDescendants then
				local a, b = up.AbsolutePosition, up.AbsolutePosition + up.AbsoluteSize
				if at.X < a.X or at.Y < a.Y or at.X > b.X or at.Y > b.Y then return false end
			end
		end
		up = up.Parent
	end
	return up ~= nil and (not up:IsA("ScreenGui") or up.Enabled), up
end
local function over(x) -- what lies over the middle of it
	local at = x.AbsolutePosition + x.AbsoluteSize / 2
	for _, q in me.PlayerGui:GetGuiObjectsAtPosition(at.X, at.Y) do
		if q == x or q:IsAncestorOf(x) then return nil end
		if not x:IsAncestorOf(q) and q.BackgroundTransparency < 0.5 and not q:IsDescendantOf(x.Parent) and shown(q) then return q end
	end
	return nil
end
local function layers(name)
	local out = {}
	for _, g in me.PlayerGui:GetDescendants() do
		if g:IsA("LayerCollector") and not g:IsA("BillboardGui") and not g:IsA("SurfaceGui") and (not name or string.find(string.lower(g.Name), string.lower(name), 1, true)) then table.insert(out, g) end
	end
	table.sort(out, function(a, b) return (a:IsA("ScreenGui") and a.DisplayOrder or 0) < (b:IsA("ScreenGui") and b.DisplayOrder or 0) end)
	return out
end
local function clean(s) return (string.gsub(string.gsub(s, "<[^>]->", ""), "\n", " / ")) end

function P.see(name)
	local w, h, bar = screen()
	local k = slip()
	local out = { string.format("picture %d x %d, below the bar %d x %d", w, h + bar, w, h) }
	for _, g in layers(name) do
		local list = {}
		for _, x in g:GetDescendants() do
			if (x:IsA("TextLabel") or x:IsA("TextButton") or x:IsA("TextBox")) and x.Text ~= "" and x.TextTransparency < 0.9 and not x:FindFirstAncestorWhichIsA("ViewportFrame") and shown(x) then
				local p, s = x.AbsolutePosition, x.AbsoluteSize
				local note = {}
				if not x.TextFits or x.TextBounds.X > s.X + 2 or x.TextBounds.Y > s.Y + 2 then table.insert(note, "CUT") end
				if p.X < -1 or p.Y < -bar - 1 or p.X + s.X > w + 1 or p.Y + s.Y > h + 1 then table.insert(note, "OUT") end
				local q = over(x)
				if q then table.insert(note, "UNDER " .. q.Name) end
				table.insert(list, { p.Y + s.Y / 2, p.X, string.format("  %d,%d  %dx%d  %s%s", p.X + s.X / 2 + k.X, p.Y + s.Y / 2 + k.Y, s.X, s.Y, clean(x.Text), #note > 0 and "   <<< " .. table.concat(note, ", ") or "") })
			end
		end
		if #list > 0 then
			table.sort(list, function(a, b) return math.abs(a[1] - b[1]) > 6 and a[1] < b[1] or math.abs(a[1] - b[1]) <= 6 and a[2] < b[2] end)
			table.insert(out, g.Name .. (g:IsA("ScreenGui") and " (layer " .. g.DisplayOrder .. ")" or ""))
			for _, q in list do table.insert(out, q[3]) end
		end
	end
	return table.concat(out, "\n")
end

function P.buttons(name)
	local out, k = {}, slip()
	for _, g in layers(name) do
		for _, x in g:GetDescendants() do
			if x:IsA("GuiButton") and x.Active and x.Interactable and shown(x) then
				local words = {}
				for _, t in x:GetDescendants() do if t:IsA("TextLabel") and t.Text ~= "" and shown(t) then table.insert(words, clean(t.Text)) end end
				local p, s = x.AbsolutePosition, x.AbsoluteSize
				local q = over(x)
				table.insert(out, string.format("%d,%d  %dx%d  %s / %s  %s%s", p.X + s.X / 2 + k.X, p.Y + s.Y / 2 + k.Y, s.X, s.Y, g.Name, x.Name == "Tap" and x.Parent.Name or x.Name, table.concat(words, " | "), q and "   <<< UNDER " .. q.Name or ""))
			end
		end
	end
	return table.concat(out, "\n")
end

function P.help(seconds)
	local gui, till = me.PlayerGui, os.clock() + (seconds or 0)
	local function find(layer, name)
		local x = gui:FindFirstChild(layer)
		x = x and x:FindFirstChild(name, true)
		return x and shown(x) and x or nil
	end
	while not find("Arrow", "Hand") and os.clock() < till do task.wait(0.1) end
	local out, k = {}, slip()
	local plate, hand, ring = find("Coach", "Hint"), find("Arrow", "Hand"), find("Arrow", "Ring")
	if plate then
		local words, tab = plate:FindFirstChild("Words"), plate:FindFirstChild("Tab")
		local n = tab and tab.Visible and tab:FindFirstChildWhichIsA("TextLabel", true)
		local p, s = plate.AbsolutePosition, plate.AbsoluteSize
		table.insert(out, string.format("plate %d,%d  %dx%d  [%s] %s%s", p.X + s.X / 2 + k.X, p.Y + s.Y / 2 + k.Y, s.X, s.Y, n and n.Text or "", words and clean(words.Text) or "?", words and not words.TextFits and "   <<< CUT" or ""))
	else table.insert(out, "no plate") end
	if ring then
		local p, s = ring.AbsolutePosition, ring.AbsoluteSize
		table.insert(out, string.format("hand at %d,%d  %dx%d", p.X + s.X / 2 + k.X, p.Y + s.Y / 2 + k.Y, s.X, s.Y))
		for _, g in layers() do -- which buttons lie in the ring
			for _, x in g:GetDescendants() do
				if x:IsA("GuiButton") and x.Active and shown(x) then
					local m = x.AbsolutePosition + x.AbsoluteSize / 2
					if m.X > p.X and m.Y > p.Y and m.X < p.X + s.X and m.Y < p.Y + s.Y then
						local words = {}
						for _, t in x:GetDescendants() do if t:IsA("TextLabel") and t.Text ~= "" and shown(t) then table.insert(words, clean(t.Text)) end end
						table.insert(out, string.format("  click %d,%d  %s / %s  %s", m.X + k.X, m.Y + k.Y, g.Name, x.Name == "Tap" and x.Parent.Name or x.Name, table.concat(words, " | ")))
					end
				end
			end
		end
	elseif hand then
		local p, s = hand.AbsolutePosition, hand.AbsoluteSize
		table.insert(out, string.format("the hand slides, now at %d,%d", p.X + s.X / 2 + k.X, p.Y + s.Y / 2 + k.Y))
	else table.insert(out, "no hand") end
	local arrow = workspace:FindFirstChild("GameArrow")
	local a = arrow and arrow:FindFirstChild("Arrow")
	if a then local p = a:GetPivot().Position; table.insert(out, string.format("the big arrow in the market is at %d, %d, %d", p.X, p.Y, p.Z)) end
	return table.concat(out, "\n")
end

local pages
function P.diary(give)
	if give then local out = pages and table.concat(pages, "\n") or "no diary"; pages = nil return out end
	local mine, t0, was, news = {}, os.clock(), "", {}
	pages = mine
	local gui = me.PlayerGui
	local function find(layer, name)
		local x = gui:FindFirstChild(layer)
		x = x and x:FindFirstChild(name, true)
		return x and shown(x) and x or nil
	end
	local function words(x)
		local out = {}
		for _, t in x:GetDescendants() do if t:IsA("TextLabel") and t.Text ~= "" and shown(t) then table.insert(out, clean(t.Text)) end end
		return table.concat(out, " ")
	end
	task.spawn(function()
		while pages == mine do
			local window, plate, ring = "", find("Coach", "Hint"), find("Arrow", "Ring")
			for _, g in gui:GetChildren() do if g:IsA("ScreenGui") and g.Enabled and string.match(g.Name, "Screen$") then window = string.gsub(g.Name, "Screen$", "") end end
			local on = ring and "hand" or find("Arrow", "Hand") and "hand slides" or ""
			if ring then
				local p, s = ring.AbsolutePosition, ring.AbsoluteSize
				for _, g in layers() do
					for _, x in g:GetDescendants() do
						if x:IsA("GuiButton") and x.Active and shown(x) then
							local m = x.AbsolutePosition + x.AbsoluteSize / 2
							if m.X > p.X and m.Y > p.Y and m.X < p.X + s.X and m.Y < p.Y + s.Y then on = "hand on " .. words(x) end
						end
					end
				end
			end
			local now = string.format("%-8s %-8s %-46s %s", tostring(workspace:GetAttribute("Phase")), window, plate and words(plate) or "", on)
			if now ~= was then was = now; table.insert(mine, string.format("%6.1f  %s", os.clock() - t0, now)) end
			local toasts = gui:FindFirstChild("Toasts")
			for _, t in toasts and toasts:GetDescendants() or {} do
				if t:IsA("TextLabel") and t.Text ~= "" and shown(t) and news[t] ~= t.Text then news[t] = t.Text; table.insert(mine, string.format("%6.1f    message: %s", os.clock() - t0, clean(t.Text))) end
			end
			task.wait(0.1)
		end
	end)
	return "I write down what happens"
end

function P.state()
	local out = {}
	local c = me.Character
	local at = c and c:GetPivot().Position
	table.insert(out, at and string.format("I stand at %d, %d, %d", at.X, at.Y, at.Z) or "no character")
	local ends = workspace:GetAttribute("PhaseEnds")
	table.insert(out, string.format("day %s, %s, %s seconds left", tostring(workspace:GetAttribute("Day")), tostring(workspace:GetAttribute("Phase")), ends and math.floor(ends - workspace:GetServerTimeNow()) or "?"))
	local list = {}
	for k, v in me:GetAttributes() do table.insert(list, k .. " = " .. tostring(v)) end
	table.sort(list)
	table.insert(out, "me: " .. table.concat(list, ", "))
	local names = {}
	for _, g in layers() do if g:IsA("ScreenGui") and g.Enabled then table.insert(names, g.Name) end end
	table.insert(out, "layers: " .. table.concat(names, ", "))
	local cam = workspace.CurrentCamera
	table.insert(out, string.format("camera %s at %d, %d, %d", cam.CameraType.Name, cam.CFrame.X, cam.CFrame.Y, cam.CFrame.Z))
	return table.concat(out, "\n")
end

function P.near(far)
	far = far or 40
	local at = me.Character and me.Character:GetPivot().Position
	if not at then return "no character" end
	local out = {}
	local prompts = workspace:FindFirstChild("GamePrompts")
	for _, x in prompts and prompts:GetChildren() or {} do
		local q = x:FindFirstChildWhichIsA("ProximityPrompt")
		local d = (x.Position - at).Magnitude
		if q and q.Enabled and d < far then table.insert(out, { d, string.format("%.0f studs  button %s (works within %d)  at %.0f, %.0f, %.0f", d, x.Name, q.MaxActivationDistance, x.Position.X, x.Position.Y, x.Position.Z) }) end
	end
	table.sort(out, function(a, b) return a[1] < b[1] end)
	for i, q in out do out[i] = q[2] end
	return #out > 0 and table.concat(out, "\n") or "no button within " .. far .. " studs"
end

---------------------------------------------------------------- how loud
local ears, link = {}, nil
local GROUPS = { "sound", "voice", "music" }
function P.listen()
	if link then link:Disconnect() end
	for _, q in ears do q.ear:Destroy() end
	table.clear(ears)
	local home = me.PlayerScripts:FindFirstChild("GameSounds")
	if not home then return "no GameSounds" end
	for _, name in GROUPS do
		local from = home:FindFirstChild(name)
		if from then
			local a = Instance.new("AudioAnalyzer")
			a.SpectrumEnabled, a.Name, a.Parent = false, "Ear " .. name, home
			local w = Instance.new("Wire")
			w.SourceInstance, w.TargetInstance, w.Parent = from, a, a
			ears[name] = { ear = a, peak = 0, loud = 0, window = {}, sum = 0 }
		end
	end
	link = RunService.Heartbeat:Connect(function(dt)
		for _, q in ears do
			q.peak = math.max(q.peak, q.ear.PeakLevel)
			local e = q.ear.RmsLevel ^ 2 * dt
			table.insert(q.window, { dt, e }); q.sum += e
			local long = 0
			for _, x in q.window do long += x[1] end
			while long > 0.4 and #q.window > 1 do long -= q.window[1][1]; q.sum -= q.window[1][2]; table.remove(q.window, 1) end
			q.loud = math.max(q.loud, math.max(q.sum, 0) / 0.4)
		end
	end)
	return "listening"
end
local function db(x, k) return x > 1e-7 and string.format("%.1f dB", k * math.log10(x)) or "silent" end
function P.loud(again)
	local out = {}
	for _, name in GROUPS do
		local q = ears[name]
		if q then
			table.insert(out, string.format("%s: peak %s, loudest 0.4 seconds %s", name, db(q.peak, 20), db(q.loud, 10)))
			if again then q.peak, q.loud = 0, 0 end
		end
	end
	return table.concat(out, "\n")
end

---------------------------------------------------------------- what a picture costs
function P.cost(seconds)
	local t0, n, worst, calls, tris, shadow = os.clock(), 0, 0, 0, 0, 0
	while os.clock() - t0 < (seconds or 3) do
		worst = math.max(worst, RunService.PreRender:Wait())
		n += 1
		calls = math.max(calls, Stats.SceneDrawcallCount + Stats.ShadowsDrawcallCount)
		tris = math.max(tris, Stats.SceneTriangleCount + Stats.ShadowsTriangleCount)
		shadow = math.max(shadow, Stats.ShadowsTriangleCount)
	end
	return string.format("%.0f pictures a second, the slowest took %.0f ms. At most %d draw calls and %d triangles (%d of them for shadows), %d calls for 2D, %d triangles for 3D pictures in windows. %d MB",
		n / (os.clock() - t0), worst * 1000, calls, tris, shadow, Stats.UI2DDrawcallCount, Stats.UI3DTriangleCount, Stats:GetTotalMemoryUsageMb())
end

-- where I look from, where to. My character comes along, because the market streams in around it
local PLACES = {
	{ "Spawn", Vector3.new(0, 9, 146), Vector3.new(0, 6, 100) },
	{ "On the stage, looking back", Vector3.new(0, 17, -122), Vector3.new(0, 8, -60) },
	{ "Top corner of the map", Vector3.new(-105, 62, 150), Vector3.new(0, 0, -10) },
	{ "Shop street", Vector3.new(66, 9, 70), Vector3.new(74, 7, 0) },
	{ "Bid stand 5", Vector3.new(8.5, 9, -64), Vector3.new(4, 11, -112) },
	{ "At the stalls", Vector3.new(0, 9, 62), Vector3.new(30, 5, 0) },
	{ "Inside a shop", Vector3.new(97, 8, -80), Vector3.new(60, 6, -40) },
}
function P.tour(only)
	local cam, body = workspace.CurrentCamera, me.Character and me.Character:FindFirstChild("HumanoidRootPart")
	local was, home = cam.CameraType, body and body.CFrame
	local out = { "place | draw calls | triangles | of them shadows | pictures a second | slowest picture in ms | far copies shown | goods left out" }
	for i, place in PLACES do
		if only and only ~= i then continue end
		if body then body.Anchored = true; body.CFrame = CFrame.new(place[2].X, 3.5, place[2].Z) end
		cam.CameraType = Enum.CameraType.Scriptable
		local t0 = os.clock()
		while os.clock() - t0 < 5 do cam.CFrame = CFrame.lookAt(place[2], place[3]); RunService.PreRender:Wait() end
		local n, worst, calls, tris, shadow = 0, 0, 0, 0, 0
		t0 = os.clock()
		while os.clock() - t0 < 2 do
			cam.CFrame = CFrame.lookAt(place[2], place[3])
			worst = math.max(worst, RunService.PreRender:Wait())
			n += 1
			calls = math.max(calls, Stats.SceneDrawcallCount + Stats.ShadowsDrawcallCount)
			tris = math.max(tris, Stats.SceneTriangleCount + Stats.ShadowsTriangleCount)
			shadow = math.max(shadow, Stats.ShadowsTriangleCount)
		end
		local far, away = 0, 0
		for _, x in workspace:GetDescendants() do if x.Name == "Far" and x:IsA("BasePart") and x:GetAttribute("Away") then if x.Transparency < 1 then far += 1 else away += 1 end end end
		table.insert(out, string.format("%s | %d | %d | %d | %.0f | %.0f | %d | %d", place[1], calls, tris, shadow, n / (os.clock() - t0), worst * 1000, far, away))
	end
	if body then body.CFrame = home; body.Anchored = false end
	cam.CameraType = was
	return table.concat(out, "\n")
end

---------------------------------------------------------------- what lies in the memory
function P.scene()
	local Look = game:GetService("SceneAnalysisService") :: any
	local out = { string.format("%d MB in all", Stats:GetTotalMemoryUsageMb()) }
	local function ask(what) -- waits
		local ok, r = pcall(function() return Look[what](Look) end)
		if not ok or type(r) ~= "table" then table.insert(out, what .. ": " .. tostring(r)) return { Size = 0, Children = {} } end
		return r
	end
	local function big(list, most) -- the biggest ones first
		local rows = table.clone(list or {})
		table.sort(rows, function(a, b) return a.Size > b.Size end)
		return table.move(rows, 1, math.min(#rows, most), 1, {})
	end
	local function names(list, most, unit)
		local words = {}
		for _, q in big(list, most) do table.insert(words, string.format("%s %d", q.Name, q.Size // (unit or 1))) end
		return table.concat(words, ", ")
	end
	local things = ask("GetInstanceCompositionAsync")
	table.insert(out, string.format("%d things", things.Size))
	for _, q in big(things.Children, 8) do table.insert(out, string.format("  %s %d: %s", q.Name, q.Size, names(q.Children, 5))) end
	local heap, leaves = ask("GetScriptMemoryAsync"), {}
	local function walk(q) if q.Children then for _, x in q.Children do walk(x) end else table.insert(leaves, q) end end
	walk(heap)
	table.insert(out, string.format("scripts hold %d KB: %s", heap.Size // 1024, names(leaves, 14, 1024)))
	local lost = ask("GetUnparentedInstancesAsync")
	table.insert(out, string.format("%d things are nowhere in the game", lost.Size))
	for _, q in big(lost.Children, 14) do table.insert(out, string.format("  %s %d: %s", q.Name, q.Size, names(q.Children, 5))) end
	return table.concat(out, "\n")
end

local film -- ends the shot that runs now
function P.film(from, to, view, seconds, o)
	if film then film() end
	if not from then return "the camera is free again" end
	o, view, seconds = o or {}, view or 40, seconds or 20
	local cam, hidden, t0 = workspace.CurrentCamera, {}, os.clock()
	local kind, was = cam.CameraType, cam.FieldOfView
	for _, g in o.keep and {} or me.PlayerGui:GetDescendants() do if g:IsA("LayerCollector") and g.Enabled then table.insert(hidden, g); g.Enabled = false end end
	RunService:BindToRenderStep("PlayLabFilm", Enum.RenderPriority.Last.Value, function()
		local k = math.clamp((os.clock() - t0) / (o.over or seconds), 0, 1)
		k = k * k * (3 - 2 * k)
		cam.CameraType, cam.FieldOfView = Enum.CameraType.Scriptable, view + ((o.view or view) - view) * k
		cam.CFrame = CFrame.lookAt(from:Lerp(o.from or from, k), to:Lerp(o.to or to, k))
	end)
	local function done()
		if film == nil then return end
		film = nil
		RunService:UnbindFromRenderStep("PlayLabFilm")
		cam.CameraType, cam.FieldOfView = kind, was
		for _, g in hidden do g.Enabled = true end
	end
	film = done
	task.delay(seconds, function() if film == done then done() end end)
	return string.format("filming for %d s, %d windows hidden", seconds, #hidden)
end

function P.mute()
	local n = 0
	for _, x in me.Character and me.Character:GetDescendants() or {} do if x:IsA("Sound") then x.Volume = 0; n += 1 end end
	return n .. " noises of my character are off"
end

return P
