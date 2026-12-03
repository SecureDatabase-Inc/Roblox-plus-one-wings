local C = {}

local function hex(h) return Color3.fromHex(h) end

C.Palette = {
	Sky = hex("3FB0FF"), SkyDeep = hex("2563D8"), Navy = hex("10224A"), Ink = hex("0B1630"), White = hex("FFFFFF"),
	Gold = hex("F2B51D"), Magenta = hex("D6337A"), Mint = hex("2BD99F"), Red = hex("E5484D"), Panel = hex("F4FAFF"),
	Muted = hex("5E7299"),
}

C.Rarities = {
	{ name = "Common", color = hex("B8C4D6") }, { name = "Uncommon", color = hex("5BD46B") },
	{ name = "Rare", color = hex("3FA2FF") }, { name = "Epic", color = hex("A855F7") },
	{ name = "Legendary", color = hex("F2B51D") }, { name = "Mythical", color = hex("FF5C8A") },
	{ name = "Divine", color = hex("FFFFFF") }, { name = "Secret", color = hex("1A1A1A") },
}
C.RarityIndex = {}
for i, r in ipairs(C.Rarities) do C.RarityIndex[r.name] = i end

C.Images = {
	wings = "rbxassetid://88674740615730", pets = "rbxassetid://115211929513826", shop = "rbxassetid://99284622478163",
	upgrades = "rbxassetid://83212497108734", quests = "rbxassetid://91290980101055",
}

C.Music = {
	spawn = "rbxassetid://9047876673",
	valley = "rbxassetid://1842414898",
	golden = "rbxassetid://1843404009",
	frozen = "rbxassetid://9046740461",
	volcano = "rbxassetid://1845149698",
	shadow = "rbxassetid://1840776993",
	celestial = "rbxassetid://9045934037",
	galaxy = "rbxassetid://9046476113",
	race = "rbxassetid://1847683499",
}

C.Train = { cooldown = 0.2, coinsPerPower = 0.2, passiveEvery = 1 }
C.Flight = { baseSpeed = 42, accel = 3.5, verticalSpeed = 32, minWing = 2, maxHeightAbove = 520 }

C.Wings = {
	{ id = 1, name = "Starter Wings", rarity = "Common", wp = 0, mult = 1, speed = 0, style = "feather", size = 0.8,
		colors = { "E9EEF5", "C4CFDF", "FFFFFF" }, desc = "Every legend starts small." },
	{ id = 2, name = "Feather Wings", rarity = "Common", wp = 100, mult = 1.5, speed = 4, style = "feather", size = 0.95,
		colors = { "FFFFFF", "BFE3FF", "FFFFFF" }, desc = "Soft white feathers. Unlocks flight." },
	{ id = 3, name = "Swift Wings", rarity = "Uncommon", wp = 500, mult = 2, speed = 10, style = "swift", size = 1.05,
		colors = { "6EE7B7", "1FA67A", "B5FFE4" }, desc = "Swept back for speed." },
	{ id = 4, name = "Golden Wings", rarity = "Rare", wp = 2500, mult = 3, speed = 14, style = "feather", size = 1.15,
		colors = { "FFD34D", "C98A0B", "FFF1B8" }, desc = "Polished gold that catches the sun." },
	{ id = 5, name = "Flame Wings", rarity = "Rare", wp = 10000, mult = 4.5, speed = 18, style = "flame", size = 1.25,
		colors = { "FF7A1A", "E5341D", "FFD27A" }, desc = "They never stop burning." },
	{ id = 6, name = "Frost Wings", rarity = "Epic", wp = 40000, mult = 6.5, speed = 22, style = "crystal", size = 1.35,
		colors = { "A9E8FF", "4FB3E8", "EFFFFF" }, desc = "Shards of living ice." },
	{ id = 7, name = "Shadow Wings", rarity = "Epic", wp = 150000, mult = 9, speed = 26, style = "bat", size = 1.45,
		colors = { "2B2040", "7A3CF0", "B48CFF" }, desc = "Woven from the dark between stars." },
	{ id = 8, name = "Angel Wings", rarity = "Legendary", wp = 500000, mult = 13, speed = 30, style = "angel", size = 1.6,
		colors = { "FFFFFF", "FFE9A8", "FFF6D8" }, desc = "A halo and a choir's hush." },
	{ id = 9, name = "Demon Wings", rarity = "Legendary", wp = 1500000, mult = 18, speed = 34, style = "bat", size = 1.7,
		colors = { "5A0F14", "E5341D", "FF8A5C" }, desc = "Leathery, burning at the edges." },
	{ id = 10, name = "Celestial Wings", rarity = "Mythical", wp = 5000000, mult = 26, speed = 38, style = "angel", size = 1.85,
		colors = { "9BE7FF", "5B6CFF", "E5F8FF" }, desc = "Blessed by the sky temple." },
	{ id = 11, name = "Galaxy Wings", rarity = "Mythical", wp = 15000000, mult = 38, speed = 44, style = "galaxy", size = 2.0,
		colors = { "1B1450", "7A5CFF", "FF7AE5" }, desc = "A night sky you can wear." },
	{ id = 12, name = "Divine Wings", rarity = "Divine", wp = 50000000, mult = 55, speed = 50, style = "angel", size = 2.2,
		colors = { "FFF8E1", "F2B51D", "FFFFFF" }, desc = "The last feather of the first dawn." },
	{ id = 13, name = "Phoenix Wings", rarity = "Secret", rebirths = 3, mult = 20, speed = 40, style = "flame", size = 1.9,
		colors = { "FF3D7F", "FF9F1A", "FFE14D" }, desc = "Rebirth 3 times. Rise from your own ashes." },
	{ id = 14, name = "Void Wings", rarity = "Secret", rebirths = 10, mult = 80, speed = 56, style = "galaxy", size = 2.3,
		colors = { "050509", "2DE2E6", "8AFCFF" }, desc = "Rebirth 10 times. Nothing shines like nothing." },
	{ id = 15, name = "Dawn Wings", rarity = "Rare", daily = 7, mult = 3.5, speed = 16, style = "swift", size = 1.2,
		colors = { "FF9A8B", "FFC371", "FFF0E0" }, desc = "Claim 7 daily rewards in a row." },
	{ id = 16, name = "Rainbow Wings", rarity = "Mythical", pass = "rainbow_wings", mult = 30, speed = 46, style = "swift", size = 1.8,
		colors = { "FF5C8A", "5BD46B", "3FA2FF" }, rainbow = true, desc = "Game pass exclusive. Every colour at once." },
}

