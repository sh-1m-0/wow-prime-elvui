local E, L, V, P, G = unpack(select(2, ...))
local B = E:GetModule("Blizzard")
local S = E:GetModule("Skins")

local _G = _G
local ipairs, tonumber, tostring = ipairs, tonumber, tostring
local floor, min = math.floor, math.min
local format, gsub, match, sub = string.format, string.gsub, string.match, string.sub
local tinsert, tsort, tconcat = table.insert, table.sort, table.concat
local CreateFrame = CreateFrame
local UnitClass = UnitClass
local LoadAddOn = LoadAddOn
local InCombatLockdown = InCombatLockdown
local hooksecurefunc = hooksecurefunc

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

local function SumDigits(str)
	local total = 0
	if not str then return 0 end
	for i = 1, #str do
		local d = tonumber(sub(str, i, i))
		if d then total = total + d end
	end
	return total
end

function E:BuildTalentExportString(group)
	group = group or (PlayerTalentFrame and PlayerTalentFrame.talentGroup) or GetActiveTalentGroup(false, false) or 1
	local preview = GetCVarBool("previewTalents")
	local parts = {}
	local sums = {}

	for t = 1, 3 do
		local digits = {}
		local spent = 0
		local count = GetNumTalents(t, false, false) or 0
		for i = 1, count do
			local _, _, _, _, rank, _, _, _, staged = GetTalentInfo(t, i, false, false, group)
			local r = (preview and staged) or rank or 0
			digits[i] = tostring(r)
			spent = spent + r
		end
		parts[t] = gsub(tconcat(digits), "0+$", "")
		sums[t] = tostring(spent)
	end

	local classLoc, classFile = UnitClass("player")
	classFile = classFile or "UNKNOWN"
	classLoc = classLoc or LOCALIZED_CLASS[classFile] or classFile

	local code = format("%s:%s-%s-%s", classFile, parts[1] or "", parts[2] or "", parts[3] or "")
	local summary = tconcat(sums, "/")
	return code, summary, classLoc, classFile
end

function E:BuildTalentChatLink(group)
	local code, summary, classLoc = self:BuildTalentExportString(group)
	return format("[%s: %s %s {%s}]", tr("Таланты", "Talents"), classLoc, summary, code)
end

local function ParseTalentString(raw)
	if not raw or raw == "" then return nil end
	-- 1. Extract {...} if wrapped in chat link text
	local inner = match(raw, "{([A-Z]+:[0-5]*%-[0-5]*%-[0-5]*)}")
	if inner then raw = inner end

	-- 2. CLASS:t1-t2-t3
	local classFile, t1, t2, t3 = match(raw, "([A-Z]+):([0-5]*)%-([0-5]*)%-([0-5]*)")
	if classFile then
		return classFile, { t1 or "", t2 or "", t3 or "" }
	end

	-- 3. Plain t1-t2-t3
	t1, t2, t3 = match(raw, "([0-5]+)%-([0-5]*)%-([0-5]*)")
	if t1 then
		return nil, { t1 or "", t2 or "", t3 or "" }
	end
	return nil
end

