-- Comm-Det: saved progress (client side).
-- Keeps solved cases (best ending, meters, date) and an in-progress snapshot of each case,
-- and sends them to the server (ServerScriptService.CommDetServices.SaveService) through
-- ReplicatedStorage.CommDetRemotes. Without the remotes (or if loading fails) it works
-- offline: progress lives only for this session.
--
-- data = {
--   v = 1,
--   solved = { [caseId] = { ending = title, best = bool, score = n, meters = {...}, date = os.time(), plays = n, lastEnding = title,
--                           bestRun = run, lastRun = run } },
--     run = { points = 0..100, grade = "A".."D", ending = title, reached = n, total = n, hints = n,
--             wrongObjections = n, falseLinks = n, claimFails = n, date = os.time() }  (see Systems.Score)
--   inProgress = { [caseId] = { module = "MurkyWater", screen = "Map", savedAt = os.time(), dayName = "...", slotName = "...", clues = n, snapshot = {...} } },
-- }
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local HttpService = game:GetService("HttpService")

local CaseList = require(script.Parent.Parent.CaseList)

local Progress = {}

local MAX_BYTES = 190 * 1024     -- the server rejects more than 200 KB
local MIN_GAP = 6                -- seconds between two saves sent to the server
local SETTLE = 1.5               -- wait a moment so bursts of changes become one save

-- Screens a resumed case can start on. Everything else resumes on the Map.
local RESUME = { Briefing = "Briefing", Map = "Map", Board = "Board", Report = "Report", Hearing = "Report" }
-- Screens that never store a snapshot
local NO_SNAPSHOT = { Title = true, CaseSelect = true, Ending = true }

local data = { v = 1, solved = {}, inProgress = {} }
local started = false
local loaded = false        -- finished trying to load (online or offline)
local online = false        -- the server has our data and accepts saves
local remoteSave, remoteLoad
local readyEvent = Instance.new("BindableEvent")
local flushPending = false
local lastSent = -math.huge
local snapPending = {}      -- [state] = true while a snapshot is scheduled

local function cleanData(d)
	local out = { v = 1, solved = {}, inProgress = {} }
	if type(d) ~= "table" then return out end
	if type(d.solved) == "table" then
		for id, rec in d.solved do
			if type(id) == "string" and type(rec) == "table" then out.solved[id] = rec end
		end
	end
	if type(d.inProgress) == "table" then
		for id, rec in d.inProgress do
			if type(id) == "string" and type(rec) == "table" and type(rec.module) == "string" then out.inProgress[id] = rec end
		end
	end
	return out
end

------------------------------------------------------------------------
-- Loading
------------------------------------------------------------------------
function Progress.start()
	if started then return end
	started = true
	task.spawn(function()
		local folder = ReplicatedStorage:FindFirstChild("CommDetRemotes") or ReplicatedStorage:WaitForChild("CommDetRemotes", 5)
		if folder then
			remoteSave = folder:FindFirstChild("SaveProgress") or folder:WaitForChild("SaveProgress", 2)
			remoteLoad = folder:FindFirstChild("LoadProgress") or folder:WaitForChild("LoadProgress", 2)
		end
		if remoteLoad and remoteLoad:IsA("RemoteFunction") and remoteSave and remoteSave:IsA("RemoteFunction") then
			local ok, result = pcall(function()
				return remoteLoad:InvokeServer()
			end)
			if ok then
				online = true
				if type(result) == "table" then
					-- keep anything already recorded this session (if the player was very fast)
					local loadedData = cleanData(result)
					for id, rec in data.solved do loadedData.solved[id] = loadedData.solved[id] or rec end
					for id, rec in data.inProgress do loadedData.inProgress[id] = rec end
					data = loadedData
				end
			else
				warn("[CommDet] could not load progress, playing offline: " .. tostring(result))
			end
		end
		loaded = true
		readyEvent:Fire()
	end)
end

function Progress.isReady() return loaded end
function Progress.isOnline() return online end

-- Calls fn once the saved data is loaded (or immediately if it already is)
function Progress.onReady(fn)
	if loaded then
		task.spawn(fn)
		return nil
	end
	return readyEvent.Event:Once(function() fn() end)
end

function Progress.get() return data end

-- Debug menu: forget saved progress on this side too (caseId = nil: everything)
function Progress.resetLocal(caseId)
	if caseId == nil then
		data = { v = 1, solved = {}, inProgress = {} }
	else
		data.solved[caseId] = nil
		data.inProgress[caseId] = nil
	end
end

------------------------------------------------------------------------
-- Sending
------------------------------------------------------------------------
local function payloadSize(d)
	local ok, json = pcall(HttpService.JSONEncode, HttpService, d)
	return ok and #json or math.huge
end

-- Shrinks snapshots that are too large (drops interview transcripts first)
local function fitSize()
	if payloadSize(data) <= MAX_BYTES then return true end
	for _, rec in data.inProgress do
		local fields = rec.snapshot and rec.snapshot.fields
		if fields then fields.transcripts = {} end
	end
	if payloadSize(data) <= MAX_BYTES then return true end
	data.inProgress = {}
	return payloadSize(data) <= MAX_BYTES
end

