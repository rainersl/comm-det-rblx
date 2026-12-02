-- Comm-Det: saved progress (server side).
-- RemoteFunctions in ReplicatedStorage.CommDetRemotes:
--   SaveProgress(data) -> true (will be written to the DataStore) / false (kept for this session only, or rejected)
--   LoadProgress()     -> data | nil
-- DataStore "CommDet_v1", key "u" .. userId. At most one write per player every 6 seconds
-- (the latest data is kept and written later), UpdateAsync with retries, a final save on
-- PlayerRemoving and BindToClose. If DataStores are unavailable (Studio without API access)
-- or the player's data could not be loaded, data stays in memory for the session.
local Players = game:GetService("Players")
local DataStoreService = game:GetService("DataStoreService")
local HttpService = game:GetService("HttpService")

local SaveService = {}

local STORE_NAME = "CommDet_v1"
local MAX_BYTES = 200 * 1024
local WRITE_GAP = 6        -- seconds between two DataStore writes for one player
local RETRIES = 3
local CALL_GAP = 0.5       -- minimum seconds between two SaveProgress calls from one player

local store = nil          -- DataStore, or false when unavailable
local sessions = {}        -- [userId] = session

local function getStore()
	if store == nil then
		local ok, result = pcall(function()
			return DataStoreService:GetDataStore(STORE_NAME)
		end)
		store = ok and result or false
		if not ok then
			warn("[CommDet] DataStores unavailable, progress is kept for this session only: " .. tostring(result))
		end
	end
	return store
end

local function keyFor(userId)
	return "u" .. tostring(userId)
end

-- Runs fn with retries and backoff. Gives up at once on errors that will not go away.
local function withRetries(fn)
	local lastErr
	for attempt = 1, RETRIES do
		local ok, result = pcall(fn)
		if ok then
			return true, result
		end
		lastErr = tostring(result)
		if string.find(lastErr, "StudioAccessToApisNotAllowed", 1, true)
			or string.find(lastErr, "403", 1, true)
			or string.find(lastErr, "not allowed", 1, true) then
			break
		end
		if attempt < RETRIES then
			task.wait(attempt * 2)
		end
	end
	return false, lastErr
end

local function getSession(userId)
	local s = sessions[userId]
	if not s then
		s = {
			data = nil,          -- latest data (plain table)
			loaded = false,
			loading = false,
			persist = false,     -- true: the DataStore works and this player's data was loaded
			dirty = false,
			writing = false,
			scheduled = false,
			lastWrite = -math.huge,
			lastCall = -math.huge,
		}
		sessions[userId] = s
	end
	return s
end

local function ensureLoaded(userId, s)
	if s.loaded then return end
	if s.loading then
		local t0 = os.clock()
		while s.loading and os.clock() - t0 < 30 do
			task.wait(0.1)
		end
		return
	end
	s.loading = true
	local ds = getStore()
	if ds then
		local ok, result = withRetries(function()
			return ds:GetAsync(keyFor(userId))
		end)
		if ok then
			if type(result) == "table" and s.data == nil then
				s.data = result
			end
			s.persist = true
		else
			-- do not overwrite data we could not read
			warn("[CommDet] could not load progress for " .. tostring(userId) .. ": " .. tostring(result))
			s.persist = false
		end
	end
	s.loaded = true
	s.loading = false
end

-- Keep every solved case: a save from a client never removes a solved record,
-- and the better result (higher score) is kept.
local function merge(old, new)
	if type(old) ~= "table" or type(old.solved) ~= "table" then
		return new
	end
	if type(new) ~= "table" then
		return old
	end
	local out = table.clone(new)
	out.solved = type(new.solved) == "table" and table.clone(new.solved) or {}
	for id, rec in old.solved do
		if type(rec) == "table" then
			local cur = out.solved[id]
			if type(cur) ~= "table" then
				out.solved[id] = rec
			else
				local merged = table.clone(cur)
				if (tonumber(rec.score) or 0) > (tonumber(cur.score) or 0) then
					merged.ending, merged.score, merged.meters, merged.date = rec.ending, rec.score, rec.meters, rec.date
				end
				merged.best = cur.best == true or rec.best == true
				-- the best scored run is never lost
				local a, b = cur.bestRun, rec.bestRun
				if type(b) == "table" and (type(a) ~= "table" or (tonumber(b.points) or 0) > (tonumber(a.points) or 0)) then
					merged.bestRun = b
				end
				merged.plays = math.max(tonumber(cur.plays) or 1, tonumber(rec.plays) or 1)
				out.solved[id] = merged
			end
		end
	end
	return out
end

