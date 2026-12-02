-- Comm-Det client: starts the game. All UI is 2D and built from code (ReplicatedStorage.CommDet).
local Players = game:GetService("Players")
local StarterGui = game:GetService("StarterGui")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

task.spawn(function()
	for _ = 1, 10 do
		local ok = pcall(function()
			StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.All, false)
		end)
		if ok then break end
		task.wait(0.2)
	end
end)

local root = ReplicatedStorage:WaitForChild("CommDet")
local Config = require(root:WaitForChild("Config"))
local App = require(root:WaitForChild("App"))

local playerGui = Players.LocalPlayer:WaitForChild("PlayerGui")
-- The app starts on the Title screen; the player picks a case on CaseSelect.
-- (App.new also starts loading saved progress in the background.)
local app = App.new(playerGui)
local first = Config.DEBUG_START or "Title"
if first ~= "Title" and first ~= "CaseSelect" and app.caseModule then
	-- development shortcut straight into a case screen
	app:startCase(app.caseModule.Name)
end
app:go(first)
