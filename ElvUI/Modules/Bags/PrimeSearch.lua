local E, L, V, P, G = unpack(select(2, ...)) --Import: Engine, Locales, PrivateDB, ProfileDB, GlobalDB
local B = E:GetModule("Bags")

--Lua functions
local _G = _G
local pairs, ipairs, tonumber, type, select = pairs, ipairs, tonumber, type, select
local math_floor, math_ceil = math.floor, math.ceil
local string_find, string_match, string_lower, string_gsub, string_sub = string.find, string.match, string.lower, string.gsub, string.sub
local tinsert, twipe = table.insert, table.wipe

--WoW API / Variables (3.3.5a)
local CreateFrame = CreateFrame
local GameTooltip = GameTooltip
local GameTooltip_Hide = GameTooltip_Hide
local GetItemInfo = GetItemInfo
local GetItemStats = GetItemStats
local GetTime = GetTime
local GetContainerNumSlots = GetContainerNumSlots
local GetContainerItemLink = GetContainerItemLink
local GetKeyRingSize = GetKeyRingSize
local GetCurrentGuildBankTab = GetCurrentGuildBankTab
local GetGuildBankItemLink = GetGuildBankItemLink
local BankButtonIDToInvSlotID = BankButtonIDToInvSlotID
local KeyRingButtonIDToInvSlotID = KeyRingButtonIDToInvSlotID
local PlaySound = PlaySound
local KEYRING_CONTAINER = KEYRING_CONTAINER
local MAX_GUILDBANK_SLOTS_PER_TAB = MAX_GUILDBANK_SLOTS_PER_TAB
local UISpecialFrames = UISpecialFrames

-- Приватный тултип без хуков сторонних аддонов (для ленивого чтения статов)
local scanTip = CreateFrame("GameTooltip", "ElvUI_PrimeScanTooltip", nil, "GameTooltipTemplate")
scanTip:SetOwner(_G.WorldFrame, "ANCHOR_NONE")

-- Двухуровневый кэш слотов: slotCache["bag:0"][slotID] = { link, tier, absorbState, apiStats, linesLower, incomplete }
-- Статичный кэш по itemLink: linkMetaCache[itemLink] = { itemID, itemName, itemQuality, itemEquipLoc, canPrime, baseTier, apiStats, statLines }
-- Временный карантин недавно изменившихся слотов: freshSlots["bag:0"][slotID] = expireTime (не кэшируем "none" до прогрузки Custom_Attune)
local slotCache = {}
local linkMetaCache = {}
local freshSlots = {}
local registeredSearchBoxes = {}
local isInternalTooltipScan = false
local tooltipHooked = false

local MAX_TOOLTIPS_PER_PASS = 12
local inBatchPass = false
local scanBudget = MAX_TOOLTIPS_PER_PASS
local batchPending = false

local hasPendingBatch = false
local batchNeedsBags = false
local batchNeedsGB = false
local hasPendingDebounce = false
local debounceElapsed = 0
local debounceNeedsBags = false
local debounceNeedsGB = false
local hasDeferredRefresh = false
local deferredElapsed = 0
local hasFreshRecheck = false
local freshElapsed = 0
local freshNeedsBags = false
local freshNeedsGB = false

local updateFrame = CreateFrame("Frame")
updateFrame:Hide()

B.PrimeFilters = {
	matchAllStats = true, -- true = И (все выбранные), false = ИЛИ (любой из выбранных)
	tiers = {
		epic = false,
		legendary = false,
		titanic = false,
		none = false,
	},
	absorb = {
		full = false,    -- Поглощен: 100%
		partial = false, -- Не поглощён (0-99%)
		none = false,    -- Без механики поглощения
	},
	stats = {},
}

local filterFlags = {
	hasAny = false,
	anyTier = false,
	anyAbsorb = false,
	anyStat = false,
	matchAllStats = true,
}

local function UpdateFilterFlags()
	local f = B.PrimeFilters
	local anyTier, anyAbsorb, anyStat = false, false, false
	for _, v in pairs(f.tiers) do
		if v then anyTier = true break end
	end
	for _, v in pairs(f.absorb) do
		if v then anyAbsorb = true break end
	end
	for _, v in pairs(f.stats) do
		if v then anyStat = true break end
	end
	filterFlags.anyTier = anyTier
	filterFlags.anyAbsorb = anyAbsorb
	filterFlags.anyStat = anyStat
	filterFlags.hasAny = anyTier or anyAbsorb or anyStat
	filterFlags.matchAllStats = f.matchAllStats and true or false
end

local TIER_OPTIONS = {
	{ key = "epic",      label = "Эпический",    color = { 0.64, 0.21, 0.93 } },
	{ key = "legendary", label = "Легендарный",  color = { 1.00, 0.50, 0.00 } },
	{ key = "titanic",   label = "Титанический", color = { 0.22, 0.74, 0.97 } },
	{ key = "none",      label = "Без префикса", color = { 0.65, 0.67, 0.71 } },
}

local ABSORB_OPTIONS = {
	{ key = "full",    label = "Поглощён: 100%",       color = { 0.12, 1.00, 0.00 } },
	{ key = "partial", label = "Не поглощён (0–99%)",  color = { 0.38, 0.65, 0.98 } },
	{ key = "none",    label = "Без поглощения",       color = { 0.65, 0.67, 0.71 } },
}

