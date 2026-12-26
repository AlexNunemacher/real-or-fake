--[[
	REAL OR FAKE - the market day. Shop: everybody trades. Bell: all go to the stage. Auction: the show. Results: who was the best. Then the next day begins.
	Every beginning is told to the Bus: "phase" (phase, ends, day). Only the Clock changes the phase and writes these attributes of workspace:
	Phase, PhaseEnds, Day, DayLength, Look ("Day", "Bell", "Night") and NextAuction = when the bell stops ringing.
	During Auction and Results NextAuction stays what it was: the hands of the big market clock count on that (MarketLife). The new day sets the next one.
	Waits = true: the shop time stands still, nobody can say yet when the auction comes. Every sign and every window says SOON! then, not a time that does not move.

	Clock.start(now)   Clock.step(now)
	Clock.phase, Clock.ends, Clock.day      ends = server time. In "Auction" it is only a guess, because the show takes as long as its lots take
	Clock.skip()                            only for testing (Door): the part of the day that runs now ends with the next step. In "Auction" it does nothing
	Clock.soon(now)                         the last beginner is done (Tutorial) and shall see a real auction now: at most Config.DAY.SOON seconds of the shop time are left. Only in "Shop"
	Clock.busy = fn                         Auction sets it: "Auction" goes on as long as it says true. When nobody has set it, "Auction" takes ALONE seconds.
	                                        While the stage waits for the first player (Config.DAY.WAIT, see AuctionRun) it is busy too
	Clock.still = fn                        Tutorial sets it: true = somebody is here and everybody is a beginner. Then the shop time stands still
	A late step makes nothing shorter: a phase gets its full time from the step that begins it, and one step never begins two of them.
]]
local Config = require(game:GetService("ReplicatedStorage").Game.Config)
local Bus = require(script.Parent.Bus)
local Clock = { phase = "Shop", ends = 0, day = 1, busy = nil, still = nil }

local DAY = Config.DAY
local ALONE = 60 -- seconds
local AFTER = { Shop = "Bell", Bell = "Auction", Auction = "Results", Results = "Shop" }
local LOOKS = { Shop = "Day", Bell = "Bell", Auction = "Night", Results = "Night" }
local left -- so much shop time is left while it stands still
local skipped = false

local function write()
	workspace:SetAttribute("Phase", Clock.phase)
	workspace:SetAttribute("PhaseEnds", Clock.ends)
	workspace:SetAttribute("Day", Clock.day)
	workspace:SetAttribute("DayLength", DAY.LENGTH)
	workspace:SetAttribute("Look", LOOKS[Clock.phase])
	workspace:SetAttribute("Waits", left ~= nil or nil)
	if Clock.phase == "Shop" then workspace:SetAttribute("NextAuction", Clock.ends + DAY.BELL)
	elseif Clock.phase == "Bell" then workspace:SetAttribute("NextAuction", Clock.ends) end
end
local function begin(phase, now)
	local show = Clock.busy and DAY.LENGTH - DAY.SHOP - DAY.BELL - DAY.RESULTS or ALONE
	local long = { Shop = DAY.SHOP, Bell = DAY.BELL, Auction = show, Results = DAY.RESULTS }
	Clock.phase, Clock.ends, skipped, left = phase, now + long[phase], false, nil
	write()
	Bus.fire("phase", phase, Clock.ends, Clock.day)
end

function Clock.start(now) begin("Shop", now) end
function Clock.step(now)
	local phase = Clock.phase
	if phase == "Shop" and Clock.still and Clock.still() then
		left = left or math.ceil(Clock.ends - now) + 0.5 -- the signs show whole seconds: a time right on the edge of one would jump to and fro
		Clock.ends = now + left
		write()
	elseif left then left = nil; write() end
	local over = now >= Clock.ends or skipped
	if phase == "Auction" and Clock.busy then over = not Clock.busy() end
	if not over then return end
	if phase == "Results" then Clock.day += 1 end
	begin(AFTER[phase], now)
end
function Clock.skip() skipped = Clock.phase ~= "Auction" end
function Clock.soon(now)
	if Clock.phase ~= "Shop" or Clock.ends - now <= DAY.SOON then return end
	Clock.ends, left = now + DAY.SOON, nil
	write()
end

return Clock
