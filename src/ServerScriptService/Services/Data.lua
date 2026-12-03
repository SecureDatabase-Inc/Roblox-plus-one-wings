local DataStoreService = game:GetService("DataStoreService")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage:WaitForChild("Wings").Config)
local Util = require(ReplicatedStorage.Wings.Util)
local Net = require(script.Parent.Net)

local Data = {}
Data.VERSION = 1
Data.profiles = {}
Data.onLoaded = {}
Data.snapshot = nil

local store
local storeOk = pcall(function()
	store = DataStoreService:GetDataStore("WingsData_v1")
end)
Data.online = storeOk

local JOB = game.JobId ~= "" and game.JobId or ("studio-" .. tostring(math.random(1, 1e9)))

function Data.defaults()
	local quests = {}
	return {
		v = Data.VERSION, wp = 0, bestWp = 0, totalWp = 0, coins = 0, gems = 0, rebirths = 0,
		wings = { [1] = true }, equippedWing = 1, worlds = { [1] = true }, world = 1,
		upgrades = {}, pets = {}, equippedPets = {}, petUid = 0,
		quests = quests, questsDone = {},
		stats = { taps = 0, feathers = 0, flyDistance = 0, races = 0, wingsUnlocked = 0, hatched = 0, rebirths = 0, totalWp = 0 },
		daily = { day = 0, last = 0 }, boostUntil = 0, passes = {}, raceBest = {},
		settings = { music = true, sfx = true, lowFx = false }, tutorial = 0,
	}
end

local function num(v, default, lo, hi)
	v = tonumber(v)
	if not v or v ~= v or v == math.huge or v == -math.huge then return default end
	if lo and v < lo then v = lo end
	if hi and v > hi then v = hi end
	return v
end

function Data.validate(raw)
	local d = Data.defaults()
	if type(raw) ~= "table" then return d end
	d.wp = num(raw.wp, 0, 0)
	d.bestWp = num(raw.bestWp, d.wp, 0)
	d.totalWp = num(raw.totalWp, 0, 0)
	d.coins = num(raw.coins, 0, 0)
	d.gems = num(raw.gems, 0, 0)
	d.rebirths = math.floor(num(raw.rebirths, 0, 0, 1e6))
	if type(raw.wings) == "table" then
		for k, v in pairs(raw.wings) do
			local id = tonumber(k)
			if v == true and id and Util.WingById[id] then d.wings[id] = true end
		end
	end
	d.equippedWing = d.wings[tonumber(raw.equippedWing) or 1] and tonumber(raw.equippedWing) or 1
	if type(raw.worlds) == "table" then
		for k, v in pairs(raw.worlds) do
			local id = tonumber(k)
			if v == true and id and Util.WorldById[id] then d.worlds[id] = true end
		end
	end
	d.world = d.worlds[tonumber(raw.world) or 1] and tonumber(raw.world) or 1
	if type(raw.upgrades) == "table" then
		for _, u in ipairs(Config.Upgrades) do
			d.upgrades[u.key] = math.floor(num(raw.upgrades[u.key], 0, 0, u.max))
		end
	end
	d.petUid = math.floor(num(raw.petUid, 0, 0))
	local seen = {}
	if type(raw.pets) == "table" then
		for _, p in ipairs(raw.pets) do
			if type(p) == "table" and Util.PetById[tonumber(p.id) or -1] and tonumber(p.uid) and not seen[p.uid] and #d.pets < Config.PetInventoryMax then
				seen[p.uid] = true
				table.insert(d.pets, { id = tonumber(p.id), uid = tonumber(p.uid), shiny = p.shiny == true })
				d.petUid = math.max(d.petUid, tonumber(p.uid))
			end
		end
	end
	if type(raw.equippedPets) == "table" then
		for _, uid in ipairs(raw.equippedPets) do
			if seen[uid] and #d.equippedPets < 8 then table.insert(d.equippedPets, uid) end
		end
	end
	if type(raw.quests) == "table" then
		for _, q in ipairs(raw.quests) do
			if type(q) == "table" and type(q.key) == "string" and #d.quests < 3 then
				table.insert(d.quests, { key = q.key, start = num(q.start, 0, 0), target = num(q.target, 1, 1) })
			end
		end
	end
	if type(raw.questsDone) == "table" then
		for k, v in pairs(raw.questsDone) do
			if type(k) == "string" then d.questsDone[k] = math.floor(num(v, 0, 0)) end
		end
	end
	if type(raw.stats) == "table" then
		for k in pairs(d.stats) do d.stats[k] = num(raw.stats[k], 0, 0) end
	end
	if type(raw.daily) == "table" then
		d.daily.day = math.floor(num(raw.daily.day, 0, 0, 7))
		d.daily.last = num(raw.daily.last, 0, 0)
	end
	d.boostUntil = num(raw.boostUntil, 0, 0)
	if type(raw.raceBest) == "table" then
		for k, v in pairs(raw.raceBest) do
			if Util.WorldById[tonumber(k) or -1] then d.raceBest[tonumber(k)] = num(v, nil, 1, 3600) end
		end
	end
	if type(raw.settings) == "table" then
		for k in pairs(d.settings) do
			if type(raw.settings[k]) == "boolean" then d.settings[k] = raw.settings[k] end
		end
	end
	d.tutorial = math.floor(num(raw.tutorial, 0, 0, 99))
	return d