C.Worlds = {
	{ id = 1, key = "spawn", name = "Sky Haven", cost = 0, pad = 1, origin = Vector3.new(0, 120, 0),
		ground = "6FCF5A", rock = "8B6B4A", accent = "3FB0FF", sky = "8FD3FF", fog = "CDEBFF", music = "spawn" },
	{ id = 2, key = "valley", name = "Green Valley", cost = 250, pad = 2, origin = Vector3.new(3000, 160, 0),
		ground = "58C24A", rock = "7A5B3C", accent = "2BD99F", sky = "9BE4C8", fog = "D9F5E8", music = "valley" },
	{ id = 3, key = "golden", name = "Golden Kingdom", cost = 6000, pad = 4, origin = Vector3.new(6000, 200, 0),
		ground = "E8C766", rock = "A57A35", accent = "F2B51D", sky = "FFE0A3", fog = "FFF1D6", music = "golden" },
	{ id = 4, key = "frozen", name = "Frozen Sky", cost = 50000, pad = 8, origin = Vector3.new(9000, 240, 0),
		ground = "EEF6FF", rock = "8FA6C4", accent = "7FD8FF", sky = "B8E4FF", fog = "E6F5FF", music = "frozen" },
	{ id = 5, key = "volcano", name = "Volcanic World", cost = 400000, pad = 16, origin = Vector3.new(12000, 280, 0),
		ground = "4A3A36", rock = "2A1F1D", accent = "FF6A1A", sky = "FF9A6B", fog = "FFC9A8", music = "volcano" },
	{ id = 6, key = "shadow", name = "Shadow Realm", cost = 3000000, pad = 32, origin = Vector3.new(15000, 320, 0),
		ground = "2E2747", rock = "17132A", accent = "9B6BFF", sky = "3B2C66", fog = "4D3D80", music = "shadow" },
	{ id = 7, key = "celestial", name = "Celestial Heaven", cost = 20000000, pad = 64, origin = Vector3.new(18000, 360, 0),
		ground = "FFF7E0", rock = "E6D3A3", accent = "FFD34D", sky = "FFF3C4", fog = "FFFBEA", music = "celestial" },
	{ id = 8, key = "galaxy", name = "Galaxy Dimension", cost = 150000000, pad = 128, origin = Vector3.new(21000, 400, 0),
		ground = "241A4D", rock = "120C2B", accent = "FF7AE5", sky = "0B0820", fog = "1B1440", music = "galaxy" },
}
C.WorldRadius = 420