local STAT_OPTIONS = {
	{
		key = "stamina",
		label = "Выносливость",
		apiKeys = { "ITEM_MOD_STAMINA_SHORT" },
		patterns = { "[Вв]ыносливост", "stamina" },
	},
	{
		key = "strength",
		label = "Сила",
		apiKeys = { "ITEM_MOD_STRENGTH_SHORT" },
		patterns = { "к силе" },
		excludePatterns = { "заклинан", "атак" },
	},
	{
		key = "agility",
		label = "Ловкость",
		apiKeys = { "ITEM_MOD_AGILITY_SHORT" },
		patterns = { "[Лл]овкост", "agility" },
	},
	{
		key = "intellect",
		label = "Интеллект",
		apiKeys = { "ITEM_MOD_INTELLECT_SHORT" },
		patterns = { "[Ии]нтеллект", "intellect" },
	},
	{
		key = "spirit",
		label = "Дух",
		apiKeys = { "ITEM_MOD_SPIRIT_SHORT" },
		patterns = { "к духу", "spirit" },
	},
	{
		key = "spellPower",
		label = "Сила заклинаний",
		apiKeys = { "ITEM_MOD_SPELL_POWER_SHORT" },
		patterns = { "[Сс]ил[аеуы]%s+заклинан", "spell power" },
	},
	{
		key = "attackPower",
		label = "Сила атаки",
		apiKeys = { "ITEM_MOD_ATTACK_POWER_SHORT" },
		patterns = { "[Сс]ил[аеуы]%s+атак", "attack power" },
	},
	{
		key = "crit",
		label = "Крит. удар",
		apiKeys = { "ITEM_MOD_CRIT_RATING_SHORT" },
		patterns = { "[Кк]ритическ", "critical strike" },
	},
	{
		key = "haste",
		label = "Скорость",
		apiKeys = { "ITEM_MOD_HASTE_RATING_SHORT" },
		patterns = { "[Сс]корост", "haste" },
	},
	{
		key = "hit",
		label = "Меткость",
		apiKeys = { "ITEM_MOD_HIT_RATING_SHORT" },
		patterns = { "[Мм]еткост", "hit rating" },
	},
	{
		key = "expertise",
		label = "Мастерство",
		apiKeys = { "ITEM_MOD_EXPERTISE_RATING_SHORT" },
		patterns = { "[Мм]астерств", "expertise" },
	},
	{
		key = "armorPen",
		label = "Пробивание брони",
		apiKeys = { "ITEM_MOD_ARMOR_PENETRATION_RATING_SHORT" },
		patterns = { "[Пп]робивани", "armor penetration" },
	},
	{
		key = "resilience",
		label = "Устойчивость",
		apiKeys = { "ITEM_MOD_RESILIENCE_RATING_SHORT" },
		patterns = { "[Уу]стойчивост", "resilience" },
	},
	{
		key = "defense",
		label = "Защита / Уклон / Парир",
		apiKeys = {
			"ITEM_MOD_DEFENSE_SKILL_RATING_SHORT",
			"ITEM_MOD_DODGE_RATING_SHORT",
			"ITEM_MOD_PARRY_RATING_SHORT",
			"ITEM_MOD_BLOCK_RATING_SHORT",
		},
		patterns = { "[Рр]ейтинг[ау]?%s+защит", "[Уу]клонен", "[Пп]арирован", "[Бб]локирован" },
	},
	{
		key = "mp5",
		label = "Восполнение маны",
		apiKeys = { "ITEM_MOD_MANA_REGENERATION_SHORT" },
		patterns = { "[Вв]осполнен.*ман", "mana every 5" },
	},
}

local STAT_BY_KEY = {}
for _, opt in ipairs(STAT_OPTIONS) do
	STAT_BY_KEY[opt.key] = opt
end

local function IsFreshSlot(containerKey, slotID)
	local bagFresh = freshSlots[containerKey]
	if not bagFresh then return false end
	local expiresAt = bagFresh[slotID]
	if not expiresAt then return false end
	if GetTime() >= expiresAt then
		bagFresh[slotID] = nil
		return false
	end
	return true
end

local function ClearFreshSlot(containerKey, slotID)
	local bagFresh = freshSlots[containerKey]
	if bagFresh then
		bagFresh[slotID] = nil
	end
end

function B:MarkPrimeSlotFresh(bagID, slotID, isGuildBank)
	if not bagID or not slotID then return end
	local containerKey = (isGuildBank and "gb:" or "bag:") .. bagID
	local bagTable = slotCache[containerKey]
	if bagTable then
		bagTable[slotID] = nil
	end
	local bagFresh = freshSlots[containerKey]
	if not bagFresh then
		bagFresh = {}
		freshSlots[containerKey] = bagFresh
	end
	bagFresh[slotID] = GetTime() + (isGuildBank and 0.95 or 0.85)
end

-- Инвалидируем в сумке только те слоты, у которых сменилась ссылка (или частичное поглощение),
-- и ставим их на кратковременный карантин (freshSlots), пока Custom_Attune досинхронизирует слот.
function B:SyncPrimeBagSlots(bagID)
	if not bagID then return end
	local containerKey = "bag:" .. bagID
	local numSlots = (bagID == KEYRING_CONTAINER) and GetKeyRingSize() or GetContainerNumSlots(bagID)
	local bagTable = slotCache[containerKey]
	local bagFresh = freshSlots[containerKey]
	local now = GetTime()

	if bagTable then
		for slotID in pairs(bagTable) do
			if slotID > numSlots then
				bagTable[slotID] = nil
			end
		end
	end

	for slotID = 1, numSlots do
		local link = GetContainerItemLink(bagID, slotID)
		local cached = bagTable and bagTable[slotID]
		if not link then
			if bagTable then bagTable[slotID] = nil end
			if bagFresh then bagFresh[slotID] = nil end
		elseif (not cached) or (cached.link ~= link) or (cached.absorbState == "partial") then
			if bagTable then bagTable[slotID] = nil end
			if not bagFresh then
				bagFresh = {}
				freshSlots[containerKey] = bagFresh
			end
			bagFresh[slotID] = now + 0.85
		end
	end
end

function B:SyncPrimeGuildBankTab(tab)
	tab = tab or GetCurrentGuildBankTab()
	if not tab or tab <= 0 then return end
	local containerKey = "gb:" .. tab
	local maxSlots = MAX_GUILDBANK_SLOTS_PER_TAB or 98
	local bagTable = slotCache[containerKey]
	local bagFresh = freshSlots[containerKey]
	local now = GetTime()

	for slotID = 1, maxSlots do
		local link = GetGuildBankItemLink(tab, slotID)
		local cached = bagTable and bagTable[slotID]
		if not link then
			if bagTable then bagTable[slotID] = nil end
			if bagFresh then bagFresh[slotID] = nil end
		elseif (not cached) or (cached.link ~= link) then
			if bagTable then bagTable[slotID] = nil end
			if not bagFresh then
				bagFresh = {}
				freshSlots[containerKey] = bagFresh
			end
			bagFresh[slotID] = now + 0.95
		end
	end
end

