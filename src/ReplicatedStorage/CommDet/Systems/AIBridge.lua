-- AIBridge (client): talks to the server AIService through
-- ReplicatedStorage.CommDetRemotes.AIRequest. Every call can fail; then it returns nil
-- (or false for status) and the game uses its written text instead.
--
-- Config.AI_ENABLED is the master switch: false = AI off. true or missing = AI is used
-- when the server says TextGenerator is available.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local HttpService = game:GetService("HttpService")
local Config = require(script.Parent.Parent.Config)

local AIBridge = {}

AIBridge.QUESTION_CHARS = 140
AIBridge.WITNESS_QUESTIONS = 5 -- free questions per witness per case
AIBridge.PARTNER_REPLIES = 2 -- player replies per partner conversation
AIBridge.GAP = 3 -- seconds between requests (the server enforces it too)
AIBridge.NOTE = "Lines marked AI are written by AI. They can be wrong, and they never replace the evidence."

local TIMEOUT = 12
local STATUS_TIMEOUT = 30

local remote -- RemoteFunction, or false when there is none
local statusValue -- nil = unknown, true/false
local statusRunning = false
local statusWaiters = {}
local lastRequest = -math.huge

function AIBridge.isEnabled()
	return Config.AI_ENABLED ~= false
end

local function getRemote()
	if remote ~= nil then return remote or nil end
	local folder = ReplicatedStorage:WaitForChild("CommDetRemotes", 5)
	local rf = folder and folder:WaitForChild("AIRequest", 2)
	remote = (rf and rf:IsA("RemoteFunction")) and rf or false
	return remote or nil
end

-- Calls the server with a time limit. Returns the result table or nil.
local function invoke(kind, payload, timeout)
	local rf = getRemote()
	if not rf then return nil end
	local done, result = false, nil
	task.spawn(function()
		local ok, res = pcall(rf.InvokeServer, rf, kind, payload)
		if ok then result = res end
		done = true
	end)
	local deadline = os.clock() + (timeout or TIMEOUT)
	while not done and os.clock() < deadline do
		task.wait(0.1)
	end
	if type(result) ~= "table" then return nil end
	return result
end

local function settleStatus(v)
	statusValue = v
	local waiters = statusWaiters
	statusWaiters = {}
	for _, cb in waiters do
		task.spawn(cb, v)
	end
end

-- Non-blocking. Returns the cached answer (false while unknown) and starts a check.
-- onKnown(available) is called once the answer is known (right away if cached).
function AIBridge.status(onKnown)
	if not AIBridge.isEnabled() then
		if onKnown then task.spawn(onKnown, false) end
		return false
	end
	if statusValue ~= nil then
		if onKnown then task.spawn(onKnown, statusValue) end
		return statusValue
	end
	if onKnown then table.insert(statusWaiters, onKnown) end
	if not statusRunning then
		statusRunning = true
		task.spawn(function()
			local res = invoke("status", nil, STATUS_TIMEOUT)
			statusRunning = false
			if res and res.ok then
				settleStatus(res.available == true)
			elseif res then
				settleStatus(false)
			else
				-- no answer (timeout or no remote): stay unknown for later screens, report false now
				local waiters = statusWaiters
				statusWaiters = {}
				for _, cb in waiters do task.spawn(cb, false) end
				if not getRemote() then statusValue = false end
			end
		end)
	end
	return false
end

-- Seconds until the next request may be sent.
function AIBridge.cooldown()
	return math.max(0, AIBridge.GAP - (os.clock() - lastRequest))
end

local function caseModuleName(app)
	local m = app and app.caseModule
	if typeof(m) == "Instance" then return m.Name end
	if type(m) == "string" then return m end
	return nil
end
AIBridge.caseModuleName = caseModuleName

-- The case's AI profile module (Cases/<CaseModule>AI), or nil.
function AIBridge.profile(app)
	local name = caseModuleName(app)
	if not name then return nil end
	local ok, profile = pcall(function()
		local cases = script.Parent.Parent:FindFirstChild("Cases")
		local mod = cases and cases:FindFirstChild(name .. "AI")
		return mod and require(mod)
	end)
	if ok and type(profile) == "table" then return profile end
	return nil
end

function AIBridge.hasWitness(app, witnessId)
	local p = AIBridge.profile(app)
	return p ~= nil and type(p.witnesses) == "table" and type(p.witnesses[witnessId]) == "table"
end

-- The partner's name, role and look for the UI (falls back to the case's chief).
function AIBridge.partnerInfo(app)
	local p = AIBridge.profile(app)
	if p and type(p.partner) == "table" and type(p.partner.name) == "string" then
		return { name = p.partner.name, role = p.partner.role or "Investigator at the Bureau", look = p.partner.look or { "bun", "glasses" } }
	end
	local chief = app.case and app.case.characters and app.case.characters.chief
	if chief then
		return { name = chief.full or chief.name, short = chief.name, role = chief.role or "Head of the Bureau", look = chief.look }
	end
	return { name = "Your partner", role = "Investigator at the Bureau", look = { "bun" } }
end

local function basePayload(app)
	local name = caseModuleName(app)
	if not name or not app.state then return nil end
	local state = app.state
	if type(state.aiRun) ~= "string" then
		state.aiRun = HttpService:GenerateGUID(false)
	end
	local found = {}
	for i, id in state.foundOrder or {} do
		if i > 200 then break end
		found[i] = id
	end
	return { caseModule = name, run = state.aiRun, found = found }
end

local function ready()
	return AIBridge.isEnabled() and statusValue == true
end

-- Free interview question. availableTopics = list of topic indices the player can still
-- tap. Returns { topic = n | nil, reply = string | nil, question = string } or nil.
function AIBridge.askWitness(app, witnessId, question, availableTopics)
	if not ready() or type(question) ~= "string" then return nil end
	local payload = basePayload(app)
	if not payload then return nil end
	payload.witnessId = witnessId
	payload.question = question
	payload.topics = availableTopics or {}
	lastRequest = os.clock()
	local res = invoke("witness", payload)
	lastRequest = os.clock()
	if not res or res.ok ~= true then return nil end
	local topic = tonumber(res.topic)
	local reply = type(res.reply) == "string" and res.reply ~= "" and res.reply or nil
	if not topic and not reply then return nil end
	return { topic = topic, reply = reply, question = type(res.question) == "string" and res.question or question }
end

-- Hint partner. Without playerReply a new conversation starts (the guiding question);
-- with it, the partner answers the player's reply. Returns the reply text or nil.
function AIBridge.askPartner(app, playerReply)
	if not ready() then return nil end
	local payload = basePayload(app)
	if not payload then return nil end
	if type(playerReply) == "string" then payload.reply = playerReply end
	lastRequest = os.clock()
	local res = invoke("partner", payload)
	lastRequest = os.clock()
	if not res or res.ok ~= true or type(res.reply) ~= "string" or res.reply == "" then return nil end
	return res.reply
end

-- Ask the server once, early, so screens already know the answer when they open.
task.defer(AIBridge.status)

return AIBridge
