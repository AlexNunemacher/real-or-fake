--[[
	REAL OR FAKE - light and sky. Three looks:
	Day    bright toy town (normal play)
	Bell   warm gold, for the seconds after the bell rings
	Night  the auction: dark painted sky, purple stage, warm lamps. The clock stays on daytime: Roblox hides painted skies after sunset.

	Light.install()        once, in Studio: makes the effects in Lighting and the two skies in ReplicatedStorage.Skies
	Light.apply("Night")   sets one look at once
	The client script "MarketLife" fades between them with the same numbers.
]]
local Lighting = game:GetService("Lighting")
local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Light = {}
local function c(r, g, b) return Color3.fromRGB(r, g, b) end

-- Roblox shows SkyboxLf towards +X (east) and SkyboxRt towards -X (west): so Lf gets our east picture Sky_*_Rt.png and Rt gets Sky_*_Lf.png
Light.SKY = {
	Day = { Ft = 113502070065890, Bk = 119313410856405, Lf = 101709115571229, Rt = 139876182250561, Up = 85171838097416, Dn = 90059168613875, Disc = 129402351865599, size = 12 },
	Night = { Ft = 94731780615149, Bk = 80952219890896, Lf = 90499109742427, Rt = 91312221378036, Up = 97822141881370, Dn = 72669466765316, Disc = 129402351865599, size = 0 }, -- no moon in the picture: the moon is a prop on ropes (Moon.luau)
}

-- same for every look
Light.BASE = { GeographicLatitude = 57, ClockTime = 13.7, GlobalShadows = true, EnvironmentDiffuseScale = 0.3, EnvironmentSpecularScale = 0.3, ColorShift_Bottom = c(0, 0, 0), FogEnd = 100000 }

Light.PRESETS = {
	Day = {
		sky = "Day", lamps = false,
		Lighting = { Brightness = 2.4, ExposureCompensation = 0, OutdoorAmbient = c(174, 166, 188), Ambient = c(144, 138, 156), ColorShift_Top = c(24, 16, 0), ShadowSoftness = 0.2 },
		Atmosphere = { Density = 0.2, Offset = 0.25, Haze = 0, Glare = 0, Color = c(205, 228, 255), Decay = c(140, 180, 235) },
		Bloom = { Intensity = 0.4, Size = 20, Threshold = 1.5 },
		Color = { Brightness = 0.01, Contrast = 0.07, Saturation = 0.14, TintColor = c(255, 253, 248) },
		SunRays = { Intensity = 0.02, Spread = 0.2 },
	},
	Bell = {
		sky = "Day", lamps = false,
		Lighting = { Brightness = 2.8, ExposureCompensation = 0.1, OutdoorAmbient = c(156, 134, 154), Ambient = c(134, 114, 130), ColorShift_Top = c(170, 110, 40), ShadowSoftness = 0.35 },
		Atmosphere = { Density = 0.28, Offset = 0.1, Haze = 1.4, Glare = 0.5, Color = c(255, 196, 140), Decay = c(255, 120, 110) },
		Bloom = { Intensity = 0.7, Size = 28, Threshold = 1.6 }, -- threshold: only lamps may glow, not lit white walls
		Color = { Brightness = 0.02, Contrast = 0.08, Saturation = 0.2, TintColor = c(255, 240, 218) },
		SunRays = { Intensity = 0.1, Spread = 0.5 },
	},
	Night = {
		sky = "Night", lamps = true,
		Lighting = { Brightness = 1, ExposureCompensation = 0.1, OutdoorAmbient = c(124, 114, 166), Ambient = c(110, 100, 150), ColorShift_Top = c(40, 34, 110), ShadowSoftness = 0.4 },
		Atmosphere = { Density = 0.25, Offset = 0, Haze = 0.8, Glare = 0, Color = c(40, 110, 130), Decay = c(18, 40, 84) },
		Bloom = { Intensity = 0.8, Size = 28, Threshold = 2 },
		Color = { Brightness = 0.03, Contrast = 0.05, Saturation = 0.15, TintColor = c(246, 243, 255) },
		SunRays = { Intensity = 0, Spread = 0 },
	},
}

local EFFECTS = { Atmosphere = "Atmosphere", Bloom = "BloomEffect", Color = "ColorCorrectionEffect", SunRays = "SunRaysEffect" }
Light.EFFECTS = EFFECTS
Light.NIGHT_TAGS = { "LampLight", "StageLight", "StageBeam" } -- lights that burn only during the auction
local function effect(name, class)
	local e = Lighting:FindFirstChild(name)
	if e and e.ClassName ~= class then e:Destroy(); e = nil end
	if not e then e = Instance.new(class); e.Name = name; e.Parent = Lighting end
	return e
end
Light.effect = effect

function Light.makeSky(name)
	local t = Light.SKY[name]
	if not t then return nil end
	local s = Instance.new("Sky")
	s.Name = name
	for _, f in { "Ft", "Bk", "Lf", "Rt", "Up", "Dn" } do s["Skybox" .. f] = "rbxassetid://" .. t[f] end
	s.SunTextureId = "rbxassetid://" .. t.Disc
	s.SunAngularSize = t.size
	s.MoonAngularSize = 0
	s.StarCount = 0
	s.CelestialBodiesShown = true
	return s
end

function Light.install()
	for name, class in EFFECTS do effect(name, class) end
	-- keep the colours as painted: no film look on top
	local g = effect("ColorGrading", "ColorGradingEffect")
	pcall(function() g.TonemapperPreset = Enum.TonemapperPreset.Default end)
	for k, v in Light.BASE do Lighting[k] = v end
	-- Realistic = crisp shadows under players and awnings (as in our reference picture). Far view first when a phone has to save power.
	pcall(function() Lighting.LightingStyle = Enum.LightingStyle.Realistic; Lighting.PrioritizeLightingQuality = false end)
	local folder = ReplicatedStorage:FindFirstChild("Skies") or Instance.new("Folder")
	folder.Name = "Skies"
	folder:ClearAllChildren()
	for name in Light.SKY do local s = Light.makeSky(name); if s then s.Parent = folder end end
	folder.Parent = ReplicatedStorage
end

function Light.setLamps(on)
	for _, tag in Light.NIGHT_TAGS do for _, l in CollectionService:GetTagged(tag) do l.Enabled = on end end
end

-- the prop moon shows only at night. Attribute T = how see-through each part is while it shows
function Light.setMoon(on)
	for _, m in CollectionService:GetTagged("FakeMoon") do
		for _, d in m:GetDescendants() do
			if d:IsA("BasePart") then d.Transparency = on and (d:GetAttribute("T") or 0) or 1
			elseif d:IsA("SurfaceGui") then d.Enabled = on end
		end
	end
end

function Light.apply(name)
	local p = Light.PRESETS[name]
	for k, v in Light.BASE do Lighting[k] = v end
	for k, v in p.Lighting do Lighting[k] = v end
	for e, class in EFFECTS do local x = effect(e, class); for k, v in p[e] do x[k] = v end end
	for _, s in Lighting:GetChildren() do if s:IsA("Sky") then s:Destroy() end end
	local s = Light.makeSky(p.sky)
	if s then s.Parent = Lighting end
	Light.setLamps(p.lamps)
	Light.setMoon(p.sky == "Night")
	Lighting:SetAttribute("Look", name)
end

return Light
