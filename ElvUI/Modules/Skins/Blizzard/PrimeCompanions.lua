local E, L, V, P, G = unpack(select(2, ...))
local S = E and E.GetModule and E:GetModule("Skins")
if not S then return end

local function SkinsEnabled()
	local priv = E.private or {}
	local skins = priv.skins or {}
	local blizz = skins.blizzard or {}
	if skins.enable == false then return false end
	if blizz.enable == false then return false end
	return true
end

local function LoadPrimeCompanions()
	if E.private and E.private.skins and E.private.skins.prime and (E.private.skins.prime.enable == false or E.private.skins.prime.primeCompanions == false) then return end
	if not SkinsEnabled() or not SpellBookFrame then return end

	local floor, max, min, abs, cos, sin, pi = math.floor, math.max, math.min, math.abs, math.cos, math.sin, math.pi
	local char = string.char
	local ru = GetLocale() == "ruRU"
	local function tr(a, b) return ru and a or b end

	local blankTex = (E and E.media and E.media.blankTex) or "Interface\\Buttons\\WHITE8x8"
	local hasPrimeArt = (type(GetAddOnInfo) == "function" and GetAddOnInfo("PrimeMicroMenu") ~= nil)
	local coinTex = hasPrimeArt and "Interface\\AddOns\\PrimeMicroMenu\\Art\\Spellbook\\Journal\\Coin" or "Interface\\Icons\\INV_Misc_Coin_01"

	-- Интеграция с внутриигровым магазином WoW Prime (C_StoreSecure)
	local storeCache = {}
	local storeRequested = false
	local function StoreAPIs()
		local store = _G.C_StoreSecure
		local types = _G.Enum and _G.Enum.Store
		if not (store and types and types.CollectionType and types.Category and types.CurrencyType
			and store.GetNumCollectionProducts and store.GetCollectionProductID and store.GetProductInfo
			and store.GetStoreFrame and store.SetSelectedCategory and store.GetSelectedCategory
			and _G.C_StorePublic and _G.C_StorePublic.IsEnabled) then
			return nil
		end
		local cat = types.Category.Collections
		local mounts, pets = types.CollectionType.Mount, types.CollectionType.Pet
		local coins = types.CurrencyType.Bonus
		if not (cat and mounts and pets and coins) then return nil end
		return store, cat, mounts, pets, coins
	end

	local function StoreKeyOf(sub, mounts, cat, p)
		if not (p and p.categoryID == cat and p.subCategoryID == sub and p.itemID) then return nil end
		if sub == mounts then
			if type(_G.PRIME_ShopCardSpell) == "function" then
				return _G.PRIME_ShopCardSpell(p.itemID)
			end
			if p.spellID and p.spellID > 0 then return p.spellID end
			return p.itemID
		end
		return p.itemID
	end

	local function StoreListed(coins, p)
		return p and p.currencyType == coins and p.price and p.price > 0
			and not p.isUnavailable and not p.noPurchaseCanGift
	end

	local function StoreCatalogue(isPet)
		local store, cat, mounts, pets, coins = StoreAPIs()
		if not store or not _G.C_StorePublic.IsEnabled() then return nil end
		local sub = isPet and pets or mounts
		local count = store.GetNumCollectionProducts(sub)
		if not count or count == 0 then
			storeCache[sub] = nil
			if not storeRequested and type(store.GetProductList) == "function" then
				storeRequested = true
				pcall(store.GetProductList)
			end
			return nil
		end
		local list = storeCache[sub]
		if not list or list.count ~= count or list.currency ~= _G.PRIME_STORE_PRICE_CURRENCY then
			list = { count = count, currency = _G.PRIME_STORE_PRICE_CURRENCY, keys = {} }
			for i = 1, count do
				local id = store.GetCollectionProductID(sub, i)
				local p = id and store.GetProductInfo(id)
				local k = StoreKeyOf(sub, mounts, cat, p)
				if k and k ~= 0 then
					if not list[k] then list.keys[#list.keys + 1] = k end
					local ownedProd = store.PrimeIsProductOwned and store.PrimeIsProductOwned(id)
					if not list[k] or (StoreListed(coins, p) and ((not ownedProd) or not StoreListed(coins, store.GetProductInfo(list[k])))) then
						list[k] = id
					end
				end
			end
			storeCache[sub] = list
		end
		return list, store, cat, mounts, pets, coins, sub
	end

	local function GetStoreProducts(isPet)
		local list, store, cat, mounts, _, coins, sub = StoreCatalogue(isPet)
		local products = {}
		if not list then return products end
		for _, key in ipairs(list.keys) do
			local id = list[key]
			local p = store.GetProductInfo(id)
			if StoreKeyOf(sub, mounts, cat, p) == key and StoreListed(coins, p) then
				products[key] = { item = p.itemID, creature = (p.modelType == 2 and p.modelID) or nil }
			end
		end
		return products
	end

	local function LookupStoreOffer(isPet, key, includeOwned)
		if not key or key == 0 then return nil end
		local list, store, cat, mounts, _, coins, sub = StoreCatalogue(isPet)
		local id = list and list[key]
		local p = id and store.GetProductInfo(id)
		local ownedProd = id and store.PrimeIsProductOwned and store.PrimeIsProductOwned(id)
		if StoreKeyOf(sub, mounts, cat, p) ~= key or not StoreListed(coins, p) or ((not includeOwned) and ownedProd) then
			return nil
		end
		return id, p.price, p.originalPrice
	end

	local function GetVisibleListing(e)
		if e and e.product and not e.owned then
			return LookupStoreOffer(e.pet, e.key, true)
		end
		return nil
	end

	local function GetBuyOffer(e)
		if not e or not e.product or e.owned or e.loot == 16 then return nil end
		local currency = _G.Enum and _G.Enum.Store and _G.Enum.Store.CurrencyType
		if e.currency and e.currency ~= 0 and not (currency and e.currency == currency.Bonus) then return nil end
		return LookupStoreOffer(e.pet, e.key, false)
	end

	local function OpenStoreOffer(isPet, key, expectedID)
		if InCombatLockdown() then
			UIErrorsFrame:AddMessage(ERR_NOT_IN_COMBAT, 1.0, 0.1, 0.1, 1.0)
			return
		end
		local store, cat, mounts, pets = StoreAPIs()
		if not store then return end
		local sub = isPet and pets or mounts
		storeCache[sub] = nil
		local id = LookupStoreOffer(isPet, key, false)
		if not id or (expectedID and id ~= expectedID) then return end
		local frame = store.GetStoreFrame()
		if not frame then return end
		if CollectionsJournal and CollectionsJournal:IsShown() then
			HideUIPanel(CollectionsJournal)
		end
		if not frame:IsShown() then ShowUIPanel(frame) end
		if not frame:IsShown() or not store.SetSelectedCategory(cat, sub) then return end
		local curCat, curSub = store.GetSelectedCategory()
		if curCat ~= cat or curSub ~= sub then return end
		local page = frame.GetPage and frame:GetPage(cat)
		if not (page and page:IsVisible() and page.Paginator and page.Paginator.SetPage
			and page.productsPerRow and page.numRows and page.GetSubCategoryIndex
			and page:GetSubCategoryIndex() == sub) then return end
		local perPage = page.productsPerRow * page.numRows
		if page.CanRefreshList and page:CanRefreshList() then perPage = perPage - 1 end
		if perPage < 1 then return end
		local cards = page.primeCards
		local total = (cards and #cards) or store.GetNumCollectionProducts(sub) or 0
		for i = 1, total do
			local card = cards and cards[i]
			local found = (card and card.productID) or store.GetCollectionProductID(sub, i)
			if card and card.variants and page.PrimeSelectStyle and page.UpdateProducts and found ~= id then
				for _, variant in ipairs(card.variants) do
					if variant.productID == id then
						page:PrimeSelectStyle(card, id)
						page:UpdateProducts()
						found = id
						break
					end
				end
			end
			if found == id then
				page.Paginator:SetPage(math.ceil(i / perPage))
				return
			end
		end
	end

	local function CreatePriceTag(parent, height)
		local f = CreateFrame("Frame", nil, parent)
		f:SetSize(84, height or 14)
		f:Hide()

		local coin = f:CreateTexture(nil, "ARTWORK")
		coin:SetSize(12, 12)
		coin:SetPoint("LEFT", f, "LEFT", 0, 0)
		coin:SetTexture(coinTex)
		if not hasPrimeArt then coin:SetTexCoord(0.08, 0.92, 0.08, 0.92) end
		f.coin = coin

		local old = f:CreateFontString(nil, "OVERLAY")
		old:FontTemplate(nil, 9.5)
		old:SetTextColor(0.68, 0.65, 0.60)
		old:SetPoint("LEFT", coin, "RIGHT", 3, 0)
		f.old = old

		local strike = f:CreateTexture(nil, "OVERLAY")
		strike:SetHeight(1)
		strike:SetTexture(blankTex)
		strike:SetVertexColor(0.90, 0.84, 0.72, 0.95)
		strike:SetPoint("LEFT", old, "LEFT", -1, 0)
		strike:SetPoint("RIGHT", old, "RIGHT", 1, 0)
		strike:Hide()
		f.strike = strike

		local cur = f:CreateFontString(nil, "OVERLAY")
		cur:FontTemplate(nil, 10.5)
		cur:SetPoint("LEFT", coin, "RIGHT", 3, 0)
		f.cur = cur

		function f:SetPrice(amount, was)
			if not amount then
				self:Hide()
				return
			end
			local isSale = (was ~= nil and was > amount)
			if isSale then
				self.old:SetText(tostring(was))
				self.old:Show()
				self.strike:Show()
				self.cur:ClearAllPoints()
				self.cur:SetPoint("LEFT", self.old, "RIGHT", 4, 0)
				self.cur:SetTextColor(0.42, 0.95, 0.42)
			else
				self.old:SetText("")
				self.old:Hide()
				self.strike:Hide()
				self.cur:ClearAllPoints()
				self.cur:SetPoint("LEFT", self.coin, "RIGHT", 3, 0)
				self.cur:SetTextColor(1, 0.82, 0)
			end
			self.cur:SetText(tostring(amount))
			local totalW = 12 + 3 + (isSale and ((self.old:GetStringWidth() or 14) + 4) or 0) + (self.cur:GetStringWidth() or 18) + 2
			self:SetWidth(totalW)
			self:Show()
		end
		return f
	end

	local TWO_BYTE_LOWER = { ["\208\129"] = "\209\145" }
	for byte = 128, 158 do
		if byte ~= 151 then TWO_BYTE_LOWER["\195"..char(byte)] = "\195"..char(byte + 32) end
	end
	for byte = 144, 159 do
		TWO_BYTE_LOWER["\208"..char(byte)] = "\208"..char(byte + 32)
	end
	for byte = 160, 175 do
		TWO_BYTE_LOWER["\208"..char(byte)] = "\209"..char(byte - 32)
	end

	local function FoldCase(text)
		if not text then return "" end
		return (text:gsub("[\195\208][\128-\191]", TWO_BYTE_LOWER):lower():gsub("ё", "е"))
	end

	local function CleanText(text)
		if type(text) ~= "string" then return "" end
		return (text:gsub("|[cC]%x%x%x%x%x%x%x%x", ""):gsub("|[rR]", ""):gsub("|n", "\n"):gsub("\r", ""))
	end

	-- Калиброванные пресеты камер 3D-моделей из Prime UI
	local MESH_FIT = {
		bearmount = { -0.65, 0, 0 },
		elitegryphon = { -1.35, 0, -0.46 },
		armoredridingundeaddrake = { -7.95, 0, 2.28 },
		broommount = { -1.15, 0, 0.78, rise = 0.10 },
		burnthippogryph = { -2, 0, -0.08 },
		celestialhorse_nonflying = { -0.54, 0, 0 },
		celestialserpentmount = { -4.1, 0, -0.17 },
		companiondrake = { -7.1, 0, -0.5 },
		dragondeepholmmount = { -7.4, 0, 2.36 },
		dragonhawkmount = { -4.65, 0, -0.18 },
		dreadravenwarbirdfelmount = { -16.3, -0.25, 0.56 },
		elitegryphonarmored = { -1.15, 0.22, -0.62 },
		gryphon_skeletal_mount = { -1.28, 0, -0.36 },
		hippogryphmount = { -0.86, 0.13, -0.11 },
		mdprotodrakemount = { -7.2, 0, -0.55 },
		naaru = { -5.8, 0, 0.15 },
		netherdrake = { -8.8, 0, 2.57 },
		netherdrakeelite = { -7.95, 0, 2.38 },
		onyxiamount = { -7, 0, 2.35 },
		onyxpanther = { -2.4, 0.33, -0.1 },
		pandarenserpentgod = { -5.45, 0, 0.45 },
		pandarenserpentmount_lightning = { -4.85, 0, 0.35 },
		protodragon_razorscale_mount = { -4.7, 0, -0.96 },
		ravengod = { -3.6, 0, -1 },
		ridingnetherray = { -5.8, 0.56, 0.27 },
		ridingundeaddrake = { -7.6, 0, 2.27 },
		ridingwyvern = { -5.05, 0, -1.55 },
		ridingwyvernarmored = { -4.85, 0, -1.45 },
		rocketmount = { -7.35, 0, -0.64 },
		rocketmount2 = { -8, 0, -0.6 },
		stormcrowmount_solar = { -1, 0, -0.22 },
		swiftwindsteed_mount = { -0.68, 0, -0.15 },
	}

	local PET_MESH_FIT = {
		babylich = { -4.35, 0, 0.55 },
		chinesedragon = { -5.4, -0.14, 0.28 },
		cupid = { -1.5, 0, 0.19 },
		dragonhawk = { -5.15, 0, -0.28 },
		dragonkite = { -5.55, 0.12, -2.94, rise = 0.50 },
		eagle = { -0.12, 1.85, 0.04, depthY = true },
		felbat = { -2.4, 0, 0.06 },
		frostwyrmpet = { -2.55, 0, -0.81 },
		ghostlyskullpet = { -2.77, 0, 0.08, 1.25 },
		manafiend = { -0.95, 0, 0.06 },
		moth = { -5.4, 0.08, -0.95 },
		netherray = { -5, 0.22, -0.32 },
		owl = { -2.55, 0, -0.35 },
		parrot = { -2.8, 0, -0.41 },
		phoenixpet = { -7.15, 0, -0.68 },
		protodragon = { -19, -1.23, -1.64, 1.38, rise = 0.08 },
		sporebat = { -2.45, 0.16, 0.75 },
		ud_ts_kite = { -5.55, 0.38, -2.83, rise = 0.53 },
		wisp = { -1.1, 0, 0.02 },
		wyvernpet = { -2.48, 0, -0.1 },
	}

	local MOUNT_FIT = {
		[18545] = { -12.85, 0, -3.18 },
		[57003] = { -3.8, 0, -0.81 },
	}

	local CRITTER_FIT = {
		[7394] = { 0, 0, -0.085, 0.27 },
		[7567] = { 0.65, 0, -0.54 },
		[17254] = { 0.25, 0, -0.4 },
		[20408] = { -0.8, 0, -0.26 },
		[29089] = { 0, 0, 0.68, 0.42 },
		[40624] = { -20, 0, -3.45, 1.58, rise = 0.17 },
		[33238] = { -0.85, 0, 0 },
		[33239] = { -0.85, 0, 0 },
		[34031] = { -3, 0, -0.35 },
		[33194] = { -0.65, 0, 0 },
		[32841] = { -0.65, 0, 0 },
		[100100] = { -0.65, 0, 0 },
		[50009] = { -0.65, 0, 0 },
	}

	local function FitPreview(stage, id, isPet)
		local file = stage.GetModel and stage:GetModel()
		local mesh = type(file) == "string" and file:lower():match("([^/\\]+)%.m2$")
		if isPet then
			return CRITTER_FIT[id] or (mesh and PET_MESH_FIT[mesh])
		end
		return MOUNT_FIT[id] or (mesh and MESH_FIT[mesh])
	end

	local function GetStarStore()
		if type(_G.PrimeNativeViewSettings) == "table" then
			_G.PrimeNativeViewSettings.bookStars = _G.PrimeNativeViewSettings.bookStars or {}
			return _G.PrimeNativeViewSettings.bookStars
		end
		E.private.skins = E.private.skins or {}
		E.private.skins.blizzard = E.private.skins.blizzard or {}
		E.private.skins.blizzard.primeStars = E.private.skins.blizzard.primeStars or {}
		return E.private.skins.blizzard.primeStars
	end

	local function MakeToken(isPet, key)
		return (isPet and "CRITTER" or "MOUNT")..(type(key) == "number" and string.format("%.0f", key) or tostring(key or ""))
	end

	local function FindCompanionIndex(isPet, spellID)
		if not spellID then return nil, nil end
		local mode = isPet and "CRITTER" or "MOUNT"
		for i = 1, (GetNumCompanions(mode) or 0) do
			local _, _, id, _, active = GetCompanionInfo(mode, i)
			if id == spellID then return i, active end
		end
		return nil, nil
	end

	local PRICE_LABELS = { ["Цена"] = true, ["Стоимость"] = true, Price = true, Cost = true }

	local function CollapseRows(rows, products)
		local list, exact, opposite = {}, {}, {}
		local faction = UnitFactionGroup and UnitFactionGroup("player")
		local side = (faction == "Alliance" and 1) or (faction == "Horde" and 2) or nil

		local function priority(e)
			return (e.owned and 8 or 0) + (products[e.key] and 4 or 0) + (side and e.side == side and 2 or 0) + (e.source and e.source ~= "" and 1 or 0)
		end

		local function merge(idx, e)
			local a = list[idx]
			if priority(e) > priority(a) then
				a, e = e, a
				list[idx] = a
			end
			a.star = a.star or e.star
			if a.pref == nil then a.pref = e.pref end
			if not a.desc or a.desc == "" then a.desc = e.desc end
			if e.source and e.source ~= "" and e.source ~= a.source then
				a.source = (a.source or "").."\n"..e.source
			end
			if not a.key or a.key == 0 then a.key = e.key end
		end

		for _, e in ipairs(rows) do
			local id = tostring(e.spell)..":"..tostring(e.creature or 0)
			local idx = exact[id]
			if idx then
				merge(idx, e)
			else
				list[#list + 1] = e
				exact[id] = #list
			end
		end

		local result = {}
		for i, e in ipairs(list) do
			local twin = false
			if e.side == 1 or e.side == 2 then
				local k = e.sort..":"..tostring(e.icon):lower()
				local j = opposite[k]
				local a = j and list[j]
				if a and a.side ~= e.side and a.spell ~= e.spell
					and not ((a.owned or products[a.key]) and (e.owned or products[e.key])) then
					merge(j, e)
					opposite[k] = nil
					twin = true
				else
					opposite[k] = i
				end
			end
			if not twin then result[#result + 1] = i end
		end
		for i, j in ipairs(result) do result[i] = list[j] end
		return result
	end

	local function AttachStoreProducts(list, products, isPet)
		local byKey, byCreature, unique = {}, {}, {}
		if isPet then
			for key, p in pairs(products) do
				local id = p.creature
				if id and id > 0 then
					if unique[id] == nil then unique[id] = key else unique[id] = false end
				end
			end
		end
		for _, e in ipairs(list) do
			local p = products[e.key]
			if p and (not byKey[e.key] or e.creature == p.creature) then byKey[e.key] = e end
			if isPet and e.creature and unique[e.creature] then
				local id = e.creature
				if byCreature[id] == nil then byCreature[id] = e else byCreature[id] = false end
			end
		end
		for key, p in pairs(products) do
			local e = byKey[key] or (isPet and p.creature and byCreature[p.creature])
			if e and (not e.key or e.key == 0 or e.key == key) then
				e.key = key
				e.product = true
				e.creature = e.creature or p.creature
			else
				local name, icon, spell
				if not isPet then
					spell = key
					name, _, icon = GetSpellInfo(spell)
				end
				name = name or (GetItemInfo and GetItemInfo(p.item)) or ("№ "..tostring(p.item))
				icon = icon or (GetItemIcon and GetItemIcon(p.item)) or "Interface\\Icons\\INV_Misc_QuestionMark"
				list[#list + 1] = {
					pet = isPet,
					key = key,
					spell = spell,
					creature = p.creature,
					product = true,
					name = name,
					sort = FoldCase(name),
					icon = icon,
					owned = false,
					token = isPet and ("CRITTERitem"..tostring(key)) or ("MOUNT"..tostring(key)),
				}
			end
		end
	end

	local function ReadRoster(isPet)
		local stars = GetStarStore()
		local known, seen, list, owners = {}, {}, {}, {}
		local mode = isPet and "CRITTER" or "MOUNT"

		for i = 1, (GetNumCompanions(mode) or 0) do
			local creature, name, spell, icon, active = GetCompanionInfo(mode, i)
			if spell then
				known[spell] = { creature = creature, name = name, spell = spell, icon = icon, active = active }
			end
		end

		local function add(e)
			if not e.spell then return end
			local k = known[e.spell]
			local sName, _, sIcon = GetSpellInfo(e.spell)
			e.name = e.name or (k and k.name) or sName
			if not e.name or e.name == "" then e.name = "№ "..e.spell end
			seen[e.spell] = true
			e.icon = e.icon or (k and k.icon) or sIcon or "Interface\\Icons\\INV_Misc_QuestionMark"
			local creature = tonumber(e.creature)
			if creature and creature <= 0 then creature = nil end
			e.creature = creature or (k and k.creature)
			e.owned = e.owned and true or false

			if k then
				local score = (creature and creature == k.creature and 4 or 0) + (e.name == k.name and 2 or 0) + (e.owned and 1 or 0)
				local prior = owners[e.spell]
				if not prior or score > prior.score then
					if prior then
						prior.entry.owned = false
						prior.entry.active = nil
						prior.entry.star = false
					end
					owners[e.spell] = { score = score, entry = e }
					e.owned = true
					e.active = k.active
				else
					e.owned = false
				end
			end

			e.pet = isPet
			e.token = MakeToken(isPet, e.hash or e.spell)
			e.pref = stars[e.token]
			e.sort = FoldCase(e.name)
			list[#list + 1] = e
		end

		if isPet and C_PetJournal and C_PetJournal.GetNumPets and C_PetJournal.GetPetInfoByIndex and C_PetJournal.GetPetInfoByPetID then
			local api = C_PetJournal
			for i = 1, (api.GetNumPets() or 0) do
				local _, id, _, owned, star, name, icon, _, spell = api.GetPetInfoByIndex(i)
				if id then
					local _, has, fav, title, pic, _, loot, currency, _, npc, s, item, source, desc = api.GetPetInfoByPetID(id)
					add({
						name = title or name,
						spell = s or spell,
						icon = pic or icon,
						owned = owned or has,
						star = star or fav,
						creature = npc,
						key = item,
						source = source,
						desc = desc,
						loot = loot,
						currency = currency,
					})
				end
			end
		elseif (not isPet) and type(_G.COLLECTION_MOUNTDATA) == "table" and next(_G.COLLECTION_MOUNTDATA) ~= nil then
			local aliases = { [312182] = "Волшебная метла", [306742] = "Награды за Ивенты" }
			for _, d in ipairs(_G.COLLECTION_MOUNTDATA) do
				local name, icon = d.spellName, d.spellTexture
				if not name and not GetSpellInfo(d.spellID) then
					name = GetItemInfo(d.itemID or 0) or aliases[d.spellID]
					icon = icon or "Interface\\Icons\\Ability_Mount_RidingHorse"
				end
				add({
					spell = d.spellID,
					key = d.spellID,
					creature = d.creatureID,
					star = d.isFavorite,
					hash = d.hash,
					name = name,
					icon = icon,
					habitat = d.inhabitType,
					side = d.factionSide,
					source = d.priceText,
					desc = d.descriptionText,
					loot = d.lootType,
					currency = d.currency,
				})
			end
		end

		for id, k in pairs(known) do
			if not seen[id] then add(k) end
		end

		local products = GetStoreProducts(isPet)
		list = CollapseRows(list, products)
		AttachStoreProducts(list, products, isPet)

		for _, e in ipairs(list) do
			if e.pref ~= nil then e.star = e.pref end
			e.star = (e.owned and e.star) and true or false
			e.shop = e.product and true or false

			local lines, used = {}, {}
			for line in CleanText(e.source):gmatch("[^\n]+") do
				local s = line:match("^%s*(.-)%s*$")
				if s:find("Магазин", 1, true) or s:find("Shop:", 1, true) then
					e.shop = true
				elseif s ~= "" and not (e.owned and PRICE_LABELS[s:match("^([^:]-)%s*:")]) then
					s = s:gsub("^(Достижение:%s*)(.+),%s*%2$", "%1%2")
					if not used[s] then
						lines[#lines + 1] = s
						used[s] = true
					end
				end
			end
			e.source = table.concat(lines, "\n")
			e.desc = CleanText(e.desc)
			e.group = (lines[1] and lines[1]:match("^([^:]+):")) or (e.shop and tr("Магазин", "Shop") or tr("Другое", "Other"))
			e.label = (lines[1] and lines[1]:gsub("^.-:%s*", "")) or (e.shop and tr("Магазин", "Shop") or (e.owned and tr("В коллекции", "Collected") or tr("Источник не указан", "Unknown source")))
			e.search = FoldCase((e.name.." "..e.source.." "..(e.shop and "Магазин" or "").." "..e.desc):gsub("|T.-|t", ""))
		end

		table.sort(list, function(a, b)
			if a.owned ~= b.owned then return a.owned end
			if a.sort == b.sort then return a.token < b.token end
			return a.sort < b.sort
		end)

		return list
	end

	local function ToggleFavorite(e)
		if not (e and e.owned) then return end
		e.star = not e.star
		local stars = GetStarStore()
		stars[e.token] = e.star
		if e.pet then
			if C_PetJournal and C_PetJournal.SetFavorite and e.spell then
				pcall(C_PetJournal.SetFavorite, e.spell, e.star)
			end
		else
			if type(_G.COLLECTION_MOUNTDATA) == "table" then
				for _, row in ipairs(_G.COLLECTION_MOUNTDATA) do
					if row.spellID == e.spell then
						row.isFavorite = e.star
					end
				end
			end
			if e.hash and SendAddonMessage and UnitName("player") then
				local prefix = e.star and "ACMSG_C_M_ADD_TO_FAVORITES" or "ACMSG_C_M_REMOVE_FROM_FAVORITES"
				pcall(SendAddonMessage, prefix, tostring(e.hash), "WHISPER", UnitName("player"))
			end
		end
	end

	local function SummonOrDismiss(e, action)
		if not (e and e.owned) then return end
		if InCombatLockdown() then
			UIErrorsFrame:AddMessage(ERR_NOT_IN_COMBAT, 1.0, 0.1, 0.1, 1.0)
			return
		end
		local idx, active = FindCompanionIndex(e.pet, e.spell)
		if not idx then return end
		local mode = e.pet and "CRITTER" or "MOUNT"
		if action == "drag" then
			PickupCompanion(mode, idx)
		elseif action == "toggle" and active then
			DismissCompanion(mode)
		else
			CallCompanion(mode, idx)
		end
	end

	local function SummonRandom(isPet, list)
		if InCombatLockdown() then
			UIErrorsFrame:AddMessage(ERR_NOT_IN_COMBAT, 1.0, 0.1, 0.1, 1.0)
			return
		end
		if not isPet and IsMounted and IsMounted() then
			Dismount()
			return
		end
		local favs, owned = {}, {}
		for _, e in ipairs(list or {}) do
			if e.owned and FindCompanionIndex(isPet, e.spell) then
				owned[#owned + 1] = e
				if e.star then favs[#favs + 1] = e end
			end
		end
		local pool = (#favs > 0) and favs or owned
		if not isPet and #pool > 0 then
			local fly = (not IsFlyableArea) or IsFlyableArea()
			local swim = (not IsSwimming) or IsSwimming()
			local suitable = {}
			for _, e in ipairs(pool) do
				if (e.habitat ~= 2 or fly) and (e.habitat ~= 4 or swim) then
					suitable[#suitable + 1] = e
				end
			end
			if #suitable > 0 then pool = suitable end
		end
		if #pool > 0 then
			local pick = pool[math.random(#pool)]
			SummonOrDismiss(pick, "summon")
		else
			UIErrorsFrame:AddMessage(isPet and tr("Сначала изучите спутника.", "Learn a companion first.")
				or tr("Сначала изучите транспорт.", "Learn a mount first."), 1, 0.82, 0)
		end
	end

	local BOOK_W = 550
	local BOOK_H = 525
	local VISIBLE_ROWS = 7
	local ROW_H = 48

	local state = {
		active = false,
		mode = nil, -- BOOKTYPE_MOUNT | BOOKTYPE_COMPANION
		isPet = false,
		data = {},
		rows = {},
		chosen = nil,
		prefs = {
			[BOOKTYPE_MOUNT] = { scope = 1, query = "", groups = false, store = false, stars = false, folded = {}, scroll = 0, selected = nil },
			[BOOKTYPE_COMPANION] = { scope = 1, query = "", groups = false, store = false, stars = false, folded = {}, scroll = 0, selected = nil },
		},
	}

	local ui = nil
	local UpdateView, RefreshList, UpdateDetail
	local dimmedChildren = {}

	local function ShouldKeepChild(child)
		if not child then return true end
		if child == SpellBookFrame.backdrop
			or (ui and child == ui.root)
			or child == _G["ElvUI_PrimeSpellbook"]
			or child == _G["ElvUI_PrimeProfessions"]
			or child == _G["PrimeRetinueFrame"]
			or child == _G["PrimeRetinueTab"]
			or child == _G["PrimeRetinueTabCover"] then
			return true
		end
		local name = child.GetName and child:GetName()
		if type(name) == "string" and name:find("^SpellBookFrameTabButton%d+$") then
			return true
		end
		return false
	end

	local function SetNativeCompanionWidgetsHidden(hidden)
		local inCombat = InCombatLockdown()
		if hidden then
			if not inCombat and SpellBookCompanionsFrame and SpellBookCompanionsFrame:IsShown() then
				SpellBookCompanionsFrame:Hide()
			end
			for i = 1, SpellBookFrame:GetNumChildren() do
				local child = select(i, SpellBookFrame:GetChildren())
				if child and not ShouldKeepChild(child) then
					if dimmedChildren[child] == nil then
						dimmedChildren[child] = {
							alpha = child.GetAlpha and child:GetAlpha() or 1,
							mouse = child.IsMouseEnabled and child:IsMouseEnabled() or false,
						}
					end
					if child.SetAlpha then child:SetAlpha(0) end
					if not inCombat and child.EnableMouse then child:EnableMouse(false) end
				end
			end
			if SpellBookFrame.TitleText then SpellBookFrame.TitleText:SetAlpha(0) end
			if SpellBookCloseButton then
				SpellBookCloseButton:SetAlpha(0)
				if not inCombat then SpellBookCloseButton:EnableMouse(false) end
			end
			if not inCombat then
				if SpellBookPrevPageButton then SpellBookPrevPageButton:Hide() end
				if SpellBookNextPageButton then SpellBookNextPageButton:Hide() end
			end
			if SpellBookPageText then SpellBookPageText:SetAlpha(0) end
		else
			for child, saved in pairs(dimmedChildren) do
				if child then
					if child.SetAlpha then child:SetAlpha(saved.alpha or 1) end
					if not inCombat and child.EnableMouse then child:EnableMouse(saved.mouse) end
				end
				if not inCombat then dimmedChildren[child] = nil end
			end
			if SpellBookFrame.TitleText then SpellBookFrame.TitleText:SetAlpha(1) end
			if SpellBookCloseButton then
				SpellBookCloseButton:SetAlpha(1)
				if not inCombat then SpellBookCloseButton:EnableMouse(true) end
			end
			if SpellBookPageText then SpellBookPageText:SetAlpha(1) end
		end
	end

	local function FilterData()
		local opts = state.prefs[state.mode]
		local rows, groups, names = {}, {}, {}
		local total, owned, stars = 0, 0, 0
		local first, selected = nil, nil
		local q = FoldCase(opts.query or "")

		for _, e in ipairs(state.data) do
			total = total + 1
			if e.owned then owned = owned + 1 end
			if e.star then stars = stars + 1 end

			local scopeOK = (opts.scope == 1) or ((opts.scope == 2) == e.owned)
			local starOK = (not opts.stars) or e.star
			local storeOK = (not opts.store) or e.product or e.shop
			local queryOK = (q == "") or (e.search and e.search:find(q, 1, true) ~= nil)

			if scopeOK and starOK and storeOK and queryOK then
				if opts.groups then
					if not groups[e.group] then
						groups[e.group] = {}
						names[#names + 1] = e.group
					end
					local g = groups[e.group]
					g[#g + 1] = e
				else
					rows[#rows + 1] = e
				end
			end
		end

		if opts.groups then
			table.sort(names)
			for _, gName in ipairs(names) do
				local g = groups[gName]
				rows[#rows + 1] = { heading = gName, count = #g }
				if not opts.folded[gName] then
					for _, e in ipairs(g) do rows[#rows + 1] = e end
				end
			end
		end

		for _, r in ipairs(rows) do
			if r.token then
				if not first then first = r end
				if r.token == opts.selected then selected = r end
			end
		end

		return rows, selected or first, total, owned, stars
	end

	local function BuildUI()
		if not InCombatLockdown() and (SpellBookFrame:GetFrameLevel() or 0) > 60 then
			SpellBookFrame:SetFrameLevel(10)
			if SpellBookFrame.backdrop then
				SpellBookFrame.backdrop:SetFrameLevel(9)
			end
		end
		local root = CreateFrame("Frame", "ElvUI_PrimeCompanions", SpellBookFrame)
		root:SetPoint("TOPLEFT", SpellBookFrame, "TOPLEFT", 0, 0)
		root:SetSize(BOOK_W, BOOK_H)
		root:SetFrameLevel(SpellBookFrame:GetFrameLevel() + 3)
		root:EnableMouse(true)
		root:Hide()

		-- Шапка
		local headerBg = root:CreateTexture(nil, "BORDER")
		headerBg:SetPoint("TOPLEFT", root, "TOPLEFT", 1, -1)
		headerBg:SetPoint("TOPRIGHT", root, "TOPRIGHT", -1, -1)
		headerBg:SetHeight(27)
		headerBg:SetTexture(blankTex)
		headerBg:SetVertexColor(0.09, 0.09, 0.09, 0.95)

		local headerLine = root:CreateTexture(nil, "ARTWORK")
		headerLine:SetPoint("TOPLEFT", root, "TOPLEFT", 1, -28)
		headerLine:SetPoint("TOPRIGHT", root, "TOPRIGHT", -1, -28)
		headerLine:SetHeight(1)
		headerLine:SetTexture(blankTex)
		headerLine:SetVertexColor(0.28, 0.28, 0.28, 0.9)

		local classHolder = CreateFrame("Frame", nil, root)
		classHolder:SetSize(20, 20)
		classHolder:SetPoint("LEFT", root, "TOPLEFT", 8, -14)
		classHolder:SetTemplate("Default")
		local classIcon = classHolder:CreateTexture(nil, "ARTWORK")
		classIcon:SetPoint("TOPLEFT", 1, -1)
		classIcon:SetPoint("BOTTOMRIGHT", -1, 1)
		local _, classToken = UnitClass("player")
		if hasPrimeArt and classToken and classToken ~= "DEMONHUNTER" and classToken ~= "MONK" then
			classIcon:SetTexture("Interface\\AddOns\\PrimeMicroMenu\\Art\\ClassIcons\\"..classToken)
			classIcon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
		elseif classToken and CLASS_ICON_TCOORDS and CLASS_ICON_TCOORDS[classToken] then
			classIcon:SetTexture("Interface\\GLUES\\CHARACTERCREATE\\UI-CHARACTERCREATE-CLASSES")
			local c = CLASS_ICON_TCOORDS[classToken]
			classIcon:SetTexCoord(c[1] + 0.02, c[2] - 0.02, c[3] + 0.02, c[4] - 0.02)
		else
			SetPortraitTexture(classIcon, "player")
		end

		local title = root:CreateFontString(nil, "OVERLAY")
		title:FontTemplate(nil, 13, "OUTLINE")
		title:SetTextColor(1, 0.82, 0)
		title:SetPoint("TOP", root, "TOP", 0, -7)

		local closeBtn = CreateFrame("Button", nil, root, "UIPanelCloseButton")
		S:HandleCloseButton(closeBtn, root)
		closeBtn:SetScript("OnClick", function()
			if InCombatLockdown() then SpellBookFrame:Hide() else HideUIPanel(SpellBookFrame) end
		end)

		-- Полоса статистики + кнопка «Случайный транспорт/спутник»
		local subLine = root:CreateTexture(nil, "ARTWORK")
		subLine:SetPoint("TOPLEFT", root, "TOPLEFT", 1, -68)
		subLine:SetPoint("TOPRIGHT", root, "TOPRIGHT", -1, -68)
		subLine:SetHeight(1)
		subLine:SetTexture(blankTex)
		subLine:SetVertexColor(0.24, 0.24, 0.24, 0.8)

		local countText = root:CreateFontString(nil, "OVERLAY")
		countText:FontTemplate(nil, 12)
		countText:SetTextColor(1, 0.82, 0)
		countText:SetPoint("TOPLEFT", root, "TOPLEFT", 14, -36)

		local progBg = CreateFrame("Frame", nil, root)
		progBg:SetSize(160, 6)
		progBg:SetPoint("TOPLEFT", root, "TOPLEFT", 14, -55)
		progBg:SetTemplate("Default")
		progBg:SetBackdropColor(0.04, 0.04, 0.04, 0.95)
		local progFill = progBg:CreateTexture(nil, "ARTWORK")
		progFill:SetPoint("TOPLEFT", progBg, "TOPLEFT", 1, -1)
		progFill:SetPoint("BOTTOMLEFT", progBg, "BOTTOMLEFT", 1, 1)
		progFill:SetTexture(blankTex)
		progFill:SetVertexColor(0.92, 0.72, 0.22, 1)
		progFill:Hide()

		local randomBtn = CreateFrame("Button", nil, root)
		randomBtn:SetSize(156, 30)
		randomBtn:SetPoint("TOPRIGHT", root, "TOPRIGHT", -14, -33)
		randomBtn:SetTemplate("Default")
		randomBtn:SetBackdropColor(0.10, 0.10, 0.10, 0.85)

		local rIconHolder = CreateFrame("Frame", nil, randomBtn)
		rIconHolder:SetSize(24, 24)
		rIconHolder:SetPoint("RIGHT", randomBtn, "RIGHT", -3, 0)
		rIconHolder:SetTemplate("Default")
		randomBtn.icon = rIconHolder:CreateTexture(nil, "ARTWORK")
		randomBtn.icon:SetPoint("TOPLEFT", 1, -1)
		randomBtn.icon:SetPoint("BOTTOMRIGHT", -1, 1)
		randomBtn.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)

		randomBtn.label = randomBtn:CreateFontString(nil, "OVERLAY")
		randomBtn.label:FontTemplate(nil, 10.5)
		randomBtn.label:SetTextColor(0.95, 0.92, 0.84)
		randomBtn.label:SetPoint("LEFT", randomBtn, "LEFT", 6, 0)
		randomBtn.label:SetPoint("RIGHT", rIconHolder, "LEFT", -6, 0)
		randomBtn.label:SetJustifyH("RIGHT")

		randomBtn:SetScript("OnEnter", function(self)
			self:SetBackdropColor(0.17, 0.17, 0.17, 0.95)
			self:SetBackdropBorderColor(unpack(E.media.rgbvaluecolor))
			GameTooltip:SetOwner(self, "ANCHOR_BOTTOMRIGHT")
			GameTooltip:SetText(state.isPet and tr("Случайный спутник", "Random Companion") or tr("Случайный транспорт", "Random Mount"), 1, 0.82, 0)
			GameTooltip:AddLine(tr("Призывает из избранного (если пусто — из всей коллекции).", "Summons from favorites (or entire collection if empty)."), 0.88, 0.88, 0.88, true)
			GameTooltip:Show()
		end)
		randomBtn:SetScript("OnLeave", function(self)
			self:SetBackdropColor(0.10, 0.10, 0.10, 0.85)
			self:SetBackdropBorderColor(unpack(E.media.bordercolor))
			if GameTooltip:IsOwned(self) then GameTooltip:Hide() end
		end)
		randomBtn:SetScript("OnClick", function()
			SummonRandom(state.isPet, state.data)
		end)

		-- ЛЕВАЯ ПАНЕЛЬ (поиск, фильтры, список, кнопки)
		local leftPane = CreateFrame("Frame", nil, root)
		leftPane:SetPoint("TOPLEFT", root, "TOPLEFT", 12, -74)
		leftPane:SetSize(222, 440)

		local filterBtn = CreateFrame("Button", nil, leftPane, "UIPanelButtonTemplate")
		filterBtn:SetSize(74, 22)
		filterBtn:SetPoint("TOPRIGHT", leftPane, "TOPRIGHT", 0, 0)
		filterBtn:SetHitRectInsets(0, 0, 0, 0)
		filterBtn:SetFrameLevel(leftPane:GetFrameLevel() + 2)
		filterBtn:SetText(tr("Фильтр", "Filter"))
		S:HandleButton(filterBtn)
		local ffs = filterBtn:GetFontString()
		if ffs and ffs.FontTemplate then ffs:FontTemplate(nil, 10.5) end

		local filterMenu = CreateFrame("Frame", nil, root)
		filterMenu:SetSize(172, 114)
		filterMenu:SetPoint("TOPRIGHT", filterBtn, "BOTTOMRIGHT", 0, -4)
		filterMenu:SetFrameStrata("DIALOG")
		filterMenu:SetFrameLevel(10)
		filterMenu:SetTemplate("Transparent")
		filterMenu:SetBackdropColor(0.06, 0.06, 0.06, 0.97)
		filterMenu:EnableMouse(true)
		filterMenu:Hide()

		local function makeMenuCheck(y, text, getter, setter)
			local cb = CreateFrame("CheckButton", nil, filterMenu, "UICheckButtonTemplate")
			cb:SetSize(20, 20)
			cb:SetPoint("TOPLEFT", filterMenu, "TOPLEFT", 8, -y)
			S:HandleCheckBox(cb)
			local lbl = cb:CreateFontString(nil, "OVERLAY")
			lbl:FontTemplate(nil, 11)
			lbl:SetTextColor(0.92, 0.92, 0.92)
			lbl:SetPoint("LEFT", cb, "RIGHT", 6, 0)
			lbl:SetText(text)
			cb:SetScript("OnClick", function(self)
				setter(self:GetChecked() and true or false)
				state.prefs[state.mode].scroll = 0
				RefreshList()
			end)
			cb.sync = function(self) self:SetChecked(getter()) end
			return cb
		end

		filterMenu.cbGroups = makeMenuCheck(8, tr("По источникам", "By source"),
			function() return state.prefs[state.mode].groups end,
			function(v) state.prefs[state.mode].groups = v end)
		filterMenu.cbStore = makeMenuCheck(34, tr("В магазине", "In store"),
			function() return state.prefs[state.mode].store end,
			function(v) state.prefs[state.mode].store = v end)
		filterMenu.cbStars = makeMenuCheck(60, tr("Только избранное", "Favorites only"),
			function() return state.prefs[state.mode].stars end,
			function(v) state.prefs[state.mode].stars = v end)

		local resetFilterBtn = CreateFrame("Button", nil, filterMenu, "UIPanelButtonTemplate")
		resetFilterBtn:SetSize(156, 20)
		resetFilterBtn:SetPoint("BOTTOM", filterMenu, "BOTTOM", 0, 7)
		resetFilterBtn:SetText(tr("Сбросить всё", "Reset all"))
		S:HandleButton(resetFilterBtn)
		local rfs = resetFilterBtn:GetFontString()
		if rfs and rfs.FontTemplate then rfs:FontTemplate(nil, 10) end

		filterBtn:SetScript("OnClick", function()
			if filterMenu:IsShown() then
				filterMenu:Hide()
			else
				filterMenu.cbGroups:sync()
				filterMenu.cbStore:sync()
				filterMenu.cbStars:sync()
				filterMenu:Show()
			end
		end)

		local searchBox = CreateFrame("EditBox", "ElvUI_PrimeCompSearchBox", leftPane, "InputBoxTemplate")
		searchBox:SetSize(142, 20)
		searchBox:SetPoint("TOPLEFT", leftPane, "TOPLEFT", 2, -1)
		searchBox:SetAutoFocus(false)
		S:HandleEditBox(searchBox)
		searchBox:FontTemplate(nil, 10.5)

		local placeholder = searchBox:CreateFontString(nil, "ARTWORK")
		placeholder:FontTemplate(nil, 10.5)
		placeholder:SetTextColor(0.55, 0.55, 0.55)
		placeholder:SetPoint("LEFT", searchBox, "LEFT", 6, 0)
		placeholder:SetText(tr("Имя или источник", "Name or source"))

		local clearBtn = CreateFrame("Button", nil, searchBox)
		clearBtn:SetSize(16, 16)
		clearBtn:SetPoint("RIGHT", searchBox, "RIGHT", -2, 0)
		local clearTxt = clearBtn:CreateFontString(nil, "OVERLAY")
		clearTxt:FontTemplate(nil, 12, "OUTLINE")
		clearTxt:SetPoint("CENTER", 0, 0)
		clearTxt:SetText("×")
		clearTxt:SetTextColor(0.75, 0.75, 0.75)
		clearBtn:Hide()
		clearBtn:SetScript("OnClick", function()
			searchBox:SetText("")
			searchBox:ClearFocus()
		end)

		searchBox:SetScript("OnTextChanged", function(self, userInput)
			local raw = self:GetText() or ""
			if raw == "" then placeholder:Show(); clearBtn:Hide() else placeholder:Hide(); clearBtn:Show() end
			if userInput and state.mode then
				state.prefs[state.mode].query = raw
				state.prefs[state.mode].scroll = 0
				RefreshList()
			end
		end)
		searchBox:SetScript("OnEscapePressed", function(self)
			if (self:GetText() or "") ~= "" then
				self:SetText("")
				if state.mode then
					state.prefs[state.mode].query = ""
					state.prefs[state.mode].scroll = 0
					RefreshList()
				end
			end
			self:ClearFocus()
		end)
		searchBox:SetScript("OnEnterPressed", function(self) self:ClearFocus() end)

		resetFilterBtn:SetScript("OnClick", function()
			local opts = state.prefs[state.mode]
			opts.scope = 1
			opts.query = ""
			opts.groups = false
			opts.store = false
			opts.stars = false
			opts.folded = {}
			opts.scroll = 0
			searchBox:SetText("")
			searchBox:ClearFocus()
			filterMenu:Hide()
			RefreshList()
		end)

		-- Кнопки области: Все | Собрано | Осталось
		local scopeBtns = {}
		local scopeSpecs = {
			{ 1, tr("Все", "All"), 58 },
			{ 2, tr("Собрано", "Collected"), 78 },
			{ 3, tr("Осталось", "Missing"), 78 },
		}
		local sx = 0
		for i, sp in ipairs(scopeSpecs) do
			local b = CreateFrame("Button", nil, leftPane, "UIPanelButtonTemplate")
			b:SetSize(sp[3], 22)
			b:SetPoint("TOPLEFT", leftPane, "TOPLEFT", sx, -28)
			b:SetText(sp[2])
			S:HandleButton(b)
			local fs = b:GetFontString()
			if fs and fs.FontTemplate then fs:FontTemplate(nil, 10.5) end
			local bar = b:CreateTexture(nil, "OVERLAY")
			bar:SetHeight(2)
			bar:SetPoint("BOTTOMLEFT", b, "BOTTOMLEFT", 1, 1)
			bar:SetPoint("BOTTOMRIGHT", b, "BOTTOMRIGHT", -1, 1)
			bar:SetTexture(blankTex)
			bar:SetVertexColor(1, 0.82, 0, 1)
			bar:Hide()
			b.activeBar = bar
			b.scopeId = sp[1]
			b:SetScript("OnClick", function()
				PlaySound("igCharacterInfoTab")
				filterMenu:Hide()
				searchBox:ClearFocus()
				state.prefs[state.mode].scope = sp[1]
				state.prefs[state.mode].scroll = 0
				RefreshList()
			end)
			scopeBtns[i] = b
			sx = sx + sp[3] + 4
		end

		-- Список (7 строк по 48px + скроллбар)
		local listBox = CreateFrame("Frame", nil, leftPane)
		listBox:SetPoint("TOPLEFT", leftPane, "TOPLEFT", 0, -56)
		listBox:SetSize(222, VISIBLE_ROWS * ROW_H + 8)
		listBox:SetTemplate("Default")
		listBox:SetBackdropColor(0.06, 0.06, 0.06, 0.80)
		listBox:EnableMouseWheel(true)

		local scrollBar = CreateFrame("Slider", "ElvUI_PrimeCompScrollBar", listBox)
		scrollBar:SetOrientation("VERTICAL")
		scrollBar:SetPoint("TOPRIGHT", listBox, "TOPRIGHT", -3, -4)
		scrollBar:SetPoint("BOTTOMRIGHT", listBox, "BOTTOMRIGHT", -3, 4)
		scrollBar:SetWidth(8)
		scrollBar:SetMinMaxValues(0, 0)
		scrollBar:SetValueStep(1)
		scrollBar:SetValue(0)
		scrollBar:SetTemplate("Default")
		scrollBar:SetBackdropColor(0.04, 0.04, 0.04, 0.9)
		local thumb = scrollBar:CreateTexture(nil, "OVERLAY")
		thumb:SetSize(6, 36)
		thumb:SetTexture(blankTex)
		thumb:SetVertexColor(0.62, 0.52, 0.24, 0.9)
		scrollBar:SetThumbTexture(thumb)
		scrollBar:SetScript("OnValueChanged", function(_, v)
			if not state.mode then return end
			local idx = floor(v + 0.5)
			if state.prefs[state.mode].scroll ~= idx then
				state.prefs[state.mode].scroll = idx
				RefreshList(true)
			end
		end)

		listBox:SetScript("OnMouseWheel", function(_, delta)
			if not state.mode then return end
			local opts = state.prefs[state.mode]
			local maxScroll = max(0, #state.rows - VISIBLE_ROWS)
			local nxt = max(0, min(maxScroll, (opts.scroll or 0) - delta * 2))
			if nxt ~= opts.scroll then
				opts.scroll = nxt
				scrollBar:SetValue(nxt)
				RefreshList(true)
			end
		end)

		local rowBtns = {}
		for i = 1, VISIBLE_ROWS do
			local row = CreateFrame("Button", nil, listBox)
			row:SetSize(204, ROW_H - 2)
			row:SetPoint("TOPLEFT", listBox, "TOPLEFT", 4, -(4 + (i - 1) * ROW_H))
			row:SetTemplate("Default")
			row:SetBackdropColor(0.09, 0.09, 0.09, 0.72)
			row:RegisterForClicks("LeftButtonUp", "RightButtonUp")
			row:RegisterForDrag("LeftButton")
			row:Hide()

			local ih = CreateFrame("Frame", nil, row)
			ih:SetSize(36, 36)
			ih:SetPoint("LEFT", row, "LEFT", 5, 0)
			ih:SetTemplate("Default")
			row.iconHolder = ih

			row.icon = ih:CreateTexture(nil, "ARTWORK")
			row.icon:SetPoint("TOPLEFT", 1, -1)
			row.icon:SetPoint("BOTTOMRIGHT", -1, 1)
			row.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)

			row.name = row:CreateFontString(nil, "OVERLAY")
			row.name:FontTemplate(nil, 11)
			row.name:SetPoint("TOPLEFT", ih, "TOPRIGHT", 6, -1)
			row.name:SetSize(134, 24)
			row.name:SetJustifyH("LEFT")
			row.name:SetJustifyV("TOP")
			if row.name.SetWordWrap then row.name:SetWordWrap(true) end

			row.sub = row:CreateFontString(nil, "OVERLAY")
			row.sub:FontTemplate(nil, 9.5)
			row.sub:SetPoint("BOTTOMLEFT", ih, "BOTTOMRIGHT", 6, 0)
			row.sub:SetSize(150, 12)
			row.sub:SetJustifyH("LEFT")

			row.price = CreatePriceTag(row, 13)
			row.price:SetPoint("BOTTOMRIGHT", row, "BOTTOMRIGHT", -5, 4)

			-- Заголовок группы (когда включено «По источникам»)
			row.groupText = row:CreateFontString(nil, "OVERLAY")
			row.groupText:FontTemplate(nil, 11.5, "OUTLINE")
			row.groupText:SetTextColor(1, 0.82, 0)
			row.groupText:SetPoint("LEFT", row, "LEFT", 10, 0)
			row.groupText:SetPoint("RIGHT", row, "RIGHT", -10, 0)
			row.groupText:SetJustifyH("LEFT")
			row.groupText:Hide()

			local starBtn = CreateFrame("Button", nil, row)
			starBtn:SetSize(16, 16)
			starBtn:SetPoint("TOPRIGHT", row, "TOPRIGHT", -4, -4)
			starBtn:SetFrameLevel(row:GetFrameLevel() + 3)
			starBtn.tex = starBtn:CreateTexture(nil, "OVERLAY")
			starBtn.tex:SetAllPoints(starBtn)
			starBtn.tex:SetTexture("Interface\\TargetingFrame\\UI-RaidTargetingIcon_1")
			starBtn:SetScript("OnClick", function()
				if row.entry and row.entry.owned then
					ToggleFavorite(row.entry)
					RefreshList()
				end
			end)
			row.starBtn = starBtn

			row:SetScript("OnEnter", function(self)
				if not self.isSelected then
					self:SetBackdropColor(0.16, 0.16, 0.16, 0.90)
					self:SetBackdropBorderColor(unpack(E.media.rgbvaluecolor))
				end
			end)
			row:SetScript("OnLeave", function(self)
				if self.isSelected then
					self:SetBackdropColor(0.16, 0.14, 0.09, 0.95)
					self:SetBackdropBorderColor(1, 0.82, 0)
				elseif self.isHeading then
					self:SetBackdropColor(0.12, 0.11, 0.08, 0.85)
					self:SetBackdropBorderColor(0.35, 0.30, 0.18)
				else
					self:SetBackdropColor(0.09, 0.09, 0.09, 0.72)
					self:SetBackdropBorderColor(unpack(E.media.bordercolor))
				end
			end)
			row:SetScript("OnClick", function(self, btn)
				filterMenu:Hide()
				searchBox:ClearFocus()
				if self.isHeading and self.headingName then
					PlaySound("igMainMenuOptionCheckBoxOn")
					local folded = state.prefs[state.mode].folded
					folded[self.headingName] = not folded[self.headingName]
					RefreshList()
				elseif self.entry then
					if btn == "RightButton" and self.entry.owned then
						ToggleFavorite(self.entry)
						RefreshList()
						return
					end
					PlaySound("igCharacterInfoTab")
					state.chosen = self.entry
					state.prefs[state.mode].selected = self.entry.token
					RefreshList(true)
					UpdateDetail()
				end
			end)
			row:SetScript("OnDoubleClick", function(self)
				if self.entry and self.entry.owned then
					SummonOrDismiss(self.entry, "toggle")
				end
			end)
			row:SetScript("OnDragStart", function(self)
				if self.entry and self.entry.owned then
					SummonOrDismiss(self.entry, "drag")
				end
			end)

			rowBtns[i] = row
		end

		-- Нижние кнопки под списком: Оседлать/Призвать + Избранное
		local summonBtn = CreateFrame("Button", nil, leftPane, "UIPanelButtonTemplate")
		summonBtn:SetSize(108, 24)
		summonBtn:SetPoint("BOTTOMLEFT", leftPane, "BOTTOMLEFT", 0, 2)
		S:HandleButton(summonBtn)
		local smfs = summonBtn:GetFontString()
		if smfs and smfs.FontTemplate then smfs:FontTemplate(nil, 11) end
		summonBtn:RegisterForDrag("LeftButton")
		summonBtn:SetScript("OnClick", function()
			if state.chosen and state.chosen.owned then
				SummonOrDismiss(state.chosen, "toggle")
			end
		end)
		summonBtn:SetScript("OnDragStart", function()
			if state.chosen and state.chosen.owned then
				SummonOrDismiss(state.chosen, "drag")
			end
		end)

		local favBtn = CreateFrame("Button", nil, leftPane, "UIPanelButtonTemplate")
		favBtn:SetSize(108, 24)
		favBtn:SetPoint("BOTTOMRIGHT", leftPane, "BOTTOMRIGHT", 0, 2)
		S:HandleButton(favBtn)
		local fvfs = favBtn:GetFontString()
		if fvfs and fvfs.FontTemplate then fvfs:FontTemplate(nil, 10.5) end
		favBtn:SetScript("OnClick", function()
			filterMenu:Hide()
			searchBox:ClearFocus()
			local opts = state.prefs[state.mode]
			opts.stars = not opts.stars
			opts.scroll = 0
			RefreshList()
		end)

		-- ПРАВАЯ ПАНЕЛЬ (детали + 3D модель + управление камерой)
		local rightPane = CreateFrame("Frame", nil, root)
		rightPane:SetPoint("TOPLEFT", root, "TOPLEFT", 242, -74)
		rightPane:SetSize(296, 440)
		rightPane:SetTemplate("Default")
		rightPane:SetBackdropColor(0.07, 0.07, 0.07, 0.80)

		local detailIconHolder = CreateFrame("Frame", nil, rightPane)
		detailIconHolder:SetSize(38, 38)
		detailIconHolder:SetPoint("TOPLEFT", rightPane, "TOPLEFT", 12, -12)
		detailIconHolder:SetTemplate("Default")
		local detailIcon = detailIconHolder:CreateTexture(nil, "ARTWORK")
		detailIcon:SetPoint("TOPLEFT", 1, -1)
		detailIcon:SetPoint("BOTTOMRIGHT", -1, 1)
		detailIcon:SetTexCoord(0.08, 0.92, 0.08, 0.92)

		local detailName = rightPane:CreateFontString(nil, "OVERLAY")
		detailName:FontTemplate(nil, 13.5, "OUTLINE")
		detailName:SetTextColor(1, 0.82, 0)
		detailName:SetPoint("LEFT", detailIconHolder, "RIGHT", 10, 0)
		detailName:SetSize(196, 36)
		detailName:SetJustifyH("LEFT")
		detailName:SetJustifyV("MIDDLE")
		if detailName.SetWordWrap then detailName:SetWordWrap(true) end

		local detailStar = CreateFrame("Button", nil, rightPane)
		detailStar:SetSize(20, 20)
		detailStar:SetPoint("TOPRIGHT", rightPane, "TOPRIGHT", -12, -20)
		detailStar.tex = detailStar:CreateTexture(nil, "OVERLAY")
		detailStar.tex:SetAllPoints(detailStar)
		detailStar.tex:SetTexture("Interface\\TargetingFrame\\UI-RaidTargetingIcon_1")
		detailStar:SetScript("OnClick", function()
			if state.chosen and state.chosen.owned then
				ToggleFavorite(state.chosen)
				RefreshList()
			end
		end)
		detailStar:SetScript("OnEnter", function(self)
			GameTooltip:SetOwner(self, "ANCHOR_LEFT")
			GameTooltip:SetText(tr("Избранное", "Favorite"), 1, 0.82, 0)
			GameTooltip:AddLine(tr("Добавить или убрать из избранного.", "Toggle favorite for this character."), 0.9, 0.9, 0.9)
			GameTooltip:Show()
		end)
		detailStar:SetScript("OnLeave", function(self)
			if GameTooltip:IsOwned(self) then GameTooltip:Hide() end
		end)

		local detailDiv = rightPane:CreateTexture(nil, "ARTWORK")
		detailDiv:SetPoint("TOPLEFT", rightPane, "TOPLEFT", 12, -57)
		detailDiv:SetPoint("TOPRIGHT", rightPane, "TOPRIGHT", -12, -57)
		detailDiv:SetHeight(1)
		detailDiv:SetTexture(blankTex)
		detailDiv:SetVertexColor(0.85, 0.68, 0.22, 0.35)

		local sourceHit = CreateFrame("Frame", nil, rightPane)
		sourceHit:SetPoint("TOPLEFT", rightPane, "TOPLEFT", 12, -64)
		sourceHit:SetSize(272, 32)
		sourceHit:EnableMouse(true)
		sourceHit:SetScript("OnEnter", function(self)
			if self.fullText and self.fullText ~= "" then
				GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
				GameTooltip:SetText(tr("Источник", "Source"), 1, 0.82, 0)
				GameTooltip:AddLine(self.fullText, 0.95, 0.95, 0.95, true)
				GameTooltip:Show()
			end
		end)
		sourceHit:SetScript("OnLeave", function(self)
			if GameTooltip:IsOwned(self) then GameTooltip:Hide() end
		end)

		local detailSource = sourceHit:CreateFontString(nil, "OVERLAY")
		detailSource:FontTemplate(nil, 11)
		detailSource:SetTextColor(0.96, 0.92, 0.82)
		detailSource:SetPoint("TOPLEFT", sourceHit, "TOPLEFT", 0, 0)
		detailSource:SetSize(272, 32)
		detailSource:SetJustifyH("LEFT")
		detailSource:SetJustifyV("TOP")
		if detailSource.SetWordWrap then detailSource:SetWordWrap(true) end

		local storeRow = CreateFrame("Frame", nil, rightPane)
		storeRow:SetPoint("TOPLEFT", rightPane, "TOPLEFT", 12, -96)
		storeRow:SetSize(272, 24)
		storeRow:Hide()

		storeRow.label = storeRow:CreateFontString(nil, "OVERLAY")
		storeRow.label:FontTemplate(nil, 11)
		storeRow.label:SetTextColor(1, 0.82, 0)
		storeRow.label:SetPoint("LEFT", storeRow, "LEFT", 0, 0)
		storeRow.label:SetText(tr("Магазин", "Store"))

		storeRow.price = CreatePriceTag(storeRow, 16)
		storeRow.price:SetPoint("LEFT", storeRow.label, "RIGHT", 10, 0)

		local buyBtn = CreateFrame("Button", nil, storeRow, "UIPanelButtonTemplate")
		buyBtn:SetSize(88, 22)
		buyBtn:SetPoint("RIGHT", storeRow, "RIGHT", 0, 0)
		buyBtn:SetText(tr("В магазин", "To Store"))
		S:HandleButton(buyBtn)
		local bfs = buyBtn:GetFontString()
		if bfs and bfs.FontTemplate then bfs:FontTemplate(nil, 10.5) end
		buyBtn:SetScript("OnClick", function()
			if state.chosen and state.offerID then
				OpenStoreOffer(state.chosen.pet, state.chosen.key, state.offerID)
			end
		end)
		storeRow.buyBtn = buyBtn

		local descHit = CreateFrame("Frame", nil, rightPane)
		descHit:SetPoint("TOPLEFT", rightPane, "TOPLEFT", 12, -98)
		descHit:SetSize(272, 50)
		descHit:EnableMouse(true)
		descHit:SetScript("OnEnter", function(self)
			if self.fullText and self.fullText ~= "" then
				GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
				GameTooltip:SetText(state.chosen and state.chosen.name or "", 1, 0.82, 0)
				GameTooltip:AddLine(self.fullText, 0.92, 0.92, 0.92, true)
				GameTooltip:Show()
			end
		end)
		descHit:SetScript("OnLeave", function(self)
			if GameTooltip:IsOwned(self) then GameTooltip:Hide() end
		end)

		local detailDesc = descHit:CreateFontString(nil, "OVERLAY")
		detailDesc:FontTemplate(nil, 10.5)
		detailDesc:SetTextColor(0.76, 0.74, 0.70)
		detailDesc:SetPoint("TOPLEFT", descHit, "TOPLEFT", 0, 0)
		detailDesc:SetSize(272, 50)
		detailDesc:SetJustifyH("LEFT")
		detailDesc:SetJustifyV("TOP")
		if detailDesc.SetWordWrap then detailDesc:SetWordWrap(true) end
		if detailDesc.SetSpacing then detailDesc:SetSpacing(2) end

		-- Сцена 3D-модели
		local stageBox = CreateFrame("Frame", nil, rightPane)
		stageBox:SetPoint("TOPLEFT", rightPane, "TOPLEFT", 12, -152)
		stageBox:SetSize(272, 212)
		stageBox:SetTemplate("Default")
		stageBox:SetBackdropColor(0.04, 0.04, 0.05, 0.92)

		local stage = CreateFrame("DressUpModel", nil, stageBox)
		stage:SetPoint("TOPLEFT", stageBox, "TOPLEFT", 2, -2)
		stage:SetPoint("BOTTOMRIGHT", stageBox, "BOTTOMRIGHT", -2, 2)
		stage:EnableMouse(true)
		stage:EnableMouseWheel(true)

		local stageMsg = stageBox:CreateFontString(nil, "OVERLAY")
		stageMsg:FontTemplate(nil, 11.5)
		stageMsg:SetTextColor(0.75, 0.75, 0.75)
		stageMsg:SetPoint("CENTER", stageBox, "CENTER", 0, 10)
		stageMsg:SetWidth(240)
		stageMsg:Hide()

		local retryBtn = CreateFrame("Button", nil, stageBox, "UIPanelButtonTemplate")
		retryBtn:SetSize(100, 22)
		retryBtn:SetPoint("TOP", stageMsg, "BOTTOM", 0, -8)
		retryBtn:SetText(tr("Повторить", "Retry"))
		S:HandleButton(retryBtn)
		retryBtn:Hide()

		local statusText = rightPane:CreateFontString(nil, "OVERLAY")
		statusText:FontTemplate(nil, 11)
		statusText:SetPoint("TOP", stageBox, "BOTTOM", 0, -8)
		statusText:SetWidth(260)

		-- Управление 3D-моделью: поворот влево/вправо и зум
		local rotLeft = CreateFrame("Button", nil, rightPane, "UIPanelButtonTemplate")
		rotLeft:SetSize(26, 22)
		rotLeft:SetPoint("BOTTOMLEFT", rightPane, "BOTTOMLEFT", 12, 12)
		rotLeft:SetText("<")
		S:HandleButton(rotLeft)

		local rotRight = CreateFrame("Button", nil, rightPane, "UIPanelButtonTemplate")
		rotRight:SetSize(26, 22)
		rotRight:SetPoint("BOTTOMRIGHT", rightPane, "BOTTOMRIGHT", -12, 12)
		rotRight:SetText(">")
		S:HandleButton(rotRight)

		local zoomMinus = CreateFrame("Button", nil, rightPane, "UIPanelButtonTemplate")
		zoomMinus:SetSize(20, 20)
		zoomMinus:SetPoint("LEFT", rotLeft, "RIGHT", 18, 0)
		zoomMinus:SetText("-")
		S:HandleButton(zoomMinus)

		local zoomPlus = CreateFrame("Button", nil, rightPane, "UIPanelButtonTemplate")
		zoomPlus:SetSize(20, 20)
		zoomPlus:SetPoint("RIGHT", rotRight, "LEFT", -18, 0)
		zoomPlus:SetText("+")
		S:HandleButton(zoomPlus)

		local zoomSlider = CreateFrame("Slider", "ElvUI_PrimeCompZoomSlider", rightPane)
		zoomSlider:SetOrientation("HORIZONTAL")
		zoomSlider:SetPoint("LEFT", zoomMinus, "RIGHT", 8, 0)
		zoomSlider:SetPoint("RIGHT", zoomPlus, "LEFT", -8, 0)
		zoomSlider:SetHeight(10)
		zoomSlider:SetMinMaxValues(0, 100)
		zoomSlider:SetValueStep(1)
		zoomSlider:SetTemplate("Default")
		zoomSlider:SetBackdropColor(0.05, 0.05, 0.05, 0.95)
		local zThumb = zoomSlider:CreateTexture(nil, "OVERLAY")
		zThumb:SetSize(12, 12)
		zThumb:SetTexture(blankTex)
		zThumb:SetVertexColor(0.95, 0.78, 0.25, 1)
		zoomSlider:SetThumbTexture(zThumb)

		-- Контроллер 3D-сцены
		local mAngle, mZoom, mDir, mLastX = -1.06, 50, 0, nil
		local mPreset, mModelID, mIsPet, mSeq, mCold, mFailed = nil, nil, false, 0, false, false

		local function TurnModel(a)
			mAngle = a % (2 * pi)
			stage:SetFacing(mAngle)
		end

		local function ZoomModel(z)
			mZoom = max(0, min(100, z))
			local x, y, zv = 0, 0, 0
			if mPreset then x, y, zv = mPreset[1] or 0, mPreset[2] or 0, mPreset[3] or 0 end
			local factor = (mZoom - 50) / 50
			local sens = (mPreset and mPreset[4]) or 1
			local depthY = mPreset and mPreset.depthY
			local depth = depthY and -y or x
			local dx = factor * (factor < 0 and 5 or (1.1 - min(0, depth) * 0.46)) * sens
			local rise = (mPreset and mPreset.rise) or (-zv / (4 - depth))
			if depthY then y = y - dx else x = x + dx end
			stage:SetPosition(x, y, zv + dx * rise)
			if zoomSlider:GetValue() ~= mZoom then zoomSlider:SetValue(mZoom) end
		end

		local function StopMotion()
			mDir = 0
			mLastX = nil
			stage:SetScript("OnUpdate", nil)
		end

		local function MotionUpdate(self, dt)
			if not IsMouseButtonDown("LeftButton") then
				StopMotion()
				return
			end
			if mLastX then
				local x = GetCursorPosition()
				TurnModel(mAngle + (x - mLastX) * 0.012 / self:GetEffectiveScale())
				mLastX = x
			elseif mDir ~= 0 then
				TurnModel(mAngle + mDir * min(0.05, dt) * 2.1)
			end
		end

		zoomSlider:SetValue(50)
		zoomSlider:SetScript("OnValueChanged", function(_, v) ZoomModel(v) end)
		zoomSlider:SetScript("OnMouseUp", function(_, btn) if btn == "RightButton" then ZoomModel(50) end end)
		stage:SetScript("OnMouseWheel", function(_, delta) ZoomModel(mZoom + delta * 10) end)
		zoomMinus:SetScript("OnClick", function() ZoomModel(mZoom - 10) end)
		zoomPlus:SetScript("OnClick", function() ZoomModel(mZoom + 10) end)

		for _, info in ipairs({ { rotLeft, -1 }, { rotRight, 1 } }) do
			local b, sign = info[1], info[2]
			b:HookScript("OnMouseDown", function(_, btn)
				if btn ~= "LeftButton" then return end
				mDir = sign
				TurnModel(mAngle + sign * 0.055)
				stage:SetScript("OnUpdate", MotionUpdate)
			end)
			b:HookScript("OnMouseUp", StopMotion)
			b:HookScript("OnHide", StopMotion)
		end

		stage:SetScript("OnMouseDown", function(_, btn)
			if btn == "LeftButton" then
				mLastX = GetCursorPosition()
				stage:SetScript("OnUpdate", MotionUpdate)
			end
		end)
		stage:SetScript("OnMouseUp", StopMotion)
		stage:SetScript("OnHide", function()
			StopMotion()
			mSeq = mSeq + 1
			mModelID = nil
		end)

		local function SetModelControlsEnabled(en)
			if not en then StopMotion() end
			stage:EnableMouse(en)
			stage:EnableMouseWheel(en)
			if en then
				rotLeft:Show(); rotRight:Show(); zoomMinus:Show(); zoomPlus:Show(); zoomSlider:Show()
				retryBtn:Hide()
			else
				rotLeft:Hide(); rotRight:Hide(); zoomMinus:Hide(); zoomPlus:Hide(); zoomSlider:Hide()
				if mModelID then retryBtn:Show() else retryBtn:Hide() end
			end
		end

		local function RequestCreatureCache(id, retry)
			if not retry and type(_G.WPCol_BatchPrewarmCreatures) == "function" then
				if pcall(_G.WPCol_BatchPrewarmCreatures, { id }) then return end
			end
			if type(_G.SendServerMessage) == "function" then
				pcall(_G.SendServerMessage, "ACMSG_ATC_CACHE", tostring(id))
			elseif type(_G.RequestLoadCreatureByID) == "function" then
				pcall(_G.RequestLoadCreatureByID, id)
			end
		end

		local pollFrame = CreateFrame("Frame")
		pollFrame:Hide()
		local pollTicket, pollID, pollAttempt, pollWait = 0, nil, 0, 0

		local function OnModelReady(id)
			mFailed = false
			mCold = false
			SetModelControlsEnabled(true)
			mPreset = FitPreview(stage, id, mIsPet)
			TurnModel(mAngle)
			ZoomModel(mZoom)
			stage:SetAlpha(1)
			stageMsg:Hide()
		end

		pollFrame:SetScript("OnUpdate", function(self, dt)
			pollWait = pollWait - dt
			if pollWait > 0 then return end
			if pollTicket ~= mSeq or pollID ~= mModelID or not stage:IsVisible() then
				self:Hide()
				return
			end
			if not stage.PrimeIsDrawable or stage:PrimeIsDrawable() then
				self:Hide()
				OnModelReady(pollID)
				return
			end
			if pollAttempt == 0 then
				stageMsg:SetText(tr("Загрузка модели…", "Loading model…"))
				stageMsg:Show()
			end
			if mCold and IsCreatureDataCached and IsCreatureDataCached(pollID) then
				mCold = false
				stage:SetCreature(pollID)
				TurnModel(mAngle)
				if stage.PrimeIsDrawable and stage:PrimeIsDrawable() then
					self:Hide()
					OnModelReady(pollID)
					return
				end
				pollAttempt = 1
			end
			if mCold and pollAttempt == 6 then RequestCreatureCache(pollID, true) end
			if pollAttempt >= 22 then
				self:Hide()
				mFailed = true
				stageMsg:SetText(tr("Клиент не загрузил 3D-модель", "Failed to load 3D model"))
				stageMsg:Show()
				SetModelControlsEnabled(false)
				return
			end
			pollAttempt = pollAttempt + 1
			pollWait = (pollAttempt < 4) and 0.14 or 0.50
		end)

		local function ShowModel(e, retry)
			local id = e and e.creature
			if not id or id <= 0 then
				pollFrame:Hide()
				stage:Hide()
				mModelID = nil
				SetModelControlsEnabled(false)
				stageMsg:SetText(tr("Нет данных о 3D-модели", "No 3D model data"))
				if e then stageMsg:Show() else stageMsg:Hide() end
				return
			end
			stage:Show()
			if id == mModelID and mIsPet == e.pet and not mFailed and not retry then
				return
			end
			pollFrame:Hide()
			mFailed = false
			stageMsg:Hide()
			mSeq = mSeq + 1
			StopMotion()
			mModelID = id
			mIsPet = e.pet
			mPreset = nil
			SetModelControlsEnabled(true)
			stage:SetAlpha(0)
			stage:ClearModel()
			mCold = (IsCreatureDataCached ~= nil) and (not IsCreatureDataCached(id))
			if mCold then RequestCreatureCache(id, retry) end
			stage:SetCreature(id)
			TurnModel(e.pet and (id == 40624 and -0.96 or -0.45) or -1.06)
			mZoom = 50
			if not stage.PrimeIsDrawable or stage:PrimeIsDrawable() then
				OnModelReady(id)
			else
				pollTicket = mSeq
				pollID = id
				pollAttempt = 0
				pollWait = 0.16
				pollFrame:Show()
			end
		end

		retryBtn:SetScript("OnClick", function()
			if state.chosen then ShowModel(state.chosen, true) end
		end)

		root:SetScript("OnMouseDown", function()
			filterMenu:Hide()
			if searchBox:HasFocus() then searchBox:ClearFocus() end
		end)

		ui = {
			root = root,
			title = title,
			countText = countText,
			progBg = progBg,
			progFill = progFill,
			randomBtn = randomBtn,
			searchBox = searchBox,
			filterBtn = filterBtn,
			filterMenu = filterMenu,
			scopeBtns = scopeBtns,
			scrollBar = scrollBar,
			rowBtns = rowBtns,
			summonBtn = summonBtn,
			favBtn = favBtn,
			detailIconHolder = detailIconHolder,
			detailIcon = detailIcon,
			detailName = detailName,
			detailStar = detailStar,
			detailSource = detailSource,
			sourceHit = sourceHit,
			storeRow = storeRow,
			detailDesc = detailDesc,
			descHit = descHit,
			statusText = statusText,
			ShowModel = ShowModel,
		}
	end

	UpdateDetail = function(retry)
		if not ui then return end
		local e = state.chosen
		if not e then
			state.offerID = nil
			ui.detailIconHolder:Hide()
			ui.detailName:SetText(tr("Ничего не найдено", "Nothing found"))
			ui.detailStar:Hide()
			ui.detailSource:SetText("")
			ui.sourceHit.fullText = ""
			ui.storeRow:Hide()
			ui.detailDesc:SetText("")
			ui.descHit.fullText = ""
			ui.statusText:SetText("")
			ui.summonBtn:Disable()
			ui.ShowModel(nil)
			return
		end

		ui.detailIconHolder:Show()
		ui.detailIcon:SetTexture(e.icon)
		ui.detailIcon:SetDesaturated(not e.owned)
		ui.detailName:SetText(e.name or "")

		if e.owned then
			ui.detailStar:Show()
			ui.detailStar.tex:SetDesaturated(not e.star)
			ui.detailStar.tex:SetAlpha(e.star and 1 or 0.32)
		else
			ui.detailStar:Hide()
		end

		local _, priceAmount, priceOld = GetVisibleListing(e)
		state.offerID = GetBuyOffer(e)
		local hasStoreRow = (not e.owned) and (priceAmount ~= nil or state.offerID ~= nil)

		if hasStoreRow then
			local srcOnly = (e.source and e.source ~= "") and e.source or ""
			ui.detailSource:SetText(srcOnly)
			ui.sourceHit.fullText = srcOnly
			if srcOnly ~= "" then
				ui.storeRow:ClearAllPoints()
				ui.storeRow:SetPoint("TOPLEFT", ui.sourceHit, "BOTTOMLEFT", 0, -2)
				ui.descHit:ClearAllPoints()
				ui.descHit:SetPoint("TOPLEFT", ui.storeRow, "BOTTOMLEFT", 0, -2)
				ui.descHit:SetHeight(28)
				ui.detailDesc:SetHeight(28)
			else
				ui.storeRow:ClearAllPoints()
				ui.storeRow:SetPoint("TOPLEFT", ui.sourceHit, "TOPLEFT", 0, -2)
				ui.descHit:ClearAllPoints()
				ui.descHit:SetPoint("TOPLEFT", ui.storeRow, "BOTTOMLEFT", 0, -4)
				ui.descHit:SetHeight(50)
				ui.detailDesc:SetHeight(50)
			end
			ui.storeRow.price:SetPrice(priceAmount, priceOld)
			if state.offerID then ui.storeRow.buyBtn:Show() else ui.storeRow.buyBtn:Hide() end
			ui.storeRow:Show()
		else
			ui.storeRow:Hide()
			ui.descHit:ClearAllPoints()
			ui.descHit:SetPoint("TOPLEFT", ui.sourceHit, "BOTTOMLEFT", 0, -2)
			ui.descHit:SetHeight(50)
			ui.detailDesc:SetHeight(50)
			local srcText = (e.source and e.source ~= "") and e.source or (e.owned and tr("В коллекции", "Collected") or tr("Источник не указан", "Unknown source"))
			ui.detailSource:SetText(srcText)
			ui.sourceHit.fullText = srcText
		end

		ui.detailDesc:SetText(e.desc or "")
		ui.descHit.fullText = e.desc or ""

		local idx, active = FindCompanionIndex(e.pet, e.spell)
		if e.owned and idx then
			ui.summonBtn:Enable()
			if active then
				ui.summonBtn:SetText(tr("Отпустить", "Dismiss"))
			else
				ui.summonBtn:SetText(e.pet and tr("Призвать", "Summon") or tr("Оседлать", "Mount"))
			end
			ui.statusText:SetText(tr("В коллекции", "Collected"))
			ui.statusText:SetTextColor(0.35, 0.90, 0.45)
		else
			ui.summonBtn:Disable()
			ui.summonBtn:SetText(e.pet and tr("Призвать", "Summon") or tr("Оседлать", "Mount"))
			ui.statusText:SetText(tr("Нет в коллекции", "Not collected"))
			ui.statusText:SetTextColor(0.60, 0.60, 0.60)
		end

		ui.ShowModel(e, retry)
	end

	RefreshList = function(scrollOnly)
		if not ui or not state.mode then return end
		local opts = state.prefs[state.mode]

		if not scrollOnly then
			local rows, chosen, total, owned, stars = FilterData()
			state.rows = rows
			state.chosen = chosen

			ui.countText:SetText(tr("В коллекции   ", "Collected   ")..owned.." / "..total)
			local ratio = (total > 0) and (owned / total) or 0
			if ratio > 0 then
				ui.progFill:SetWidth(max(2, 158 * ratio))
				ui.progFill:Show()
			else
				ui.progFill:Hide()
			end

			ui.favBtn:SetText(tr("Избранное ", "Favorites ")..stars)
			local fvfs = ui.favBtn:GetFontString()
			if opts.stars then
				ui.favBtn:SetBackdropBorderColor(1, 0.82, 0)
				if fvfs then fvfs:SetTextColor(1, 0.82, 0) end
			else
				ui.favBtn:SetBackdropBorderColor(unpack(E.media.bordercolor))
				if fvfs then fvfs:SetTextColor(0.92, 0.92, 0.92) end
			end

			local activeFilters = (opts.groups and 1 or 0) + (opts.store and 1 or 0) + (opts.stars and 1 or 0)
			local ffs = ui.filterBtn:GetFontString()
			if activeFilters > 0 then
				ui.filterBtn:SetText(tr("Фильтр ", "Filter ")..activeFilters)
				ui.filterBtn:SetBackdropBorderColor(1, 0.82, 0)
				if ffs then ffs:SetTextColor(1, 0.82, 0) end
			else
				ui.filterBtn:SetText(tr("Фильтр", "Filter"))
				ui.filterBtn:SetBackdropBorderColor(unpack(E.media.bordercolor))
				if ffs then ffs:SetTextColor(0.92, 0.92, 0.92) end
			end

			for _, b in ipairs(ui.scopeBtns) do
				local fs = b:GetFontString()
				if b.scopeId == opts.scope then
					b:SetBackdropBorderColor(1, 0.82, 0)
					if fs then fs:SetTextColor(1, 0.82, 0) end
					b.activeBar:Show()
				else
					b:SetBackdropBorderColor(unpack(E.media.bordercolor))
					if fs then fs:SetTextColor(0.90, 0.90, 0.90) end
					b.activeBar:Hide()
				end
			end
		end

		local maxScroll = max(0, #state.rows - VISIBLE_ROWS)
		opts.scroll = max(0, min(maxScroll, opts.scroll or 0))
		ui.scrollBar:SetMinMaxValues(0, maxScroll)
		if ui.scrollBar:GetValue() ~= opts.scroll then
			ui.scrollBar:SetValue(opts.scroll)
		end
		if maxScroll > 0 then ui.scrollBar:Show() else ui.scrollBar:Hide() end

		for i = 1, VISIBLE_ROWS do
			local row = ui.rowBtns[i]
			local item = state.rows[opts.scroll + i]
			if not item then
				row.entry = nil
				row.isHeading = false
				row.isSelected = false
				row:Hide()
			elseif item.heading then
				row.entry = nil
				row.isHeading = true
				row.headingName = item.heading
				row.isSelected = false
				row.iconHolder:Hide()
				row.name:Hide()
				row.sub:Hide()
				row.price:Hide()
				row.starBtn:Hide()
				local arrow = opts.folded[item.heading] and "[+] " or "[-] "
				row.groupText:SetText(arrow..item.heading.." ("..item.count..")")
				row.groupText:Show()
				row:SetBackdropColor(0.12, 0.11, 0.08, 0.85)
				row:SetBackdropBorderColor(0.35, 0.30, 0.18)
				row:Show()
			else
				row.entry = item
				row.isHeading = false
				row.headingName = nil
				row.groupText:Hide()
				row.iconHolder:Show()
				row.name:Show()
				row.sub:Show()

				row.icon:SetTexture(item.icon)
				row.icon:SetDesaturated(not item.owned)
				row.icon:SetAlpha(item.owned and 1 or 0.55)
				row.name:SetText(item.name or "")
				row.sub:SetText(item.label or "")

				local isSel = (state.chosen and state.chosen.token == item.token)
				row.isSelected = isSel
				if isSel then
					row:SetBackdropColor(0.16, 0.14, 0.09, 0.95)
					row:SetBackdropBorderColor(1, 0.82, 0)
					row.iconHolder:SetBackdropBorderColor(1, 0.82, 0)
					row.name:SetTextColor(1, 0.82, 0)
				else
					row:SetBackdropColor(0.09, 0.09, 0.09, 0.72)
					row:SetBackdropBorderColor(unpack(E.media.bordercolor))
					row.iconHolder:SetBackdropBorderColor(unpack(E.media.bordercolor))
					local _, rowPrice, rowOld = GetVisibleListing(item)
				if rowPrice then
					row.price:SetPrice(rowPrice, rowOld)
					row.sub:SetWidth(max(55, 146 - row.price:GetWidth()))
				else
					row.price:Hide()
					row.sub:SetWidth(150)
				end

				if item.owned then
						row.name:SetTextColor(1, 0.96, 0.88)
					else
						row.name:SetTextColor(0.62, 0.62, 0.62)
					end
				end
				row.sub:SetTextColor(item.owned and 0.65 or 0.48, item.owned and 0.65 or 0.48, item.owned and 0.65 or 0.48)

				local _, rowPrice, rowOld = GetVisibleListing(item)
				if rowPrice then
					row.price:SetPrice(rowPrice, rowOld)
					row.sub:SetWidth(max(55, 146 - row.price:GetWidth()))
				else
					row.price:Hide()
					row.sub:SetWidth(150)
				end

				if item.owned then
					row.starBtn:Show()
					row.starBtn.tex:SetDesaturated(not item.star)
					row.starBtn.tex:SetAlpha(item.star and 1 or 0.28)
				else
					row.starBtn:Hide()
				end
				row:Show()
			end
		end

		if not scrollOnly then
			UpdateDetail()
		end
	end

	local function ShouldShowPrimeCompanions()
		if not SpellBookFrame or not SpellBookFrame:IsShown() then return false end
		local bt = SpellBookFrame.bookType
		if bt ~= BOOKTYPE_MOUNT and bt ~= BOOKTYPE_COMPANION then return false end
		if _G.PrimeRetinueFrame and _G.PrimeRetinueFrame:IsShown() then return false end
		return true
	end

	local function DeactivatePrimeCompanions()
		if not ui then return end
		ui.filterMenu:Hide()
		ui.root:Hide()
		if state.active then
			state.active = false
			SetNativeCompanionWidgetsHidden(false)
			if SpellBookFrame.backdrop then
				SpellBookFrame.backdrop:ClearAllPoints()
				SpellBookFrame.backdrop:SetAllPoints(SpellBookFrame)
			end
			local firstTab = _G["SpellBookFrameTabButton1"]
			if firstTab then
				firstTab:ClearAllPoints()
				firstTab:SetPoint("BOTTOMLEFT", SpellBookFrame, "BOTTOMLEFT", 0, -30)
			end
		end
	end

	UpdateView = function()
		if not ShouldShowPrimeCompanions() then
			DeactivatePrimeCompanions()
			return
		end
		if not ui then BuildUI() end
		if not InCombatLockdown() and (SpellBookFrame:GetFrameLevel() or 0) > 70 then
			SpellBookFrame:SetFrameLevel(10)
			if SpellBookFrame.backdrop then
				SpellBookFrame.backdrop:SetFrameLevel(9)
			end
		end

		local bt = SpellBookFrame.bookType
		local isPet = (bt == BOOKTYPE_COMPANION)
		local modeChanged = (state.mode ~= bt)
		state.mode = bt
		state.isPet = isPet
		state.active = true

		SetNativeCompanionWidgetsHidden(true)

		ui.root:SetAlpha(1)
		ui.root:EnableMouse(true)
		ui.root:SetSize(BOOK_W, BOOK_H)
		ui.root:Show()
		if S.SetUIPanelWindowInfo and not InCombatLockdown() then
			S:SetUIPanelWindowInfo(SpellBookFrame, "width", BOOK_W, 0, true)
		end
		if SpellBookFrame.backdrop then
			SpellBookFrame.backdrop:ClearAllPoints()
			SpellBookFrame.backdrop:SetAllPoints(ui.root)
		end
		local firstTab = _G["SpellBookFrameTabButton1"]
		if firstTab then
			firstTab:ClearAllPoints()
			firstTab:SetPoint("BOTTOMLEFT", ui.root, "BOTTOMLEFT", 0, -30)
		end

		ui.title:SetText(isPet and (COMPANIONS or tr("Спутники", "Companions")) or (MOUNTS or tr("Транспорт", "Mounts")))
		ui.randomBtn.label:SetText(isPet and tr("Случайный\nспутник", "Random\ncompanion") or tr("Случайный\nтранспорт", "Random\nmount"))
		ui.randomBtn.icon:SetTexture(isPet and "Interface\\Icons\\INV_Box_PetCarrier_01" or "Interface\\Icons\\Ability_Mount_RidingHorse")

		if modeChanged then
			ui.filterMenu:Hide()
			ui.searchBox:ClearFocus()
			ui.searchBox:SetText(state.prefs[bt].query or "")
		end

		state.data = ReadRoster(isPet)
		RefreshList()
	end

	local updater = CreateFrame("Frame")
	updater:Hide()
	updater:SetScript("OnUpdate", function(self)
		self:Hide()
		UpdateView()
	end)

	local function ScheduleUpdate()
		UpdateView()
		updater:Show()
	end

	SpellBookFrame:HookScript("OnShow", ScheduleUpdate)
	SpellBookFrame:HookScript("OnHide", DeactivatePrimeCompanions)

	if type(_G.SpellBookFrame_Update) == "function" then
		hooksecurefunc("SpellBookFrame_Update", ScheduleUpdate)
	end

	local function HookRetinue()
		local rf = _G.PrimeRetinueFrame
		if rf and not rf.elvPrimeCompHooked then
			rf.elvPrimeCompHooked = true
			rf:HookScript("OnShow", DeactivatePrimeCompanions)
			rf:HookScript("OnHide", ScheduleUpdate)
		end
	end
	HookRetinue()
	SpellBookFrame:HookScript("OnShow", HookRetinue)
	if _G.PrimeRetinueUI and type(_G.PrimeRetinueUI.Open) == "function" then
		hooksecurefunc(_G.PrimeRetinueUI, "Open", function()
			HookRetinue()
			DeactivatePrimeCompanions()
		end)
	end

	local ev = CreateFrame("Frame")
	ev:RegisterEvent("COMPANION_UPDATE")
	ev:RegisterEvent("COMPANION_LEARNED")
	ev:RegisterEvent("SPELLS_CHANGED")
	ev:RegisterEvent("PLAYER_REGEN_ENABLED")
	ev:SetScript("OnEvent", function()
		if SpellBookFrame and SpellBookFrame:IsShown() and ShouldShowPrimeCompanions() then
			ScheduleUpdate()
		end
	end)

	local storeEv = CreateFrame("Frame")
	if storeEv.RegisterCustomEvent then
		storeEv:RegisterCustomEvent("STORE_PRODUCT_LIST_UPDATE")
		storeEv:RegisterCustomEvent("STORE_RELOADED")
		storeEv:SetScript("OnEvent", function(_, event, _, tab)
			if event == "STORE_RELOADED" or not tab then
				storeCache = {}
			else
				storeCache[tab] = nil
			end
			if SpellBookFrame and SpellBookFrame:IsShown() and ShouldShowPrimeCompanions() then
				ScheduleUpdate()
			end
		end)
	end
end

S:AddCallback("PrimeCompanions", LoadPrimeCompanions)
