--[[
	REAL OR FAKE - hold a collectible in front of your eyes: drag to turn, pinch or wheel to come closer. The heart of the game.

	local look = Inspector.open({
		model = model,                 a full item (from PlayerGui.Looks). A copy of it is used, the original stays where it is
		at = CFrame,                   where the middle of the item floats. Its -Z looks to the camera. nothing = a photo box of our own, far away from the market
		up = 0.3,                      how far the camera looks down, as part of its distance
		free = function() return x0, y0, x1, y1 end       the part of the screen that no panel covers, 0..1. All of the item stays in there, however it is turned
		glass = GuiObject,             catches the finger, the mouse and the wheel. Has to lie under the buttons
		fill = 0.8,                    how much of the free part the item fills
		deep = 8,                      no further back than so many studs, because then comes a wall. The picture gets wider instead, so the item stays as big. nothing = there is room
	})
	Inspector.fit(size, pitch, x0, y0, x1, y1, aspect, fill, deep)      how far away the camera has to stand for that -> distance, where the middle of the item is seen then, and how wide the picture is (Look:step)
	look:spot(point, normal, zoom)     turns this place of the item to the player and comes closer. point, normal = in the space of the item (Shared/Spots)
	look:home(round)                   the whole item again. round = true: and then slowly once around, so he sees every side of it. It stops as soon as he takes it into his own hands
	look:turn(yaw, pitch, zoom)        degrees
	look:sign(key, point, normal, { grid = { "..#..", ... }, color, size, lift, glow = true })      a mark or a ring that sits on the item, lift = so many studs in front of it.
	                                   nil instead of the table: away with it
	look:dark(bool)                    violet darkness for the UV lamp
	look:shake()    look:swap(model)   look:close()
	look.model                         the copy in the world, look.moved = when the player has turned it himself for the last time (os.clock), false = never (lesson, hints)
	Inspector.now                      the open look or nil. Inspector.me: only for tests, the player whose device this is
	Inspector.ready(model, seconds)    waits until every part of this model has arrived and its shapes are loaded. false: not all of them came in time (10 seconds)
]]
local ContentProvider = game:GetService("ContentProvider")
local Lighting = game:GetService("Lighting")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local StarterPlayer = game:GetService("StarterPlayer")
local UserInputService = game:GetService("UserInputService")
local Ui = require(script.Parent.Ui)
local Inspector = { now = nil, me = nil }
local Look = {}
Look.__index = Look
Inspector.Look = Look -- a test looks into it
local FOV, NEAREST, SMOOTH = 40, 3.6, 13 -- degrees, biggest zoom, how fast everything follows
local FILL = 0.92
local ROUND = 6 -- seconds: once around
local NEAR, AWAY = 14, 16 -- studs from the camera: nobody can see him, he can be seen again. Two numbers, so that nobody flickers who stands at the edge
Inspector.FOV = FOV -- as long as there is room behind him (deep)
local PLACE = "LookingAt" -- folder in workspace
local BOX = CFrame.new(0, 900, 0) -- the photo box stands high above the market
local SUN, MOON = 2.4, 1 -- Lighting.Brightness by day and during the auction (Builder/Light)
local rad, clamp = math.rad, math.clamp

local function lantern(parent, place) -- its light comes in the evening, as strong as the sun is gone: in the violet night nobody could judge a color. From above, because from the front it would glare
	local p = Ui.make("Part", parent, { Name = "Lantern", Anchored = true, CanCollide = false, CanQuery = false, CanTouch = false, CastShadow = false, Transparency = 1, Size = Vector3.one, CFrame = place })
	return Ui.make("PointLight", p, { Range = 40, Brightness = 0, Color = Color3.fromRGB(255, 244, 214), Shadows = false })
end