function E:ApplyTalentBuildString(raw)
	local classFile, trees = ParseTalentString(raw)
	if not trees then
		E:Print(tr("Неверный формат строки талантов.", "Invalid talent build string."))
		return false
	end

	local _, myClass = UnitClass("player")
	if classFile and myClass and classFile ~= myClass then
		local wanted = LOCALIZED_CLASS[classFile] or classFile
		E:Print(format(tr("Этот билд предназначен для класса: |cffffcc00%s|r.", "This build is for class: |cffffcc00%s|r."), wanted))
		return false
	end

	if not PlayerTalentFrame then
		LoadAddOn("Blizzard_TalentUI")
	end
	if not PlayerTalentFrame then
		E:Print(tr("Не удалось загрузить окно талантов.", "Failed to load Talent UI."))
		return false
	end

	if not GetCVarBool("previewTalents") then
		SetCVar("previewTalents", "1")
	end

	if not PlayerTalentFrame:IsShown() and not InCombatLockdown() then
		ShowUIPanel(PlayerTalentFrame)
	end

	local group = PlayerTalentFrame.talentGroup or GetActiveTalentGroup(false, false) or 1
	local activeGroup = GetActiveTalentGroup(false, false) or 1
	if group ~= activeGroup then
		E:Print(tr("Переключитесь на активный набор талантов, чтобы применить билд.", "Switch to your active talent spec to apply this build."))
		return false
	end

	if ResetGroupPreviewTalentPoints then
		ResetGroupPreviewTalentPoints(false, group)
	end

	local applied = 0
	local desiredTotal = 0

	for t = 1, 3 do
		local digits = trees[t] or ""
		local count = GetNumTalents(t, false, false) or 0
		local list = {}

		for i = 1, min(count, #digits) do
			local want = tonumber(sub(digits, i, i)) or 0
			if want > 0 then
				desiredTotal = desiredTotal + want
				local _, _, tier, col, rank, maxRank = GetTalentInfo(t, i, false, false, group)
				if tier and col and maxRank then
					tinsert(list, {
						id = i,
						tier = tier,
						col = col,
						want = min(want, maxRank),
					})
				end
			end
		end

		tsort(list, function(a, b)
			if a.tier ~= b.tier then return a.tier < b.tier end
			return a.col < b.col
		end)

		-- Two passes handle horizontal prerequisites cleanly
		for pass = 1, 2 do
			for _, item in ipairs(list) do
				local _, _, _, _, rank, _, _, _, staged = GetTalentInfo(t, item.id, false, false, group)
				local cur = staged or rank or 0
				local delta = item.want - cur
				if delta > 0 and AddPreviewTalentPoints then
					local avail = (GetUnspentTalentPoints(false, false, group) or 0) - ((GetGroupPreviewTalentPointsSpent and GetGroupPreviewTalentPointsSpent(false, group)) or 0)
					if avail > 0 then
						local add = min(delta, avail)
						AddPreviewTalentPoints(t, item.id, add, false, group)
						local _, _, _, _, r2, _, _, _, s2 = GetTalentInfo(t, item.id, false, false, group)
						local after = s2 or r2 or cur
						if after > cur then
							applied = applied + (after - cur)
						end
					end
				end
			end
		end
	end

	if PlayerTalentFrame_Refresh then
		PlayerTalentFrame_Refresh()
	end

	local summary = format("%d/%d/%d", SumDigits(trees[1]), SumDigits(trees[2]), SumDigits(trees[3]))
	if applied > 0 then
		E:Print(format(tr("Билд (%s) загружен в предпросмотр (+%d очк.). Нажмите «Изучить» или «Сброс».", "Build (%s) loaded into preview (+%d pts). Click Learn or Reset."), summary, applied))
	else
		local unspent = GetUnspentTalentPoints(false, false, group) or 0
		if unspent <= 0 then
			E:Print(format(tr("Нет свободных очков талантов для применения билда (%s). Сбросьте текущие таланты у тренера.", "No unspent talent points to apply build (%s). Reset talents at a trainer first."), summary))
		else
			E:Print(format(tr("Билд (%s) уже соответствует текущим талантам.", "Build (%s) already matches your current talents."), summary))
		end
	end
	return true
end

-- Dedicated FULLSCREEN_DIALOG popup with safe FrameLevel so EditBox & buttons render cleanly on top
local buildPopup
local function GetOrCreateBuildPopup()
	if buildPopup then return buildPopup end

	local f = CreateFrame("Frame", "ElvUI_TalentBuildPopup", UIParent)
	f:SetSize(480, 158)
	f:SetPoint("CENTER", UIParent, "CENTER", 0, 60)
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

	tinsert(UISpecialFrames, "ElvUI_TalentBuildPopup")

	f.title = f:CreateFontString(nil, "OVERLAY")
	f.title:FontTemplate(nil, 13, "OUTLINE")
	f.title:SetTextColor(1, 0.82, 0)
	f.title:SetPoint("TOP", f, "TOP", 0, -10)
	f.title:SetText(tr("Экспорт / Импорт билда талантов", "Talent Build Export / Import"))

	local close = CreateFrame("Button", nil, f, "UIPanelCloseButton")
	S:HandleCloseButton(close, f)
	close:SetFrameLevel(25)

	f.hint = f:CreateFontString(nil, "OVERLAY")
	f.hint:FontTemplate(nil, 11, "OUTLINE")
	f.hint:SetTextColor(0.85, 0.85, 0.85)
	f.hint:SetPoint("TOPLEFT", f, "TOPLEFT", 14, -32)
	f.hint:SetPoint("TOPRIGHT", f, "TOPRIGHT", -14, -32)
	f.hint:SetJustifyH("LEFT")
	f.hint:SetText(tr("Экспорт: Ctrl+C скопировать   |   Импорт: очистить, Ctrl+V и «Импорт»", "Export: Ctrl+C to copy   |   Import: Clear, Ctrl+V and Apply"))

	local eb = CreateFrame("EditBox", "ElvUI_TalentBuildEditBox", f)
	eb:SetSize(452, 26)
	eb:SetPoint("TOP", f, "TOP", 0, -58)
	eb:SetFrameLevel(25)
	eb:SetAutoFocus(true)
	eb:SetFontObject(ChatFontNormal)
	eb:SetTextColor(1, 1, 1)
	eb:SetTextInsets(6, 6, 0, 0)
	eb:SetMaxLetters(512)
	S:HandleEditBox(eb)
	if eb.backdrop then
		eb.backdrop:SetFrameLevel(24)
	end
	eb:SetScript("OnEscapePressed", function(self)
		self:ClearFocus()
		f:Hide()
	end)
	eb:SetScript("OnEnterPressed", function(self)
		E:ApplyTalentBuildString(self:GetText())
		self:ClearFocus()
		f:Hide()
	end)
	eb:SetScript("OnEditFocusGained", function(self)
		self:HighlightText()
	end)
	f.editBox = eb

	local applyBtn = CreateFrame("Button", nil, f, "UIPanelButtonTemplate")
	applyBtn:SetSize(134, 24)
	applyBtn:SetPoint("BOTTOMLEFT", f, "BOTTOMLEFT", 14, 14)
	applyBtn:SetFrameLevel(25)
	applyBtn:SetText(tr("Импорт (вкачать)", "Import (Preview)"))
	S:HandleButton(applyBtn)
	applyBtn:SetScript("OnClick", function()
		E:ApplyTalentBuildString(eb:GetText())
		eb:ClearFocus()
		f:Hide()
	end)

	local clearBtn = CreateFrame("Button", nil, f, "UIPanelButtonTemplate")
	clearBtn:SetSize(100, 24)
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
	exportBtn:SetText(tr("Мой билд", "My Build"))
	S:HandleButton(exportBtn)
	exportBtn:SetScript("OnClick", function()
		local code = E:BuildTalentExportString()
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
		eb:SetFocus()
		eb:HighlightText()
	end)

	buildPopup = f
	return f
end

function E:OpenTalentBuildPopup(initialText, headerText)
	local f = GetOrCreateBuildPopup()
	if headerText then
		f.title:SetText(headerText)
	else
		f.title:SetText(tr("Экспорт / Импорт билда талантов", "Talent Build Export / Import"))
	end
	f.editBox:SetText(initialText or "")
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

-- Chat filter: convert plain-text ElvUI talent tags into clickable hyperlinks locally
local function ReplaceTalentLinksInText(msg)
	if type(msg) ~= "string" or not msg:find("{", 1, true) then
		return msg
	end

	return (gsub(msg, "%[[^%[%]]*{([A-Z]+:[0-5]*%-[0-5]*%-[0-5]*)}%]", function(code)
		local classFile, trees = ParseTalentString(code)
		if not classFile or not trees then return end
		local clsName = LOCALIZED_CLASS[classFile] or classFile
		local summary = format("%d/%d/%d", SumDigits(trees[1]), SumDigits(trees[2]), SumDigits(trees[3]))
		return format("|cff1784d1|Helvuitalent:%s|h[%s: %s (%s)]|h|r",
			code,
			tr("Таланты", "Talents"),
			clsName,
			summary)
	end))
end

local function TalentChatFilter(_, _, msg, ...)
	if type(msg) ~= "string" or not msg:find("{", 1, true) then
		return false, msg, ...
	end
	return false, ReplaceTalentLinksInText(msg), ...
end

local lastHandledLink, lastHandledTime = nil, 0
local function HandleTalentHyperlink(link)
	if type(link) ~= "string" then return false end
	local code = match(link, "^elvuitalent:([A-Z]+:[0-5]*%-[0-5]*%-[0-5]*)$")
	if not code then return false end

	local now = GetTime()
	if lastHandledLink == link and (now - lastHandledTime) < 0.05 then
		return true
	end
	lastHandledLink, lastHandledTime = link, now

	if IsShiftKeyDown() then
		local eb = ChatEdit_GetActiveWindow and ChatEdit_GetActiveWindow()
		if eb then
			local classFile, trees = ParseTalentString(code)
			local clsName = LOCALIZED_CLASS[classFile] or classFile
			local summary = format("%d/%d/%d", SumDigits(trees[1]), SumDigits(trees[2]), SumDigits(trees[3]))
			eb:Insert(format("[%s: %s %s {%s}]", tr("Таланты", "Talents"), clsName, summary, code))
			return true
		end
	end

	local classFile, trees = ParseTalentString(code)
	local clsName = LOCALIZED_CLASS[classFile] or classFile
	local summary = format("%d/%d/%d", SumDigits(trees[1]), SumDigits(trees[2]), SumDigits(trees[3]))
	local _, myClass = UnitClass("player")

	if classFile == myClass then
		E:OpenTalentBuildPopup(code, format(tr("Билд из чата: %s (%s)", "Chat Build: %s (%s)"), clsName, summary))
	else
		E:OpenTalentBuildPopup(code, format(tr("Билд: %s (%s) — другой класс", "Build: %s (%s) — different class"), clsName, summary))
	end
	return true
end

local talentLinksInitialized = false
function B:InitializeTalentLinks()
	if talentLinksInitialized then return end
	talentLinksInitialized = true

	for _, event in ipairs(CHAT_EVENTS) do
		ChatFrame_AddMessageEventFilter(event, TalentChatFilter)
	end

	-- Direct OnHyperlinkClick hook on all ChatFrames so clicks always fire regardless of other addons
	for i = 1, NUM_CHAT_WINDOWS or 10 do
		local cf = _G["ChatFrame"..i]
		if cf and cf.HookScript then
			cf:HookScript("OnHyperlinkClick", function(_, link)
				if type(link) == "string" and sub(link, 1, 12) == "elvuitalent:" then
					HandleTalentHyperlink(link)
					if ItemRefTooltip and ItemRefTooltip:IsShown() then
						HideUIPanel(ItemRefTooltip)
					end
				end
			end)
		end
	end

	-- Intercept ItemRefTooltip:SetHyperlink (prevents empty tooltip / unknown link errors)
	local origSetHyperlink = ItemRefTooltip.SetHyperlink
	function ItemRefTooltip:SetHyperlink(data, ...)
		if type(data) == "string" and sub(data, 1, 12) == "elvuitalent:" then
			HandleTalentHyperlink(data)
			HideUIPanel(ItemRefTooltip)
			return
		end
		return origSetHyperlink(self, data, ...)
	end

	-- Also support clicking talent links inside WIM whisper windows
	if _G.WIM and _G.WIM.RegisterItemRefHandler then
		_G.WIM.RegisterItemRefHandler("elvuitalent", HandleTalentHyperlink)
	end
end