local function write(userId, s)
	if not s.persist or not s.dirty or s.writing or s.data == nil then
		return false
	end
	local ds = getStore()
	if not ds then return false end
	s.writing = true
	s.dirty = false
	s.lastWrite = os.clock()
	local payload = s.data
	local ok, err = withRetries(function()
		return ds:UpdateAsync(keyFor(userId), function(old)
			return merge(old, payload)
		end)
	end)
	s.writing = false
	if not ok then
		s.dirty = true
		warn("[CommDet] could not save progress for " .. tostring(userId) .. ": " .. tostring(err))
	end
	return ok
end

local function scheduleWrite(userId, s)
	if s.scheduled then return end
	s.scheduled = true
	local wait = math.max(0, s.lastWrite + WRITE_GAP - os.clock())
	task.delay(wait, function()
		s.scheduled = false
		if sessions[userId] ~= s then return end
		if s.writing then
			scheduleWrite(userId, s)
			return
		end
		write(userId, s)
		if s.dirty and sessions[userId] == s then
			scheduleWrite(userId, s)
		end
	end)
end

-- Final save for a player (waits for a running write first)
local function finalSave(userId)
	local s = sessions[userId]
	if not s then return end
	local t0 = os.clock()
	while s.writing and os.clock() - t0 < 20 do
		task.wait(0.1)
	end
	if s.dirty then
		write(userId, s)
	end
end

local function onSave(player, data)
	if type(data) ~= "table" then return false end
	local s = getSession(player.UserId)
	local now = os.clock()
	if now - s.lastCall < CALL_GAP then
		return false
	end
	s.lastCall = now
	-- size check, and a clean copy that only holds JSON data
	local okEncode, json = pcall(HttpService.JSONEncode, HttpService, data)
	if not okEncode or type(json) ~= "string" or #json > MAX_BYTES then
		return false
	end
	local okDecode, clean = pcall(HttpService.JSONDecode, HttpService, json)
	if not okDecode or type(clean) ~= "table" then
		return false
	end
	ensureLoaded(player.UserId, s)
	if sessions[player.UserId] ~= s then return false end -- left while loading
	s.data = clean
	s.dirty = true
	if s.persist then
		scheduleWrite(player.UserId, s)
		return true
	end
	return false
end

local function onLoad(player)
	local s = getSession(player.UserId)
	ensureLoaded(player.UserId, s)
	return s.data
end

-- Debug menu: wipe a player's saved progress (caseId = nil: everything; otherwise one case).
-- Bypasses merge(), which would otherwise keep every solved case. Returns ok, persisted.
function SaveService.reset(userId, caseId)
	local s = getSession(userId)
	ensureLoaded(userId, s)
	local t0 = os.clock()
	while s.writing and os.clock() - t0 < 20 do
		task.wait(0.1)
	end
	local function strip(d)
		if caseId == nil or type(d) ~= "table" then
			return { v = 1, solved = {}, inProgress = {} }
		end
		local out = table.clone(d)
		out.solved = type(d.solved) == "table" and table.clone(d.solved) or {}
		out.inProgress = type(d.inProgress) == "table" and table.clone(d.inProgress) or {}
		out.solved[caseId] = nil
		out.inProgress[caseId] = nil
		return out
	end
	s.data = strip(s.data)
	s.dirty = false
	if not s.persist then
		return true, false
	end
	local ds = getStore()
	if not ds then return true, false end
	s.writing = true
	local ok, err = withRetries(function()
		return ds:UpdateAsync(keyFor(userId), function(old)
			return strip(old)
		end)
	end)
	s.writing = false
	s.lastWrite = os.clock()
	if not ok then
		warn("[CommDet] could not reset progress for " .. tostring(userId) .. ": " .. tostring(err))
	end
	return ok, ok
end

function SaveService.init(remotesFolder)
	local saveRemote = Instance.new("RemoteFunction")
	saveRemote.Name = "SaveProgress"
	saveRemote.Parent = remotesFolder
	local loadRemote = Instance.new("RemoteFunction")
	loadRemote.Name = "LoadProgress"
	loadRemote.Parent = remotesFolder

	saveRemote.OnServerInvoke = function(player, data)
		local ok, result = pcall(onSave, player, data)
		if not ok then
			warn("[CommDet] SaveProgress error: " .. tostring(result))
			return false
		end
		return result == true
	end
	loadRemote.OnServerInvoke = function(player)
		local ok, result = pcall(onLoad, player)
		if not ok then
			warn("[CommDet] LoadProgress error: " .. tostring(result))
			return nil
		end
		return result
	end

	Players.PlayerRemoving:Connect(function(player)
		local userId = player.UserId
		pcall(finalSave, userId)
		sessions[userId] = nil
	end)

	game:BindToClose(function()
		local pending = 0
		for userId in sessions do
			pending += 1
			task.spawn(function()
				pcall(finalSave, userId)
				pending -= 1
			end)
		end
		local t0 = os.clock()
		while pending > 0 and os.clock() - t0 < 25 do
			task.wait(0.1)
		end
	end)

	task.defer(getStore)
end

return SaveService