function B:ClearPrimeScanCache(scope)
	if not scope or scope == "full" then
		twipe(slotCache)
		twipe(linkMetaCache)
		twipe(freshSlots)
		return
	end
	if scope == "bags" then
		for k in pairs(slotCache) do
			if string_sub(k, 1, 4) == "bag:" then
				slotCache[k] = nil
			end
		end
		for k in pairs(freshSlots) do
			if string_sub(k, 1, 4) == "bag:" then
				freshSlots[k] = nil
			end
		end
	elseif scope == "gb" then
		for k in pairs(slotCache) do
			if string_sub(k, 1, 3) == "gb:" then
				slotCache[k] = nil
			end
		end
		for k in pairs(freshSlots) do
			if string_sub(k, 1, 3) == "gb:" then
				freshSlots[k] = nil
			end
		end
	elseif type(scope) == "string" and (string_sub(scope, 1, 4) == "bag:" or string_sub(scope, 1, 3) == "gb:") then
		-- Точечная очистка O(1) только для одной изменившейся сумки или вкладки
		slotCache[scope] = nil
		freshSlots[scope] = nil
	else
		twipe(slotCache)
		twipe(freshSlots)
	end
end

function B:HasPrimeFilters()
	return filterFlags.hasAny
end

function B:UpdatePrimeSearchIcons()
	local active = filterFlags.hasAny
	for _, eb in ipairs(registeredSearchBoxes) do
		if eb and eb.searchIcon then
			if active then
				eb.searchIcon:SetVertexColor(0.25, 0.78, 1.0)
			else
				eb.searchIcon:SetVertexColor(1, 1, 1)
			end
		end
	end
end

function B:RefreshAllPrimeSearches()
	B:UpdatePrimeSearchIcons()
	if (B.BagFrame and B.BagFrame:IsShown()) or (B.BankFrame and B.BankFrame:IsShown()) or (B.BagFrame and B.BagFrame.keyFrame and B.BagFrame.keyFrame:IsShown()) then
		B:RefreshSearch()
	end
	local gb = _G.GuildBankFrame
	if gb and gb:IsShown() and gb.mode == "bank" then
		B:SetGuildBankSearch()
	end
end

function B:ResetPrimeFilters()
	local f = B.PrimeFilters
	for k in pairs(f.tiers) do
		f.tiers[k] = false
	end
	for k in pairs(f.absorb) do
		f.absorb[k] = false
	end
	twipe(f.stats)

	UpdateFilterFlags()
	hasPendingBatch = false
	batchNeedsBags = false
	batchNeedsGB = false
	hasPendingDebounce = false
	debounceNeedsBags = false
	debounceNeedsGB = false
	hasDeferredRefresh = false
	hasFreshRecheck = false
	freshElapsed = 0
	freshNeedsBags = false
	freshNeedsGB = false
	updateFrame:Hide()

	if B.PrimeFilterMenu and B.PrimeFilterMenu.SyncCheckBoxes then
		B.PrimeFilterMenu:SyncCheckBoxes()
	end

	B:RefreshAllPrimeSearches()
end

local function IsGameTooltipBusy()
	if not GameTooltip then return true end
	if not GameTooltip:IsVisible() then return false end
	if (GameTooltip:GetAlpha() or 1) <= 0.05 then return false end
	if (GameTooltip:NumLines() or 0) == 0 then return false end
	return true
end

local function EnsureTooltipHook()
	if tooltipHooked or not GameTooltip then return end
	tooltipHooked = true
	GameTooltip:HookScript("OnHide", function()
		if not isInternalTooltipScan and filterFlags.hasAny then
			if hasPendingBatch then
				updateFrame:Show()
			elseif hasFreshRecheck then
				updateFrame:Show()
			elseif hasDeferredRefresh then
				deferredElapsed = 0.09
				updateFrame:Show()
			end
		end
	end)
end

updateFrame:SetScript("OnUpdate", function(self, elapsed)
	if hasPendingDebounce then
		debounceElapsed = debounceElapsed + elapsed
		if debounceElapsed >= 0.04 then
			local doBags = debounceNeedsBags
			local doGB = debounceNeedsGB
			hasPendingDebounce = false
			debounceElapsed = 0
			debounceNeedsBags = false
			debounceNeedsGB = false
			if B:IsSearching() then
				if doBags then
					B:RefreshSearch()
				end
				if doGB then
					local gb = _G.GuildBankFrame
					if gb and gb:IsShown() and gb.mode == "bank" then
						B:SetGuildBankSearch()
					end
				end
			end
		end
	end

	if hasPendingBatch then
		if not filterFlags.hasAny then
			hasPendingBatch = false
			batchNeedsBags = false
			batchNeedsGB = false
		elseif (not filterFlags.anyAbsorb) or (not IsGameTooltipBusy()) then
			local doBags = batchNeedsBags
			local doGB = batchNeedsGB
			hasPendingBatch = false
			batchNeedsBags = false
			batchNeedsGB = false
			if doBags then
				B:RefreshSearch()
			end
			if doGB then
				local gb = _G.GuildBankFrame
				if gb and gb:IsShown() and gb.mode == "bank" then
					B:SetGuildBankSearch()
				end
			end
		end
	end

	if hasFreshRecheck then
		if not filterFlags.hasAny then
			hasFreshRecheck = false
			freshElapsed = 0
			freshNeedsBags = false
			freshNeedsGB = false
		elseif (not filterFlags.anyAbsorb) or (not IsGameTooltipBusy()) then
			freshElapsed = freshElapsed + elapsed
			if freshElapsed >= 0.22 then
				local doBags = freshNeedsBags
				local doGB = freshNeedsGB
				hasFreshRecheck = false
				freshElapsed = 0
				freshNeedsBags = false
				freshNeedsGB = false
				if doBags and ((B.BagFrame and B.BagFrame:IsShown()) or (B.BankFrame and B.BankFrame:IsShown()) or (B.BagFrame and B.BagFrame.keyFrame and B.BagFrame.keyFrame:IsShown())) then
					B:RefreshSearch()
				end
				if doGB then
					local gb = _G.GuildBankFrame
					if gb and gb:IsShown() and gb.mode == "bank" then
						B:SetGuildBankSearch()
					end
				end
			end
		end
	end

	if hasDeferredRefresh then
		if not filterFlags.hasAny then
			hasDeferredRefresh = false
			deferredElapsed = 0
		elseif not IsGameTooltipBusy() then
			deferredElapsed = deferredElapsed + elapsed
			if deferredElapsed >= 0.12 then
				hasDeferredRefresh = false
				deferredElapsed = 0
				B:RefreshAllPrimeSearches()
			end
		end
	end

	if (not hasPendingDebounce) and (not hasPendingBatch) and (not hasDeferredRefresh) and (not hasFreshRecheck) then
		self:Hide()
	end
end)

local function ScheduleDeferredRefresh()
	EnsureTooltipHook()
	hasDeferredRefresh = true
	deferredElapsed = 0
	updateFrame:Show()
end

