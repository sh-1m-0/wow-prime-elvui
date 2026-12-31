local E, L, V, P, G = unpack(select(2, ...))
local B = E:GetModule("Blizzard")
local S = E:GetModule("Skins")

--Lua functions
local _G = _G
local ipairs, pairs, tonumber, tostring, type, unpack = ipairs, pairs, tonumber, tostring, type, unpack
local floor, max, min = math.floor, math.max, math.min
local format, gsub, match, sub, find = string.format, string.gsub, string.match, string.sub, string.find
local tinsert, tsort, tconcat = table.insert, table.sort, table.concat

--WoW API
local CreateFrame = CreateFrame
local GetLocale = GetLocale
local GetTime = GetTime
local InCombatLockdown = InCombatLockdown
local IsShiftKeyDown = IsShiftKeyDown
local UnitAffectingCombat = UnitAffectingCombat
local UnitClass = UnitClass
local ChatFrame_AddMessageEventFilter = ChatFrame_AddMessageEventFilter
local HideUIPanel = HideUIPanel

local ru = GetLocale() == "ruRU"
local function tr(a, b) return ru and a or b end

local CHAT_EVENTS = {
	"CHAT_MSG_SAY",
	"CHAT_MSG_YELL",
	"CHAT_MSG_PARTY",
	"CHAT_MSG_PARTY_LEADER",
	"CHAT_MSG_RAID",
	"CHAT_MSG_RAID_LEADER",
	"CHAT_MSG_RAID_WARNING",
	"CHAT_MSG_GUILD",
	"CHAT_MSG_OFFICER",
	"CHAT_MSG_WHISPER",
	"CHAT_MSG_WHISPER_INFORM",
	"CHAT_MSG_CHANNEL",
	"CHAT_MSG_BATTLEGROUND",
	"CHAT_MSG_BATTLEGROUND_LEADER",
}

local LOCALIZED_CLASS = {
	DEATHKNIGHT = ru and "Рыцарь смерти" or "Death Knight",
	DRUID       = ru and "Друид" or "Druid",
	HUNTER      = ru and "Охотник" or "Hunter",
	MAGE        = ru and "Маг" or "Mage",
	PALADIN     = ru and "Паладин" or "Paladin",
	PRIEST      = ru and "Жрец" or "Priest",
	ROGUE       = ru and "Разбойник" or "Rogue",
	SHAMAN      = ru and "Шаман" or "Shaman",
	WARLOCK     = ru and "Чернокнижник" or "Warlock",
	WARRIOR     = ru and "Воин" or "Warrior",
}

-- Base62 codec (safe for WoW chat & hyperlinks, 2 chars = 0..3843)
local B62 = "0123456789ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz"
local B62_VAL = {}
for i = 1, #B62 do
	B62_VAL[sub(B62, i, i)] = i - 1
end

local function EncodeB62Fixed2(n)
	n = tonumber(n) or 0
	if n < 0 then n = 0 end
	if n > 3843 then n = 3843 end
	local hi = floor(n / 62)
	local lo = n - hi * 62
	return sub(B62, hi + 1, hi + 1) .. sub(B62, lo + 1, lo + 1)
end

local function DecodeB62Fixed2(s)
	if not s or #s ~= 2 then return nil end
	local hi = B62_VAL[sub(s, 1, 1)]
	local lo = B62_VAL[sub(s, 2, 2)]
	if not hi or not lo then return nil end
	return hi * 62 + lo
end

local function EncodeB62Var(n)
	n = floor(tonumber(n) or 0)
	if n <= 0 then return "0" end
	local out = {}
	while n > 0 do
		local rem = n % 62
		tinsert(out, 1, sub(B62, rem + 1, rem + 1))
		n = floor(n / 62)
	end
	return tconcat(out)
end

local function DecodeB62Var(s)
	if not s or s == "" then return nil end
	local v = 0
	for i = 1, #s do
		local d = B62_VAL[sub(s, i, i)]
		if not d then return nil end
		v = v * 62 + d
	end
	return v
end

local function IsAlwaysActive(setID)
	return type(_G.PerkInformAlwaysActive) == "table" and _G.PerkInformAlwaysActive[setID] == true
end

local function IsActivationLocked(setID)
	return type(_G.PerkInformActivationLocked) == "table" and _G.PerkInformActivationLocked[setID] == true
end

