local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local MarketplaceService = game:GetService("MarketplaceService")
local DataStoreService = game:GetService("DataStoreService")
local HttpService = game:GetService("HttpService")

local W = ReplicatedStorage:WaitForChild("Wings")
local Config = require(W.Config)
local Util = require(W.Util)
local WingBuilder = require(W.WingBuilder)
local Net = require(script.Parent.Net)
local Data = require(script.Parent.Data)
local Map = require(script.Parent.Map)

local Game = {}
local live = {}
Game.live = live
Game.now = function() return os.time() end

local function grantCoins(player, d, amount)
	local l = live[player]
	local exact = amount * Util.coinMultiplier(d) + (l and l.coinCarry or 0)
	local whole = math.floor(exact)
	if l then l.coinCarry = exact - whole end
	d.coins = d.coins + whole
end

local function addPower(player, d, amount)
	d.wp = d.wp + amount
	d.totalWp = d.totalWp + amount
	d.stats.totalWp = d.totalWp
	if d.wp > d.bestWp then d.bestWp = d.wp end
	Game.checkWings(player, d)
end

local function stats(player, d)
	local ls = player:FindFirstChild("leaderstats")
	if not ls then
		ls = Instance.new("Folder")
		ls.Name = "leaderstats"
		local a = Instance.new("StringValue")
		a.Name = "Wing Power"
		a.Parent = ls
		local b = Instance.new("IntValue")
		b.Name = "Rebirths"
		b.Parent = ls
		ls.Parent = player
	end
	ls["Wing Power"].Value = Util.short(d.wp)
	ls.Rebirths.Value = d.rebirths
end

local function changed(player, d)
	stats(player, d)
	Data.changed(player)
end
Game.changed = changed

Data.snapshot = function(player, d)
	local now = Game.now()
	local quests = {}
	for _, q in ipairs(d.quests) do
		local def = Game.questDef(q.key)
		if def then
			local have = (d.stats[def.stat] or 0) - q.start
			table.insert(quests, { key = q.key, text = string.format(def.text, Util.short(q.target)), progress = math.min(have, q.target),
				target = q.target, coins = Game.questReward(d, def).coins, gems = def.gems })
		end
	end
	local nextDaily = d.daily.last + Config.Daily.cooldown - now
	return {
		wp = d.wp, bestWp = d.bestWp, totalWp = d.totalWp, coins = d.coins, gems = d.gems, rebirths = d.rebirths,
		wings = d.wings, equippedWing = d.equippedWing, worlds = d.worlds, world = d.world, upgrades = d.upgrades,
		pets = d.pets, equippedPets = d.equippedPets, quests = quests, settings = d.settings, tutorial = d.tutorial,
		passes = d.passes, raceBest = d.raceBest, boostLeft = math.max(0, d.boostUntil - now),
		daily = { day = d.daily.day, ready = nextDaily <= 0, wait = math.max(0, nextDaily),
			streakLost = d.daily.last > 0 and now - d.daily.last > Config.Daily.grace },
		mult = Util.powerMultiplier(d, now), coinMult = Util.coinMultiplier(d), speed = Util.flightSpeed(d),
		slots = Util.petSlots(d), rebirthCost = Util.rebirthCost(d.rebirths), canFly = Util.canFly(d),
		padMult = live[player] and live[player].padMult or 1, online = Data.online,
	}
end

function Game.checkWings(player, d)
	local best
	for _, w in ipairs(Config.Wings) do
		if not d.wings[w.id] and Util.wingEarned(w, d) then
			d.wings[w.id] = true
			d.stats.wingsUnlocked = d.stats.wingsUnlocked + 1
			best = w
		end
	end
	if best then
		local cur = Util.WingById[d.equippedWing]
		if best.mult > cur.mult then
			d.equippedWing = best.id
			Game.attachWings(player)
		end
		Net.fx(player, "wingUnlocked", { id = best.id })
	end
end

function Game.attachWings(player)
	local char = player.Character
	local d = Data.get(player)
	if not char or not d then return end
	local old = char:FindFirstChild("Wings")
	if old then old:Destroy() end
	local torso = char:FindFirstChild("UpperTorso") or char:FindFirstChild("Torso")
	if not torso then return end
	local model = WingBuilder.build(d.equippedWing, torso.CFrame * CFrame.new(0, 0.3, 0.6))
	local w = Instance.new("Weld")
	w.Part0 = torso
	w.Part1 = model.PrimaryPart
	w.C0 = CFrame.new(0, 0.3, 0.6)
	w.Parent = model.PrimaryPart
	model.Parent = char
	player:SetAttribute("Wing", d.equippedWing)
