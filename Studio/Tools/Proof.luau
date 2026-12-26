-- REAL OR FAKE - one line per script of a place: where, name, letters, check number. It only looks and changes nothing.
-- Run this text with execute_luau (Edit) in the Roblox version, which may not read the file server. The answer is so long that the Studio tool writes it into a file.
-- Then, in the folder Real or Fake:  perl Studio/Tools/proof.pl <that file>      compares it with the files on this PC
local RS, SSS, SPS = game:GetService("ReplicatedStorage"), game:GetService("ServerScriptService"), game:GetService("StarterPlayer").StarterPlayerScripts
local HOMES = { Shared = { RS.Game }, Server = { SSS.Game }, Client = { SPS.Game }, Builder = { game:GetService("ServerStorage").MapBuilder }, Scripts = { SPS, RS, SSS, game:GetService("ReplicatedFirst") } }
local function finger(s) local h = #s; for i = 1, #s do h = (h * 31 + string.byte(s, i)) % 2147483647 end return h end
local out = {}
for kind, homes in HOMES do
	for _, home in homes do
		for _, x in home:GetChildren() do if x:IsA("LuaSourceContainer") then table.insert(out, string.format("%s %s %d %d", kind, x.Name, #x.Source, finger(x.Source))) end end
	end
end
table.sort(out)
return "<<<PROOF\n" .. table.concat(out, "\n") .. "\nPROOF>>>\n" .. string.rep("x1 y2 z3 ", 9500)