local function ScheduleFreshRecheck(isGuildBank)
	if isGuildBank then
		freshNeedsGB = true
	else
		freshNeedsBags = true
	end
	if not hasFreshRecheck then
		hasFreshRecheck = true
		freshElapsed = 0
	end
	EnsureTooltipHook()
	updateFrame:Show()
end

function B:SchedulePrimeSearchRefresh(isGuildBank)
	if isGuildBank then
		debounceNeedsGB = true
	else
		debounceNeedsBags = true
	end
	hasPendingDebounce = true
	debounceElapsed = 0
	updateFrame:Show()
end

function B:BeginPrimeScanBatch()
	inBatchPass = true
	scanBudget = MAX_TOOLTIPS_PER_PASS
	batchPending = false
end

function B:FinishPrimeScanBatch(isGuildBank)
	inBatchPass = false
	if batchPending then
		if isGuildBank then
			batchNeedsGB = true
		else
			batchNeedsBags = true
		end
		hasPendingBatch = true
		EnsureTooltipHook()
		updateFrame:Show()
	end
end

local function StripColorCodes(text)
	if not text then return "" end
	local clean = string_gsub(text, "|c%x%x%x%x%x%x%x%x", "")
	clean = string_gsub(clean, "|r", "")
	return clean
end

local function DetectTierFromText(text)
	if not text or text == "" then return "none" end
	local clean = StripColorCodes(text)
	if string_find(clean, "[Титанический]", 1, true) then
		return "titanic"
	elseif string_find(clean, "[Легендарный]", 1, true) then
		return "legendary"
	elseif string_find(clean, "[Эпический]", 1, true) then
		return "epic"
	end
	return "none"
end

local function HasRandomSuffix(itemLink)
	if type(itemLink) ~= "string" then
		return false
	end
	local suffixId = tonumber(string_match(itemLink, "item:%d+:%-?%d*:%-?%d*:%-?%d*:%-?%d*:%-?%d*:([^:]+)"))
	return suffixId ~= nil and suffixId ~= 0
end

local function ResolveSlotButton(bagID, slotID, isGuildBank)
	if isGuildBank then
		local col = math_ceil(slotID / 14)
		local btnIdx = slotID % 14
		if col == 0 then col = 1 end
		if btnIdx == 0 then btnIdx = 14 end
		return _G["GuildBankColumn" .. col .. "Button" .. btnIdx]
	elseif bagID == KEYRING_CONTAINER then
		return _G["ElvUIKeyFrameItem" .. slotID]
	elseif bagID == -1 or (bagID >= 5 and bagID <= 11) then
		return B.BankFrame and B.BankFrame.Bags and B.BankFrame.Bags[bagID] and B.BankFrame.Bags[bagID][slotID]
	else
		return B.BagFrame and B.BagFrame.Bags and B.BagFrame.Bags[bagID] and B.BagFrame.Bags[bagID][slotID]
	end
end

local function IsTooltipOwnedBySlot(bagID, slotID, isGuildBank)
	if not GameTooltip or not GameTooltip:IsVisible() then return false end
	if (GameTooltip:NumLines() or 0) == 0 then return false end
	local slotButton = ResolveSlotButton(bagID, slotID, isGuildBank)
	return slotButton ~= nil and GameTooltip:GetOwner() == slotButton
end

local function MatchCustomAttuneTexture(tex)
	if type(tex) ~= "string" or tex == "" then return "none" end
	local lower = string_lower(tex)
	if not string_find(lower, "custom_attune", 1, true) then
		return "none"
	end
	if string_find(lower, "titan", 1, true) then
		return "titanic"
	elseif string_find(lower, "legendary", 1, true) then
		return "legendary"
	elseif string_find(lower, "epic", 1, true) then
		return "epic"
	end
	return "none"
end

local function CheckRegionsForTier(...)
	local count = select("#", ...)
	for i = 1, count do
		local region = select(i, ...)
		if region and region.IsShown and region:IsShown() and region.GetTexture then
			local tier = MatchCustomAttuneTexture(region:GetTexture())
			if tier ~= "none" then
				return tier
			end
		end
	end
	return "none"
end

local function CheckChildrenForTier(...)
	local count = select("#", ...)
	for i = 1, count do
		local child = select(i, ...)
		if child and child.IsShown and child:IsShown() then
			local tier = CheckRegionsForTier(child:GetRegions())
			if tier ~= "none" then
				return tier
			end
		end
	end
	return "none"
end

local function DetectTierFromSlotButton(bagID, slotID, isGuildBank)
	local btn = ResolveSlotButton(bagID, slotID, isGuildBank)
	if not btn then return "none" end

	local tier = CheckRegionsForTier(btn:GetRegions())
	if tier ~= "none" then
		return tier
	end

	return CheckChildrenForTier(btn:GetChildren())
end

local function PopulateTooltip(tip, bagID, slotID, isGuildBank)
	tip:ClearLines()
	if isGuildBank then
		tip:SetGuildBankItem(bagID, slotID)
	elseif bagID == -1 then
		tip:SetInventoryItem("player", BankButtonIDToInvSlotID(slotID))
	elseif bagID == KEYRING_CONTAINER then
		tip:SetInventoryItem("player", KeyRingButtonIDToInvSlotID(slotID))
	else
		tip:SetBagItem(bagID, slotID)
	end
end

-- Приватный скан статов по itemLink (без хуков GameTooltip других аддонов)
local function ScanPrivateStatLines(itemLink)
	scanTip:SetOwner(_G.WorldFrame, "ANCHOR_NONE")
	scanTip:ClearLines()
	scanTip:SetHyperlink(itemLink)

	local linesLower = {}
	local numLines = scanTip:NumLines() or 0
	for i = 1, numLines do
		local leftFS = _G["ElvUI_PrimeScanTooltipTextLeft" .. i]
		local text = leftFS and leftFS:GetText()
		if text and text ~= "" then
			tinsert(linesLower, string_lower(StripColorCodes(text)))
		end
	end
	scanTip:Hide()
	return linesLower
end