end

local function powerGain(player, d, base)
	local l = live[player]
	local pad = l and l.padMult or 1
	return math.max(1, math.floor(base * Util.powerMultiplier(d, Game.now()) * pad + 0.5))
end

function Game.train(player)
	local d = Data.get(player)
	local l = live[player]
	if not d or not l then return end
	local now = os.clock()
	if now - l.lastTap < Config.Train.cooldown * 0.9 then return end
	l.lastTap = now
	local base = 1 + (d.upgrades.training or 0) * Util.UpgradeByKey.training.per
	local gain = powerGain(player, d, base)
	addPower(player, d, gain)
	grantCoins(player, d, gain * Config.Train.coinsPerPower)
	d.stats.taps = d.stats.taps + 1
	Net.fx(player, "gain", { amount = gain, tap = true })
	if d.tutorial == 0 then d.tutorial = 1 end
	changed(player, d)
end
Net.on("Train", 8, 8, function(player) Game.train(player) end)

Net.on("EquipWing", 3, 5, function(player, id)
	local d = Data.get(player)
	id = Net.int(id, 1, 100)
	if not d or not id or not d.wings[id] then return end
	if id == d.equippedWing then return end
	d.equippedWing = id
	Game.attachWings(player)
	if live[player] and live[player].flying and not Util.canFly(d) then live[player].flying = false end
	changed(player, d)
end)

Net.on("BuyUpgrade", 6, 8, function(player, key)
	local d = Data.get(player)
	local u = Util.UpgradeByKey[Net.str(key, 16) or ""]
	if not d or not u then return end
	local level = d.upgrades[u.key] or 0
	if level >= u.max then return end
	local cost = Util.upgradeCost(u.key, level)
	if d.coins < cost then
		Net.fx(player, "deny", { text = "Not enough coins" })
		return
	end
	d.coins = d.coins - cost
	d.upgrades[u.key] = level + 1
	Net.fx(player, "bought", { text = u.name .. " " .. (level + 1) })
	changed(player, d)
end)

Net.on("UnlockWorld", 2, 3, function(player, id)
	local d = Data.get(player)
	local w = Util.WorldById[Net.int(id, 1, 20) or -1]
	if not d or not w or d.worlds[w.id] then return end
	if not d.worlds[w.id - 1] then
		Net.fx(player, "deny", { text = "Unlock " .. Util.WorldById[w.id - 1].name .. " first" })
		return
	end
	if d.coins < w.cost then
		Net.fx(player, "deny", { text = "Not enough coins" })
		return
	end
	d.coins = d.coins - w.cost
	d.worlds[w.id] = true
	Net.fx(player, "worldUnlocked", { id = w.id })
	changed(player, d)
end)

function Game.teleport(player, worldId)
	local d = Data.get(player)
	local char = player.Character
	if not d or not char or not d.worlds[worldId] or not Map.spawns then return end
	d.world = worldId
	local l = live[player]
	if l then
		l.flying = false
		l.lastPos = nil
		l.safePos = nil
		l.teleportedAt = os.clock()
	end
	char:PivotTo(CFrame.new(Map.spawns[worldId] + Vector3.new(0, 4, 0)))
	Net.fx(player, "world", { id = worldId })
	changed(player, d)
end
Net.on("Teleport", 1, 2, function(player, id)
	id = Net.int(id, 1, 20)
	if id then Game.teleport(player, id) end
end)

Net.on("Rebirth", 0.5, 1, function(player)
	local d = Data.get(player)
	if not d then return end
	local cost = Util.rebirthCost(d.rebirths)
	if d.wp < cost then
		Net.fx(player, "deny", { text = "You need " .. Util.short(cost) .. " Wing Power to rebirth" })
		return
	end
	d.rebirths = d.rebirths + 1
	d.stats.rebirths = d.rebirths
	d.wp = 0
	d.coins = 0
	d.gems = d.gems + Config.Rebirth.gemsPer * d.rebirths
	Game.checkWings(player, d)
	Net.fx(player, "rebirth", { rebirths = d.rebirths, gems = Config.Rebirth.gemsPer * d.rebirths })
	changed(player, d)
end)

