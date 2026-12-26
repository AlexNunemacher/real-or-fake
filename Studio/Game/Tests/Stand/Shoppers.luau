-- stand-in for Shoppers: only writes down whom it was asked to send, and who was away
local Shoppers = { came = {}, absents = {} }
function Shoppers.start() end
function Shoppers.step() end
function Shoppers.comeNow(p, uid) table.insert(Shoppers.came, { player = p, uid = uid }) end
function Shoppers.absent(p, hours) table.insert(Shoppers.absents, { player = p, hours = hours }) end
return Shoppers
