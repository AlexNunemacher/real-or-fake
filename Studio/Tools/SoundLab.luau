--[[
	REAL OR FAKE - looks at sounds without playing them: the PC stays silent. Runs in Studio (Edit) and needs the file server (serve.ps1).
	It asks Roblox for the waveform (AudioPlayer:GetWaveformAsync) and writes it into Studio/Export/sounds/<name>_<part>.txt, as 16 bit numbers in base64.
	Tools/sound_lab.py makes sound files out of them, measures how loud they are and draws pictures. Everything in Export stays on this PC: the sounds belong to Roblox's libraries.

	local Lab = require(m)
	Lab.fetch({ { name = "tap", id = 123, most = 6 }, ... }, 48000)      most = at most so many seconds. Answers at once, shared.soundlab says how far it is
	Lab.list() -> such a list of everything in SoundList
	Lab.search({ "rubber stamp", ... }, { long = 3, music = true, n = 12, artist = "Pro Sound Effects" })     -> text: number, seconds, title, description
		only what Roblox, APM Music and Pro Sound Effects have uploaded. Everything over 10 seconds counts as music at Roblox, also a recording of a market
]]
local Http = game:GetService("HttpService")
local Encoding = game:GetService("EncodingService")
local BASE = "http://localhost:8766/Studio/"
local MOST = 8192 -- numbers in one answer of Roblox
local PART = 4 -- seconds in one file
local Lab = {}

function Lab.list()
	local all = loadstring(Http:GetAsync(BASE .. "Game/Client/SoundList.luau", true))()
	local out, seen = {}, {}
	local function add(name, q, most)
		if seen[q.id] then return end
		seen[q.id] = true
		table.insert(out, { name = name, id = q.id, most = most })
	end
	for name, q in all do
		if string.find(name, "^music_") then for i, s in q do add(name .. i, s, 240) end continue end
		for i, one in q.takes or { q } do
			for k, part in one.parts or { one } do add(name .. (q.takes and i or "") .. (one.parts and "_" .. k or ""), part, q.loop and 40 or 10) end
		end
	end
	table.sort(out, function(a, b) return a.name < b.name end)
	return out
end

local function one(home, q, rate, note)
	local p = Instance.new("AudioPlayer")
	p.Parent, p.Asset = home, "rbxassetid://" .. q.id
	local t0 = os.clock()
	while not p.IsReady and os.clock() - t0 < 15 do task.wait(0.1) end
	if not p.IsReady then return q.name .. ": did not load" end
	local length = math.min(p.TimeLength, q.most or 10)
	local step = MOST / rate
	local all, part = buffer.create(PART * rate * 2), 0
	local n = 0 -- numbers in this part
	local function save()
		if n == 0 then return end
		local text = buffer.tostring(Encoding:Base64Encode(if n * 2 == buffer.len(all) then all else buffer.fromstring(buffer.readstring(all, 0, n * 2))))
		Http:PostAsync(BASE .. "Export/sounds/" .. q.name .. "_" .. string.format("%03d", part) .. ".txt", text, Enum.HttpContentType.TextPlain)
		part += 1
		n = 0
	end
	local at = 0
	while at < length - 0.001 do
		local till = math.min(at + step, length)
		local want = math.max(math.floor((till - at) * rate + 0.5), 1)
		local w = p:GetWaveformAsync(NumberRange.new(at, till), want)
		if #w == 0 then break end
		for _, v in w do
			if n * 2 >= buffer.len(all) then save() end
			buffer.writei16(all, n * 2, math.clamp(math.round(v * 32767), -32768, 32767))
			n += 1
		end
		at = till
		note(at / length)
		task.wait()
	end
	save()
	local full = p.TimeLength
	p:Destroy()
	return string.format("%s\t%d\t%.3f\t%d\t%d", q.name, q.id, full, rate, part)
end

function Lab.fetch(list, rate)
	local state = { state = "working", n = 0, of = #list, lines = {} }
	shared.soundlab = state
	task.spawn(function()
		local home = Instance.new("Folder")
		home.Name = "SoundLab"
		home.Parent = game:GetService("ServerStorage")
		for i, q in list do
			if state.stop then break end
			state.n, state.name = i, q.name
			local ok, line = pcall(one, home, q, q.rate or rate or 48000, function(x) state.part = x end)
			table.insert(state.lines, ok and line or q.name .. ": " .. tostring(line))
		end
		home:Destroy()
		Http:PostAsync(BASE .. "Export/sounds/" .. (state.file or "index") .. ".txt", table.concat(state.lines, "\n"), Enum.HttpContentType.TextPlain)
		state.state = "done"
	end)
	return state
end

---------------------------------------------------------------- looks for sounds. Everybody can upload sounds, we only use the three official libraries
local OURS = { ProSoundEffects = true, APMOfficial = true, Roblox = true }
function Lab.search(words, o)
	o = o or {}
	local out = {}
	for _, word in words do
		local q = Instance.new("AudioSearchParams")
		q.SearchKeyword = word
		q.AudioSubType = o.music and Enum.AudioSubType.Music or Enum.AudioSubType.SoundEffect
		if o.long then q.MaxDuration = o.long end
		if o.min then q.MinDuration = o.min end
		if o.artist then q.Artist = o.artist end
		table.insert(out, "# " .. word)
		local n, pages = 0, nil
		local ok, why = pcall(function()
			pages = game:GetService("AssetService"):SearchAudio(q)
			for page = 1, o.pages or 3 do
				for _, x in pages:GetCurrentPage() do
					local who = type(x.Creator) == "table" and (x.Creator.Name or x.Creator.CreatorName) or ""
					if n < (o.n or 12) and (OURS[who] or x.Artist == "Pro Sound Effects") then
						n += 1
						local text = string.gsub(string.match(x.Description or "", "^[^\r\n]*") or "", ", Various Versions", "")
						table.insert(out, string.format("%d\t%d\t%s\t%s", x.Id, x.Duration, (string.gsub(x.Title, " %(SFX%)$", "")), string.sub(text, 1, o.wide or 110)))
					end
				end
				if n >= (o.n or 12) or pages.IsFinished then break end
				pages:AdvanceToNextPageAsync()
			end
		end)
		if not ok then table.insert(out, "   " .. tostring(why)) end
	end
	return table.concat(out, "\n")
end

return Lab