end

local function encode(profile)
	local out = {}
	for k, v in pairs(profile) do
		if k ~= "passes" and k:sub(1, 1) ~= "_" then out[k] = v end
	end
	local wings, worlds, best = {}, {}, {}
	for id in pairs(profile.wings) do wings[tostring(id)] = true end
	for id in pairs(profile.worlds) do worlds[tostring(id)] = true end
	for id, t in pairs(profile.raceBest) do best[tostring(id)] = t end
	out.wings, out.worlds, out.raceBest = wings, worlds, best
	return out
end

local function retry(fn, tries)
	local last
	for i = 1, tries or 4 do
		local ok, res = pcall(fn)
		if ok then return true, res end
		last = res
		task.wait(i * 1.5)
	end
	return false, last
end

function Data.load(player)
	local key = "u_" .. player.UserId
	local profile, loaded = nil, false
	if storeOk and player.UserId > 0 then
		local stolen = false
		for attempt = 1, 4 do
			local ok, res = retry(function()
				return store:UpdateAsync(key, function(old)
					old = type(old) == "table" and old or {}
					local lock = type(old._lock) == "table" and old._lock or nil
					if lock and lock.job ~= JOB and os.time() - (tonumber(lock.t) or 0) < 120 and not stolen then
						return nil
					end
					old._lock = { job = JOB, t = os.time() }
					return old
				end)
			end, 3)
			if ok and type(res) == "table" and type(res._lock) == "table" and res._lock.job == JOB then
				profile = Data.validate(res)
				loaded = true
				break
			end
			if not ok then break end
			task.wait(4)
			if attempt == 3 then stolen = true end
		end
	end
	if not profile then
		profile = Data.defaults()
		if storeOk and player.UserId > 0 then
			Net.fx(player, "toast", { text = "Your progress could not load. Playing on a fresh save that won't be saved.", color = "E5484D" })
		end
	end
	profile._loaded = loaded
	return profile
end

function Data.save(player, release)
	local profile = Data.profiles[player]
	if not profile or not profile._loaded or not storeOk then return false end
	local key = "u_" .. player.UserId
	local payload = encode(profile)
	payload._lock = (not release) and { job = JOB, t = os.time() } or nil
	local ok = retry(function()
		store:UpdateAsync(key, function(old)
			if type(old) == "table" and type(old._lock) == "table" and old._lock.job ~= JOB then
				return nil
			end
			return payload
		end)
	end, 3)
	return ok
end

local pending = {}
function Data.changed(player)
	if pending[player] then return end
	pending[player] = true
	task.delay(0.1, function()
		pending[player] = nil
		local profile = Data.profiles[player]
		if profile and Data.snapshot and player.Parent then Net.state(player, Data.snapshot(player, profile)) end
	end)
end

function Data.get(player) return Data.profiles[player] end

local function onJoin(player)
	local profile = Data.load(player)
	if not player.Parent then return end
	Data.profiles[player] = profile
	for _, fn in ipairs(Data.onLoaded) do
		local ok, err = pcall(fn, player, profile)
		if not ok then warn("[Wings] onLoaded: " .. tostring(err)) end
	end
	player:SetAttribute("DataLoaded", true)
	Data.changed(player)
end

function Data.start()
	Players.PlayerAdded:Connect(onJoin)
	for _, p in ipairs(Players:GetPlayers()) do task.spawn(onJoin, p) end
end

Players.PlayerRemoving:Connect(function(player)
	Data.save(player, true)
	Data.profiles[player] = nil
end)

game:BindToClose(function()
	if RunService:IsStudio() and not storeOk then return end
	local left = 0
	for player in pairs(Data.profiles) do
		left = left + 1
		task.spawn(function()
			Data.save(player, true)
			left = left - 1
		end)
	end
	local t = os.clock()
	while left > 0 and os.clock() - t < 25 do task.wait(0.5) end
end)

task.spawn(function()
	while true do
		task.wait(Config.AutoSave)
		for player in pairs(Data.profiles) do task.spawn(Data.save, player, false) end
	end
end)

return Data
