-- Comm-Det: debug menu actions (server side). Only for developers:
--   anyone in Studio, the experience's owner (or the owner of its group), and Config.DEV_USER_IDS.
-- Developers get the player attribute "CommDetDev" = true; the client shows the menu only then,
-- and every action is checked again here.
-- RemoteFunction DevAction(action, caseId) -> { ok = bool, persisted = bool }
--   "resetAll"           wipe all saved progress
--   "resetCase", caseId  wipe one case (solved record and saved progress)
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local SaveService = require(script.Parent.SaveService)

local DevService = {}

local CALL_GAP = 1
local lastCall = {}

local function devIds()
	local ok, Config = pcall(function()
		return require(ReplicatedStorage:WaitForChild("CommDet"):WaitForChild("Config"))
	end)
	return ok and type(Config.DEV_USER_IDS) == "table" and Config.DEV_USER_IDS or {}
end

local function isDev(player)
	if RunService:IsStudio() then return true end
	if table.find(devIds(), player.UserId) then return true end
	if game.CreatorType == Enum.CreatorType.User then
		return player.UserId == game.CreatorId
	elseif game.CreatorType == Enum.CreatorType.Group then
		local ok, rank = pcall(player.GetRankInGroup, player, game.CreatorId)
		return ok and rank == 255
	end
	return false
end

local function mark(player)
	local ok, dev = pcall(isDev, player)
	if ok and dev then
		player:SetAttribute("CommDetDev", true)
	end
end

function DevService.init(remotesFolder)
	local rf = Instance.new("RemoteFunction")
	rf.Name = "DevAction"
	rf.Parent = remotesFolder
	rf.OnServerInvoke = function(player, action, caseId)
		if player:GetAttribute("CommDetDev") ~= true then return { ok = false } end
		local now = os.clock()
		if now - (lastCall[player] or -math.huge) < CALL_GAP then return { ok = false } end
		lastCall[player] = now
		if action == "resetAll" then
			local ok, persisted = SaveService.reset(player.UserId, nil)
			return { ok = ok == true, persisted = persisted == true }
		elseif action == "resetCase" and type(caseId) == "string" and #caseId > 0 and #caseId <= 40 then
			local ok, persisted = SaveService.reset(player.UserId, caseId)
			return { ok = ok == true, persisted = persisted == true }
		end
		return { ok = false }
	end

	Players.PlayerAdded:Connect(mark)
	for _, p in Players:GetPlayers() do mark(p) end
	Players.PlayerRemoving:Connect(function(p) lastCall[p] = nil end)
end

return DevService