---------------------------------------------------------------- the photo box: a calm studded corner for everything that is not at the counter
local function box(parent, color)
	local base = Ui.color(color or "royal")
	local function part(size, c, variant)
		return Ui.make("Part", parent, { Anchored = true, CanCollide = false, CanQuery = false, CanTouch = false, CastShadow = false, Size = size, Color = c, Material = Enum.Material.Plastic, MaterialVariant = variant or "StudPlain" })
	end
	local floor = part(Vector3.new(90, 1, 60), base, "StudPlainBig")
	local back = part(Vector3.new(90, 60, 1), Ui.shade(base, 0.1), "StudPlainBig")
	local top, low = part(Vector3.one, Ui.color("gold")), part(Vector3.one, Ui.shade(base, 0.35))
	local lamp = Ui.make("PointLight", top, { Range = 26, Brightness = 0.7, Color = Color3.fromRGB(255, 240, 220) })
	lamp.Shadows = false
	return function(size) -- the stand grows with the item
		local w = math.max(math.ceil(Vector2.new(size.X, size.Z).Magnitude * 0.62) * 1, 2) * 1.0 + 1
		local y = -size.Y / 2 - 0.2
		top.Size, top.CFrame = Vector3.new(w, 0.8, w), BOX * CFrame.new(0, y - 0.4, 0)
		low.Size, low.CFrame = Vector3.new(w + 2, 0.8, w + 2), BOX * CFrame.new(0, y - 1.2, 0)
		floor.CFrame = BOX * CFrame.new(0, y - 2.1, 10)
		back.CFrame = BOX * CFrame.new(0, 0, 13)
	end
end

---------------------------------------------------------------- how far away
--[[
	The item spins around its middle, so its corners run along the two rims of a round tin. The camera has to be so far away that both rims stay inside of the free part.
	Things in front look bigger and the free part is not in the middle of the screen, so every border is counted on its own: a slope as seen from the camera (0 = straight ahead).
	A point x to the right, y up and z in front of the middle is seen at the slope (x + u * D) / (D - z). u, v = the slope of the middle of the item, D = the distance.
	The furthest point of a rim comes from sqrt(a * a + b * b), nothing has to be tried out.
]]
function Inspector.fit(size, pitch, x0, y0, x1, y1, aspect, fill, deep)
	local t, s, c = math.tan(rad(FOV / 2)), math.sin(pitch), math.cos(pitch)
	local r, h = Vector2.new(size.X, size.Z).Magnitude / 2, size.Y / 2
	local function side(a) return r * math.sqrt(1 + (a * c) ^ 2) + h * math.abs(a * s) end
	local function top(b) return h * math.abs(c - b * s) + r * math.abs(s + b * c) end
	local D, u, v
	for _ = 1, deep and 8 or 1 do
		u, v = (x0 + x1 - 1) * t * aspect, (1 - y0 - y1) * t -- the middle of the free part
		local w, q = (x1 - x0) * t * aspect * (fill or FILL), (y1 - y0) * t * (fill or FILL) -- half of it
		local right, left, up, down = side(u + w), side(u - w), top(v + q), top(v - q) -- so much room it needs on every side
		D = math.max((right + left) / (2 * w), (up + down) / (2 * q))
		u, v = u + (left - right) / (2 * D), v + (down - up) / (2 * D)
		if not deep or D <= deep * 1.002 then break end
		t *= D / deep -- a wall is behind him: a wider picture instead. After some rounds it is right
	end
	return D, u, v, t
end

---------------------------------------------------------------- one look
local function put(self, model) -- a fresh copy of the model into the world
	if self.model then self.model:Destroy() end
	local m = model:Clone()
	for _, p in m:GetDescendants() do if p:IsA("BasePart") then p.CanCollide, p.CanQuery, p.CanTouch, p.Anchored = false, false, false, true end end
	m.Parent = self.folder
	if not m:HasTag("Item") then m:AddTag("Item") end
	local cf, size = m:GetBoundingBox()
	self.model, self.radius, self.size = m, size.Magnitude / 2, size
	if self.stand then self.stand(size) end
	self.middle = m:GetPivot():ToObjectSpace(CFrame.new(cf.Position) * m:GetPivot().Rotation) -- the middle of the item, seen from its pivot
end

function Inspector.ready(model, seconds) -- a rivet that is still on its way looks exactly like a fake
	local till = os.clock() + (seconds or 10)
	local all = not RunService:IsRunning() -- previews in Studio have no server
	while not all and model.Parent and os.clock() < till do
		local want, n = model:GetAttribute("Parts"), 0
		if want then for _, p in model:GetDescendants() do if p:IsA("BasePart") then n += 1 end end end
		all = want ~= nil and n >= want
		if not all then task.wait(0.1) end
	end
	if not all or not model.Parent then return false end
	local loaded = false
	task.spawn(function() pcall(ContentProvider.PreloadAsync, ContentProvider, { model }); loaded = true end)
	while not loaded and os.clock() < till do task.wait() end
	return model.Parent ~= nil