-- WoW Prime добавляет префиксы и реальный статус поглощения конкретного кованого слота
-- только когда у GameTooltip владельцем указана сама кнопка слота (SetOwner(slotButton, "ANCHOR_NONE")).
local function ScanTooltipLines(bagID, slotID, isGuildBank)
	local slotButton = ResolveSlotButton(bagID, slotID, isGuildBank)
	local reuseLiveTooltip = GameTooltip and GameTooltip:IsVisible() and slotButton and GameTooltip:GetOwner() == slotButton and (GameTooltip:NumLines() or 0) > 0
	local useGameTooltip = (not reuseLiveTooltip) and GameTooltip and (not IsGameTooltipBusy())
	local tip = (reuseLiveTooltip or useGameTooltip) and GameTooltip or scanTip
	local prefix = (reuseLiveTooltip or useGameTooltip) and "GameTooltipTextLeft" or "ElvUI_PrimeScanTooltipTextLeft"

	if not reuseLiveTooltip then
		local owner = useGameTooltip and (slotButton or _G.UIParent) or _G.WorldFrame
		if useGameTooltip then
			isInternalTooltipScan = true
		end
		tip:SetOwner(owner, "ANCHOR_NONE")
		PopulateTooltip(tip, bagID, slotID, isGuildBank)
	end

	local tier = "none"
	local tipAbsorbState = nil
	local linesLower = {}

	local numLines = tip:NumLines() or 0
	for i = 1, numLines do
		local leftFS = _G[prefix .. i]
		local text = leftFS and leftFS:GetText()
		if text and text ~= "" then
			local clean = StripColorCodes(text)
			if tier == "none" and i <= 3 then
				tier = DetectTierFromText(clean)
			end

			if string_find(clean, "Поглощение:", 1, true) then
				local pct = tonumber(string_match(clean, "(%d+)%%")) or 0
				tipAbsorbState = (pct >= 100) and "full" or "partial"
			elseif string_find(clean, "Поглощен:", 1, true)
				or string_find(clean, "Поглощён:", 1, true)
				or string_find(clean, "Поглощено:", 1, true)
			then
				local pct = tonumber(string_match(clean, "(%d+)%%"))
				if pct and pct < 100 then
					tipAbsorbState = "partial"
				else
					tipAbsorbState = "full"
				end
			end

			tinsert(linesLower, string_lower(clean))
		end
	end

	if useGameTooltip then
		tip:ClearLines()
		tip:Hide()
		isInternalTooltipScan = false
	elseif not reuseLiveTooltip then
		tip:Hide()
	end

	return tier, tipAbsorbState, linesLower, (not (reuseLiveTooltip or useGameTooltip))
end

local function ResolvePrimeAbsorbState(itemID, itemLink, tipAbsorbState, tooltipDeferred)
	if not tooltipDeferred then
		return tipAbsorbState or "none"
	end

	if tipAbsorbState then
		return tipAbsorbState
	end

	local inAbsorbedSet = (_G.CustomAttuneAbsorbedSet and itemID and _G.CustomAttuneAbsorbedSet[itemID]) and true or false
	local canStatus = (type(_G.CustomAttuneItemStatus) == "function" and itemID) and (_G.CustomAttuneItemStatus(itemID) and true or false) or false

	if type(_G.CustomAttuneProgress) == "function" and itemID then
		local curTier, nextTier, curXP, maxXP = _G.CustomAttuneProgress(itemID)
		if nextTier ~= nil or (type(maxXP) == "number" and maxXP > 0) then
			local pct = 0
			if type(curXP) == "number" and type(maxXP) == "number" and maxXP > 0 then
				pct = math_floor((curXP / maxXP) * 100)
			end
			return (pct >= 100) and "full" or "partial"
		end

		if HasRandomSuffix(itemLink) then
			return canStatus and "partial" or "none"
		end

		if inAbsorbedSet then
			return "full"
		end
		if type(curTier) == "number" and curTier > 0 then
			return "full"
		end
		if curTier == -1 and not canStatus then
			return "none"
		end
	end

	if inAbsorbedSet then
		return "full"
	end

	if type(_G.CustomAttuneAbsorbedTier) == "function" and itemID then
		local absorbedTier = _G.CustomAttuneAbsorbedTier(itemID)
		if type(absorbedTier) == "number" and absorbedTier > 0 then
			return "full"
		end
	end

	if canStatus then
		return "partial"
	end

	return "none"
end

local function GetOrBuildLinkMeta(itemLink)
	local meta = linkMetaCache[itemLink]
	if meta then
		return meta
	end

	local itemName, _, itemQuality, _, _, _, _, _, itemEquipLoc = GetItemInfo(itemLink)
	if not itemName then
		return nil
	end

	local quality = itemQuality or 0
	local equipLoc = itemEquipLoc or ""
	local canPrime = (equipLoc ~= "" and equipLoc ~= "INVTYPE_BAG" and quality >= 2)

	meta = {
		itemID = tonumber(string_match(itemLink, "item:(%d+)")),
		itemName = itemName,
		itemQuality = quality,
		itemEquipLoc = equipLoc,
		canPrime = canPrime,
		baseTier = DetectTierFromText(itemName),
		apiStats = GetItemStats(itemLink) or {},
		statLines = (quality == 0 or equipLoc == "INVTYPE_BAG") and {} or nil,
	}
	linkMetaCache[itemLink] = meta
	return meta
end

local function LineMatchesStatOption(lineLower, opt)
	if not lineLower or lineLower == "" then return false end
	if opt.excludePatterns then
		for _, ex in ipairs(opt.excludePatterns) do
			if string_find(lineLower, ex) then
				return false
			end
		end
	end
	for _, pat in ipairs(opt.patterns) do
		if string_find(lineLower, pat) then
			return true
		end
	end
	return false
end

local function ApiHasStat(apiStats, opt)
	if not apiStats or not opt.apiKeys then return false end
	for _, apiKey in ipairs(opt.apiKeys) do
		local val = apiStats[apiKey]
		if val and val > 0 then
			return true
		end
	end
	return false
end

-- Возвращает (matched, definitive): если definitive == true, тултип можно вообще не открывать
local function EvaluateStatsFromApi(apiStats, checkedStats, matchAll)
	if matchAll then
		for statKey, isChecked in pairs(checkedStats) do
			if isChecked then
				local opt = STAT_BY_KEY[statKey]
				if not opt or not ApiHasStat(apiStats, opt) then
					return false, false
				end
			end
		end
		return true, true
	else
		for statKey, isChecked in pairs(checkedStats) do
			if isChecked then
				local opt = STAT_BY_KEY[statKey]
				if opt and ApiHasStat(apiStats, opt) then
					return true, true
				end
			end
		end
		return false, false
	end
end

local function ItemHasStatFull(apiStats, statLines, statKey)
	local opt = STAT_BY_KEY[statKey]
	if not opt then return false end

	if ApiHasStat(apiStats, opt) then
		return true
	end

	if statLines then
		for _, lineLower in ipairs(statLines) do
			if LineMatchesStatOption(lineLower, opt) then
				return true
			end
		end
	end

	return false
