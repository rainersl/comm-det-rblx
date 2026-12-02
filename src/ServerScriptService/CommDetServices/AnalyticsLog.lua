-- Anonymous gameplay statistics for the Creator Dashboard (Analytics > Custom events).
-- The client reports once when a case ends; the server checks the values and logs them.
-- Nothing personal is sent: only the case, the ending and counts of decisions and mistakes.
local AnalyticsService = game:GetService("AnalyticsService")

local AnalyticsLog = {}

local FIELD1 = Enum.AnalyticsCustomFieldKeys.CustomField01.Name
local FIELD2 = Enum.AnalyticsCustomFieldKeys.CustomField02.Name
local FIELD3 = Enum.AnalyticsCustomFieldKeys.CustomField03.Name

-- [player] = { [caseId] = os.clock() of the last report }: at most one report per case a minute,
-- and at most 10 reports per player per session (a finished case is reported again when replayed)
local reported = {}
local reportCount = {}

-- custom-field values: letters, digits and spaces only, short
local function clean(v)
	v = tostring(v or "none"):gsub("[^%w%s]", ""):gsub("%s+", " ")
	return v:sub(1, 40)
end

local function count(v)
	v = tonumber(v) or 0
	return math.clamp(math.floor(v), 0, 99)
end

local function log(player, name, value, f1, f2, f3)
	pcall(function()
		AnalyticsService:LogCustomEvent(player, name, value, {
			[FIELD1] = f1 and clean(f1) or nil,
			[FIELD2] = f2 and clean(f2) or nil,
			[FIELD3] = f3 and clean(f3) or nil,
		})
	end)
end

function AnalyticsLog.init(remotes)
	local event = Instance.new("RemoteEvent")
	event.Name = "CaseFinished"
	event.Parent = remotes

	event.OnServerEvent:Connect(function(player, summary)
		if type(summary) ~= "table" or type(summary.caseId) ~= "string" then return end
		reported[player] = reported[player] or {}
		local last = reported[player][summary.caseId]
		if last and os.clock() - last < 60 then return end
		reportCount[player] = (reportCount[player] or 0) + 1
		if reportCount[player] > 10 then return end
		reported[player][summary.caseId] = os.clock()

		local caseId = summary.caseId
		-- field 3: first time this player finished the case, or a replay (compare the two in the dashboard)
		local play = (tonumber(summary.play) or 1) <= 1 and "first" or "repeat"
		log(player, "CaseFinished", 1, caseId, summary.ending, play)
		log(player, "FalseLinks", count(summary.falseLinks), caseId, play)
		log(player, "WrongObjections", count(summary.wrongObjections), caseId, play)
		log(player, "HintsUsed", count(summary.hintsUsed), caseId, play)
		if type(summary.decisions) == "table" then
			local n = 0
			for phoneId, choice in summary.decisions do
				n += 1
				if n > 8 then break end
				log(player, "PhoneDecision", 1, caseId, phoneId, choice)
			end
		end
	end)

	game:GetService("Players").PlayerRemoving:Connect(function(player)
		reported[player] = nil
		reportCount[player] = nil
	end)
end

return AnalyticsLog
