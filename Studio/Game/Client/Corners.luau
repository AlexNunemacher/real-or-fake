--[[
	REAL OR FAKE - the two windows of Roblox in the upper corners: the chat on the left, the list of all players on the right. They lie over everything of ours, and no picture that Studio takes shows them.

	On the street both stay where they are. On a computer our big buttons stand below them (Client/Hud).
	While one of our windows or an item is open both are away: the chat would lie on the page of the Guidebook, the list on the red cross.
	The chat is only folded up, and never while he is writing in it. Its button in the bar stays, so he can always write. What was open before comes back afterwards.
	On a tablet the list is always away and the chat begins folded up: between them and the jump button there is no room for our buttons. On a phone Roblox keeps both closed until he opens them.

	Corners.start()
	Corners.roblox      chat(on): opens it or folds it up, chat() -> is it open?      list(on)      A test puts its own functions there
]]
local StarterGui, TextChatService = game:GetService("StarterGui"), game:GetService("TextChatService")
local UserInputService = game:GetService("UserInputService")
local Ui, Screens = require(script.Parent.Ui), require(script.Parent.Screens)
local Corners = {}
local SIZE = 0.75 -- of the chat window: so our messages in the middle have room next to it. On a phone it is small enough
local SOON, BACK = 0.1, 1.5 -- seconds: from one window to the next nothing shall jump. The winners come 1.2 seconds after the auction, so both corners wait a little longer than that
local TRIES = 30 -- seconds: right at the start Roblox does not listen yet
local away = false -- a window of ours is open, and the corners know it
local was -- was the chat open when that window came? nil = nobody has folded it up
local works, begun, last = false, false, 0 -- last = when something has changed
local writes = TextChatService:FindFirstChildOfClass("ChatInputBarConfiguration") -- the line of the chat where he writes

Corners.roblox = {
	chat = function(on)
		if on == nil then return StarterGui:GetCore("ChatActive") end
		StarterGui:SetCore("ChatActive", on)
	end,
	list = function(on) StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.PlayerList, on) end,
}

local function tablet() return Ui.touch() and not Ui.phone end
local function writing() return UserInputService:GetFocusedTextBox() ~= nil or writes ~= nil and writes.IsFocused end -- as in Ui.keys: the old chat and the new one
local function try(what, ...) -- somebody without a chat: then there is nothing to fold up
	local ok, answer = pcall(Corners.roblox[what], ...)
	return ok, answer
end
local function look()
	last = os.clock()
	if works then return end -- Roblox may take a moment for an answer: one change after the other
	works = true
	local seen
	repeat
		local gap = false
		repeat -- until nothing has changed for a moment. When our window has gone this moment is longer, because often the next one comes right after it
			task.wait(SOON)
			local gone = away and Screens.now == nil
			gap = gap or gone
		until os.clock() - last >= (gone and BACK or SOON)
		seen, away = last, Screens.now ~= nil
		try("list", not away and not tablet())
		if away and (gap or was == nil) and not writing() then -- nobody takes the line away while he writes in it. When he is done look comes again
			local ok, open = try("chat")
			open = ok and open == true
			if open then try("chat", false) end
			was = was or open
		elseif not away and was ~= nil then
			if was then try("chat", true) end
			was = nil
		end
	until seen == last
	works = false
end
local function fold() -- on a tablet the chat begins folded up. It can also become one in the middle of the game: his keyboard or his controller goes away, and our big buttons move up to where the chat is. Once is enough, after that it is his own wish
	if begun or not tablet() then return end
	begun = true
	for _ = 1, TRIES do
		task.wait(1)
		if not tablet() then begun = false return end -- only for a moment: at the very start the screen of a phone has another size
		if not writing() and try("chat", false) then
			if was ~= nil then was = false end -- a window of ours is open: afterwards the chat stays folded up too
			return
		end
	end
end

function Corners.start()
	local window = TextChatService:FindFirstChildOfClass("ChatWindowConfiguration")
	local function new() -- another size of the screen, or another kind of device
		local k = Ui.phone and 1 or SIZE
		if window then window.WidthScale, window.HeightScale = k, k end
		task.spawn(look)
		task.spawn(fold)
	end
	Screens.on(function() task.spawn(look) end) -- the first call comes at once, and nobody may wait in here
	UserInputService.TextBoxFocusReleased:Connect(look) -- a window came while he was writing. Now he is done
	if writes then writes:GetPropertyChangedSignal("IsFocused"):Connect(look) end
	UserInputService:GetPropertyChangedSignal("PreferredInput"):Connect(new)
	Ui.resized(new) -- the size is not right from the first moment on: without this a phone would have no list until its first window closes
	new()
end

return Corners