end

local function EvaluateStatsFull(apiStats, statLines, checkedStats, matchAll)
	if matchAll then
		for statKey, isChecked in pairs(checkedStats) do
			if isChecked and not ItemHasStatFull(apiStats, statLines, statKey) then
				return false
			end
		end
		return true
	else
		for statKey, isChecked in pairs(checkedStats) do
			if isChecked and ItemHasStatFull(apiStats, statLines, statKey) then
				return true
			end
		end
		return false
	end
end

function B:InspectPrimeSlot(bagID, slotID, isGuildBank, itemLink, preloadedMeta)
	if not itemLink then return nil end

	local containerKey = (isGuildBank and "gb:" or "bag:") .. bagID
	local bagTable = slotCache[containerKey]
	local cached = bagTable and bagTable[slotID]
	if cached and cached.link == itemLink and not cached.incomplete then
		if isGuildBank then
			cached.tier = DetectTierFromSlotButton(bagID, slotID, true)
		end
		return cached
	end

	local meta = preloadedMeta or GetOrBuildLinkMeta(itemLink)
	if not meta then
		ScheduleDeferredRefresh()
		return {
			link = itemLink,
			tier = isGuildBank and DetectTierFromSlotButton(bagID, slotID, true) or "none",
			absorbState = "none",
			apiStats = {},
			linesLower = {},
			incomplete = true,
		}
	end

	-- Мгновенный путь для не-экипировки (зелья, реагенты, камни, сумки и т.п.)
	if not meta.canPrime then
		local info = {
			link = itemLink,
			tier = isGuildBank and DetectTierFromSlotButton(bagID, slotID, true) or "none",
			absorbState = "none",
			apiStats = meta.apiStats,
			linesLower = meta.statLines or {},
			incomplete = false,
		}
		if not bagTable then
			bagTable = {}
			slotCache[containerKey] = bagTable
		end
		bagTable[slotID] = info
		return info
	end

	local tipTier, tipAbsorbState, linesLower, tooltipDeferred = ScanTooltipLines(bagID, slotID, isGuildBank)
	local finalTier
	if isGuildBank then
		finalTier = DetectTierFromSlotButton(bagID, slotID, true)
	else
		finalTier = (tipTier ~= "none") and tipTier or meta.baseTier
		if finalTier == "none" then
			finalTier = DetectTierFromSlotButton(bagID, slotID, false)
		end
	end
	local absorbState = ResolvePrimeAbsorbState(meta.itemID, itemLink, tipAbsorbState, tooltipDeferred)

	if (not meta.statLines) and linesLower and #linesLower > 0 then
		meta.statLines = linesLower
	end

	local isFresh = IsFreshSlot(containerKey, slotID)
	local unresolvedFresh = isFresh and meta.canPrime and (
		(finalTier == "none" and absorbState == "none")
		or (filterFlags.anyTier and finalTier == "none")
		or (filterFlags.anyAbsorb and absorbState == "none")
	)

	local info = {
		link = itemLink,
		tier = finalTier,
		absorbState = absorbState,
		apiStats = meta.apiStats,
		linesLower = linesLower,
		incomplete = tooltipDeferred or unresolvedFresh,
	}

	if tooltipDeferred then
		ScheduleDeferredRefresh()
	elseif unresolvedFresh then
		ScheduleFreshRecheck(isGuildBank)
	else
		if isFresh then
			ClearFreshSlot(containerKey, slotID)
		end
		if not bagTable then
			bagTable = {}
			slotCache[containerKey] = bagTable
		end
		bagTable[slotID] = info
	end

	return info
end

function B:MatchesPrimeFilters(bagID, slotID, isGuildBank, itemLink)
	if not filterFlags.hasAny then
		return true
	end
	if not itemLink then
		return false
	end

	-- Не сканируем закрытый банк при поиске в открытых сумках
	if not isGuildBank and (bagID == -1 or (bagID >= 5 and bagID <= 11)) then
		if B.BankFrame and not B.BankFrame:IsShown() then
			return true
		end
	end

	local f = B.PrimeFilters
	local anyTier = filterFlags.anyTier
	local anyAbsorb = filterFlags.anyAbsorb
	local anyStat = filterFlags.anyStat

	-- 1. Метаданные из GetItemInfo (кэш по itemLink, без тултипа)
	local meta = GetOrBuildLinkMeta(itemLink)
	if not meta then
		ScheduleDeferredRefresh()
		return false
	end

	local containerKey = (isGuildBank and "gb:" or "bag:") .. bagID
	local bagTable = slotCache[containerKey]
	local cached = bagTable and bagTable[slotID]
	if cached and cached.link ~= itemLink then
		cached = nil
	end

	-- 2. Проверка ковки (tiers): в ГБ строго с кнопки, в сумках/банке — быстрый позитивный путь + фоллбэк на тултип слота
	if anyTier then
		local resolvedTier
		if isGuildBank then
			resolvedTier = DetectTierFromSlotButton(bagID, slotID, true)
			if resolvedTier ~= "none" then
				ClearFreshSlot(containerKey, slotID)
			elseif meta.canPrime and IsFreshSlot(containerKey, slotID) then
				ScheduleFreshRecheck(true)
			end
		elseif not meta.canPrime then
			resolvedTier = "none"
		elseif cached and (not cached.incomplete) and cached.tier then
			resolvedTier = cached.tier
		elseif meta.baseTier ~= "none" then
			resolvedTier = meta.baseTier
		else
			local btnTier = DetectTierFromSlotButton(bagID, slotID, false)
			if btnTier ~= "none" then
				resolvedTier = btnTier
				ClearFreshSlot(containerKey, slotID)
			else
				if inBatchPass and IsGameTooltipBusy() and not IsTooltipOwnedBySlot(bagID, slotID, false) then
					ScheduleDeferredRefresh()
					return false
				end
				if inBatchPass and scanBudget <= 0 then
					batchPending = true
					return false
				end
				if inBatchPass then
					scanBudget = scanBudget - 1
				end
				local inspected = B:InspectPrimeSlot(bagID, slotID, false, itemLink, meta)
				if not inspected then
					return false
				end
				cached = inspected
				resolvedTier = inspected.tier
			end
		end

		if not f.tiers[resolvedTier] then
			return false
		end
	end

	if not anyStat and not anyAbsorb then
		return true
	end

	-- 3. Проверка статов (GetItemStats -> приватный scanTip 1 раз на itemLink) ПЕРЕД тяжелым GameTooltip
	if anyStat then
		local apiMatched, apiDefinitive = EvaluateStatsFromApi(meta.apiStats, f.stats, filterFlags.matchAllStats)
		if apiDefinitive then
			if not apiMatched then
				return false
			end
		else
			if (not meta.statLines) and cached and cached.linesLower and #cached.linesLower > 0 then
				meta.statLines = cached.linesLower
			end
			if not meta.statLines then
				if inBatchPass and scanBudget <= 0 then
					batchPending = true
					return false
				end
				if inBatchPass then
					scanBudget = scanBudget - 1
				end
				meta.statLines = ScanPrivateStatLines(itemLink)
			end
			if not EvaluateStatsFull(meta.apiStats, meta.statLines, f.stats, filterFlags.matchAllStats) then
				return false
			end
		end
	end

	-- 4. Фильтр поглощения (только для экипировки, с бюджетом кадров и защитой от курсора)
	if anyAbsorb then
		local absorbState
		if not meta.canPrime then
			absorbState = "none"
		elseif cached and (not cached.incomplete) and cached.absorbState then
			absorbState = cached.absorbState
		else
			if inBatchPass and IsGameTooltipBusy() and not IsTooltipOwnedBySlot(bagID, slotID, isGuildBank) then
				ScheduleDeferredRefresh()
				return false
			end
			if inBatchPass and scanBudget <= 0 then
				batchPending = true
				return false
			end
			if inBatchPass then
				scanBudget = scanBudget - 1
			end
			local inspected = B:InspectPrimeSlot(bagID, slotID, isGuildBank, itemLink, meta)
			if not inspected then
				return false
			end
			absorbState = inspected.absorbState
		end

		if not f.absorb[absorbState] then
			return false
		end
	end

	return true
