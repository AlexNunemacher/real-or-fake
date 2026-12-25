-- stand-in for Extras: a test says what somebody has: Extras.owned = { cup = true }
local Extras = { owned = {} }
function Extras.start() end
function Extras.has(_, id) return Extras.owned[id] == true end
return Extras
