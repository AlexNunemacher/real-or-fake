-- stand-in for Progress: only adds numbers, listens to nothing
local Bus, Profiles = require(script.Parent.Bus), require(script.Parent.Profiles)
local Rules = require(game:GetService("ReplicatedStorage").Game.Rules)
local Progress = { pulls = 1, riches = 1, fairs = 1, log = {} }
function Progress.start() Bus.on("over", function(p, deal) if deal.over then Progress.eye(p, deal.over.eye or 0); Progress.rep(p, deal.over.rep or 0) end end) end
function Progress.step() end
function Progress.eye(p, k) Profiles.get(p).eye += k; table.insert(Progress.log, { p, "eye", k }) end
function Progress.rep(p, k) local d = Profiles.get(p); d.rep = math.clamp(d.rep + k, 0, 100); table.insert(Progress.log, { p, "rep", k }) end
function Progress.found(p, id) Profiles.get(p).found[id] = true end
function Progress.fair() return Progress.fairs end
function Progress.pull() return Progress.pulls end
function Progress.rich() return Progress.riches end
function Progress.rank(p) return (Rules.rank(Profiles.get(p).eye)) end
function Progress.stat(p, name, by) local s = Profiles.get(p).stats; s[name] = (s[name] or 0) + (by or 1) end
function Progress.goal() return nil end
return Progress