local function IsLiveTargetOption(setID)
	return type(_G.PerkInformTargetOptionLive) == "table" and _G.PerkInformTargetOptionLive[setID] == true
end

local function IsSetActive(setID)
	if type(_G.PearkProgress) == "table" then
		local info = _G.PearkProgress[setID]
		if type(info) == "table" then
			return info.active == true
		end
	end
	if type(_G.Peark_IsSetActive) == "function" then
		return _G.Peark_IsSetActive(setID) == true
	end
	return false
end

local function IsSetKnown(setID)
	return type(_G.PearkProgress) == "table" and type(_G.PearkProgress[setID]) == "table"
end

-- Build lookup table for perk names/icons from PearkSets and PerkInformID
local setMetaCache = {}
local function GetPerkMeta(setID)
	if setMetaCache[setID] then
		return setMetaCache[setID]
	end

	local name, icon
	if type(_G.PearkSets) == "table" then
		for _, entry in pairs(_G.PearkSets) do
			if type(entry) == "table" and entry.id == setID then
				name = entry.name
				icon = entry.icon
				break
			end
		end
	end

	if (not name or not icon) and type(_G.PerkInformID) == "table" then
		local info = _G.PerkInformID[setID]
		if type(info) == "table" then
			name = name or (ru and info.name_ru or info.name_en) or info.name_ru or info.name_en
			icon = icon or info.icon
		end
	end

	if (not name or not icon) and type(_G.PerkInform_GetSet) == "function" then
		local ok, info = pcall(_G.PerkInform_GetSet, setID)
		if ok and type(info) == "table" then
			name = name or (ru and info.name_ru or info.name_en) or info.name
			icon = icon or info.icon
		end
	end

	local meta = {
		name = name or (tr("Перк #", "Perk #") .. tostring(setID)),
		icon = icon or "Interface\\Icons\\INV_Misc_QuestionMark",
	}
	if name then
		setMetaCache[setID] = meta
	end
	return meta
end

