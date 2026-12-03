local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local DataStoreService = game:GetService("DataStoreService")
local RunService = game:GetService("RunService")

local Config = require(ReplicatedStorage:WaitForChild("Wings").Config)
local Util = require(ReplicatedStorage.Wings.Util)
local Net = require(script.Parent.Net)
local Data = require(script.Parent.Data)
local Map = require(script.Parent.Map)
local Game = require(script.Parent.Game)

local Race = { sessions = {} }

local function hud(session, extra)
	local list = {}
	local rings = Map.rings[session.world]
	for player, r in pairs(session.players) do
		local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
		local dist = (root and rings[r.ring + 1]) and (root.Position - rings[r.ring + 1]).Magnitude or 0
		table.insert(list, { player = player, ring = r.ring, dist = dist, finished = r.finished, time = r.time })
	end
	table.sort(list, function(a, b)
		if a.finished and b.finished then return a.time < b.time end
		if a.finished ~= b.finished then return a.finished == true end
		if a.ring ~= b.ring then return a.ring > b.ring end
		return a.dist < b.dist
	end)
	local names = {}
	for i, e in ipairs(list) do names[i] = { name = e.player.DisplayName, ring = e.ring, time = e.time } end
	for i, e in ipairs(list) do
		local msg = { state = session.state, world = session.world, ring = e.ring, rings = #rings, place = i, racers = #list, nextPos = rings[e.ring + 1],
			elapsed = session.t0 and (os.clock() - session.t0) or 0, standings = names, timeLeft = session.lobbyEnd and math.max(0, session.lobbyEnd - os.clock()) or nil }
		for k, v in pairs(extra or {}) do msg[k] = v end
		Net.fx(e.player, "race", msg)
	end
	return list
end