function Progress.flush()
	flushPending = false
	if not loaded then
		Progress.scheduleFlush()
		return
	end
	if not online or not remoteSave then return end
	if not fitSize() then return end
	lastSent = os.clock()
	local ok, result = pcall(function()
		return remoteSave:InvokeServer(data)
	end)
	if not ok then
		warn("[CommDet] saving progress failed: " .. tostring(result))
	end
end

function Progress.scheduleFlush(soon)
	if flushPending then return end
	flushPending = true
	local wait = math.max(soon and 0.2 or SETTLE, lastSent + MIN_GAP - os.clock())
	task.delay(wait, Progress.flush)
end

------------------------------------------------------------------------
-- Case progress
------------------------------------------------------------------------
-- Store a snapshot of the current case (throttled). Call after screen changes and decisions.
function Progress.saveCase(app)
	local state, case = app.state, app.case
	if not state or not case or not app.caseActive or state.finished then return end
	if NO_SNAPSHOT[app.current or ""] then return end
	local screen = app.current
	local moduleName = app.caseModule and app.caseModule.Name
	if snapPending[state] then
		snapPending[state] = screen
		return
	end
	snapPending[state] = screen
	task.delay(0.4, function()
		local lastScreen = snapPending[state]
		snapPending[state] = nil
		if state.finished then return end
		local ok, snap = pcall(state.snapshot, state)
		if not ok then
			warn("[CommDet] snapshot failed: " .. tostring(snap))
			return
		end
		local n = 0
		for _ in state.found do n += 1 end
		data.inProgress[case.id] = {
			module = moduleName,
			screen = RESUME[lastScreen] or "Map",
			savedAt = os.time(),
			dayName = state:dayName(),
			slotName = state:slotName(),
			clues = n,
			snapshot = snap,
		}
		Progress.scheduleFlush()
	end)
end

-- The saved in-progress record of a case, or nil
function Progress.inProgress(caseId)
	return data.inProgress[caseId]
end

-- Where a resumed case should start
function Progress.resumeScreen(rec)
	return rec and RESUME[rec.screen] or "Map"
end

function Progress.clearCase(caseId)
	if data.inProgress[caseId] then
		data.inProgress[caseId] = nil
		Progress.scheduleFlush(true)
	end
end

-- Record a finished case. isBest = the player reached the case's best ending.
-- sc = Score.compute(...) for this play (optional). Returns true if it is a new best score.
function Progress.recordSolved(case, out, isBest, moduleName, sc)
	if not case or not out then return end
	local meters = {}
	local score = 0
	for k, v in out.meters or {} do
		if type(k) == "string" and type(v) == "number" then
			meters[k] = v
			score += v
		end
	end
	if isBest then score += 1000 end
	local title = out.ending and out.ending.title or "Solved"
	local old = data.solved[case.id]
	local rec = {
		ending = title, best = isBest == true, score = score, meters = meters, date = os.time(),
		plays = 1, lastEnding = title, module = moduleName,
	}
	if old then
		rec.plays = (tonumber(old.plays) or 1) + 1
		if (tonumber(old.score) or 0) > score then
			rec.ending, rec.score, rec.meters, rec.date = old.ending, old.score, old.meters, old.date
		end
		rec.best = rec.best or old.best == true
	end
	local newBest = false
	local oldBest = old and type(old.bestRun) == "table" and old.bestRun or nil
	rec.bestRun = oldBest
	if type(sc) == "table" then
		local run = {
			points = sc.points, grade = sc.grade, ending = title, reached = sc.reached, total = sc.total, hints = sc.hints,
			wrongObjections = sc.wrongObjections, falseLinks = sc.falseLinks, claimFails = sc.claimFails, date = os.time(),
		}
		rec.lastRun = run
		if not oldBest or (tonumber(oldBest.points) or 0) < run.points then
			rec.bestRun = run
			newBest = oldBest ~= nil
		end
	elseif old then
		rec.lastRun = old.lastRun
	end
	data.solved[case.id] = rec
	data.inProgress[case.id] = nil
	Progress.scheduleFlush(true)
	return newBest
end

-- Total of the best scores over the listed cases: points, maximum points, cases with a score
function Progress.totals()
	local points, scored = 0, 0
	for _, entry in ipairs(CaseList) do
		for _, r in data.solved do
			if r.module == entry.module and type(r.bestRun) == "table" then
				points += tonumber(r.bestRun.points) or 0
				scored += 1
			end
		end
	end
	return points, 100 * CaseList.count(), scored
end

function Progress.solved(caseId)
	return data.solved[caseId]
end

------------------------------------------------------------------------
-- Detective rank
------------------------------------------------------------------------
Progress.RANKS = { "Cadet", "Investigator", "Senior Investigator", "Chief Investigator" }

-- Returns rank name, rank index (1..4), solved count, total cases
function Progress.rank()
	local total = CaseList.count()
	local solved, best = 0, 0
	for _, entry in ipairs(CaseList) do
		local rec
		-- the list stores module names; solved records are keyed by case id and remember their module
		for _, r in data.solved do
			if r.module == entry.module then rec = r end
		end
		if rec then
			solved += 1
			if rec.best then best += 1 end
		end
	end
	local idx
	if solved == 0 then
		idx = 1
	elseif solved < total then
		idx = 2
	elseif best < total then
		idx = 3
	else
		idx = 4
	end
	return Progress.RANKS[idx], idx, solved, total
end

return Progress
