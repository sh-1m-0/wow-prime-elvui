local E, L, V, P, G = unpack(select(2, ...)) --Import: Engine, Locales, PrivateDB, ProfileDB, GlobalDB
local DT = E:GetModule("DataTexts")

--Lua functions
local ipairs, type = ipairs, type
local format = string.format
--WoW API / Variables
local GetInventoryItemLink = GetInventoryItemLink
local GetInventoryItemTexture = GetInventoryItemTexture
local GetItemInfo = GetItemInfo
local GetItemQualityColor = GetItemQualityColor
local UnitGUID = UnitGUID

local displayString = ""
local iconString = "|T%s:24:24:0:0:50:50:4:46:4:46|t %s"
local slotID = { 1, 2, 3, 5, 6, 7, 8, 9, 10, 11, 12, 13, 14, 15, 16, 17, 18 }
local r, g, b, avg = 1, 1, 1, 0
local lastPanel

local function CalcPlayerItemLevel()
	if GetAverageItemLevel then
		local total, equipped = GetAverageItemLevel()
		return equipped or total or 0
	end
	if ItemLevelMixIn and ItemLevelMixIn.GetItemLevel then
		local ilvl = ItemLevelMixIn:GetItemLevel(UnitGUID("player"))
		if ilvl and ilvl > 0 then
			return ilvl
		end
	end

	local sum, count = 0, 0
	for _, k in ipairs(slotID) do
		local link = GetInventoryItemLink("player", k)
		if link then
			local _, _, _, ilvl = GetItemInfo(link)
			if ilvl and ilvl > 0 then
				sum = sum + ilvl
				count = count + 1
			end
		end
	end
	return count > 0 and (sum / count) or 0
end

local function ResolveItemLevelColor(ilvl)
	if GetItemLevelColor then
		local col = GetItemLevelColor(ilvl)
		if type(col) == "table" then
			if col.GetRGB then
				return col:GetRGB()
			elseif col.r and col.g and col.b then
				return col.r, col.g, col.b
			end
		end
	end
	return 1, 1, 1
end

local function OnEvent(self)
	lastPanel = self

	avg = CalcPlayerItemLevel() or 0
	r, g, b = ResolveItemLevelColor(avg)

	self.text:SetFormattedText(displayString, format("%.1f", avg))
end

local function OnEnter(self)
	DT:SetupTooltip(self)

	DT.tooltip:AddDoubleLine(L["Item Level"], format("%0.2f", avg), 1, 1, 1, r, g, b)
	DT.tooltip:AddLine(" ")

	for _, k in ipairs(slotID) do
		local link = GetInventoryItemLink("player", k)
		if link then
			local _, _, rarity, ilvl = GetItemInfo(link)
			if ilvl then
				local icon = GetInventoryItemTexture("player", k)
				local slotR, slotG, slotB = GetItemQualityColor(rarity or 1)
				DT.tooltip:AddDoubleLine(format(iconString, icon, link), ilvl, 1, 1, 1, slotR, slotG, slotB)
			end
		end
	end

	DT.tooltip:Show()
end

local function ValueColorUpdate(hex)
	displayString = format("|cFFFFFFFF%s|r: %s%%s|r", L["iLvL"] or "iLvl", hex)

	if lastPanel ~= nil then
		OnEvent(lastPanel)
	end
end
E.valueColorUpdateFuncs[ValueColorUpdate] = true

DT:RegisterDatatext("Item Level", {"UNIT_INVENTORY_CHANGED", "PLAYER_EQUIPMENT_CHANGED", "PLAYER_ENTERING_WORLD"}, OnEvent, nil, nil, OnEnter, nil, L["Item Level"])