local function rollPet(egg)
	local total = 0
	for _, e in ipairs(egg.pets) do total = total + e[2] end
	local r = math.random() * total
	for _, e in ipairs(egg.pets) do
		r = r - e[2]
		if r <= 0 then return e[1] end
	end
	return egg.pets[#egg.pets][1]
end

local function nearEgg(player, eggId)
	local char = player.Character
	local root = char and char:FindFirstChild("HumanoidRootPart")
	if not root then return false end
	for _, e in ipairs(Map.eggs) do
		if e.id == eggId and (root.Position - e.pos).Magnitude < 24 then return true end
	end
	return false
end

Net.on("Hatch", 1.5, 3, function(player, eggId, count)
	local d = Data.get(player)
	local egg = Util.EggById[Net.int(eggId, 1, 50) or -1]
	count = Net.int(count, 1, 3)
	if not d or not egg or not count then return end
	if not d.worlds[egg.world] or not nearEgg(player, egg.id) then return end
	if #d.pets + count > Config.PetInventoryMax then
		Net.fx(player, "deny", { text = "Your pet inventory is full" })
		return
	end
	local cost = egg.cost * count
	if (egg.currency == "gems" and d.gems or d.coins) < cost then
		Net.fx(player, "deny", { text = "Not enough " .. egg.currency })
		return
	end
	if egg.currency == "gems" then d.gems = d.gems - cost else d.coins = d.coins - cost end
	local results = {}
	for _ = 1, count do
		d.petUid = d.petUid + 1
		local pet = { id = rollPet(egg), uid = d.petUid, shiny = math.random() < Config.ShinyChance }
		table.insert(d.pets, pet)
		table.insert(results, pet)
		d.stats.hatched = d.stats.hatched + 1
		if #d.equippedPets < Util.petSlots(d) then table.insert(d.equippedPets, pet.uid) end
	end
	Game.replicatePets(player, d)
	Net.fx(player, "hatch", { egg = egg.id, pets = results })
	changed(player, d)
end)

function Game.replicatePets(player, d)
	local list = {}
	local byUid = {}
	for _, p in ipairs(d.pets) do byUid[p.uid] = p end
	for _, uid in ipairs(d.equippedPets) do
		local p = byUid[uid]
		if p then table.insert(list, { p.id, p.shiny and 1 or 0 }) end
	end
	player:SetAttribute("Pets", HttpService:JSONEncode(list))
end

local function findPet(d, uid)
	for i, p in ipairs(d.pets) do
		if p.uid == uid then return p, i end
	end
end

Net.on("EquipPet", 6, 10, function(player, uid, on)
	local d = Data.get(player)
	uid = Net.int(uid, 1, 1e9)
	if not d or not uid or type(on) ~= "boolean" or not findPet(d, uid) then return end
	local idx = table.find(d.equippedPets, uid)
	if on and not idx then
		if #d.equippedPets >= Util.petSlots(d) then
			Net.fx(player, "deny", { text = "All pet slots are full" })
			return
		end
		table.insert(d.equippedPets, uid)
	elseif not on and idx then
		table.remove(d.equippedPets, idx)
	end
	Game.replicatePets(player, d)
	changed(player, d)
end)

Net.on("EquipBestPets", 1, 2, function(player)
	local d = Data.get(player)
	if not d then return end
	local sorted = {}
	for _, p in ipairs(d.pets) do table.insert(sorted, p) end
	table.sort(sorted, function(a, b)
		local pa, pb = Util.PetById[a.id], Util.PetById[b.id]
		local va = pa.bonus * (a.shiny and 1.5 or 1) * (pa.kind == "power" and 2 or 1)
		local vb = pb.bonus * (b.shiny and 1.5 or 1) * (pb.kind == "power" and 2 or 1)
		return va > vb
	end)
	d.equippedPets = {}
	for i = 1, math.min(#sorted, Util.petSlots(d)) do table.insert(d.equippedPets, sorted[i].uid) end
	Game.replicatePets(player, d)
	changed(player, d)
end)

Net.on("DeletePet", 6, 10, function(player, uid)
	local d = Data.get(player)
	uid = Net.int(uid, 1, 1e9)
	if not d or not uid then return end
	local _, i = findPet(d, uid)
	if not i then return end
	table.remove(d.pets, i)
	local e = table.find(d.equippedPets, uid)
	if e then table.remove(d.equippedPets, e) end
	Game.replicatePets(player, d)
	changed(player, d)
end)

function Game.questDef(key)
	for _, q in ipairs(Config.Quests) do
		if q.key == key then return q end
	end
end
function Game.questReward(d, def)
	return { coins = math.floor(def.coins * (1 + d.rebirths) * (1 + (d.questsDone[def.key] or 0) * 0.5)), gems = def.gems }
end

local function newQuest(d, avoid)
	local options = {}
	for _, q in ipairs(Config.Quests) do
		local used = false
		for _, a in ipairs(d.quests) do if a.key == q.key then used = true end end
		if not used and q.key ~= avoid then table.insert(options, q) end
	end
	local q = options[math.random(1, #options)]
	return { key = q.key, start = d.stats[q.stat] or 0, target = Util.questTarget(q, d.questsDone[q.key] or 0) }
end

local function fillQuests(d, avoid)
	while #d.quests < 3 do table.insert(d.quests, newQuest(d, avoid)) end
end

Net.on("ClaimQuest", 3, 4, function(player, index)
	local d = Data.get(player)
	index = Net.int(index, 1, 3)
	if not d or not index or not d.quests[index] then return end
	local q = d.quests[index]
	local def = Game.questDef(q.key)
	if (d.stats[def.stat] or 0) - q.start < q.target then return end
	local reward = Game.questReward(d, def)
	d.coins = d.coins + reward.coins
	d.gems = d.gems + reward.gems
	d.questsDone[q.key] = (d.questsDone[q.key] or 0) + 1
	table.remove(d.quests, index)
	fillQuests(d, q.key)
	Net.fx(player, "reward", { title = "Quest complete!", coins = reward.coins, gems = reward.gems })
	changed(player, d)
end)

Net.on("ClaimDaily", 1, 2, function(player)
	local d = Data.get(player)
	if not d then return end
	local now = Game.now()
	if d.daily.last > 0 and now - d.daily.last < Config.Daily.cooldown then return end
	if d.daily.last > 0 and now - d.daily.last > Config.Daily.grace then d.daily.day = 0 end
	local day = d.daily.day % 7 + 1
	local r = Config.Daily.rewards[day]
	local scale = 1 + d.rebirths
	if r.coins then d.coins = d.coins + r.coins * scale end
	if r.gems then d.gems = d.gems + r.gems end
	if r.boost then d.boostUntil = math.max(d.boostUntil, now) + r.boost end
	if r.wing and not d.wings[r.wing] then
		d.wings[r.wing] = true
		d.stats.wingsUnlocked = d.stats.wingsUnlocked + 1
		Net.fx(player, "wingUnlocked", { id = r.wing })
	end
	d.daily.day = day
	d.daily.last = now
	Net.fx(player, "reward", { title = "Day " .. day .. " reward", coins = r.coins and r.coins * scale or nil, gems = r.gems, text = (r.boost or r.wing) and r.label or nil })
	changed(player, d)
end)

Net.on("GemShop", 1, 2, function(player, key)
	local d = Data.get(player)
	key = Net.str(key, 16)
	if not d or not key then return end
	for _, item in ipairs(Config.GemShop) do
		if item.key == key then
			if d.gems < item.gems then
				Net.fx(player, "deny", { text = "Not enough gems" })
				return
			end
			d.gems = d.gems - item.gems
			d.boostUntil = math.max(d.boostUntil, Game.now()) + item.boost
			Net.fx(player, "bought", { text = item.name })
			changed(player, d)
		end
	end
end)

Net.on("Setting", 4, 6, function(player, key, value)
	local d = Data.get(player)
	key = Net.str(key, 16)
	if d and key and d.settings[key] ~= nil and type(value) == "boolean" then
		d.settings[key] = value
		changed(player, d)
	end
end)

Net.on("Tutorial", 2, 4, function(player, step)
	local d = Data.get(player)
	step = Net.int(step, 0, 99)
	if d and step and step > d.tutorial then
		d.tutorial = step
		changed(player, d)
	end
end)

Net.on("Fly", 2, 4, function(player, on)
	local d = Data.get(player)
	local l = live[player]
	if not d or not l or type(on) ~= "boolean" then return end
	if on and not Util.canFly(d) then
		Net.fx(player, "deny", { text = "Unlock Feather Wings (100 Wing Power) to fly" })
		Net.fx(player, "flight", { on = false })
		return
	end
	l.flying = on
	player:SetAttribute("Flying", on)
	if on and d.tutorial < 3 then d.tutorial = 3 end
	changed(player, d)
end)

local receipts
pcall(function() receipts = DataStoreService:GetDataStore("WingsReceipts_v1") end)

local function ownsPass(player, pass)
	if pass.id == 0 then return false end
	local ok, owns = pcall(function() return MarketplaceService:UserOwnsGamePassAsync(player.UserId, pass.id) end)
	return ok and owns
end

local function refreshPasses(player, d)
	d.passes = {}
	for _, pass in ipairs(Config.GamePasses) do
		if ownsPass(player, pass) then d.passes[pass.key] = true end
	end
	if d.passes.rainbow_wings and not d.wings[16] then
		d.wings[16] = true
		Net.fx(player, "wingUnlocked", { id = 16 })
	end
	player:SetAttribute("VIP", d.passes.vip == true)
end

Net.on("Buy", 1, 3, function(player, kind, key)
	key = Net.str(key, 24)
	if kind == "pass" then
		local pass = key and Util.PassByKey[key]
		if pass and pass.id ~= 0 then MarketplaceService:PromptGamePassPurchase(player, pass.id) end
	elseif kind == "product" then
		local prod = key and Util.ProductByKey[key]
		if prod and prod.id ~= 0 then MarketplaceService:PromptProductPurchase(player, prod.id) end
	end
end)

MarketplaceService.PromptGamePassPurchaseFinished:Connect(function(player, _, bought)
	if not bought then return end
	local d = Data.get(player)
	if not d then return end
	refreshPasses(player, d)
	Net.fx(player, "reward", { title = "Thank you!", text = "Game pass active" })
	changed(player, d)
end)

MarketplaceService.ProcessReceipt = function(info)
	local player = Players:GetPlayerByUserId(info.PlayerId)
	local d = player and Data.get(player)
	if not d or not d._loaded then return Enum.ProductPurchaseDecision.NotProcessedYet end
	local prod
	for _, p in ipairs(Config.Products) do
		if p.id ~= 0 and p.id == info.ProductId then prod = p end
	end
	if not prod then return Enum.ProductPurchaseDecision.NotProcessedYet end
	local key = tostring(info.PlayerId) .. "_" .. tostring(info.PurchaseId)
	local first = true
	if receipts then
		local ok = pcall(function()
			receipts:UpdateAsync(key, function(old)
				if old then
					first = false
					return nil
				end
				return true
			end)
		end)
		if not ok then return Enum.ProductPurchaseDecision.NotProcessedYet end
	end
	if first then
		if prod.gems then d.gems = d.gems + prod.gems end
		if prod.boost then d.boostUntil = math.max(d.boostUntil, Game.now()) + prod.boost end
		Net.fx(player, "reward", { title = "Purchase complete", gems = prod.gems, text = prod.name })
		changed(player, d)
		Data.save(player, false)
	end
	return Enum.ProductPurchaseDecision.PurchaseGranted
end

local function setupCharacter(player, char)
	local d = Data.get(player)
	if not d then return end
	task.defer(function()
		Game.attachWings(player)
		local spawn = Map.spawns and Map.spawns[d.world]
		if spawn and d.world ~= 1 then char:PivotTo(CFrame.new(spawn + Vector3.new(0, 4, 0))) end
		if live[player] then
			live[player].lastPos = nil
			live[player].safePos = nil
			live[player].flying = false
			live[player].teleportedAt = os.clock()
		end
	end)
end

table.insert(Data.onLoaded, function(player, d)
	live[player] = { lastTap = 0, feathers = {}, flying = false, strikes = 0, padMult = 1, teleportedAt = os.clock() }
	fillQuests(d)
	refreshPasses(player, d)
	Game.checkWings(player, d)
	Game.replicatePets(player, d)
	stats(player, d)
	player.CharacterAdded:Connect(function(c) setupCharacter(player, c) end)
	if player.Character then setupCharacter(player, player.Character) end
end)

Players.PlayerRemoving:Connect(function(player) live[player] = nil end)

local function inWorld(pos, w)
	return (Vector3.new(pos.X, 0, pos.Z) - Vector3.new(w.origin.X, 0, w.origin.Z)).Magnitude < Config.WorldRadius
		and pos.Y > w.origin.Y - 260 and pos.Y < w.origin.Y + Config.Flight.maxHeightAbove
end

local passiveClock, featherClock = 0, 0
Game.step = function(dt)
	passiveClock = passiveClock + dt
	featherClock = featherClock + dt
	local now = os.clock()
	for player, l in pairs(live) do
		local d = Data.get(player)
		local char = player.Character
		local root = char and char:FindFirstChild("HumanoidRootPart")
		if d and root then
			local pos = root.Position
			local w = Util.WorldById[d.world]
			if not inWorld(pos, w) and now - (l.teleportedAt or 0) > 2 then
				l.lastPos = nil
				l.safePos = nil
				l.flying = false
				l.teleportedAt = now
				char:PivotTo(CFrame.new(Map.spawns[d.world] + Vector3.new(0, 4, 0)))
				Net.fx(player, "flight", { on = false })
				pos = root.Position
			end
			if l.lastPos and now - (l.teleportedAt or 0) > 1 then
				local delta = pos - l.lastPos
				local flat = Vector3.new(delta.X, 0, delta.Z).Magnitude
				local allowed = (Util.flightSpeed(d) * 1.35 + 30) * dt
				if flat > allowed and flat > 6 then
					l.strikes = l.strikes + 1
					if l.strikes >= 3 then
						l.strikes = 0
						local back = l.safePos or l.lastPos
						char:PivotTo(CFrame.new(back))
						pos = back
					end
				else
					l.safePos = pos
					l.strikes = math.max(0, l.strikes - 0.05)
					if l.flying then d.stats.flyDistance = d.stats.flyDistance + delta.Magnitude end
				end
			end
			l.lastPos = pos
			local pad = 1
			for _, p in ipairs(Map.pads) do
				if p.world == d.world and (Vector3.new(pos.X - p.pos.X, 0, pos.Z - p.pos.Z)).Magnitude < p.radius and math.abs(pos.Y - p.pos.Y) < 8 then
					pad = p.mult
				end
			end
			if pad ~= l.padMult then
				l.padMult = pad
				Net.fx(player, "pad", { mult = pad })
			end
		end
	end
	if passiveClock >= Config.Train.passiveEvery then
		passiveClock = passiveClock - Config.Train.passiveEvery
		for player in pairs(live) do
			local d = Data.get(player)
			if d then
				local gain = powerGain(player, d, 1)
				addPower(player, d, gain)
				grantCoins(player, d, gain * Config.Train.coinsPerPower)
				if d.passes.auto_train then
					for _ = 1, 2 do
						local g = powerGain(player, d, 1 + (d.upgrades.training or 0))
						addPower(player, d, g)
						d.stats.taps = d.stats.taps + 1
					end
				end
				Net.fx(player, "gain", { amount = gain })
				changed(player, d)
			end
		end
	end
	if featherClock >= 0.2 then
		featherClock = 0
		local t = os.clock()
		for player, l in pairs(live) do
			local d = Data.get(player)
			local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
			if d and root then
				local range = Config.Feathers.range + (d.upgrades.feathers or 0) * 2
				for _, f in ipairs(Map.feathers) do
					if f.world == d.world and (t - (l.feathers[f.id] or -1e9)) > Config.Feathers.respawn and (root.Position - f.pos).Magnitude < range then
						l.feathers[f.id] = t
						local bonus = 1 + (d.upgrades.feathers or 0) * Util.UpgradeByKey.feathers.per
						local wpGain = math.floor(Config.Feathers.basePower * Util.WorldById[d.world].pad * Util.powerMultiplier(d, Game.now()) * bonus + 0.5)
						local coins = Config.Feathers.baseCoins * Util.WorldById[d.world].pad * bonus
						addPower(player, d, wpGain)
						grantCoins(player, d, coins)
						d.stats.feathers = d.stats.feathers + 1
						Net.fx(player, "feather", { id = f.id, wp = wpGain, respawn = Config.Feathers.respawn })
						changed(player, d)
					end
				end
			end
		end
	end
end

RunService.Heartbeat:Connect(function(dt) Game.step(dt) end)

Net.answer("Leaderboards", function() return Game.boards end)
Net.answer("State", function(player)
	local d = Data.get(player)
	return d and Data.snapshot(player, d) or nil
end)

return Game
