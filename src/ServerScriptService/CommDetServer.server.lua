-- Comm-Det server: saved progress and AI features. The game itself runs on the client;
-- the server only answers RemoteFunctions in ReplicatedStorage.CommDetRemotes.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local remotes = Instance.new("Folder")
remotes.Name = "CommDetRemotes"

local services = ServerScriptService:WaitForChild("CommDetServices")
for _, name in { "SaveService", "AIService", "AnalyticsLog", "DevService" } do
	local mod = services:FindFirstChild(name)
	if mod then
		local ok, err = pcall(function()
			require(mod).init(remotes)
		end)
		if not ok then
			warn("[CommDet] " .. name .. " failed to start: " .. tostring(err))
		end
	else
		warn("[CommDet] missing service " .. name)
	end
end

-- Parent last, so clients only see the folder once every remote exists.
remotes.Parent = ReplicatedStorage