end

local function names(on) -- the names over the heads of the others. They are drawn over everything: the friend at the counter is not to be seen, but his name would lie on the item
	local me = Inspector.me or Players.LocalPlayer
	if me then me.NameDisplayDistance = on and StarterPlayer.NameDisplayDistance or 0 end
end

function Inspector.open(o)
	if Inspector.now then Inspector.now:close() end
	names(false)
	local folder = Ui.make("Folder", workspace, { Name = PLACE })
	local self = setmetatable({ o = o, folder = folder, signs = {}, cons = {}, moved = false, hidden = {} }, Look) -- hidden = [body] = { [part] = true }
	if not o.at then self.stand = box(folder, o.color) end
	put(self, o.model)
	self.at = o.at or BOX * CFrame.Angles(0, 0, 0)
	local e = math.atan(o.up or 0.26)
	self.eye = (self.at.LookVector * math.cos(e) + Vector3.yAxis * math.sin(e)).Unit -- from the item to the camera
	self.evening = lantern(folder, self.at * CFrame.new(-9, 12, -9))
	self.rest = -e * 0.45 -- standing straight would show too much of its head
	local yaw = rad(-(o.model:GetAttribute("Yaw") or 0) * 0.6)
	self.start = yaw
	self.is = { yaw = yaw - 1.2, pitch = self.rest, zoom = 0.7, focus = Vector3.zero } -- now
	self.to = { yaw = yaw, pitch = self.rest, zoom = 1, focus = Vector3.zero } -- wanted. focus = point of the item (from its middle) in the centre of the picture
	self.spin = Vector2.zero
	-- the camera, and everything that has to be back afterwards
	local cam = workspace.CurrentCamera
	self.before = { cam.CameraType, cam.CFrame, cam.FieldOfView }
	cam.CameraType = Enum.CameraType.Scriptable
	self.tint = Ui.make("ColorCorrectionEffect", Lighting, { Name = "LookTint" })
	self:hands(o.glass)
	self.cons[#self.cons + 1] = RunService.PreRender:Connect(function(dt) self:step(dt) end)
	Inspector.now = self
	return self
end

function Look:close()
	if self.closed then return end
	self.closed = true
	if Inspector.now == self then Inspector.now = nil end
	for _, c in self.cons do c:Disconnect() end
	if self.pad then self.pad:Destroy() end
	self.folder:Destroy()
	self.tint:Destroy()
	for body in table.clone(self.hidden) do self:show(body) end
	names(true)
	local cam = workspace.CurrentCamera
	cam.CameraType = self.before[1] == Enum.CameraType.Scriptable and Enum.CameraType.Custom or self.before[1]
	cam.FieldOfView = 70
	cam.CFrame = self.before[2]
end

-- people who stand between the camera and the item would hide it. Whoever goes away again can be seen again
function Look:hide(from, people)
	for _, player in people or Players:GetPlayers() do
		local body = player.Character
		local root = body and body.PrimaryPart
		if not root then continue end
		local far = (root.Position - from).Magnitude
		if far < NEAR then
			local parts = self.hidden[body] or {}
			self.hidden[body] = parts
			for _, p in body:GetDescendants() do
				if p:IsA("BasePart") or p:IsA("Decal") then p.LocalTransparencyModifier = 1; parts[p] = true end
			end
		elseif far > AWAY then self:show(body) end
	end
end
function Look:show(body)
	for p in self.hidden[body] or {} do p.LocalTransparencyModifier = 0 end
	self.hidden[body] = nil
end

function Look:rotation(yaw, pitch) -- of the item, in the world
	return CFrame.lookAt(Vector3.zero, self.eye) * CFrame.Angles(pitch, 0, 0) * CFrame.Angles(0, yaw, 0)
end

function Look:step(dt)
	if self.closed then return end
	local is, to = self.is, self.to
	if not self.held and self.spin.Magnitude > 0.02 then -- keeps rolling a little after the finger is gone
		to.yaw += self.spin.X * dt
		to.pitch = clamp(to.pitch + self.spin.Y * dt, -1.55, 1.55)
		self.spin *= math.exp(-dt * 5)
	end
	if self.stick and self.stick.Magnitude > 0.12 then
		to.yaw += self.stick.X * dt * 2.6
		to.pitch = clamp(to.pitch + self.stick.Y * dt * 2, -1.55, 1.55)
		self.moved = os.clock()
	end
	if self.closer then to.zoom = clamp(to.zoom * (1 + self.closer * dt * 1.6), 1, NEAREST) end
	if self.held or self.closer or self.stick and self.stick.Magnitude > 0.12 then self.round = nil end -- he has it in his own hands now
	if self.round then -- so much is left of the way around
		local a = math.min(2 * math.pi / ROUND * dt, self.round)
		to.yaw += a
		self.round = self.round > a and self.round - a or nil
	end
	if to.zoom <= 1.02 then to.focus = Vector3.zero end
	local k = 1 - math.exp(-dt * SMOOTH)
	is.yaw += (to.yaw - is.yaw) * k
	is.pitch += (to.pitch - is.pitch) * k
	is.zoom += (to.zoom - is.zoom) * k
	is.focus += (to.focus - is.focus) * k

	local cam = workspace.CurrentCamera
	if cam.CameraType ~= Enum.CameraType.Scriptable then cam.CameraType = Enum.CameraType.Scriptable end
	local view = cam.ViewportSize
	local goal = self.o.free and { self.o.free() } or { 0, 0, 1, 1 }
	self.free = self.free or goal
	for i, a in self.free do self.free[i] = a + (goal[i] - a) * k end -- when a button comes, the item moves aside, it does not jump
	local x0, y0, x1, y1 = table.unpack(self.free)
	-- how far away: the whole item fits into the free part of the screen
	local aspect, deep = view.X / view.Y, self.o.deep
	local D, u, v, t = Inspector.fit(self.size, is.pitch, x0, y0, x1, y1, aspect, self.o.fill, deep)
	local near = clamp((is.zoom - 1) / 0.6, 0, 1)
	if near > 0 then -- he looks at one place of it: that one belongs into the middle, seen from the distance that Tools/MakeSpots has made the zoom numbers for
		local flat, wide = Vector2.new(self.size.X, self.size.Z).Magnitude / 2, math.tan(rad(FOV / 2))
		local far = math.max(self.size.Y / 2 / (y1 - y0), flat * 0.92 / (x1 - x0) / aspect) / (wide * 0.92) + flat * 0.4
		if deep and far > deep then wide *= far / deep; far = deep end
		D += (far - D) * near
		t += (wide - t) * near
		u += ((x0 + x1 - 1) * wide * aspect - u) * near
		v += ((1 - y0 - y1) * wide - v) * near
	end
	cam.FieldOfView = clamp(math.deg(math.atan(t / is.zoom)) * 2, 5, 90)

	self.evening.Brightness = clamp((SUN - Lighting.Brightness) / (SUN - MOON), 0, 1)

	local rot = self:rotation(is.yaw, is.pitch)
	local middle = self.at.Position
	local shake = self.shaking and self.shaking > os.clock() and math.sin(os.clock() * 70) * 0.05 * self.radius or 0
	local cf = rot + middle
	self.model:PivotTo((cf + cam.CFrame.RightVector * shake) * self.middle:Inverse())
	local focus = rot * is.focus
	focus -= self.eye * focus:Dot(self.eye)
	local look = CFrame.lookAt(middle + focus + self.eye * D, middle + focus)
	local place = look * CFrame.new(-u * D / is.zoom, -v * D / is.zoom, 0)
	if self.arrive == nil then self.arrive = 0; self.from = self.before[2] end
	if self.arrive < 1 then -- the camera glides over from where it was
		self.arrive = math.min(self.arrive + dt / 0.35, 1)
		local a = 1 - (1 - self.arrive) ^ 3
		if not self.o.at then a = 1 end
		place = self.from:Lerp(place, a)
	end
	cam.CFrame = place
	cam.Focus = CFrame.new(middle)
	if self.o.at then self:hide(place.Position) end
	for _, s in self.signs do
		local n = rot * s.normal
		s.part.CFrame = CFrame.lookAt(cf * s.point + n * s.lift, cf * s.point + n * (s.lift + 1), math.abs(n.Y) > 0.95 and rot.UpVector or Vector3.yAxis)
		s.gui.Enabled = n:Dot(self.eye) > 0.05
	end
end

---------------------------------------------------------------- hands
function Look:hands(glass)
	local cons = self.cons
	local fingers, count, gap = {}, 0, nil
	local function size() local v = workspace.CurrentCamera.ViewportSize; return math.min(v.X, v.Y) * 0.7 end
	local function mid() local p, n = Vector2.zero, 0; for _, q in fingers do p += q; n += 1 end return p / math.max(n, 1) end
	local function spread() local a, b; for _, q in fingers do if not a then a = q else b = q end end return a and b and (a - b).Magnitude end
	local function closer(factor, at) -- comes closer to the place under the finger or the mouse
		local cam, view = workspace.CurrentCamera, workspace.CurrentCamera.ViewportSize
		local old = self.to.zoom
		local new = clamp(old * factor, 1, NEAREST)
		self.to.zoom, self.round = new, nil
		if at and new > old then
			local ray = cam:ViewportPointToRay(clamp(at.X, 0, view.X), clamp(at.Y, 0, view.Y))
			local d = (self.at.Position - ray.Origin):Dot(self.eye) / ray.Direction:Dot(self.eye)
			local p = ray.Origin + ray.Direction * d - self.at.Position
			local q = self:rotation(self.is.yaw, self.is.pitch):Inverse() * p
			if q.Magnitude > self.radius then q = q.Unit * self.radius end
			self.to.focus += (q - self.to.focus) * (1 - old / new)
		end
		self.moved = os.clock()
	end
	if glass then
		cons[#cons + 1] = glass.InputBegan:Connect(function(i)
			if i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch then
				local key = i.UserInputType == Enum.UserInputType.Touch and i or "mouse"
				if not fingers[key] then count += 1 end -- a finger that slides off the glass and back again is no second one
				fingers[key] = Vector2.new(i.Position.X, i.Position.Y)
				self.held, self.spin, gap = true, Vector2.zero, spread()
			end
		end)
	end
	local last = os.clock()
	cons[#cons + 1] = UserInputService.InputChanged:Connect(function(i)
		if i.UserInputType == Enum.UserInputType.MouseWheel then
			if glass and not Ui.seen(glass) then return end
			local p = UserInputService:GetMouseLocation()
			local over = glass and (function() local a, b = glass.AbsolutePosition, glass.AbsoluteSize; return i.Position.X >= a.X and i.Position.X <= a.X + b.X end)()
			if over then closer(i.Position.Z > 0 and 1.25 or 0.8, p) end
			return
		end
		local key = i.UserInputType == Enum.UserInputType.MouseMovement and "mouse" or i
		local was = fingers[key]
		if not was then return end
		local p = Vector2.new(i.Position.X, i.Position.Y)
		fingers[key] = p
		if count >= 2 then
			local s = spread()
			if s and gap and gap > 5 then closer(s / gap, nil) end
			gap = s
			return
		end
		local d = p - was
		local k = math.pi / size() / math.max(self.to.zoom * 0.6, 1)
		self.to.yaw += d.X * k
		self.to.pitch = clamp(self.to.pitch - d.Y * k, -1.55, 1.55)
		local now = os.clock()
		if d.Magnitude > 2 then self.moved = now end
		local dt = math.max(now - last, 1 / 120)
		last = now
		self.spin = self.spin:Lerp(Vector2.new(d.X, -d.Y) * k / dt, 0.4)
		if self.spin.Magnitude > 9 then self.spin = self.spin.Unit * 9 end
	end)
	cons[#cons + 1] = UserInputService.InputEnded:Connect(function(i)
		local key = i.UserInputType == Enum.UserInputType.MouseButton1 and "mouse" or i
		if fingers[key] then
			fingers[key] = nil
			count -= 1
			gap = nil
			if count <= 0 then
				count, self.held = 0, false
				if os.clock() - last > 0.09 then self.spin = Vector2.zero end -- held still before letting go
			end
		end
	end)
	-- controller: the right stick turns, the triggers come closer
	local pad = Ui.make("InputContext", nil, { Name = "Inspect", Priority = 3000, Sink = true })
	local function action(name, kind, code, fn)
		local a = Ui.make("InputAction", pad, { Name = name, Type = kind })
		Ui.make("InputBinding", a, { KeyCode = code })
		a.StateChanged:Connect(fn)
	end
	action("Turn", Enum.InputActionType.Direction2D, Enum.KeyCode.Thumbstick2, function(v) self.stick = v end)
	action("Closer", Enum.InputActionType.Bool, Enum.KeyCode.ButtonR2, function(is) self.closer = is and 1 or nil end)
	action("Away", Enum.InputActionType.Bool, Enum.KeyCode.ButtonL2, function(is) self.closer = is and -1 or nil end)
	pad.Parent = ReplicatedStorage
	self.pad = pad
end

---------------------------------------------------------------- what the screens use
function Look:turn(yaw, pitch, zoom)
	self.spin, self.round = Vector2.zero, nil
	-- the short way round
	local y = rad(yaw)
	local now = self.is.yaw
	self.to.yaw = now + ((y - now + math.pi) % (2 * math.pi) - math.pi)
	self.to.pitch = pitch and rad(pitch) or self.rest
	self.to.zoom = zoom or 1
	self.to.focus = Vector3.zero
end
function Look:home(round)
	if round and self.round then return end -- it is on its way around already
	self:turn(math.deg(self.start), nil, 1)
	self.round = round and 2 * math.pi or nil
end
function Look:spot(point, normal, zoom)
	local n = normal.Unit
	local h = Vector2.new(n.X, n.Z).Magnitude
	local yaw = h > 0.15 and math.atan2(n.X, -n.Z) or self.is.yaw
	self:turn(math.deg(yaw), math.deg(clamp(math.atan2(-n.Y, h), -1.35, 1.35)), zoom or 2.2)
	self.to.focus = point - self.middle.Position
end
function Look:swap(model) put(self, model); for _, s in self.signs do s.part.Parent = self.folder end end
function Look:shake() if not Ui.calm() then self.shaking = os.clock() + 0.25 end end
function Look:dark(on)
	Ui.tween(self.tint, 0.25, on and { Brightness = -0.06, Contrast = 0.1, Saturation = -0.55, TintColor = Color3.fromRGB(128, 92, 235) } or { Brightness = 0, Contrast = 0, Saturation = 0, TintColor = Color3.new(1, 1, 1) })
end
function Look:sign(key, point, normal, o)
	local old = self.signs[key]
	if old then old.part:Destroy(); self.signs[key] = nil end
	if not o then return end
	local size = (o.size or 0.34) * self.radius
	local part = Ui.make("Part", nil, { Name = "Sign", Anchored = true, CanCollide = false, CanQuery = false, CastShadow = false, Transparency = 1, Size = Vector3.new(size, size, 0.02) })
	local gui = Ui.make("SurfaceGui", part, { Face = Enum.NormalId.Front, SizingMode = Enum.SurfaceGuiSizingMode.FixedSize, CanvasSize = Vector2.new(180, 180), LightInfluence = 0, Brightness = o.glow and 2.5 or 1 })
	local color = Ui.color(o.color or "fake")
	if o.grid then -- a picture made of blocks, for example a UV mark
		local n = #o.grid
		for y, line in o.grid do
			for x = 1, #line do
				if string.sub(line, x, x) == "#" then
					Ui.make("Frame", gui, { BorderSizePixel = 0, BackgroundColor3 = color, Position = UDim2.fromScale((x - 1) / n, (y - 1) / n), Size = UDim2.new(1 / n, 1, 1 / n, 1) })
				end
			end
		end
	else -- a ring: look here
		local ring = Ui.make("Frame", gui, { BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(0.8, 0.8) })
		Ui.round(ring, UDim.new(0.5, 0))
		Ui.make("UIStroke", ring, { Color = color, Thickness = 13 })
		Ui.tween(ring, 0.3, { Size = UDim2.fromScale(0.72, 0.72) }, "Back")
	end
	part.Parent = self.folder
	self.signs[key] = { part = part, gui = gui, point = self.middle:Inverse() * point, normal = normal.Unit, lift = 0.03 + (o.lift or 0) }
end

return Inspector