C.Pets = {
	{ id = 1, name = "Puff Bunny", rarity = "Common", kind = "power", bonus = 0.1, color = "FFFFFF", shape = "bunny" },
	{ id = 2, name = "Sky Chick", rarity = "Common", kind = "speed", bonus = 0.08, color = "FFE066", shape = "bird" },
	{ id = 3, name = "Cloud Cat", rarity = "Uncommon", kind = "coins", bonus = 0.15, color = "D6E9FF", shape = "cat" },
	{ id = 4, name = "Leaf Fox", rarity = "Common", kind = "power", bonus = 0.18, color = "6CCB5F", shape = "fox" },
	{ id = 5, name = "Moss Turtle", rarity = "Uncommon", kind = "coins", bonus = 0.25, color = "3E8E5C", shape = "turtle" },
	{ id = 6, name = "Valley Owl", rarity = "Rare", kind = "power", bonus = 0.4, color = "A0703C", shape = "bird" },
	{ id = 7, name = "Gold Pup", rarity = "Uncommon", kind = "power", bonus = 0.55, color = "F2C94C", shape = "dog" },
	{ id = 8, name = "Royal Lion", rarity = "Rare", kind = "coins", bonus = 0.7, color = "E0A43A", shape = "cat" },
	{ id = 9, name = "Crown Dragon", rarity = "Epic", kind = "power", bonus = 1.2, color = "FFD34D", shape = "dragon" },
	{ id = 10, name = "Snow Seal", rarity = "Uncommon", kind = "coins", bonus = 1.0, color = "EAF4FF", shape = "seal" },
	{ id = 11, name = "Ice Penguin", rarity = "Rare", kind = "speed", bonus = 0.5, color = "2F4A6B", shape = "bird" },
	{ id = 12, name = "Frost Wolf", rarity = "Epic", kind = "power", bonus = 2.2, color = "BFE6FF", shape = "dog" },
	{ id = 13, name = "Magma Slime", rarity = "Rare", kind = "power", bonus = 3.0, color = "FF6A1A", shape = "slime" },
	{ id = 14, name = "Ember Bat", rarity = "Epic", kind = "speed", bonus = 0.9, color = "B3261E", shape = "bat" },
	{ id = 15, name = "Lava Golem", rarity = "Legendary", kind = "power", bonus = 6.0, color = "4A3A36", shape = "golem" },
	{ id = 16, name = "Shade Imp", rarity = "Rare", kind = "coins", bonus = 4.0, color = "6B4BCF", shape = "bat" },
	{ id = 17, name = "Night Raven", rarity = "Epic", kind = "power", bonus = 9.0, color = "1E1A33", shape = "bird" },
	{ id = 18, name = "Void Wisp", rarity = "Legendary", kind = "power", bonus = 15.0, color = "9B6BFF", shape = "slime" },
	{ id = 19, name = "Halo Kitten", rarity = "Epic", kind = "coins", bonus = 12.0, color = "FFF6D8", shape = "cat" },
	{ id = 20, name = "Seraph Dove", rarity = "Legendary", kind = "power", bonus = 26.0, color = "FFFFFF", shape = "bird" },
	{ id = 21, name = "Sun Spirit", rarity = "Mythical", kind = "power", bonus = 45.0, color = "FFD34D", shape = "slime" },
	{ id = 22, name = "Comet Fox", rarity = "Legendary", kind = "speed", bonus = 2.5, color = "FF7AE5", shape = "fox" },
	{ id = 23, name = "Nebula Dragon", rarity = "Mythical", kind = "power", bonus = 80.0, color = "7A5CFF", shape = "dragon" },
	{ id = 24, name = "Star Whale", rarity = "Divine", kind = "power", bonus = 150.0, color = "2DE2E6", shape = "whale" },
}

C.Eggs = {
	{ id = 1, world = 1, name = "Cloud Egg", cost = 100, currency = "coins", pets = { { 1, 60 }, { 2, 30 }, { 3, 10 } } },
	{ id = 2, world = 2, name = "Leaf Egg", cost = 1200, currency = "coins", pets = { { 4, 60 }, { 5, 32 }, { 6, 8 } } },
	{ id = 3, world = 3, name = "Royal Egg", cost = 25000, currency = "coins", pets = { { 7, 62 }, { 8, 30 }, { 9, 8 } } },
	{ id = 4, world = 4, name = "Frost Egg", cost = 200000, currency = "coins", pets = { { 10, 60 }, { 11, 32 }, { 12, 8 } } },
	{ id = 5, world = 5, name = "Magma Egg", cost = 1500000, currency = "coins", pets = { { 13, 64 }, { 14, 30 }, { 15, 6 } } },
	{ id = 6, world = 6, name = "Shadow Egg", cost = 12000000, currency = "coins", pets = { { 16, 64 }, { 17, 30 }, { 18, 6 } } },
	{ id = 7, world = 7, name = "Halo Egg", cost = 90000000, currency = "coins", pets = { { 19, 65 }, { 20, 30 }, { 21, 5 } } },
	{ id = 8, world = 8, name = "Cosmic Egg", cost = 700000000, currency = "coins", pets = { { 22, 70 }, { 23, 27 }, { 24, 3 } } },
	{ id = 9, world = 1, name = "Gem Egg", cost = 75, currency = "gems", pets = { { 6, 50 }, { 9, 30 }, { 12, 15 }, { 15, 5 } } },
}
C.ShinyChance = 1 / 40
C.PetInventoryMax = 60
C.PetSlotsBase = 3