local function finishRace(session)
	session.state = "done"
	local list = hud(session)
	for place, e in ipairs(list) do
		local d = Data.get(e.player)
		if d then
			local reward = Config.Race.rewards[math.min(place, #Config.Race.rewards)]
			if e.finished then
				local coins = math.floor(reward.coins * Util.WorldById[session.world].pad * 300 * (1 + d.rebirths) * Util.coinMultiplier(d))
				d.coins = d.coins + coins
				d.gems = d.gems + reward.gems
				d.stats.races = d.stats.races + 1
				local best = d.raceBest[session.world]
				local newBest = not best or e.time < best
				if newBest then d.raceBest[session.world] = math.floor(e.time * 100) / 100 end
				Net.fx(e.player, "raceEnd", { place = place, time = e.time, coins = coins, gems = reward.gems, newBest = newBest, racers = #list })
				if session.world == 1 and newBest then Race.submitTime(e.player, e.time) end
			else
				Net.fx(e.player, "raceEnd", { place = place, dnf = true, racers = #list })
			end
			Game.changed(e.player, d)
		end
		e.player:SetAttribute("Racing", nil)
	end
	Race.sessions[session.world] = nil
end

local function startRace(session)
	session.state = "countdown"
	local start = Map.raceStart[session.world]
	local i = 0
	for player in pairs(session.players) do
		local char = player.Character
		local root = char and char:FindFirstChild("HumanoidRootPart")
		if root then
			i = i + 1
			local l = Game.live[player]
			if l then
				l.teleportedAt = os.clock()
				l.lastPos = nil
				l.safePos = nil
			end
			char:PivotTo(CFrame.new(start + Vector3.new((i - 1) % 6 * 4 - 10, 6, -math.floor((i - 1) / 6) * 5)))
			root.Anchored = true
		end
	end
	for n = Config.Race.countdown, 1, -1 do
		hud(session, { count = n })
		task.wait(1)
	end
	for player in pairs(session.players) do
		local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
		if root then root.Anchored = false end
	end
	session.state = "racing"
	session.t0 = os.clock()
	hud(session, { go = true })
end

function Race.join(player, worldId)
	local d = Data.get(player)
	if not d or d.world ~= worldId or player:GetAttribute("Racing") then return end
	if not Util.canFly(d) then
		Net.fx(player, "deny", { text = "You need Feather Wings to race" })
		return
	end
	local s = Race.sessions[worldId]
	if s and s.state ~= "lobby" then return end
	if not s then
		s = { world = worldId, state = "lobby", players = {}, lobbyEnd = os.clock() + Config.Race.lobbyTime }
		Race.sessions[worldId] = s
		task.delay(Config.Race.lobbyTime, function()
			if Race.sessions[worldId] == s and s.state == "lobby" then
				local n = 0
				for _ in pairs(s.players) do n = n + 1 end
				if n == 0 then
					Race.sessions[worldId] = nil
				else
					startRace(s)
				end
			end
		end)
	end
	s.players[player] = { ring = 0, finished = false }
	player:SetAttribute("Racing", worldId)
	hud(s)
end

function Race.leave(player)
	for _, s in pairs(Race.sessions) do
		if s.players[player] then
			s.players[player] = nil
			player:SetAttribute("Racing", nil)
			local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
			if root then root.Anchored = false end
			Net.fx(player, "raceEnd", { left = true })
		end
	end
end
Net.on("LeaveRace", 1, 2, Race.leave)
Players.PlayerRemoving:Connect(Race.leave)

RunService.Heartbeat:Connect(function()
	for player, l in pairs(Game.live) do
		local d = Data.get(player)
		local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
		if d and root and not player:GetAttribute("Racing") then
			local gate = Map.raceStart[d.world]
			if gate and (root.Position - gate).Magnitude < 9 and not l.raceCooldown then
				l.raceCooldown = true
				task.delay(3, function() l.raceCooldown = nil end)
				Race.join(player, d.world)
			end
		end
	end
	for world, s in pairs(Race.sessions) do
		if s.state == "racing" then
			local rings = Map.rings[world]
			local allDone = true
			for player, r in pairs(s.players) do
				local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
				if not r.finished and root then
					local target = rings[r.ring + 1]
					if target and (root.Position - target).Magnitude < Config.Race.ringRadius + 2 then
						r.ring = r.ring + 1
						Net.fx(player, "ring", { ring = r.ring, rings = #rings })
						if r.ring >= #rings then
							r.finished = true
							r.time = os.clock() - s.t0
						end
					end
				end
				if not r.finished then allDone = false end
			end
			if allDone or os.clock() - s.t0 > Config.Race.timeLimit then
				finishRace(s)
			elseif math.floor((os.clock() - s.t0) * 4) ~= s.lastHud then
				s.lastHud = math.floor((os.clock() - s.t0) * 4)
				hud(s)
			end
		end
	end
end)

local stores = {}
pcall(function()
	stores.power = DataStoreService:GetOrderedDataStore("WingsTotalPower_v1")
	stores.rebirths = DataStoreService:GetOrderedDataStore("WingsRebirths_v1")
	stores.race = DataStoreService:GetOrderedDataStore("WingsRaceTime_v1")
end)

function Race.submitTime(player, t)
	if not stores.race then return end
	pcall(function()
		stores.race:UpdateAsync(tostring(player.UserId), function(old)
			local cs = math.floor(t * 100)
			if old and old <= cs then return nil end
			return cs
		end)
	end)
end

local names = {}
local function nameOf(id)
	if names[id] then return names[id] end
	local p = Players:GetPlayerByUserId(id)
	if p then names[id] = p.DisplayName return names[id] end
	local ok, n = pcall(function() return Players:GetNameFromUserIdAsync(id) end)
	names[id] = ok and n or ("Player" .. id)
	return names[id]
end

local function readBoard(key, ascending, fmt)
	local out = {}
	local s = stores[key]
	if not s then return out end
	local ok, page = pcall(function() return s:GetSortedAsync(ascending, 10):GetCurrentPage() end)
	if ok and page then
		for i, e in ipairs(page) do out[i] = { name = nameOf(tonumber(e.key) or 0), value = fmt(e.value) } end
	end
	return out
end

local function refreshBoards()
	for player in pairs(Game.live) do
		local d = Data.get(player)
		if d and player.UserId > 0 then
			pcall(function()
				if stores.power then stores.power:SetAsync(tostring(player.UserId), math.floor(math.min(d.totalWp, 9e15))) end
				if stores.rebirths then stores.rebirths:SetAsync(tostring(player.UserId), d.rebirths) end
			end)
		end
	end
	Game.boards = {
		power = readBoard("power", false, function(v) return Util.short(v) end),
		rebirths = readBoard("rebirths", false, function(v) return tostring(v) end),
		race = readBoard("race", true, function(v) return string.format("%.2f s", v / 100) end),
	}
	local map = workspace:FindFirstChild("Map")
	if map then
		for _, b in ipairs(map:GetDescendants()) do
			if b.Name == "Board" and b:GetAttribute("Board") then
				local rows = Game.boards[b:GetAttribute("Board")] or {}
				local lines = {}
				for i, r in ipairs(rows) do lines[i] = string.format("%d.  %s   %s", i, r.name, r.value) end
				b.BoardGui.List.Text = #lines > 0 and table.concat(lines, "\n") or (Data.online and "No scores yet" or "Publish the game to enable leaderboards")
			end
		end
	end
end

task.spawn(function()
	task.wait(5)
	while true do
		refreshBoards()
		task.wait(60)
	end
end)
Race.refreshBoards = refreshBoards

return Race
