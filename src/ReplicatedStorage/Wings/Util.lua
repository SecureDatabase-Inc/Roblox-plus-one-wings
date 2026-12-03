local Config = require(script.Parent.Config)

local U = {}

local SUFFIX = { "", "K", "M", "B", "T", "Qa", "Qi", "Sx", "Sp", "Oc", "No", "Dc" }
function U.short(n)
	n = tonumber(n) or 0
	if n < 1000 then return tostring(math.floor(n)) end
	local i = 1
	while n >= 1000 and i < #SUFFIX do
		n = n / 1000
		i = i + 1
	end
	local s = n >= 100 and string.format("%d", math.floor(n)) or (n >= 10 and string.format("%.1f", math.floor(n * 10) / 10) or string.format("%.2f", math.floor(n * 100) / 100))
	s = s:gsub("%.?0+$", "")
	return s .. SUFFIX[i]
end

function U.commas(n)
	local s = tostring(math.floor(tonumber(n) or 0))
	local out = s:reverse():gsub("(%d%d%d)", "%1,"):reverse()
	return (out:gsub("^,", ""))
end

function U.time(sec)
	sec = math.max(0, math.floor(sec))
	local h, m, s = math.floor(sec / 3600), math.floor(sec / 60) % 60, sec % 60
	if h > 0 then return string.format("%dh %02dm", h, m) end
	return string.format("%d:%02d", m, s)
end

U.WingById, U.PetById, U.EggById, U.WorldById, U.UpgradeByKey, U.PassByKey, U.ProductByKey = {}, {}, {}, {}, {}, {}, {}
for _, w in ipairs(Config.Wings) do U.WingById[w.id] = w end
for _, p in ipairs(Config.Pets) do U.PetById[p.id] = p end
for _, e in ipairs(Config.Eggs) do U.EggById[e.id] = e end
for _, w in ipairs(Config.Worlds) do U.WorldById[w.id] = w end
for _, u in ipairs(Config.Upgrades) do U.UpgradeByKey[u.key] = u end
for _, g in ipairs(Config.GamePasses) do U.PassByKey[g.key] = g end
for _, g in ipairs(Config.Products) do U.ProductByKey[g.key] = g end

function U.rarityColor(name)
	local i = Config.RarityIndex[name] or 1
	return Config.Rarities[i].color
end

function U.upgradeCost(key, level)
	local u = U.UpgradeByKey[key]
	return math.floor(u.base * u.growth ^ level)
end

function U.rebirthCost(rebirths)
	return math.floor(Config.Rebirth.base * Config.Rebirth.growth ^ rebirths)
end

function U.questTarget(q, completed)
	return math.max(1, math.floor(q.base * q.growth ^ completed))
end

local function petBonus(entry)
	local p = U.PetById[entry.id]
	if not p then return nil, 0 end
	return p.kind, p.bonus * (entry.shiny and 1.5 or 1)
end

function U.petBonuses(data)
	local b = { power = 0, coins = 0, speed = 0 }
	local byUid = {}
	for _, pet in ipairs(data.pets or {}) do byUid[pet.uid] = pet end
	for _, uid in ipairs(data.equippedPets or {}) do
		local pet = byUid[uid]
		if pet then
			local kind, v = petBonus(pet)
			if kind then b[kind] = b[kind] + v end
		end
	end
	return b
end

function U.hasPass(data, key)
	return data.passes and data.passes[key] == true
end

function U.powerMultiplier(data, now)
	local wing = U.WingById[data.equippedWing or 1] or U.WingById[1]
	local up = (data.upgrades and data.upgrades.power or 0) * U.UpgradeByKey.power.per
	local m = wing.mult * (1 + up) * (1 + U.petBonuses(data).power) * (1 + (data.rebirths or 0) * Config.Rebirth.multPer)
	if U.hasPass(data, "double_power") then m = m * 2 end
	if U.hasPass(data, "vip") then m = m * 1.25 end
	if (data.boostUntil or 0) > (now or 0) then m = m * 2 end
	return m
end

function U.coinMultiplier(data)
	local up = (data.upgrades and data.upgrades.coins or 0) * U.UpgradeByKey.coins.per
	local m = (1 + up) * (1 + U.petBonuses(data).coins)
	if U.hasPass(data, "double_coins") then m = m * 2 end
	if U.hasPass(data, "vip") then m = m * 1.25 end
	return m
end

function U.flightSpeed(data)
	local wing = U.WingById[data.equippedWing or 1] or U.WingById[1]
	local up = (data.upgrades and data.upgrades.flight or 0) * U.UpgradeByKey.flight.per
	return (Config.Flight.baseSpeed + wing.speed + up) * (1 + U.petBonuses(data).speed)
end

function U.petSlots(data)
	return Config.PetSlotsBase + (data.upgrades and data.upgrades.slots or 0) + (U.hasPass(data, "extra_pets") and 2 or 0)
end

function U.canFly(data)
	local w = U.WingById[data.equippedWing or 1]
	return w ~= nil and w.id >= Config.Flight.minWing
end

function U.wingEarned(w, data)
	if w.wp then return (data.wp or 0) >= w.wp or (data.bestWp or 0) >= w.wp end
	if w.rebirths then return (data.rebirths or 0) >= w.rebirths end
	return false
end

function U.requirementText(w)
	if w.wp then return w.wp == 0 and "Owned from the start" or ("Reach " .. U.short(w.wp) .. " Wing Power") end
	if w.rebirths then return "Rebirth " .. w.rebirths .. " times" end
	if w.daily then return "Claim a 7-day daily streak" end
	if w.pass then return "Rainbow Wings game pass" end
	return ""
end

return U