C.Upgrades = {
	{ key = "power", name = "Wing Power", desc = "+25% Wing Power per level", base = 100, growth = 1.6, max = 50, per = 0.25 },
	{ key = "training", name = "Training Efficiency", desc = "+1 to every tap per level", base = 200, growth = 1.7, max = 25, per = 1 },
	{ key = "flight", name = "Flight Speed", desc = "+4 studs/s flying speed per level", base = 150, growth = 1.55, max = 30, per = 4 },
	{ key = "feathers", name = "Feather Collector", desc = "+20% feather rewards and +2 studs pickup range", base = 120, growth = 1.6, max = 20, per = 0.2 },
	{ key = "coins", name = "Coin Multiplier", desc = "+15% coins per level", base = 250, growth = 1.65, max = 40, per = 0.15 },
	{ key = "slots", name = "Pet Slots", desc = "+1 pet you can equip", base = 5000, growth = 8, max = 3, per = 1 },
}

C.Rebirth = { base = 10000, growth = 2.5, multPer = 0.5, gemsPer = 10 }

C.Feathers = { perWorld = 26, respawn = 30, baseCoins = 5, basePower = 3, range = 7 }

C.Race = { rings = 9, lobbyTime = 8, countdown = 3, timeLimit = 120, ringRadius = 16,
	rewards = { { coins = 3, gems = 5 }, { coins = 2, gems = 3 }, { coins = 1.5, gems = 2 }, { coins = 1, gems = 1 } } }

C.Daily = {
	cooldown = 20 * 3600, grace = 48 * 3600,
	rewards = {
		{ coins = 500, label = "500 Coins" }, { gems = 10, label = "10 Gems" }, { coins = 2500, label = "2,500 Coins" },
		{ boost = 600, label = "2x Wing Power, 10 min" }, { gems = 25, label = "25 Gems" }, { coins = 15000, label = "15,000 Coins" },
		{ gems = 50, wing = 15, label = "50 Gems + Dawn Wings" },
	},
}

C.Quests = {
	{ key = "power", text = "Earn %s Wing Power", stat = "totalWp", base = 200, growth = 3, coins = 150, gems = 2 },
	{ key = "feathers", text = "Collect %s feathers", stat = "feathers", base = 10, growth = 1.6, coins = 200, gems = 2 },
	{ key = "fly", text = "Fly %s studs", stat = "flyDistance", base = 2000, growth = 1.8, coins = 250, gems = 3 },
	{ key = "race", text = "Finish %s races", stat = "races", base = 1, growth = 1.5, coins = 400, gems = 5 },
	{ key = "wing", text = "Unlock %s new wings", stat = "wingsUnlocked", base = 1, growth = 1.3, coins = 300, gems = 4 },
	{ key = "hatch", text = "Hatch %s pets", stat = "hatched", base = 3, growth = 1.7, coins = 300, gems = 3 },
	{ key = "rebirth", text = "Rebirth %s times", stat = "rebirths", base = 1, growth = 1.2, coins = 1000, gems = 15 },
	{ key = "train", text = "Train %s times", stat = "taps", base = 100, growth = 2, coins = 120, gems = 1 },
}

C.GemShop = {
	{ key = "boost15", name = "2x Wing Power (15 min)", gems = 30, boost = 900 },
	{ key = "boost60", name = "2x Wing Power (1 hour)", gems = 100, boost = 3600 },
}

C.GamePasses = {
	{ key = "vip", name = "VIP", id = 0, desc = "+25% Wing Power, +25% coins and a VIP tag." },
	{ key = "double_power", name = "Double Wing Power", id = 0, desc = "Every +1 becomes +2, forever." },
	{ key = "double_coins", name = "Double Coins", id = 0, desc = "2x coins from everything." },
	{ key = "extra_pets", name = "+2 Pet Slots", id = 0, desc = "Equip two more pets." },
	{ key = "auto_train", name = "Auto Train", id = 0, desc = "Trains for you twice a second." },
	{ key = "rainbow_wings", name = "Rainbow Wings", id = 0, desc = "Exclusive colour-shifting wings." },
}
C.Products = {
	{ key = "gems_100", name = "100 Gems", id = 0, gems = 100 },
	{ key = "gems_500", name = "500 Gems", id = 0, gems = 500 },
	{ key = "boost_30", name = "2x Wing Power (30 min)", id = 0, boost = 1800 },
}

C.AutoSave = 90
return C