local function CollectCurrentActivePerks()
	local ids = {}
	local opts = {}
	if type(_G.PearkProgress) ~= "table" then
		return ids, opts
	end

	local targetOpts = type(_G.PearkTargetOptions) == "table" and _G.PearkTargetOptions or nil
	for id, info in pairs(_G.PearkProgress) do
		local nid = tonumber(id)
		if nid and type(info) == "table" and info.active and not IsAlwaysActive(nid) and not IsActivationLocked(nid) then
			ids[#ids + 1] = nid
			if targetOpts then
				local ov = tonumber(targetOpts[nid])
				if ov and ov > 0 then
					opts[nid] = ov
				end
			end
		end
	end
	tsort(ids)
	return ids, opts
end

function E:BuildPerkExportString()
	local ids, opts = CollectCurrentActivePerks()
	local chunks = {}
	for i = 1, #ids do
		chunks[i] = EncodeB62Fixed2(ids[i])
	end

	local optParts = {}
	for i = 1, #ids do
		local id = ids[i]
		local ov = opts[id]
		if ov and ov > 0 then
			optParts[#optParts + 1] = EncodeB62Fixed2(id) .. "." .. EncodeB62Var(ov)
		end
	end

	local classLoc, classFile = UnitClass("player")
	classFile = classFile or "UNKNOWN"
	classLoc = classLoc or LOCALIZED_CLASS[classFile] or classFile

	local body = tconcat(chunks)
	if #optParts > 0 then
		body = body .. ";" .. tconcat(optParts, ",")
	end

	local code = format("%s:%s", classFile, body)
	return code, #ids, classLoc, classFile
end

function E:BuildPerkChatLink()
	local code, count, classLoc = self:BuildPerkExportString()
	return format("[%s: %s (%d) {%s}]", tr("Перки", "Perks"), classLoc, count, code)
end

local function ParsePerkString(raw)
	if type(raw) ~= "string" or raw == "" then return nil end

	-- 1. Extract {...} if wrapped in chat link text
	local inner = match(raw, "{([A-Z]+:[0-9A-Za-z;,%.]+)}")
	if inner then raw = inner end

	-- Trim whitespace
	raw = gsub(raw, "^%s+", "")
	raw = gsub(raw, "%s+$", "")

	local classFile, body = match(raw, "^([A-Z]+):([0-9A-Za-z;,%.]*)$")
	if not classFile then
		-- Fallback: plain comma-separated numeric IDs (e.g. "47,48,50")
		if match(raw, "^%d+[%d,%s]*$") then
			local ids, seen = {}, {}
			for num in raw:gmatch("%d+") do
				local id = tonumber(num)
				if id and id > 0 and not seen[id] then
					seen[id] = true
					ids[#ids + 1] = id
				end
			end
			if #ids > 0 then
				tsort(ids)
				return nil, ids, {}
			end
		end
		return nil
	end

	local idPart, optPart = match(body, "^([0-9A-Za-z]*);(.*)$")
	if not idPart then
		idPart = body
		optPart = nil
	end

	if (#idPart % 2) ~= 0 then
		return nil
	end

	local ids, seen = {}, {}
	for i = 1, #idPart, 2 do
		local id = DecodeB62Fixed2(sub(idPart, i, i + 1))
		if not id or id <= 0 then
			return nil
		end
		if not seen[id] then
			seen[id] = true
			ids[#ids + 1] = id
		end
	end

	local opts = {}
	if optPart and optPart ~= "" then
		for pairStr in optPart:gmatch("[^,]+") do
			local idCode, valCode = match(pairStr, "^([0-9A-Za-z][0-9A-Za-z])%.([0-9A-Za-z]+)$")
			if idCode and valCode then
				local id = DecodeB62Fixed2(idCode)
				local val = DecodeB62Var(valCode)
				if id and val and val > 0 then
					opts[id] = val
				end
			end
		end
	end

	tsort(ids)
	return classFile, ids, opts
end

-- Async queued applier: deactivate extra perks first, then set target options & activate desired perks
local applyState = nil
local applyDriver = CreateFrame("Frame")
applyDriver:Hide()

local function FinishApplyQueue()
	applyDriver:Hide()
	applyDriver:SetScript("OnUpdate", nil)
	local st = applyState
	applyState = nil
	if not st then return end

	local activatedNow, stillMissing = 0, 0
	for _, id in ipairs(st.toActivate) do
		if IsSetActive(id) then
			activatedNow = activatedNow + 1
		else
			stillMissing = stillMissing + 1
		end
	end

	local deactivatedNow = 0
	for _, id in ipairs(st.toDeactivate) do
		if not IsSetActive(id) then
			deactivatedNow = deactivatedNow + 1
		end
	end

	local parts = {}
	if activatedNow > 0 then
		parts[#parts + 1] = format(tr("включено: %d", "activated: %d"), activatedNow)
	end
	if deactivatedNow > 0 then
		parts[#parts + 1] = format(tr("выключено: %d", "deactivated: %d"), deactivatedNow)
	end
	if st.alreadyActive > 0 then
		parts[#parts + 1] = format(tr("уже активны: %d", "already active: %d"), st.alreadyActive)
	end
	if st.optionsUpdated and st.optionsUpdated > 0 then
		parts[#parts + 1] = format(tr("опций обновлено: %d", "options updated: %d"), st.optionsUpdated)
	end
	local skippedTotal = st.skippedUnknown + stillMissing
	if skippedTotal > 0 then
		parts[#parts + 1] = format(tr("пропущено: %d", "skipped: %d"), skippedTotal)
	end

	if #parts == 0 then
		E:Print(tr("Билд перков уже соответствует вашим активным перкам.", "Perk build already matches your active perks."))
	else
		E:Print(format(tr("Перки применены (%s).", "Perks applied (%s)."), tconcat(parts, ", ")))
	end

	if st.onDone then
		st.onDone()
	end
end

local function RunApplyQueue(self, elapsed)
	local st = applyState
	if not st then
		self:Hide()
		self:SetScript("OnUpdate", nil)
		return
	end

	if InCombatLockdown() or UnitAffectingCombat("player") then
		E:Print(tr("Применение перков прервано: персонаж вступил в бой.", "Perk apply aborted: entered combat."))
		FinishApplyQueue()
		return
	end

	st.timer = st.timer - elapsed
	if st.timer > 0 then return end

	if st.step <= #st.queue then
		local action = st.queue[st.step]
		st.step = st.step + 1
		if action.cmd and type(_G.SendServerMessage) == "function" then
			_G.SendServerMessage(action.cmd, action.body)
		end
		st.timer = action.delay or 0.06
	else
		FinishApplyQueue()
	end
end

function E:ApplyPerkBuildString(raw, onDone)
	if applyState then
		E:Print(tr("Перки уже применяются, подождите пару секунд...", "Perks are already being applied, please wait..."))
		return false
	end

	if InCombatLockdown() or UnitAffectingCombat("player") then
		E:Print(tr("Нельзя менять перки в бою.", "Cannot change perks while in combat."))
		return false
	end

	if type(_G.PearkProgress) ~= "table" or type(_G.SendServerMessage) ~= "function" then
		E:Print(tr("Данные перков ещё не загружены. Откройте окно «Перки» и повторите.", "Perk data is not loaded yet. Open the Perks window and try again."))
		return false
	end

	local classFile, ids, opts = ParsePerkString(raw)
	if not ids then
		E:Print(tr("Неверный формат строки перков.", "Invalid perk build string."))
		return false
	end

	local _, myClass = UnitClass("player")
	if classFile and myClass and classFile ~= myClass then
		local wanted = LOCALIZED_CLASS[classFile] or classFile
		E:Print(format(tr("Этот билд перков предназначен для класса: |cffffcc00%s|r.", "This perk build is for class: |cffffcc00%s|r."), wanted))
		return false
	end

	local desiredMap = {}
	for _, id in ipairs(ids) do
		desiredMap[id] = true
	end

	-- 1. Deactivate currently active perks not in the target build
	local toDeactivate = {}
	local currentActive = CollectCurrentActivePerks()
	for _, id in ipairs(currentActive) do
		if not desiredMap[id] then
			toDeactivate[#toDeactivate + 1] = id
		end
	end

	-- 2. Activate perks from the target build that are not yet active
	local toActivate = {}
	local alreadyActive = 0
	local optionsUpdated = 0
	local skippedUnknown = 0
	local targetOpts = type(_G.PearkTargetOptions) == "table" and _G.PearkTargetOptions or nil

	local queue = {}
	for _, id in ipairs(toDeactivate) do
		queue[#queue + 1] = { cmd = "ACMSG_PERK_DEACTIVATE", body = tostring(id), delay = 0.06 }
	end

	-- Small settle pause after deactivations so server frees category slots
	if #toDeactivate > 0 then
		queue[#queue + 1] = { delay = 0.28 }
	end

	for _, id in ipairs(ids) do
		if IsAlwaysActive(id) or IsActivationLocked(id) then
			-- skip automatic/locked perks
		elseif not IsSetKnown(id) then
			skippedUnknown = skippedUnknown + 1
		elseif IsSetActive(id) then
			alreadyActive = alreadyActive + 1
			-- Update target option if specified and different:
			-- non-live perks require deactivate -> set option -> reactivate
			local wantOpt = opts[id]
			if wantOpt and wantOpt > 0 and (not targetOpts or targetOpts[id] ~= wantOpt) then
				optionsUpdated = optionsUpdated + 1
				if IsLiveTargetOption(id) then
					queue[#queue + 1] = { cmd = "ACMSG_PERK_TARGET_OPTION_SET", body = id .. ":" .. wantOpt, delay = 0.08 }
				else
					queue[#queue + 1] = { cmd = "ACMSG_PERK_DEACTIVATE", body = tostring(id), delay = 0.14 }
					queue[#queue + 1] = { cmd = "ACMSG_PERK_TARGET_OPTION_SET", body = id .. ":" .. wantOpt, delay = 0.08 }
					queue[#queue + 1] = { cmd = "ACMSG_PERK_ACTIVATE", body = tostring(id), delay = 0.08 }
				end
			end
		else
			toActivate[#toActivate + 1] = id
			local wantOpt = opts[id]
			if wantOpt and wantOpt > 0 then
				queue[#queue + 1] = { cmd = "ACMSG_PERK_TARGET_OPTION_SET", body = id .. ":" .. wantOpt, delay = 0.08 }
			end
			queue[#queue + 1] = { cmd = "ACMSG_PERK_ACTIVATE", body = tostring(id), delay = 0.08 }
		end
	end

	if #queue == 0 then
		if skippedUnknown > 0 then
			E:Print(format(tr("Нет доступных перков для включения (пропущено: %d).", "No available perks to activate (skipped: %d)."), skippedUnknown))
		else
			E:Print(tr("Билд перков уже соответствует вашим активным перкам.", "Perk build already matches your active perks."))
		end
		if onDone then onDone() end
		return true
	end

	-- Wait briefly after last packet before checking final state
	queue[#queue + 1] = { delay = 0.45 }

	applyState = {
		queue = queue,
		step = 1,
		timer = 0.02,
		toDeactivate = toDeactivate,
		toActivate = toActivate,
		alreadyActive = alreadyActive,
		optionsUpdated = optionsUpdated,
		skippedUnknown = skippedUnknown,
		onDone = onDone,
	}

	E:Print(format(tr("Применяем билд перков (выключить: %d, включить: %d)...", "Applying perk build (deactivate: %d, activate: %d)..."), #toDeactivate, #toActivate))
	applyDriver:SetScript("OnUpdate", RunApplyQueue)
	applyDriver:Show()
	return true
end

-- Dedicated FULLSCREEN_DIALOG popup with perk preview list + export/import controls
local perkPopup
local function UpdatePopupPreview(f)
	if not f or not f.editBox then return end
	local raw = f.editBox:GetText()
	local classFile, ids = ParsePerkString(raw)

	local rows = f.rows
	if not ids then
		for i = 1, #rows do rows[i]:Hide() end
		f.summary:SetText(tr("|cffaaaaaaВставьте строку перков для предпросмотра.|r", "|cffaaaaaaPaste a perk build string to preview.|r"))
		f.scrollChild:SetHeight(1)
		return
	end

	local _, myClass = UnitClass("player")
	local sameClass = (not classFile) or (not myClass) or (classFile == myClass)
	local desiredMap = {}
	local activeCnt, activateCnt, unavailCnt = 0, 0, 0

	for i, id in ipairs(ids) do
		desiredMap[id] = true
		local row = rows[i]
		if not row then
			row = CreateFrame("Frame", nil, f.scrollChild)
			row:SetSize(214, 22)
			row:SetTemplate("Default")
			row:SetBackdropColor(0.09, 0.09, 0.09, 0.92)

			row.icon = row:CreateTexture(nil, "ARTWORK")
			row.icon:SetSize(16, 16)
			row.icon:SetPoint("LEFT", row, "LEFT", 4, 0)
			row.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)

			row.dot = row:CreateTexture(nil, "OVERLAY")
			row.dot:SetSize(6, 6)
			row.dot:SetPoint("RIGHT", row, "RIGHT", -6, 0)
			row.dot:SetTexture(E.media.blankTex)

			row.name = row:CreateFontString(nil, "OVERLAY")
			row.name:FontTemplate(nil, 11, "OUTLINE")
			row.name:SetPoint("LEFT", row.icon, "RIGHT", 6, 0)
			row.name:SetPoint("RIGHT", row.dot, "LEFT", -6, 0)
			row.name:SetJustifyH("LEFT")

			rows[i] = row
		end

		local col = (i - 1) % 2
		local rIdx = floor((i - 1) / 2)
		row:ClearAllPoints()
		row:SetPoint("TOPLEFT", f.scrollChild, "TOPLEFT", col * 220, -rIdx * 24)

		local meta = GetPerkMeta(id)
		row.icon:SetTexture(meta.icon)
		row.name:SetText(meta.name)

		if not sameClass or not IsSetKnown(id) then
			unavailCnt = unavailCnt + 1
			row.name:SetTextColor(0.65, 0.45, 0.45)
			row.dot:SetVertexColor(0.75, 0.25, 0.25, 1)
			row:SetBackdropBorderColor(0.35, 0.18, 0.18, 1)
		elseif IsSetActive(id) then
			activeCnt = activeCnt + 1
			row.name:SetTextColor(0.35, 0.95, 0.45)
			row.dot:SetVertexColor(0.25, 0.90, 0.35, 1)
			row:SetBackdropBorderColor(0.22, 0.45, 0.25, 1)
		else
			activateCnt = activateCnt + 1
			row.name:SetTextColor(1, 0.85, 0.25)
			row.dot:SetVertexColor(1, 0.82, 0, 1)
			row:SetBackdropBorderColor(0.55, 0.45, 0.16, 1)
		end

		row:Show()
	end

	for i = #ids + 1, #rows do
		rows[i]:Hide()
	end

	local totalRows = floor((#ids + 1) / 2)
	f.scrollChild:SetHeight(max(1, totalRows * 24))

	local deactCnt = 0
	if sameClass then
		local curActive = CollectCurrentActivePerks()
		for _, id in ipairs(curActive) do
			if not desiredMap[id] then
				deactCnt = deactCnt + 1
			end
		end
	end

	if not sameClass then
		local clsName = LOCALIZED_CLASS[classFile] or classFile
		f.summary:SetText(format(tr("Перков в билде: |cffffcc00%d|r  |  |cffff6060Другой класс (%s)|r", "Perks in build: |cffffcc00%d|r  |  |cffff6060Different class (%s)|r"), #ids, clsName))
	else
		f.summary:SetText(format(
			tr("Всего: |cffffffff%d|r  |  |cff55ee66Активны: %d|r  |  |cffffd100Включить: %d|r  |  |cffff7777Выключить: %d|r",
			   "Total: |cffffffff%d|r  |  |cff55ee66Active: %d|r  |  |cffffd100Activate: %d|r  |  |cffff7777Deactivate: %d|r"),
			#ids, activeCnt, activateCnt, deactCnt
		))
	end
end

local function GetOrCreatePerkPopup()
	if perkPopup then return perkPopup end

	local f = CreateFrame("Frame", "ElvUI_PerkBuildPopup", UIParent)
	f:SetSize(492, 348)
	f:SetPoint("CENTER", UIParent, "CENTER", 0, 40)
	f:SetFrameStrata("FULLSCREEN_DIALOG")
	f:SetFrameLevel(20)
	f:EnableMouse(true)
	f:SetMovable(true)
	f:SetClampedToScreen(true)
	f:SetTemplate("Transparent")
	f:SetBackdropColor(0.06, 0.06, 0.06, 0.96)
	f:RegisterForDrag("LeftButton")
	f:SetScript("OnDragStart", f.StartMoving)
	f:SetScript("OnDragStop", f.StopMovingOrSizing)
	f:Hide()

	tinsert(UISpecialFrames, "ElvUI_PerkBuildPopup")

	f.title = f:CreateFontString(nil, "OVERLAY")
	f.title:FontTemplate(nil, 13, "OUTLINE")
	f.title:SetTextColor(1, 0.82, 0)
	f.title:SetPoint("TOP", f, "TOP", 0, -10)
	f.title:SetText(tr("Экспорт / Импорт билда перков", "Perk Build Export / Import"))

	local close = CreateFrame("Button", nil, f, "UIPanelCloseButton")
	S:HandleCloseButton(close, f)
	close:SetFrameLevel(25)

	f.hint = f:CreateFontString(nil, "OVERLAY")
	f.hint:FontTemplate(nil, 11, "OUTLINE")
	f.hint:SetTextColor(0.85, 0.85, 0.85)
	f.hint:SetPoint("TOPLEFT", f, "TOPLEFT", 14, -32)
	f.hint:SetPoint("TOPRIGHT", f, "TOPRIGHT", -14, -32)
	f.hint:SetJustifyH("LEFT")
	f.hint:SetText(tr("Экспорт: Ctrl+C скопировать   |   Импорт: очистить, Ctrl+V и «Применить»", "Export: Ctrl+C to copy   |   Import: Clear, Ctrl+V and Apply"))

	local eb = CreateFrame("EditBox", "ElvUI_PerkBuildEditBox", f)
	eb:SetSize(464, 26)
	eb:SetPoint("TOP", f, "TOP", 0, -54)
	eb:SetFrameLevel(25)
	eb:SetAutoFocus(true)
	eb:SetFontObject(ChatFontNormal)
	eb:SetTextColor(1, 1, 1)
	eb:SetTextInsets(6, 6, 0, 0)
	eb:SetMaxLetters(1024)
	S:HandleEditBox(eb)
	if eb.backdrop then
		eb.backdrop:SetFrameLevel(24)
	end
	eb:SetScript("OnEscapePressed", function(self)
		self:ClearFocus()
		f:Hide()
	end)
	eb:SetScript("OnEnterPressed", function(self)
		E:ApplyPerkBuildString(self:GetText(), function()
			if f:IsShown() then UpdatePopupPreview(f) end
		end)
		self:ClearFocus()
	end)
	eb:SetScript("OnEditFocusGained", function(self)
		self:HighlightText()
	end)
	eb:SetScript("OnTextChanged", function()
		UpdatePopupPreview(f)
	end)
	f.editBox = eb

	f.summary = f:CreateFontString(nil, "OVERLAY")
	f.summary:FontTemplate(nil, 11, "OUTLINE")
	f.summary:SetPoint("TOPLEFT", f, "TOPLEFT", 14, -88)
	f.summary:SetPoint("TOPRIGHT", f, "TOPRIGHT", -14, -88)
	f.summary:SetJustifyH("LEFT")

	local listHolder = CreateFrame("Frame", nil, f)
	listHolder:SetPoint("TOPLEFT", f, "TOPLEFT", 14, -106)
	listHolder:SetPoint("BOTTOMRIGHT", f, "BOTTOMRIGHT", -14, 48)
	listHolder:SetTemplate("Default")
	listHolder:SetBackdropColor(0.04, 0.04, 0.04, 0.92)
	listHolder:SetFrameLevel(22)

	local scroll = CreateFrame("ScrollFrame", "ElvUI_PerkBuildScrollFrame", listHolder, "UIPanelScrollFrameTemplate")
	scroll:SetPoint("TOPLEFT", listHolder, "TOPLEFT", 6, -6)
	scroll:SetPoint("BOTTOMRIGHT", listHolder, "BOTTOMRIGHT", -24, 6)
	scroll:SetFrameLevel(23)

	local sb = _G.ElvUI_PerkBuildScrollFrameScrollBar
	if sb then
		S:HandleScrollBar(sb)
	end

	local scrollChild = CreateFrame("Frame", nil, scroll)
	scrollChild:SetSize(436, 1)
	scroll:SetScrollChild(scrollChild)
	f.scrollChild = scrollChild
	f.rows = {}

	local applyBtn = CreateFrame("Button", nil, f, "UIPanelButtonTemplate")
	applyBtn:SetSize(148, 24)
	applyBtn:SetPoint("BOTTOMLEFT", f, "BOTTOMLEFT", 14, 14)
	applyBtn:SetFrameLevel(25)
	applyBtn:SetText(tr("Применить (заменить)", "Apply (Replace)"))
	S:HandleButton(applyBtn)
	applyBtn:SetScript("OnClick", function()
		E:ApplyPerkBuildString(eb:GetText(), function()
			if f:IsShown() then UpdatePopupPreview(f) end
		end)
		eb:ClearFocus()
	end)

	local clearBtn = CreateFrame("Button", nil, f, "UIPanelButtonTemplate")
	clearBtn:SetSize(96, 24)
	clearBtn:SetPoint("LEFT", applyBtn, "RIGHT", 6, 0)
	clearBtn:SetFrameLevel(25)
	clearBtn:SetText(tr("Очистить", "Clear"))
	S:HandleButton(clearBtn)
	clearBtn:SetScript("OnClick", function()
		eb:SetText("")
		eb:SetFocus()
	end)

	local exportBtn = CreateFrame("Button", nil, f, "UIPanelButtonTemplate")
	exportBtn:SetSize(112, 24)
	exportBtn:SetPoint("LEFT", clearBtn, "RIGHT", 6, 0)
	exportBtn:SetFrameLevel(25)
	exportBtn:SetText(tr("Мои перки", "My Perks"))
	S:HandleButton(exportBtn)
	exportBtn:SetScript("OnClick", function()
		local code = E:BuildPerkExportString()
		eb:SetText(code or "")
		eb:SetFocus()
		eb:HighlightText()
	end)

	local closeBtn = CreateFrame("Button", nil, f, "UIPanelButtonTemplate")
	closeBtn:SetSize(88, 24)
	closeBtn:SetPoint("BOTTOMRIGHT", f, "BOTTOMRIGHT", -14, 14)
	closeBtn:SetFrameLevel(25)
	closeBtn:SetText(CLOSE or tr("Закрыть", "Close"))
	S:HandleButton(closeBtn)
	closeBtn:SetScript("OnClick", function()
		eb:ClearFocus()
		f:Hide()
	end)

	f:SetScript("OnShow", function()
		UpdatePopupPreview(f)
		eb:SetFocus()
		eb:HighlightText()
	end)

	perkPopup = f
	return f
end

function E:OpenPerkBuildPopup(initialText, headerText)
	local f = GetOrCreatePerkPopup()
	if headerText then
		f.title:SetText(headerText)
	else
		f.title:SetText(tr("Экспорт / Импорт билда перков", "Perk Build Export / Import"))
	end
	f.editBox:SetText(initialText or "")
	UpdatePopupPreview(f)
	f:Show()
	f.editBox:SetFocus()
	f.editBox:HighlightText()
	E:Delay(0.02, function()
		if f:IsShown() then
			f.editBox:SetFocus()
			f.editBox:HighlightText()
		end
	end)
end

-- Chat filter: convert plain-text ElvUI perk tags into clickable hyperlinks locally
local function ReplacePerkLinksInText(msg)
	if type(msg) ~= "string" or not find(msg, "{", 1, true) then
		return msg
	end

	return (gsub(msg, "%[[^%[%]]*{([A-Z]+:[0-9A-Za-z;,%.]+)}%]", function(code)
		local classFile, ids = ParsePerkString(code)
		if not classFile or not ids then return nil end
		local clsName = LOCALIZED_CLASS[classFile] or classFile
		return format("|cffffb833|Helvuiperks:%s|h[%s: %s (%d)]|h|r",
			code,
			tr("Перки", "Perks"),
			clsName,
			#ids)
	end))
end

local function PerkChatFilter(_, _, msg, ...)
	if type(msg) ~= "string" or not find(msg, "{", 1, true) then
		return false, msg, ...
	end
	return false, ReplacePerkLinksInText(msg), ...
end

local lastHandledLink, lastHandledTime = nil, 0
local function HandlePerkHyperlink(link)
	if type(link) ~= "string" then return false end
	local code = match(link, "^elvuiperks:([A-Z]+:[0-9A-Za-z;,%.]+)$")
	if not code then return false end

	local now = GetTime()
	if lastHandledLink == link and (now - lastHandledTime) < 0.05 then
		return true
	end
	lastHandledLink, lastHandledTime = link, now

	local classFile, ids = ParsePerkString(code)
	if not classFile or not ids then return true end
	local clsName = LOCALIZED_CLASS[classFile] or classFile

	if IsShiftKeyDown() then
		local eb = ChatEdit_GetActiveWindow and ChatEdit_GetActiveWindow()
		if eb then
			eb:Insert(format("[%s: %s (%d) {%s}]", tr("Перки", "Perks"), clsName, #ids, code))
			return true
		end
	end

	local _, myClass = UnitClass("player")
	if classFile == myClass then
		E:OpenPerkBuildPopup(code, format(tr("Перки из чата: %s (%d)", "Chat Perks: %s (%d)"), clsName, #ids))
	else
		E:OpenPerkBuildPopup(code, format(tr("Перки: %s (%d) — другой класс", "Perks: %s (%d) — different class"), clsName, #ids))
	end
	return true
end

local perkLinksInitialized = false
function B:InitializePerkLinks()
	if perkLinksInitialized then return end
	perkLinksInitialized = true

	for _, event in ipairs(CHAT_EVENTS) do
		ChatFrame_AddMessageEventFilter(event, PerkChatFilter)
	end

	-- Direct OnHyperlinkClick hook on all ChatFrames
	for i = 1, NUM_CHAT_WINDOWS or 10 do
		local cf = _G["ChatFrame"..i]
		if cf and cf.HookScript then
			cf:HookScript("OnHyperlinkClick", function(_, link)
				if type(link) == "string" and sub(link, 1, 11) == "elvuiperks:" then
					HandlePerkHyperlink(link)
					if ItemRefTooltip and ItemRefTooltip:IsShown() then
						HideUIPanel(ItemRefTooltip)
					end
				end
			end)
		end
	end

	-- Intercept ItemRefTooltip:SetHyperlink
	local origSetHyperlink = ItemRefTooltip.SetHyperlink
	function ItemRefTooltip:SetHyperlink(data, ...)
		if type(data) == "string" and sub(data, 1, 11) == "elvuiperks:" then
			HandlePerkHyperlink(data)
			HideUIPanel(ItemRefTooltip)
			return
		end
		return origSetHyperlink(self, data, ...)
	end

	-- Also support clicking perk links inside WIM whisper windows
	if _G.WIM and _G.WIM.RegisterItemRefHandler then
		_G.WIM.RegisterItemRefHandler("elvuiperks", HandlePerkHyperlink)
	end

	SLASH_ELVUIPERKBUILD1 = "/perkbuild"
	SlashCmdList["ELVUIPERKBUILD"] = function()
		local code = E:BuildPerkExportString()
		E:OpenPerkBuildPopup(code)
	end
end