end

local function CreateFilterCheckBox(parent, labelText, r, g, b, onToggle)
	local cb = CreateFrame("CheckButton", nil, parent)
	cb:Size(14, 14)
	cb:SetTemplate("Default")

	local checkTex = cb:CreateTexture(nil, "OVERLAY")
	checkTex:SetTexture("Interface\\Buttons\\UI-CheckBox-Check")
	checkTex:SetPoint("TOPLEFT", -3, 3)
	checkTex:SetPoint("BOTTOMRIGHT", 3, -3)
	cb:SetCheckedTexture(checkTex)

	local fs = cb:CreateFontString(nil, "OVERLAY")
	fs:FontTemplate(nil, 11)
	fs:Point("LEFT", cb, "RIGHT", 6, 0)
	fs:SetText(labelText)
	fs:SetTextColor(r or 0.9, g or 0.9, b or 0.9)
	cb.text = fs

	-- Расширяем кликабельную область на всю строку с текстом
	cb:SetHitRectInsets(0, -140, -3, -3)

	cb:SetScript("OnClick", function(self)
		local checked = self:GetChecked() and true or false
		PlaySound(checked and "igMainMenuOptionCheckBoxOn" or "igMainMenuOptionCheckBoxOff")
		onToggle(checked)
	end)

	return cb
end

function B:CreatePrimeFilterMenu()
	if B.PrimeFilterMenu then return B.PrimeFilterMenu end

	local menu = CreateFrame("Frame", "ElvUI_PrimeFilterMenu", E.UIParent)
	menu:Size(372, 344)
	menu:SetTemplate("Default", false, true)
	menu:SetBackdropColor(0.05, 0.05, 0.06, 0.96)
	menu:SetFrameStrata("DIALOG")
	menu:SetFrameLevel(120)
	menu:EnableMouse(true)
	menu:SetClampedToScreen(true)
	menu:Hide()

	tinsert(UISpecialFrames, "ElvUI_PrimeFilterMenu")

	local title = menu:CreateFontString(nil, "OVERLAY")
	title:FontTemplate(nil, 12, "OUTLINE")
	title:Point("TOPLEFT", 10, -9)
	title:SetText("Фильтры поиска WoW Prime")
	title:SetTextColor(0.95, 0.95, 0.95)

	local closeBtn = CreateFrame("Button", nil, menu)
	closeBtn:Size(16, 16)
	closeBtn:Point("TOPRIGHT", -6, -6)
	closeBtn:SetTemplate("Default")
	local closeFS = closeBtn:CreateFontString(nil, "OVERLAY")
	closeFS:FontTemplate(nil, 11, "OUTLINE")
	closeFS:Point("CENTER", 0, 1)
	closeFS:SetText("x")
	closeBtn:SetScript("OnClick", function() menu:Hide() end)

	local sepTop = menu:CreateTexture(nil, "ARTWORK")
	sepTop:SetTexture(E.media.blankTex)
	sepTop:SetVertexColor(0.25, 0.25, 0.28, 0.9)
	sepTop:Height(1)
	sepTop:Point("TOPLEFT", 8, -26)
	sepTop:Point("TOPRIGHT", -8, -26)

	local sepMid = menu:CreateTexture(nil, "ARTWORK")
	sepMid:SetTexture(E.media.blankTex)
	sepMid:SetVertexColor(0.22, 0.22, 0.25, 0.85)
	sepMid:Width(1)
	sepMid:Point("TOPLEFT", 174, -32)
	sepMid:Point("BOTTOMLEFT", 174, 10)

	-- Левая колонка: Префиксы + Поглощение
	local tierHeader = menu:CreateFontString(nil, "OVERLAY")
	tierHeader:FontTemplate(nil, 11)
	tierHeader:Point("TOPLEFT", 10, -34)
	tierHeader:SetText("Префикс предмета")
	tierHeader:SetTextColor(0.62, 0.65, 0.70)

	menu.tierChecks = {}
	for i, opt in ipairs(TIER_OPTIONS) do
		local cb = CreateFilterCheckBox(menu, opt.label, opt.color[1], opt.color[2], opt.color[3], function(checked)
			B.PrimeFilters.tiers[opt.key] = checked
			UpdateFilterFlags()
			B:RefreshAllPrimeSearches()
		end)
		cb:Point("TOPLEFT", 10, -34 - (i * 20))
		menu.tierChecks[opt.key] = cb
	end

	local absorbHeader = menu:CreateFontString(nil, "OVERLAY")
	absorbHeader:FontTemplate(nil, 11)
	absorbHeader:Point("TOPLEFT", 10, -142)
	absorbHeader:SetText("Поглощение")
	absorbHeader:SetTextColor(0.62, 0.65, 0.70)

	menu.absorbChecks = {}
	for i, opt in ipairs(ABSORB_OPTIONS) do
		local cb = CreateFilterCheckBox(menu, opt.label, opt.color[1], opt.color[2], opt.color[3], function(checked)
			B.PrimeFilters.absorb[opt.key] = checked
			UpdateFilterFlags()
			B:RefreshAllPrimeSearches()
		end)
		cb:Point("TOPLEFT", 10, -142 - (i * 20))
		menu.absorbChecks[opt.key] = cb
	end

	-- Кнопка переключения режима статов: И / ИЛИ
	local modeBtn = CreateFrame("Button", nil, menu)
	modeBtn:Size(156, 20)
	modeBtn:Point("TOPLEFT", 10, -234)
	modeBtn:SetTemplate("Default")
	modeBtn:StyleButton()
	local modeFS = modeBtn:CreateFontString(nil, "OVERLAY")
	modeFS:FontTemplate(nil, 11)
	modeFS:SetPoint("CENTER")
	modeBtn.text = modeFS
	modeBtn:SetScript("OnClick", function()
		B.PrimeFilters.matchAllStats = not B.PrimeFilters.matchAllStats
		PlaySound("igMainMenuOptionCheckBoxOn")
		UpdateFilterFlags()
		menu:SyncCheckBoxes()
		B:RefreshAllPrimeSearches()
	end)
	menu.modeBtn = modeBtn

	-- Правая колонка: Статы
	local statHeader = menu:CreateFontString(nil, "OVERLAY")
	statHeader:FontTemplate(nil, 11)
	statHeader:Point("TOPLEFT", 184, -34)
	statHeader:SetText("Характеристики (статы)")
	statHeader:SetTextColor(0.62, 0.65, 0.70)

	menu.statChecks = {}
	for i, opt in ipairs(STAT_OPTIONS) do
		local cb = CreateFilterCheckBox(menu, opt.label, 0.90, 0.92, 0.95, function(checked)
			B.PrimeFilters.stats[opt.key] = checked or nil
			UpdateFilterFlags()
			B:RefreshAllPrimeSearches()
		end)
		cb:Point("TOPLEFT", 184, -34 - (i * 18))
		menu.statChecks[opt.key] = cb
	end

	-- Нижняя кнопка сброса
	local resetBtn = CreateFrame("Button", nil, menu)
	resetBtn:Size(156, 22)
	resetBtn:Point("BOTTOMLEFT", 10, 10)
	resetBtn:SetTemplate("Default")
	resetBtn:StyleButton()
	local resetFS = resetBtn:CreateFontString(nil, "OVERLAY")
	resetFS:FontTemplate(nil, 11)
	resetFS:SetPoint("CENTER")
	resetFS:SetText("Сбросить фильтры")
	resetBtn:SetScript("OnClick", function()
		PlaySound("igMainMenuOptionCheckBoxOff")
		B:ResetPrimeFilters()
	end)

	function menu:SyncCheckBoxes()
		local f = B.PrimeFilters
		for k, cb in pairs(self.tierChecks) do
			cb:SetChecked(f.tiers[k] and true or false)
		end
		for k, cb in pairs(self.absorbChecks) do
			cb:SetChecked(f.absorb[k] and true or false)
		end
		for k, cb in pairs(self.statChecks) do
			cb:SetChecked(f.stats[k] and true or false)
		end
		self.modeBtn.text:SetText(f.matchAllStats and "Статы: ВСЕ (И)" or "Статы: ЛЮБОЙ (ИЛИ)")
	end

	menu:SetScript("OnShow", function(self)
		self:SetBackdropColor(0.05, 0.05, 0.06, 0.96)
		self:SyncCheckBoxes()
	end)

	B.PrimeFilterMenu = menu
	return menu
end

function B:TogglePrimeFilterMenu(editBox)
	local menu = B:CreatePrimeFilterMenu()
	if menu:IsShown() and menu.anchorBox == editBox then
		menu:Hide()
		return
	end

	menu.anchorBox = editBox
	menu:ClearAllPoints()

	local anchor = editBox.backdrop or editBox
	local bottom = anchor:GetBottom() or 400
	if bottom > 360 then
		menu:Point("TOPLEFT", anchor, "BOTTOMLEFT", 0, -4)
	else
		menu:Point("BOTTOMLEFT", anchor, "TOPLEFT", 0, 4)
	end

	menu:Show()
end

function B:HidePrimeFilterMenu(editBox)
	local menu = B.PrimeFilterMenu
	if not menu or not menu:IsShown() then return end
	if not editBox or menu.anchorBox == editBox then
		menu:Hide()
	end
end

function B:AttachPrimeFilterButton(editBox)
	if not editBox or editBox.searchButton then return end

	local btn = CreateFrame("Button", nil, editBox)
	btn:SetFrameLevel(editBox:GetFrameLevel() + 3)
	btn:Size(17, 17)
	if editBox.searchIcon then
		btn:Point("CENTER", editBox.searchIcon, "CENTER", 0, 0)
	else
		btn:Point("LEFT", editBox.backdrop or editBox, "LEFT", 2, 0)
	end
	btn:RegisterForClicks("LeftButtonUp", "RightButtonUp")

	btn:SetScript("OnEnter", function(self)
		GameTooltip:SetOwner(self, "ANCHOR_TOPLEFT", 0, 4)
		GameTooltip:ClearLines()
		GameTooltip:AddLine("Фильтры поиска WoW Prime", 1, 1, 1)
		GameTooltip:AddLine("ЛКМ — открыть выбор статов, префиксов и поглощения", 0.7, 0.85, 1)
		GameTooltip:AddLine("ПКМ — сбросить все фильтры", 0.7, 0.7, 0.7)
		GameTooltip:Show()
	end)
	btn:SetScript("OnLeave", function(self)
		if GameTooltip:GetOwner() == self then
			GameTooltip:Hide()
		end
	end)
	btn:SetScript("OnClick", function(self, mouseButton)
		if GameTooltip:GetOwner() == self then
			GameTooltip:Hide()
		end
		if mouseButton == "RightButton" then
			PlaySound("igMainMenuOptionCheckBoxOff")
			B:ResetPrimeFilters()
		else
			PlaySound("igMainMenuOptionCheckBoxOn")
			B:TogglePrimeFilterMenu(editBox)
		end
	end)

	editBox.searchButton = btn
	tinsert(registeredSearchBoxes, editBox)
	B:UpdatePrimeSearchIcons()
end
