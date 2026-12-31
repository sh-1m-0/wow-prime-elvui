local E, L, V, P, G = unpack(select(2, ...))
local S = E and E.GetModule and E:GetModule("Skins")
if not S then return end

_G.ElvUI_PrimeProfessionsEnabled = true

local function SkinsEnabled()
	local priv = E.private or {}
	local skins = priv.skins or {}
	local blizz = skins.blizzard or {}
	if skins.enable == false then return false end
	if blizz.enable == false then return false end
	return true
end

local function LoadPrimeProfessions()
	if E.private and E.private.skins and E.private.skins.prime and (E.private.skins.prime.enable == false or E.private.skins.prime.primeProfessions == false) then return end
	if not SkinsEnabled() or not SpellBookFrame or not SpellBookProfessionFrame then return end

	local floor, max, min = math.floor, math.max, math.min
	local char = string.char
	local ru = GetLocale() == "ruRU"
	local function tr(a, b) return ru and a or b end

	local blankTex = (E and E.media and E.media.blankTex) or "Interface\\Buttons\\WHITE8x8"
	local normTex = (E and E.media and E.media.normTex) or "Interface\\TargetingFrame\\UI-StatusBar"
	local primeFillsTex = "Interface\\AddOns\\PrimeMicroMenu\\Art\\Professions\\Fills"
	local hasPrimeArt = (type(GetAddOnInfo) == "function" and GetAddOnInfo("PrimeMicroMenu") ~= nil)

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

	-- Полосы текстуры PrimeMicroMenu\Art\Professions\Fills (шаг 36px из 512px)
	local FILL_BAND_Y = {
		[2259]   = 0,   -- Алхимия
		[2018]   = 36,  -- Кузнечное дело
		[2550]   = 72,  -- Кулинария
		[7411]   = 108, -- Наложение чар
		[4036]   = 144, -- Инженерное дело
		[3273]   = 180, -- Первая помощь
		[7620]   = 216, -- Рыбная ловля
		[2366]   = 252, -- Травничество
		[45357]  = 288, -- Начертание
		[25229]  = 324, -- Ювелирное дело
		[2108]   = 360, -- Кожевничество
		[2575]   = 396, -- Горное дело
		[8613]   = 432, -- Снятие шкур
		[3908]   = 468, -- Портняжное дело
		[413000] = 108, -- Расщепление эссенций
	}

	-- Справочник по профессиям (тексты и связи как в Prime UI)
	local WORKSHOP = {
		[2259]   = { "Травы и колбы", "Зелья и эликсиры", "Из трав можно приготовить зелья и эликсиры. Для некоторых рецептов нужна рыба.", "Запас трав", "Если для рецепта нужны целые растения, отложите их до измельчения.", { 2366, 7620 } },
		[2575]   = { "Рудные жилы", "Руда и камни", "Горняки добывают руду и камни из жил. У горна руду можно переплавить в слитки.", "Поиск минералов", "Отмечает ближайшие залежи руды на миникарте.", { 2018, 25229, 4036 } },
		[4036]   = { "Слитки и детали", "Приборы и механизмы", "Инженеры собирают устройства из шестерёнок, пружин и других деталей.", "Подготовка деталей", "Проверьте, какие детали можно собрать из слитков, прежде чем отправляться за рудой.", { 2575 } },
		[2108]   = { "Кожа и шкуры", "Доспехи и накладки", "Из выделанной кожи шьют доспехи и сумки. Для укрепления снаряжения делают накладки.", "Заготовка кожи", "Навык снятия шкур поможет собрать материал для работы.", { 8613 } },
		[2018]   = { "Слитки", "Доспехи и пряжки", "Кузнецы превращают слитки в доспехи и детали снаряжения.", "У наковальни", "Заранее переплавьте руду у горна и возьмите кузнечный молот.", { 2575 } },
		[7411]   = { "Магические предметы", "Пыль и субстанции", "Для усиления снаряжения нужны материалы, которые получают из магических предметов.", "Распыление", "Разбирает предмет на материалы для чар. Предмет при этом исчезает.", { 3908 } },
		[45357]  = { "Травы и пергамент", "Символы и свитки", "Из растительных красителей делают чернила. С их помощью начертатели создают символы и свитки.", "Измельчение", "Превращает травы в красители для чернил.", { 2366 } },
		[3908]   = { "Ткань и нити", "Одежда и сумки", "Портные сшивают куски ткани в рулоны, из которых делают одежду и сумки.", "Запас ткани", "Оставьте часть ткани на бинты, если развиваете первую помощь.", { 7411, 3273 } },
		[413000] = { "Экипировка и оружие", "Волшебная пыль", "Количество волшебной пыли зависит от уровня предмета и навыка расщепления.", "Распылить предмет", "Выберите вещь или оружие. Не все предметы можно распылить.", {} },
		[8613]   = { "Добытые звери", "Кожа и шкуры", "Со зверей можно снимать шкуры. Кожевники используют их для изготовления доспехов и накладок.", "Нож для снятия шкур", "Держите нож в сумке. Сначала заберите добычу, затем снимите шкуру.", { 2108 } },
		[2366]   = { "Дикорастущие травы", "Травы для зелий и чернил", "Собранные растения пригодятся алхимикам для зелий и начертателям для чернил.", "Как разделить сбор", "Целые растения оставьте для зелий. Травы для чернил можно измельчить.", { 2259, 45357 } },
		[25229]  = { "Руда", "Самоцветы", "Ювелиры извлекают камни из руды, ограняют их для гнёзд в снаряжении и делают украшения.", "Просеивание", "Оставьте часть руды для просеивания до переплавки в слитки.", { 2575 } },
		[7620]   = { "Удочка и наживка", "Свежая рыба", "Улов можно использовать в кулинарии. Некоторые виды рыбы нужны алхимикам.", "Поплавок", "Забросьте удочку. Когда поплавок дёрнется, нажмите на него, чтобы забрать улов.", { 2550, 2259 } },
		[2550]   = { "Мясо и рыба", "Готовые блюда", "Повара готовят мясо и рыбу на огне. Многие блюда на время повышают характеристики.", "Обычный костёр", "Позволяет готовить вдали от поселений.", { 7620 } },
		[3273]   = { "Ткань", "Бинты", "Из ткани делают бинты. Перевязка восстанавливает здоровье.", "Перевязка", "Используйте бинт в безопасный момент. Полученный урон прерывает перевязку.", { 3908 } },
	}

	local DUST_INFO = {
		{ title = "Мерцающая\nЭпическая", color = { 0.64, 0.21, 0.93 }, icon = "Interface\\Icons\\INV_Enchant_DustDream" },
		{ title = "Пылающая\nЛегендарная", color = { 1.00, 0.50, 0.00 }, icon = "Interface\\Icons\\INV_Enchant_DustSoul" },
		{ title = "Астральная\nТитаническая", color = { 0.30, 0.80, 1.00 }, icon = "Interface\\Icons\\INV_Enchant_DustInfinite" },
	}

	local function HasDisperseRealm()
		if PrimeHub and PrimeHub.World and PrimeHub.World() == "hard" then return true end
		local realm = GetRealmName and GetRealmName() or ""
		if realm:lower():find("hard", 1, true) then return true end
		for i = 1, 12 do
			local row = _G["PrimaryRow"..i]
			if row and row.dspOwn then return true end
		end
		for id = 413000, 413005 do
			if IsSpellKnown and IsSpellKnown(id) then return true end
		end
		return false
	end

	local function MakeProfEntry(id, name, extra, descRu, descEn)
		return {
			id = id,
			name = name or (GetSpellInfo and GetSpellInfo(id)) or "?",
			extra = extra,
			desc = tr(descRu, descEn),
			note = WORKSHOP[id],
		}
	end

	local function BuildCatalog(withDisperse)
		local list = {
			MakeProfEntry(2259,  _G.TRADESKILL_ALCHEMY,        nil,   "Зелья, эликсиры и превращения", "Potions, elixirs and transmutations"),
			MakeProfEntry(2575,  _G.TRADESKILL_MINING,         2580,  "Добыча руды и выплавка слитков", "Gather ore and smelt bars"),
			MakeProfEntry(4036,  _G.TRADESKILL_ENGINEERING,    nil,   "Механизмы и устройства", "Mechanical devices and gadgets"),
			MakeProfEntry(2108,  _G.TRADESKILL_LEATHERWORKING, nil,   "Кожаные и кольчужные доспехи", "Leather and mail armor"),
			MakeProfEntry(2018,  _G.TRADESKILL_BLACKSMITHING,  nil,   "Ковка оружия и доспехов", "Forge weapons and armor"),
			MakeProfEntry(7411,  _G.TRADESKILL_ENCHANTING,     13262, "Чары для снаряжения", "Enchant equipment"),
			MakeProfEntry(45357, _G.TRADESKILL_INSCRIPTION,    51005, "Символы, свитки и чернила", "Glyphs, scrolls and inks"),
			MakeProfEntry(3908,  _G.TRADESKILL_TAILORING,      nil,   "Тканевые доспехи и сумки", "Cloth armor and bags"),
			MakeProfEntry(8613,  _G.TRADESKILL_SKINNING,       nil,   "Снятие шкур с поверженных зверей", "Skin slain beasts"),
			MakeProfEntry(2366,  _G.TRADESKILL_HERBALISM or tr("Травничество", "Herbalism"), nil, "Поиск и сбор трав", "Find and gather herbs"),
			MakeProfEntry(25229, _G.TRADESKILL_JEWELCRAFTING,  31252, "Огранка камней и украшения", "Cut gems and craft jewelry"),
			MakeProfEntry(7620,  _G.PROFESSION_FISHING,        nil,   "Ловля рыбы в водоёмах", "Catch fish in open water"),
			MakeProfEntry(2550,  _G.PROFESSION_COOKING,        818,   "Приготовление еды и напитков", "Prepare food and drinks"),
			MakeProfEntry(3273,  _G.PROFESSION_FIRST_AID,      nil,   "Бинты и противоядия", "Bandages and anti-venom"),
		}
		if withDisperse then
			local p = MakeProfEntry(413000, tr("Расщепление эссенций", "Essence Dispersal"), 413010,
				"Расщепление предметов на эссенции", "Break down items into essences")
			p.disperse = true
			table.insert(list, 9, p)
		end

		local byID = {}
		for i, p in ipairs(list) do
			local secIdx = i - (#list - 3)
			if secIdx > 0 then p.secondary = secIdx else p.secondary = nil end
			p.name = p.name or (GetSpellInfo and select(1, GetSpellInfo(p.id))) or "?"
			p.icon = (GetSpellInfo and select(3, GetSpellInfo(p.id))) or "Interface\\Icons\\INV_Misc_QuestionMark"
			p.primary = (p.id == 2575 and 2656) or (p.id == 2366 and 2383) or p.id
			p.extraName = p.disperse and tr("Расщепить", "Disperse") or (p.extra and GetSpellInfo and GetSpellInfo(p.extra))
			byID[p.id] = p
		end
		return list, byID
	end

	local BOOK_W = 550
	local BOOK_H = 525
	local UNKNOWN_TEXT = tr("Не изучено", "Not learned")

	local state = {
		active = false,
		mode = "skills", -- "skills" | "guide"
		sortLearned = false,
		query = "",
		list = nil,
		byID = nil,
		hasDisperse = nil,
		selectedID = 2259,
		history = {},
		filtered = {},
	}

	local ui = nil
	local UpdateView
	local dimmedChildren = {}

	local function ShouldKeepChild(child)
		if not child then return true end
		if child == SpellBookFrame.backdrop
			or (ui and child == ui.root)
			or child == _G["ElvUI_PrimeSpellbook"]
			or child == _G["ElvUI_PrimeCompanions"]
			or child == _G["PrimeRetinueFrame"]
			or child == SpellBookProfessionFrame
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

	local function SetNativeProfessionWidgetsHidden(hidden)
		local inCombat = InCombatLockdown()
		if hidden then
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
			for i = 1, 12 do
				local row = _G["PrimaryRow"..i]
				if row then
					if row.dspOwn then
						for r = 1, row:GetNumRegions() do
							local reg = select(r, row:GetRegions())
							if reg and reg.SetAlpha then
								if dimmedChildren[reg] == nil then
									dimmedChildren[reg] = { alpha = reg.GetAlpha and reg:GetAlpha() or 1, mouse = false }
								end
								reg:SetAlpha(0)
							end
						end
						for c = 1, row:GetNumChildren() do
							local ch = select(c, row:GetChildren())
							if ch and ch ~= row.dspHover and ch ~= row.dspRankup then
								if dimmedChildren[ch] == nil then
									dimmedChildren[ch] = {
										alpha = ch.GetAlpha and ch:GetAlpha() or 1,
										mouse = ch.IsMouseEnabled and ch:IsMouseEnabled() or false,
									}
								end
								if ch.SetAlpha then ch:SetAlpha(0) end
								if not inCombat and ch.EnableMouse then ch:EnableMouse(false) end
							end
						end
					else
						if dimmedChildren[row] == nil then
							dimmedChildren[row] = {
								alpha = row.GetAlpha and row:GetAlpha() or 1,
								mouse = row.IsMouseEnabled and row:IsMouseEnabled() or false,
							}
						end
						row:SetAlpha(0)
						if not inCombat then row:EnableMouse(false) end
					end
				end
			end
			for i = 1, 3 do
				local slot = _G["SecondaryProfession"..i]
				if slot then
					if dimmedChildren[slot] == nil then
						dimmedChildren[slot] = {
							alpha = slot.GetAlpha and slot:GetAlpha() or 1,
							mouse = slot.IsMouseEnabled and slot:IsMouseEnabled() or false,
						}
					end
					slot:SetAlpha(0)
					if not inCombat then slot:EnableMouse(false) end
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

	local function ReadSkills()
		local needDisperse = HasDisperseRealm()
		if not state.list or state.hasDisperse ~= needDisperse then
			state.hasDisperse = needDisperse
			state.list, state.byID = BuildCatalog(needDisperse)
		end

		local rows, skills = {}, {}
		for i = 1, 12 do
			local row = _G["PrimaryRow"..i]
			if row and row:IsShown() then
				local name = row.skillName or (row.professionName and row.professionName:GetText())
				if name then rows[name] = row end
				if row.dspOwn then rows[413000] = row end
				if row.button1 and row.button1.data then
					rows[tonumber(row.button1.data) or row.button1.data] = row
				end
			end
		end
		if GetNumSkillLines and GetSkillLineInfo then
			for i = 1, GetNumSkillLines() do
				local name, header, _, rank, _, mod, cap = GetSkillLineInfo(i)
				if name and not header then
					skills[name] = { rank = rank or 0, cap = cap or 0, mod = mod or 0 }
				end
			end
		end

		for _, p in ipairs(state.list) do
			local row = rows[p.id] or rows[p.primary] or rows[p.name] or (GetSpellInfo and rows[GetSpellInfo(p.id)])
			if p.secondary then
				local slot = _G["SecondaryProfession"..p.secondary]
				row = slot and slot.Learn
				if row and not row:IsShown() then row = nil end
			end
			local line = skills[p.name] or (GetSpellInfo and skills[GetSpellInfo(p.id)])
			local bar = row and row.statusBar
			local active = bar and bar:IsShown()
			local main = row and row.button1 and tonumber(row.button1.data)
			local extra = row and row.button2 and row.button2:IsShown() and tonumber(row.button2.data)
			local native = active and main
			local primaryName = GetSpellInfo and GetSpellInfo(p.primary)
			local knowsPrimaryByName = primaryName and GetSpellInfo(primaryName) ~= nil
			local knowsBaseByName = p.name and GetSpellInfo and GetSpellInfo(p.name) ~= nil
			local known = native or (row and row.dspOwn) or (line and line.rank > 0) or (IsSpellKnown and IsSpellKnown(p.id)) or knowsPrimaryByName or knowsBaseByName
			local rankSpell = p.id
			if p.disperse then
				for id = 413005, 413000, -1 do
					if IsSpellKnown and IsSpellKnown(id) then
						known = true
						rankSpell = id
						break
					end
				end
			end

			p.row = row
			p.known = known and true or false
			p.rank = (active and bar:GetValue()) or (line and line.rank) or 0
			p.cap = (active and select(2, bar:GetMinMaxValues())) or (line and line.cap) or 0
			p.bonus = (line and line.mod) or 0
			local tierFS = row and (row.tier or row.rank)
			p.tier = (tierFS and tierFS.GetText and tierFS:GetText()) or nil

			p.cast, p.second = nil, nil
			if p.known then
				if native and main ~= p.extra then
					p.cast = main
				elseif p.id ~= 8613 and ((IsSpellKnown and IsSpellKnown(p.primary)) or knowsPrimaryByName) then
					p.cast = p.primary
				end
				if p.disperse and not p.cast and IsSpellKnown and IsSpellKnown(rankSpell) then
					p.cast = rankSpell
				end
				if native and extra and extra ~= p.cast then
					p.second = extra
				end
				local extraSpellName = p.extra and GetSpellInfo and GetSpellInfo(p.extra)
				if p.extra and ((IsSpellKnown and IsSpellKnown(p.extra)) or (extraSpellName and GetSpellInfo(extraSpellName) ~= nil) or (native and main == p.extra)) then
					p.second = p.extra
				end
				if p.id == 2366 and ((IsSpellKnown and IsSpellKnown(2383)) or (GetSpellInfo and GetSpellInfo(GetSpellInfo(2383) or "") ~= nil)) then p.cast = 2383 end
				if p.id == 2575 and ((IsSpellKnown and IsSpellKnown(2656)) or (GetSpellInfo and GetSpellInfo(GetSpellInfo(2656) or "") ~= nil)) then p.cast = 2656 end
				if p.second == p.cast then p.second = nil end
			end

			p.action = (p.cast and GetSpellInfo and GetSpellInfo(p.cast)) or (GetSpellInfo and GetSpellInfo(p.primary))
			p.other = (p.second and GetSpellInfo and GetSpellInfo(p.second)) or (p.extra and GetSpellInfo and GetSpellInfo(p.extra))

			local note = p.note or {}
			p.searchBlob = FoldCase(table.concat({
				p.name or "",
				p.action or "",
				p.other or "",
				p.extraName or "",
				note[1] or "",
				note[2] or "",
				note[4] or "",
				note[5] or "",
				p.disperse and "мерцающая эпическая пылающая легендарная астральная титаническая пыль" or "",
			}, " "))
		end
	end

	local function ScoreText(p)
		if not p.known then return UNKNOWN_TEXT end
		if p.cap and p.cap > 0 then
			return p.rank.." / "..p.cap
		end
		return p.tier or ""
	end

	local function CreateProfBar(parent, height)
		local bar = CreateFrame("Frame", nil, parent)
		bar:SetHeight(height or 9)
		bar:SetTemplate("Default")
		bar:SetBackdropColor(0.03, 0.03, 0.03, 0.95)

		local fill = bar:CreateTexture(nil, "ARTWORK")
		fill:SetPoint("TOPLEFT", bar, "TOPLEFT", 1, -1)
		fill:SetPoint("BOTTOMLEFT", bar, "BOTTOMLEFT", 1, 1)
		if hasPrimeArt then
			fill:SetTexture(primeFillsTex)
		else
			fill:SetTexture(normTex)
			fill:SetVertexColor(0.22, 0.64, 0.30, 1)
		end
		fill:Hide()
		bar.fill = fill
		return bar
	end

	local function UpdateProfBar(bar, p)
		if not bar or not bar.fill then return end
		local maxW = max(1, (bar:GetWidth() or 100) - 2)
		local ratio = 0
		if p.known and p.cap and p.cap > 0 then
			ratio = min(1, max(0, (p.rank or 0) / p.cap))
		end
		if ratio > 0 then
			bar.fill:SetWidth(max(2, maxW * ratio))
			if hasPrimeArt then
				local y0 = FILL_BAND_Y[p.id] or 108
				bar.fill:SetTexCoord(2 / 1024, (2 + 854 * ratio) / 1024, (y0 + 2) / 512, (y0 + 34) / 512)
			else
				if ratio >= 1 then
					bar.fill:SetVertexColor(0.25, 0.78, 0.34, 1)
				else
					bar.fill:SetVertexColor(0.20, 0.56, 0.85, 1)
				end
			end
			bar.fill:Show()
		else
			bar.fill:Hide()
		end
	end

	local profSecureHost
	local profSecureList = {}
	local function EnsureProfSecureHost()
		if profSecureHost or InCombatLockdown() then return profSecureHost end
		profSecureHost = CreateFrame("Frame", "ElvUI_PrimeProfSecure", UIParent)
		profSecureHost:SetAllPoints(UIParent)
		if RegisterStateDriver then
			RegisterStateDriver(profSecureHost, "visibility", "[combat] hide; show")
		end
		return profSecureHost
	end

	local function HideAllProfSecure()
		if InCombatLockdown() then return end
		for i = 1, #profSecureList do
			profSecureList[i]:Hide()
		end
	end

	local function SyncProfSecureLevels()
		if InCombatLockdown() then return end
		local showHost = ui and ui.root and ui.root:IsVisible()
		for i = 1, #profSecureList do
			local sc = profSecureList[i]
			local o = sc.ownerBtn
			if showHost and o and o:IsVisible() and o.spellName then
				sc:SetFrameStrata(o:GetFrameStrata())
				sc:SetFrameLevel(o:GetFrameLevel() + (o._elvSecLevelOffset or 2))
				if not sc:IsShown() then sc:Show() end
			elseif sc:IsShown() then
				sc:Hide()
			end
		end
	end

	local profLevelSyncer = CreateFrame("Frame")
	profLevelSyncer:Hide()
	profLevelSyncer:SetScript("OnUpdate", function(self)
		self:Hide()
		SyncProfSecureLevels()
	end)

	local function ScheduleProfLevelSync()
		if not InCombatLockdown() then
			profLevelSyncer:Show()
		end
	end

	local function BindSecureSpell(btn, spellID, forceShow, levelOffset)
		local spellName = spellID and GetSpellInfo and GetSpellInfo(spellID)
		btn.spellID = spellName and spellID or nil
		btn.spellName = spellName
		btn._elvSecLevelOffset = levelOffset or 2
		if InCombatLockdown() then return end
		local host = EnsureProfSecureHost()
		if not host then return end
		local sc = btn._elvSecBtn
		if not sc then
			sc = CreateFrame("Button", nil, host, "SecureActionButtonTemplate")
			sc:RegisterForClicks("LeftButtonUp")
			sc:RegisterForDrag("LeftButton")
			sc:Hide()
			sc.ownerBtn = btn
			sc:SetScript("OnEnter", function(self)
				local o = self.ownerBtn
				if o and o:GetScript("OnEnter") then o:GetScript("OnEnter")(o) end
			end)
			sc:SetScript("OnLeave", function(self)
				local o = self.ownerBtn
				if o and o:GetScript("OnLeave") then o:GetScript("OnLeave")(o) end
			end)
			sc:SetScript("OnDragStart", function(self)
				local o = self.ownerBtn
				if o and o:GetScript("OnDragStart") then o:GetScript("OnDragStart")(o) end
			end)
			sc:SetScript("PostClick", function(self)
				local o = self.ownerBtn
				if o and o:GetScript("OnClick") then o:GetScript("OnClick")(o) end
			end)
			btn._elvSecBtn = sc
			profSecureList[#profSecureList + 1] = sc
		end
		if spellName and (forceShow or btn:IsShown()) then
			sc:SetFrameStrata(btn:GetFrameStrata())
			sc:SetFrameLevel(btn:GetFrameLevel() + btn._elvSecLevelOffset)
			sc:ClearAllPoints()
			sc:SetAllPoints(btn)
			sc:SetAttribute("type1", "spell")
			sc:SetAttribute("spell", spellName)
			sc:SetAttribute("spell1", spellName)
			sc:Show()
		else
			sc:SetAttribute("type1", nil)
			sc:SetAttribute("spell", nil)
			sc:SetAttribute("spell1", nil)
			sc:Hide()
		end
	end

	local function ShowProfTooltip(owner, p, spellID, fallbackHint)
		GameTooltip:SetOwner(owner, "ANCHOR_RIGHT")
		if spellID then
			GameTooltip:SetHyperlink("spell:"..spellID)
			if p and p.known and p.cast == spellID then
				GameTooltip:AddLine(" ")
				GameTooltip:AddLine(tr("Нажмите, чтобы открыть профессию", "Click to open profession"), 1, 0.82, 0)
			end
		elseif p then
			GameTooltip:SetText(fallbackHint or p.name, 1, 0.82, 0)
			if p.desc and p.desc ~= "" then
				GameTooltip:AddLine(p.desc, 0.92, 0.92, 0.92, true)
			end
			if not p.known then
				GameTooltip:AddLine(UNKNOWN_TEXT, 0.65, 0.65, 0.65)
				GameTooltip:AddLine(tr("Нажмите, чтобы открыть справочник", "Click to open guide"), 0.55, 0.78, 1)
			elseif p.tier and p.tier ~= "" then
				GameTooltip:AddLine(p.tier, 1, 0.82, 0.30)
			end
			if p.bonus and p.bonus > 0 then
				GameTooltip:AddLine("+"..p.bonus, 0.18, 1, 0.23)
			end
		elseif fallbackHint then
			GameTooltip:SetText(fallbackHint, 1, 0.82, 0)
		end
		GameTooltip:Show()
	end

	local function OpenGuideFor(profID, pushHistory)
		if pushHistory and state.mode == "guide" and state.selectedID and state.selectedID ~= profID then
			state.history[#state.history + 1] = state.selectedID
		end
		state.mode = "guide"
		state.selectedID = profID
		UpdateView()
	end

	local function BuildUI()
		if not InCombatLockdown() and (SpellBookFrame:GetFrameLevel() or 0) > 60 then
			SpellBookFrame:SetFrameLevel(10)
			if SpellBookFrame.backdrop then
				SpellBookFrame.backdrop:SetFrameLevel(9)
			end
		end
		local root = CreateFrame("Frame", "ElvUI_PrimeProfessions", SpellBookFrame)
		root:SetPoint("TOPLEFT", SpellBookFrame, "TOPLEFT", 0, 0)
		root:SetSize(BOOK_W, BOOK_H)
		root:SetFrameLevel(SpellBookFrame:GetFrameLevel() + 3)
		root:EnableMouse(true)
		root:Hide()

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
		title:SetText(TRADE_SKILLS or tr("Профессии", "Professions"))

		local closeBtn = CreateFrame("Button", nil, root, "UIPanelCloseButton")
		S:HandleCloseButton(closeBtn, root)
		closeBtn:SetScript("OnClick", function()
			if InCombatLockdown() then SpellBookFrame:Hide() else HideUIPanel(SpellBookFrame) end
		end)

		local toolbarLine = root:CreateTexture(nil, "ARTWORK")
		toolbarLine:SetPoint("TOPLEFT", root, "TOPLEFT", 1, -62)
		toolbarLine:SetPoint("TOPRIGHT", root, "TOPRIGHT", -1, -62)
		toolbarLine:SetHeight(1)
		toolbarLine:SetTexture(blankTex)
		toolbarLine:SetVertexColor(0.24, 0.24, 0.24, 0.8)

		local function makeTopTab(modeKey, text, x)
			local tab = CreateFrame("Button", nil, root, "UIPanelButtonTemplate")
			tab:SetHeight(22)
			tab:SetText(text)
			S:HandleButton(tab)
			local fs = tab:GetFontString()
			if fs and fs.FontTemplate then fs:FontTemplate(nil, 11) end
			local w = max(78, floor((fs and fs:GetStringWidth() or 60) + 22))
			tab:SetWidth(w)
			tab:SetPoint("TOPLEFT", root, "TOPLEFT", x, -34)

			local activeBar = tab:CreateTexture(nil, "OVERLAY")
			activeBar:SetHeight(2)
			activeBar:SetPoint("BOTTOMLEFT", tab, "BOTTOMLEFT", 1, 1)
			activeBar:SetPoint("BOTTOMRIGHT", tab, "BOTTOMRIGHT", -1, 1)
			activeBar:SetTexture(blankTex)
			activeBar:SetVertexColor(1, 0.82, 0, 1)
			activeBar:Hide()
			tab.activeBar = activeBar
			tab.modeKey = modeKey

			tab:SetScript("OnClick", function()
				PlaySound("igCharacterInfoTab")
				state.mode = modeKey
				state.history = {}
				UpdateView()
			end)
			return tab, x + w + 5
		end

		local tabSkills, nextX = makeTopTab("skills", tr("Навыки", "Skills"), 10)
		local tabGuide = makeTopTab("guide", tr("Справочник", "Guide"), nextX)

		local sortBtn = CreateFrame("Button", nil, root, "UIPanelButtonTemplate")
		sortBtn:SetSize(74, 22)
		sortBtn:SetPoint("TOPRIGHT", root, "TOPRIGHT", -10, -34)
		sortBtn:SetText(tr("Сорт.", "Sort"))
		S:HandleButton(sortBtn)
		local sfs = sortBtn:GetFontString()
		if sfs and sfs.FontTemplate then sfs:FontTemplate(nil, 11) end
		sortBtn:SetScript("OnClick", function()
			PlaySound("igMainMenuOptionCheckBoxOn")
			state.sortLearned = not state.sortLearned
			UpdateView()
		end)
		sortBtn:SetScript("OnEnter", function(self)
			GameTooltip:SetOwner(self, "ANCHOR_BOTTOMRIGHT")
			GameTooltip:SetText(tr("Сначала изученные", "Learned first"), 1, 0.82, 0)
			GameTooltip:AddLine(state.sortLearned and tr("Включено: изученные профессии сверху", "Enabled: learned professions first")
				or tr("Выключено: стандартный порядок", "Disabled: default order"), 0.85, 0.85, 0.85)
			GameTooltip:Show()
		end)
		sortBtn:SetScript("OnLeave", function() GameTooltip:Hide() end)

		local searchBox = CreateFrame("EditBox", "ElvUI_PrimeProfSearchBox", root, "InputBoxTemplate")
		searchBox:SetSize(165, 20)
		searchBox:SetPoint("RIGHT", sortBtn, "LEFT", -8, 0)
		searchBox:SetAutoFocus(false)
		S:HandleEditBox(searchBox)
		searchBox:FontTemplate(nil, 11)

		local placeholder = searchBox:CreateFontString(nil, "ARTWORK")
		placeholder:FontTemplate(nil, 11)
		placeholder:SetTextColor(0.55, 0.55, 0.55)
		placeholder:SetPoint("LEFT", searchBox, "LEFT", 6, 0)
		placeholder:SetText(tr("Поиск...", "Search..."))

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

		searchBox:SetScript("OnTextChanged", function(self)
			local raw = self:GetText() or ""
			if raw == "" then
				placeholder:Show()
				clearBtn:Hide()
				state.query = ""
			else
				placeholder:Hide()
				clearBtn:Show()
				state.query = FoldCase(raw:match("^%s*(.-)%s*$") or "")
			end
			UpdateView()
		end)
		searchBox:SetScript("OnEscapePressed", function(self)
			if (self:GetText() or "") ~= "" then self:SetText("") else self:ClearFocus() end
		end)
		searchBox:SetScript("OnEnterPressed", function(self) self:ClearFocus() end)

		root:SetScript("OnMouseDown", function()
			if searchBox:HasFocus() then searchBox:ClearFocus() end
			ScheduleProfLevelSync()
		end)

		-- Заголовки секций («Основные» и «Вспомогательные»)
		local function makeHeading(parent)
			local h = CreateFrame("Frame", nil, parent)
			h:SetHeight(20)
			h.title = h:CreateFontString(nil, "OVERLAY")
			h.title:FontTemplate(nil, 13, "OUTLINE")
			h.title:SetTextColor(1, 0.82, 0)
			h.title:SetPoint("LEFT", h, "LEFT", 0, 0)
			h.count = h:CreateFontString(nil, "OVERLAY")
			h.count:FontTemplate(nil, 11)
			h.count:SetTextColor(0.75, 0.75, 0.75)
			h.count:SetPoint("RIGHT", h, "RIGHT", 0, 0)
			h.line = h:CreateTexture(nil, "ARTWORK")
			h.line:SetHeight(1)
			h.line:SetTexture(blankTex)
			h.line:SetVertexColor(0.85, 0.68, 0.22, 0.40)
			return h
		end

		-- Режим 1: Навыки (сетка 3x4 + 3x1)
		local skillsPane = CreateFrame("Frame", nil, root)
		skillsPane:SetPoint("TOPLEFT", root, "TOPLEFT", 14, -68)
		skillsPane:SetPoint("BOTTOMRIGHT", root, "BOTTOMRIGHT", -14, 12)

		skillsPane.primHeading = makeHeading(skillsPane)
		skillsPane.secHeading = makeHeading(skillsPane)

		skillsPane.cards = {}
		for i = 1, 16 do
			local card = CreateFrame("Frame", nil, skillsPane)
			card:SetTemplate("Default")
			card:SetBackdropColor(0.09, 0.09, 0.09, 0.74)
			card:Hide()

			local main = CreateFrame("Button", "ElvUI_PrimeProfCard"..i, card)
			main:SetAllPoints(card)
			main:RegisterForClicks("LeftButtonUp")
			main:RegisterForDrag("LeftButton")

			local iconHolder = CreateFrame("Frame", nil, main)
			iconHolder:SetSize(34, 34)
			iconHolder:SetPoint("TOPLEFT", main, "TOPLEFT", 6, -6)
			iconHolder:SetTemplate("Default")
			card.iconHolder = iconHolder

			card.icon = iconHolder:CreateTexture(nil, "ARTWORK")
			card.icon:SetPoint("TOPLEFT", 1, -1)
			card.icon:SetPoint("BOTTOMRIGHT", -1, 1)
			card.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)

			card.name = main:CreateFontString(nil, "OVERLAY")
			card.name:FontTemplate(nil, 11)
			card.name:SetPoint("TOPLEFT", iconHolder, "TOPRIGHT", 6, 1)
			card.name:SetPoint("RIGHT", main, "RIGHT", -6, 0)
			card.name:SetJustifyH("LEFT")
			card.name:SetJustifyV("TOP")

			card.score = main:CreateFontString(nil, "OVERLAY")
			card.score:FontTemplate(nil, 10)
			card.score:SetPoint("BOTTOMLEFT", iconHolder, "BOTTOMRIGHT", 6, 0)
			card.score:SetJustifyH("LEFT")

			card.bar = CreateProfBar(card, 10)
			card.bar:SetPoint("BOTTOMLEFT", card, "BOTTOMLEFT", 6, 5)
			card.bar:SetPoint("BOTTOMRIGHT", card, "BOTTOMRIGHT", -6, 5)

			local extra = CreateFrame("Button", "ElvUI_PrimeProfExtra"..i, card)
			extra:SetSize(22, 22)
			extra:SetPoint("BOTTOMRIGHT", card, "BOTTOMRIGHT", -6, 19)
			extra:SetFrameLevel(main:GetFrameLevel() + 3)
			extra:SetTemplate("Default")
			extra:RegisterForClicks("LeftButtonUp")
			extra:RegisterForDrag("LeftButton")
			extra.icon = extra:CreateTexture(nil, "ARTWORK")
			extra.icon:SetPoint("TOPLEFT", 1, -1)
			extra.icon:SetPoint("BOTTOMRIGHT", -1, 1)
			extra.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
			extra:Hide()

			main:SetScript("OnEnter", function(self)
				if self._elvSecBtn and self.spellName and not InCombatLockdown() and self._elvSecBtn:GetFrameLevel() <= self:GetFrameLevel() then
					SyncProfSecureLevels()
				end
				card:SetBackdropColor(0.16, 0.16, 0.16, 0.90)
				card:SetBackdropBorderColor(unpack(E.media.rgbvaluecolor))
				ShowProfTooltip(self, self.prof, self.spellID)
			end)
			main:SetScript("OnLeave", function(self)
				card:SetBackdropColor(0.09, 0.09, 0.09, 0.74)
				card:SetBackdropBorderColor(unpack(E.media.bordercolor))
				if GameTooltip:IsOwned(self) then GameTooltip:Hide() end
			end)
			main:SetScript("OnDragStart", function(self)
				if not InCombatLockdown() and self.spellName then
					PickupSpell(self.spellName)
				end
			end)
			main:SetScript("OnClick", function(self)
				if not self.spellID and self.prof then
					OpenGuideFor(self.prof.id, false)
				end
			end)

			extra:SetScript("OnEnter", function(self)
				if self._elvSecBtn and self.spellName and not InCombatLockdown() and self._elvSecBtn:GetFrameLevel() <= self:GetFrameLevel() then
					SyncProfSecureLevels()
				end
				self:SetBackdropBorderColor(unpack(E.media.rgbvaluecolor))
				ShowProfTooltip(self, self.prof, self.spellID, self.fallbackHint)
			end)
			extra:SetScript("OnLeave", function(self)
				self:SetBackdropBorderColor(unpack(E.media.bordercolor))
				if GameTooltip:IsOwned(self) then GameTooltip:Hide() end
			end)
			extra:SetScript("OnDragStart", function(self)
				if not InCombatLockdown() and self.spellName then
					PickupSpell(self.spellName)
				end
			end)

			card.main = main
			card.extra = extra
			skillsPane.cards[i] = card
		end

		-- Режим 2: Справочник (слева компактная сетка иконок, справа карточка профессии)
		local guidePane = CreateFrame("Frame", nil, root)
		guidePane:SetPoint("TOPLEFT", root, "TOPLEFT", 14, -68)
		guidePane:SetPoint("BOTTOMRIGHT", root, "BOTTOMRIGHT", -14, 12)
		guidePane:Hide()

		guidePane.primHeading = makeHeading(guidePane)
		guidePane.secHeading = makeHeading(guidePane)

		guidePane.tiles = {}
		for i = 1, 16 do
			local tile = CreateFrame("Button", nil, guidePane)
			tile:SetSize(66, 66)
			tile:SetTemplate("Default")
			tile:SetBackdropColor(0.08, 0.08, 0.08, 0.72)
			tile:Hide()

			local ih = CreateFrame("Frame", nil, tile)
			ih:SetSize(30, 30)
			ih:SetPoint("TOP", tile, "TOP", 0, -5)
			ih:SetTemplate("Default")
			tile.iconHolder = ih

			tile.icon = ih:CreateTexture(nil, "ARTWORK")
			tile.icon:SetPoint("TOPLEFT", 1, -1)
			tile.icon:SetPoint("BOTTOMRIGHT", -1, 1)
			tile.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)

			tile.name = tile:CreateFontString(nil, "OVERLAY")
			tile.name:FontTemplate(nil, 9.5)
			tile.name:SetPoint("TOPLEFT", tile, "TOPLEFT", 2, -37)
			tile.name:SetPoint("BOTTOMRIGHT", tile, "BOTTOMRIGHT", -2, 2)
			tile.name:SetJustifyH("CENTER")
			tile.name:SetJustifyV("TOP")

			tile:SetScript("OnEnter", function(self)
				if not self.isSelected then
					self:SetBackdropColor(0.15, 0.15, 0.15, 0.88)
					self:SetBackdropBorderColor(unpack(E.media.rgbvaluecolor))
				end
				if self.prof then
					GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
					GameTooltip:SetText(self.prof.name, 1, 0.82, 0)
					GameTooltip:AddLine(ScoreText(self.prof), self.prof.known and 0.9 or 0.6, self.prof.known and 0.9 or 0.6, self.prof.known and 0.9 or 0.6)
					GameTooltip:Show()
				end
			end)
			tile:SetScript("OnLeave", function(self)
				if self.isSelected then
					self:SetBackdropColor(0.15, 0.14, 0.10, 0.95)
					self:SetBackdropBorderColor(1, 0.82, 0)
				else
					self:SetBackdropColor(0.08, 0.08, 0.08, 0.72)
					self:SetBackdropBorderColor(unpack(E.media.bordercolor))
				end
				if GameTooltip:IsOwned(self) then GameTooltip:Hide() end
			end)
			tile:SetScript("OnClick", function(self)
				if self.prof then
					PlaySound("igCharacterInfoTab")
					OpenGuideFor(self.prof.id, false)
				end
			end)

			guidePane.tiles[i] = tile
		end

		-- Правая карточка подробностей в Справочнике
		local detail = CreateFrame("Frame", nil, guidePane)
		detail:SetPoint("TOPLEFT", guidePane, "TOPLEFT", 218, 0)
		detail:SetPoint("BOTTOMRIGHT", guidePane, "BOTTOMRIGHT", 0, 0)
		detail:SetTemplate("Default")
		detail:SetBackdropColor(0.07, 0.07, 0.07, 0.78)
		guidePane.detail = detail

		detail.title = detail:CreateFontString(nil, "OVERLAY")
		detail.title:FontTemplate(nil, 15, "OUTLINE")
		detail.title:SetTextColor(1, 0.82, 0)
		detail.title:SetPoint("TOP", detail, "TOP", 0, -10)
		detail.title:SetWidth(284)

		detail.statusLabel = detail:CreateFontString(nil, "OVERLAY")
		detail.statusLabel:FontTemplate(nil, 11)
		detail.statusLabel:SetTextColor(0.75, 0.75, 0.75)
		detail.statusLabel:SetPoint("TOPLEFT", detail, "TOPLEFT", 12, -36)
		detail.statusLabel:SetText(tr("Навык", "Skill"))

		detail.score = detail:CreateFontString(nil, "OVERLAY")
		detail.score:FontTemplate(nil, 11)
		detail.score:SetTextColor(1, 0.96, 0.88)
		detail.score:SetPoint("TOPRIGHT", detail, "TOPRIGHT", -12, -36)

		detail.bar = CreateProfBar(detail, 10)
		detail.bar:SetPoint("TOPLEFT", detail, "TOPLEFT", 12, -54)
		detail.bar:SetPoint("TOPRIGHT", detail, "TOPRIGHT", -12, -54)

		-- Иконка профессии справа (кликабельная, можно перетащить на панель)
		local bigBtn = CreateFrame("Button", "ElvUI_PrimeProfGuideIcon", detail)
		bigBtn:SetSize(56, 56)
		bigBtn:SetPoint("TOPRIGHT", detail, "TOPRIGHT", -14, -74)
		bigBtn:SetTemplate("Default")
		bigBtn:RegisterForClicks("LeftButtonUp")
		bigBtn:RegisterForDrag("LeftButton")
		bigBtn.icon = bigBtn:CreateTexture(nil, "ARTWORK")
		bigBtn.icon:SetPoint("TOPLEFT", 1, -1)
		bigBtn.icon:SetPoint("BOTTOMRIGHT", -1, 1)
		bigBtn.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
		bigBtn:SetScript("OnEnter", function(self)
			if self._elvSecBtn and self.spellName and not InCombatLockdown() and self._elvSecBtn:GetFrameLevel() <= self:GetFrameLevel() then
				SyncProfSecureLevels()
			end
			self:SetBackdropBorderColor(unpack(E.media.rgbvaluecolor))
			ShowProfTooltip(self, self.prof, self.spellID)
		end)
		bigBtn:SetScript("OnLeave", function(self)
			self:SetBackdropBorderColor(unpack(E.media.bordercolor))
			if GameTooltip:IsOwned(self) then GameTooltip:Hide() end
		end)
		bigBtn:SetScript("OnDragStart", function(self)
			if not InCombatLockdown() and self.spellName then PickupSpell(self.spellName) end
		end)
		detail.bigBtn = bigBtn

		detail.matLabel = detail:CreateFontString(nil, "OVERLAY")
		detail.matLabel:FontTemplate(nil, 10.5)
		detail.matLabel:SetTextColor(1, 0.82, 0)
		detail.matLabel:SetPoint("TOPLEFT", detail, "TOPLEFT", 12, -74)
		detail.matLabel:SetText(tr("Материалы", "Materials"))

		detail.matVal = detail:CreateFontString(nil, "OVERLAY")
		detail.matVal:FontTemplate(nil, 11)
		detail.matVal:SetTextColor(0.92, 0.92, 0.92)
		detail.matVal:SetPoint("TOPLEFT", detail, "TOPLEFT", 12, -89)
		detail.matVal:SetSize(205, 26)
		detail.matVal:SetJustifyH("LEFT")
		detail.matVal:SetJustifyV("TOP")
		if detail.matVal.SetWordWrap then detail.matVal:SetWordWrap(true) end

		detail.resLabel = detail:CreateFontString(nil, "OVERLAY")
		detail.resLabel:FontTemplate(nil, 10.5)
		detail.resLabel:SetTextColor(1, 0.82, 0)
		detail.resLabel:SetPoint("TOPLEFT", detail, "TOPLEFT", 12, -118)
		detail.resLabel:SetText(tr("Результат", "Result"))

		detail.resVal = detail:CreateFontString(nil, "OVERLAY")
		detail.resVal:FontTemplate(nil, 11)
		detail.resVal:SetTextColor(0.92, 0.92, 0.92)
		detail.resVal:SetPoint("TOPLEFT", detail, "TOPLEFT", 12, -133)
		detail.resVal:SetSize(205, 26)
		detail.resVal:SetJustifyH("LEFT")
		detail.resVal:SetJustifyV("TOP")
		if detail.resVal.SetWordWrap then detail.resVal:SetWordWrap(true) end

		local div = detail:CreateTexture(nil, "ARTWORK")
		div:SetPoint("TOPLEFT", detail, "TOPLEFT", 12, -162)
		div:SetPoint("TOPRIGHT", detail, "TOPRIGHT", -12, -162)
		div:SetHeight(1)
		div:SetTexture(blankTex)
		div:SetVertexColor(0.85, 0.68, 0.22, 0.35)

		local bodyHit = CreateFrame("Frame", nil, detail)
		bodyHit:SetPoint("TOPLEFT", detail, "TOPLEFT", 12, -170)
		bodyHit:SetSize(278, 54)
		bodyHit:EnableMouse(true)
		bodyHit:SetScript("OnEnter", function(self)
			if self.fullText and self.fullText ~= "" then
				GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
				GameTooltip:SetText(self.titleText or "", 1, 0.82, 0)
				GameTooltip:AddLine(self.fullText, 0.95, 0.95, 0.95, true)
				GameTooltip:Show()
			end
		end)
		bodyHit:SetScript("OnLeave", function(self)
			if GameTooltip:IsOwned(self) then GameTooltip:Hide() end
		end)
		detail.bodyHit = bodyHit

		detail.body = bodyHit:CreateFontString(nil, "OVERLAY")
		detail.body:FontTemplate(nil, 11)
		detail.body:SetTextColor(0.90, 0.90, 0.90)
		detail.body:SetPoint("TOPLEFT", bodyHit, "TOPLEFT", 0, 0)
		detail.body:SetSize(278, 54)
		detail.body:SetJustifyH("LEFT")
		detail.body:SetJustifyV("TOP")
		if detail.body.SetWordWrap then detail.body:SetWordWrap(true) end
		if detail.body.SetSpacing then detail.body:SetSpacing(2) end

		local extraBtn = CreateFrame("Button", "ElvUI_PrimeProfGuideExtra", detail)
		extraBtn:SetSize(32, 32)
		extraBtn:SetPoint("TOPLEFT", detail, "TOPLEFT", 12, -234)
		extraBtn:SetTemplate("Default")
		extraBtn:RegisterForClicks("LeftButtonUp")
		extraBtn:RegisterForDrag("LeftButton")
		extraBtn.icon = extraBtn:CreateTexture(nil, "ARTWORK")
		extraBtn.icon:SetPoint("TOPLEFT", 1, -1)
		extraBtn.icon:SetPoint("BOTTOMRIGHT", -1, 1)
		extraBtn.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
		extraBtn:SetScript("OnEnter", function(self)
			if self._elvSecBtn and self.spellName and not InCombatLockdown() and self._elvSecBtn:GetFrameLevel() <= self:GetFrameLevel() then
				SyncProfSecureLevels()
			end
			self:SetBackdropBorderColor(unpack(E.media.rgbvaluecolor))
			ShowProfTooltip(self, self.prof, self.spellID, self.fallbackHint)
		end)
		extraBtn:SetScript("OnLeave", function(self)
			self:SetBackdropBorderColor(unpack(E.media.bordercolor))
			if GameTooltip:IsOwned(self) then GameTooltip:Hide() end
		end)
		extraBtn:SetScript("OnDragStart", function(self)
			if not InCombatLockdown() and self.spellName then PickupSpell(self.spellName) end
		end)
		detail.extraBtn = extraBtn

		local tipHit = CreateFrame("Frame", nil, detail)
		tipHit:EnableMouse(true)
		tipHit:SetScript("OnEnter", function(self)
			if self.fullText and self.fullText ~= "" then
				GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
				GameTooltip:SetText(self.titleText or "", 1, 0.82, 0)
				GameTooltip:AddLine(self.fullText, 0.95, 0.95, 0.95, true)
				GameTooltip:Show()
			end
		end)
		tipHit:SetScript("OnLeave", function(self)
			if GameTooltip:IsOwned(self) then GameTooltip:Hide() end
		end)
		detail.tipHit = tipHit

		detail.tipHead = tipHit:CreateFontString(nil, "OVERLAY")
		detail.tipHead:FontTemplate(nil, 11.5)
		detail.tipHead:SetTextColor(1, 0.82, 0)
		detail.tipHead:SetJustifyH("LEFT")

		detail.tipBody = tipHit:CreateFontString(nil, "OVERLAY")
		detail.tipBody:FontTemplate(nil, 10.5)
		detail.tipBody:SetTextColor(0.84, 0.84, 0.84)
		detail.tipBody:SetJustifyH("LEFT")
		detail.tipBody:SetJustifyV("TOP")
		if detail.tipBody.SetWordWrap then detail.tipBody:SetWordWrap(true) end
		if detail.tipBody.SetSpacing then detail.tipBody:SetSpacing(2) end

		detail.relHead = detail:CreateFontString(nil, "OVERLAY")
		detail.relHead:FontTemplate(nil, 11.5)
		detail.relHead:SetTextColor(1, 0.82, 0)
		detail.relHead:SetPoint("TOPLEFT", detail, "TOPLEFT", 12, -298)
		detail.relHead:SetJustifyH("LEFT")

		detail.links = {}
		for i = 1, 3 do
			local link = CreateFrame("Button", nil, detail)
			link:SetTemplate("Default")
			link:SetBackdropColor(0.11, 0.11, 0.11, 0.85)
			link:Hide()

			local ih = CreateFrame("Frame", nil, link)
			ih:SetSize(20, 20)
			ih:SetTemplate("Default")
			link.iconHolder = ih

			link.icon = ih:CreateTexture(nil, "ARTWORK")
			link.icon:SetPoint("TOPLEFT", 1, -1)
			link.icon:SetPoint("BOTTOMRIGHT", -1, 1)
			link.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)

			link.name = link:CreateFontString(nil, "OVERLAY")
			link.name:FontTemplate(nil, 10)
			link.name:SetTextColor(0.92, 0.92, 0.92)

			link:SetScript("OnEnter", function(self)
				if self.targetID then
					self:SetBackdropColor(0.18, 0.18, 0.18, 0.95)
					self:SetBackdropBorderColor(unpack(E.media.rgbvaluecolor))
				end
			end)
			link:SetScript("OnLeave", function(self)
				self:SetBackdropColor(0.11, 0.11, 0.11, 0.85)
				self:SetBackdropBorderColor(unpack(E.media.bordercolor))
			end)
			link:SetScript("OnClick", function(self)
				if self.targetID then
					PlaySound("igCharacterInfoTab")
					OpenGuideFor(self.targetID, true)
				end
			end)
			detail.links[i] = link
		end

		local backBtn = CreateFrame("Button", nil, detail, "UIPanelButtonTemplate")
		backBtn:SetSize(62, 22)
		backBtn:SetPoint("BOTTOMLEFT", detail, "BOTTOMLEFT", 12, 10)
		backBtn:SetText(tr("Назад", "Back"))
		S:HandleButton(backBtn)
		local bfs = backBtn:GetFontString()
		if bfs and bfs.FontTemplate then bfs:FontTemplate(nil, 10.5) end
		backBtn:SetScript("OnClick", function()
			if #state.history > 0 then
				PlaySound("igCharacterInfoTab")
				local prevID = table.remove(state.history)
				state.selectedID = prevID
				UpdateView()
			end
		end)
		backBtn:Hide()
		detail.backBtn = backBtn

		local nextBtn = CreateFrame("Button", nil, detail)
		nextBtn:SetSize(22, 22)
		nextBtn:SetPoint("BOTTOMRIGHT", detail, "BOTTOMRIGHT", -12, 10)
		S:HandleNextPrevButton(nextBtn, "right")

		detail.pageText = detail:CreateFontString(nil, "OVERLAY")
		detail.pageText:FontTemplate(nil, 11.5)
		detail.pageText:SetTextColor(0.9, 0.9, 0.9)
		detail.pageText:SetPoint("RIGHT", nextBtn, "LEFT", -10, 0)

		local prevBtn = CreateFrame("Button", nil, detail)
		prevBtn:SetSize(22, 22)
		prevBtn:SetPoint("RIGHT", detail.pageText, "LEFT", -10, 0)
		S:HandleNextPrevButton(prevBtn, "left")

		local function StepGuide(delta)
			if #state.filtered == 0 then return end
			local curIdx = 1
			for i, p in ipairs(state.filtered) do
				if p.id == state.selectedID then curIdx = i; break end
			end
			local nxt = max(1, min(#state.filtered, curIdx + delta))
			if nxt ~= curIdx then
				PlaySound("igAbiliityPageTurn")
				state.selectedID = state.filtered[nxt].id
				UpdateView()
			end
		end
		prevBtn:SetScript("OnClick", function() StepGuide(-1) end)
		nextBtn:SetScript("OnClick", function() StepGuide(1) end)
		detail.prevBtn = prevBtn
		detail.nextBtn = nextBtn

		local emptyText = root:CreateFontString(nil, "OVERLAY")
		emptyText:FontTemplate(nil, 13)
		emptyText:SetTextColor(0.65, 0.65, 0.65)
		emptyText:SetPoint("CENTER", root, "CENTER", 0, -10)
		emptyText:Hide()

		ui = {
			root = root,
			tabSkills = tabSkills,
			tabGuide = tabGuide,
			sortBtn = sortBtn,
			searchBox = searchBox,
			skillsPane = skillsPane,
			guidePane = guidePane,
			emptyText = emptyText,
		}
	end

	local function LayoutHeading(h, parent, x, y, w, titleText, countText, fontSize)
		h:ClearAllPoints()
		h:SetPoint("TOPLEFT", parent, "TOPLEFT", x, -y)
		h:SetWidth(w)
		h.title:FontTemplate(nil, fontSize or 13, "OUTLINE")
		h.title:SetText(titleText)
		h.count:SetText(countText or "")
		local tw = (h.title:GetStringWidth() or 60) + 8
		local cw = (countText and countText ~= "") and ((h.count:GetStringWidth() or 30) + 8) or 0
		h.line:ClearAllPoints()
		if w - tw - cw > 12 then
			h.line:SetPoint("LEFT", h, "LEFT", tw, 0)
			h.line:SetPoint("RIGHT", h, "RIGHT", -cw, 0)
			h.line:Show()
		else
			h.line:Hide()
		end
		h:Show()
	end

	local function PlaceDisperseControls(p, targetFrame, isGuide)
		local row = p and p.row
		if not (row and row.dspOwn) then return end
		local function place(f, x, y, w, h)
			if not f then return end
			if targetFrame and targetFrame:IsShown() then
				f:ClearAllPoints()
				f:SetPoint("TOPLEFT", targetFrame, "TOPLEFT", x, -y)
				f:SetSize(w, h)
				f:SetAlpha(1)
				f:SetFrameLevel(targetFrame:GetFrameLevel() + 5)
			else
				f:SetAlpha(0)
			end
		end
		if isGuide then
			place(row.dspHover, 12, 8, 278, 24)
			place(row.dspRankup, 70, 34, 140, 18)
		else
			place(row.dspHover, 44, 4, 118, 22)
			place(row.dspRankup, 44, 28, 92, 18)
		end
	end

	local function ShouldShowPrimeProfessions()
		if not SpellBookFrame or not SpellBookFrame:IsShown() then return false end
		if SpellBookFrame.bookType ~= BOOKTYPE_PROFESSION then return false end
		if _G.PrimeRetinueFrame and _G.PrimeRetinueFrame:IsShown() then return false end
		return true
	end

	local function DeactivatePrimeProfessions()
		if not ui then return end
		HideAllProfSecure()
		ui.root:Hide()
		if state.active then
			state.active = false
			SetNativeProfessionWidgetsHidden(false)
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
		if not ShouldShowPrimeProfessions() then
			DeactivatePrimeProfessions()
			return
		end
		if not ui then BuildUI() end
		if not InCombatLockdown() and (SpellBookFrame:GetFrameLevel() or 0) > 70 then
			SpellBookFrame:SetFrameLevel(10)
			if SpellBookFrame.backdrop then
				SpellBookFrame.backdrop:SetFrameLevel(9)
			end
		end
		HideAllProfSecure()

		ReadSkills()

		state.active = true
		SetNativeProfessionWidgetsHidden(true)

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

		-- Стилизация верхних вкладок
		for _, tab in ipairs({ ui.tabSkills, ui.tabGuide }) do
			local fs = tab:GetFontString()
			if tab.modeKey == state.mode then
				tab:SetBackdropBorderColor(1, 0.82, 0)
				if fs then fs:SetTextColor(1, 0.82, 0) end
				tab.activeBar:Show()
			else
				tab:SetBackdropBorderColor(unpack(E.media.bordercolor))
				if fs then fs:SetTextColor(0.9, 0.9, 0.9) end
				tab.activeBar:Hide()
			end
		end

		-- Кнопка сортировки
		local sfs = ui.sortBtn:GetFontString()
		if state.sortLearned then
			ui.sortBtn:SetBackdropBorderColor(1, 0.82, 0)
			if sfs then sfs:SetTextColor(1, 0.82, 0) end
		else
			ui.sortBtn:SetBackdropBorderColor(unpack(E.media.bordercolor))
			if sfs then sfs:SetTextColor(0.9, 0.9, 0.9) end
		end

		-- Фильтрация и группировка
		local primList, secList = {}, {}
		local primKnown, primTotal, secKnown, secTotal = 0, 0, 0, 0
		for _, p in ipairs(state.list) do
			if p.secondary then
				secTotal = secTotal + 1
				if p.known then secKnown = secKnown + 1 end
			else
				primTotal = primTotal + 1
				if p.known then primKnown = primKnown + 1 end
			end
			if state.query == "" or (p.searchBlob and p.searchBlob:find(state.query, 1, true)) then
				if p.secondary then
					secList[#secList + 1] = p
				else
					primList[#primList + 1] = p
				end
			end
		end

		if state.sortLearned then
			local function sortFn(a, b)
				if a.known ~= b.known then return a.known end
				return (a.name or "") < (b.name or "")
			end
			table.sort(primList, sortFn)
			table.sort(secList, sortFn)
		end

		state.filtered = {}
		for _, p in ipairs(primList) do state.filtered[#state.filtered + 1] = p end
		for _, p in ipairs(secList) do state.filtered[#state.filtered + 1] = p end

		local disperseProf = state.byID and state.byID[413000]
		if disperseProf then PlaceDisperseControls(disperseProf, nil, false) end

		if #state.filtered == 0 then
			ui.skillsPane:Hide()
			ui.guidePane:Hide()
			ui.emptyText:SetText(tr("Профессии не найдены", "No professions match your search"))
			ui.emptyText:Show()
			return
		end
		ui.emptyText:Hide()

		if state.mode == "skills" then
			ui.guidePane:Hide()
			ui.skillsPane:Show()

			local pane = ui.skillsPane
			local paneW = BOOK_W - 28
			local colGap = 8
			local rowGap = 7
			local cardW = floor((paneW - colGap * 2) / 3)
			local cardH = 68

			local cardIdx = 0
			local curY = 0

			local function placeCard(p, x, y)
				cardIdx = cardIdx + 1
				local card = pane.cards[cardIdx]
				card:ClearAllPoints()
				card:SetPoint("TOPLEFT", pane, "TOPLEFT", x, -y)
				card:SetSize(cardW, cardH)

				card.main.prof = p
				card.icon:SetTexture(p.icon)
				card.icon:SetDesaturated(not p.known)
				card.icon:SetAlpha(p.known and 1 or 0.55)

				local displayName = p.disperse and tr("Расщепление\nэссенций", "Essence\nDispersal") or p.name
				card.name:SetText(displayName)
				if p.known then
					card.name:SetTextColor(1, 0.96, 0.88)
					card.score:SetTextColor(0.86, 0.86, 0.86)
					card.iconHolder:SetBackdropBorderColor(unpack(E.media.bordercolor))
				else
					card.name:SetTextColor(0.62, 0.62, 0.62)
					card.score:SetTextColor(0.50, 0.50, 0.50)
					card.iconHolder:SetBackdropBorderColor(0.30, 0.30, 0.30)
				end
				card.score:SetText(ScoreText(p))
				UpdateProfBar(card.bar, p)

				card:Show()
				BindSecureSpell(card.main, p.cast, true, 2)

				local hasExtra = (p.second ~= nil) or (p.disperse and p.known)
				if hasExtra and p.extra then
					local exSpell = p.second or p.extra
					card.extra.prof = p
					card.extra.fallbackHint = p.other or p.extraName
					local exTex = GetSpellInfo and select(3, GetSpellInfo(exSpell))
					card.extra.icon:SetTexture(exTex or p.icon)
					card.extra.icon:SetDesaturated(not p.second)
					card.extra:Show()
					BindSecureSpell(card.extra, p.second, true, 2)
				else
					card.extra:Hide()
					BindSecureSpell(card.extra, nil, false, 2)
				end

				if p.disperse then
					PlaceDisperseControls(p, card, false)
				end
			end

			if #primList > 0 then
				LayoutHeading(pane.primHeading, pane, 0, curY, paneW, tr("Основные", "Primary"),
					state.query == "" and (primKnown.." / "..primTotal) or "", 13)
				curY = curY + 24
				for i, p in ipairs(primList) do
					local col = (i - 1) % 3
					local r = floor((i - 1) / 3)
					placeCard(p, col * (cardW + colGap), curY + r * (cardH + rowGap))
				end
				local rows = floor((#primList - 1) / 3) + 1
				curY = curY + rows * cardH + (rows - 1) * rowGap + 12
			else
				pane.primHeading:Hide()
			end

			if #secList > 0 then
				LayoutHeading(pane.secHeading, pane, 0, curY, paneW, tr("Вспомогательные", "Secondary"),
					state.query == "" and (secKnown.." / "..secTotal) or "", 13)
				curY = curY + 24
				for i, p in ipairs(secList) do
					local col = (i - 1) % 3
					local r = floor((i - 1) / 3)
					placeCard(p, col * (cardW + colGap), curY + r * (cardH + rowGap))
				end
			else
				pane.secHeading:Hide()
			end

			for i = cardIdx + 1, #pane.cards do
				pane.cards[i]:Hide()
			end
		else
			-- Режим Справочник
			ui.skillsPane:Hide()
			ui.guidePane:Show()

			local pane = ui.guidePane
			local leftW = 210
			local tileW, tileH = 66, 66
			local tileGapX, tileGapY = 6, 4

			-- Проверяем выбранную профессию
			local selectedProf, selectedIdx = nil, 1
			for i, p in ipairs(state.filtered) do
				if p.id == state.selectedID then
					selectedProf = p
					selectedIdx = i
					break
				end
			end
			if not selectedProf then
				selectedProf = state.filtered[1]
				selectedIdx = 1
				state.selectedID = selectedProf.id
			end

			local tileIdx = 0
			local curY = 0

			local function placeTile(p, x, y)
				tileIdx = tileIdx + 1
				local tile = pane.tiles[tileIdx]
				tile.prof = p
				tile:ClearAllPoints()
				tile:SetPoint("TOPLEFT", pane, "TOPLEFT", x, -y)
				tile:SetSize(tileW, tileH)

				tile.icon:SetTexture(p.icon)
				tile.icon:SetDesaturated(not p.known)
				tile.icon:SetAlpha(p.known and 1 or 0.60)
				tile.name:SetText(p.name)

				local isSel = (p.id == selectedProf.id)
				tile.isSelected = isSel
				if isSel then
					tile:SetBackdropColor(0.15, 0.14, 0.10, 0.95)
					tile:SetBackdropBorderColor(1, 0.82, 0)
					tile.iconHolder:SetBackdropBorderColor(1, 0.82, 0)
					tile.name:SetTextColor(1, 0.82, 0)
				else
					tile:SetBackdropColor(0.08, 0.08, 0.08, 0.72)
					tile:SetBackdropBorderColor(unpack(E.media.bordercolor))
					tile.iconHolder:SetBackdropBorderColor(unpack(E.media.bordercolor))
					tile.name:SetTextColor(p.known and 0.92 or 0.65, p.known and 0.92 or 0.65, p.known and 0.92 or 0.65)
				end
				tile:Show()
			end

			if #primList > 0 then
				LayoutHeading(pane.primHeading, pane, 0, curY, leftW, tr("Основные", "Primary"),
					state.query == "" and (primKnown.." / "..primTotal) or "", 11.5)
				curY = curY + 22
				for i, p in ipairs(primList) do
					local col = (i - 1) % 3
					local r = floor((i - 1) / 3)
					placeTile(p, col * (tileW + tileGapX), curY + r * (tileH + tileGapY))
				end
				local rows = floor((#primList - 1) / 3) + 1
				curY = curY + rows * tileH + (rows - 1) * tileGapY + 10
			else
				pane.primHeading:Hide()
			end

			if #secList > 0 then
				LayoutHeading(pane.secHeading, pane, 0, curY, leftW, tr("Вспомогательные", "Secondary"),
					state.query == "" and (secKnown.." / "..secTotal) or "", 11.5)
				curY = curY + 22
				for i, p in ipairs(secList) do
					local col = (i - 1) % 3
					local r = floor((i - 1) / 3)
					placeTile(p, col * (tileW + tileGapX), curY + r * (tileH + tileGapY))
				end
			else
				pane.secHeading:Hide()
			end

			for i = tileIdx + 1, #pane.tiles do
				pane.tiles[i]:Hide()
			end

			-- Заполняем правую карточку Справочника
			local d = pane.detail
			local note = selectedProf.note or {}

			d.title:SetText(selectedProf.name)
			d.score:SetText(ScoreText(selectedProf))
			if selectedProf.known then
				d.score:SetTextColor(1, 0.96, 0.88)
			else
				d.score:SetTextColor(0.55, 0.55, 0.55)
			end
			UpdateProfBar(d.bar, selectedProf)

			d.bigBtn.prof = selectedProf
			d.bigBtn.icon:SetTexture(selectedProf.icon)
			d.bigBtn.icon:SetDesaturated(not selectedProf.known)
			BindSecureSpell(d.bigBtn, selectedProf.cast, true, 2)

			d.matVal:SetText(note[1] or "—")
			d.resVal:SetText(note[2] or "—")
			local bodyText = note[3] or selectedProf.desc or ""
			d.body:SetText(bodyText)
			d.bodyHit.titleText = selectedProf.name
			d.bodyHit.fullText = bodyText

			local hasExtra = (selectedProf.extra ~= nil)
			if hasExtra then
				local exSpell = selectedProf.second or selectedProf.extra
				d.extraBtn.prof = selectedProf
				d.extraBtn.fallbackHint = selectedProf.other or selectedProf.extraName
				local exTex = GetSpellInfo and select(3, GetSpellInfo(exSpell))
				d.extraBtn.icon:SetTexture(exTex or selectedProf.icon)
				d.extraBtn.icon:SetDesaturated(not selectedProf.second)
				d.extraBtn:Show()
				BindSecureSpell(d.extraBtn, selectedProf.second, true, 2)

				d.tipHit:ClearAllPoints()
				d.tipHit:SetPoint("TOPLEFT", d, "TOPLEFT", 52, -228)
				d.tipHit:SetSize(238, 66)
				d.tipHead:ClearAllPoints()
				d.tipHead:SetPoint("TOPLEFT", d.tipHit, "TOPLEFT", 0, 0)
				d.tipHead:SetSize(238, 16)
				d.tipBody:ClearAllPoints()
				d.tipBody:SetPoint("TOPLEFT", d.tipHit, "TOPLEFT", 0, -17)
				d.tipBody:SetSize(238, 48)
			else
				d.extraBtn:Hide()
				d.tipHit:ClearAllPoints()
				d.tipHit:SetPoint("TOPLEFT", d, "TOPLEFT", 12, -228)
				d.tipHit:SetSize(278, 66)
				d.tipHead:ClearAllPoints()
				d.tipHead:SetPoint("TOPLEFT", d.tipHit, "TOPLEFT", 0, 0)
				d.tipHead:SetSize(278, 16)
				d.tipBody:ClearAllPoints()
				d.tipBody:SetPoint("TOPLEFT", d.tipHit, "TOPLEFT", 0, -17)
				d.tipBody:SetSize(278, 48)
			end
			d.tipHead:SetText(note[4] or "")
			d.tipBody:SetText(note[5] or "")
			d.tipHit.titleText = note[4] or selectedProf.name
			d.tipHit.fullText = note[5] or ""

			d.relHead:SetText(selectedProf.disperse and tr("Виды пыли", "Dust types") or tr("Связанные профессии", "Related professions"))
			local relatedIDs = note[6] or {}

			for i = 1, 3 do
				local link = d.links[i]
				if selectedProf.disperse then
					local dust = DUST_INFO[i]
					link.targetID = nil
					link:ClearAllPoints()
					link:SetPoint("TOPLEFT", d, "TOPLEFT", 12 + (i - 1) * 94, -320)
					link:SetSize(88, 62)
					link.iconHolder:ClearAllPoints()
					link.iconHolder:SetSize(24, 24)
					link.iconHolder:SetPoint("TOP", link, "TOP", 0, -5)
					link.icon:SetTexture(dust.icon)
					link.icon:SetDesaturated(false)
					link.name:ClearAllPoints()
					link.name:SetPoint("TOPLEFT", link, "TOPLEFT", 2, -32)
					link.name:SetPoint("BOTTOMRIGHT", link, "BOTTOMRIGHT", -2, 2)
					link.name:SetJustifyH("CENTER")
					link.name:SetTextColor(unpack(dust.color))
					link.name:SetText(dust.title)
					link:Show()
				else
					local linked = relatedIDs[i] and state.byID[relatedIDs[i]]
					if linked then
						link.targetID = linked.id
						local col = (i - 1) % 2
						local r = floor((i - 1) / 2)
						link:ClearAllPoints()
						link:SetPoint("TOPLEFT", d, "TOPLEFT", 12 + col * 142, -(320 + r * 34))
						link:SetSize(136, 28)
						link.iconHolder:ClearAllPoints()
						link.iconHolder:SetSize(20, 20)
						link.iconHolder:SetPoint("LEFT", link, "LEFT", 4, 0)
						link.icon:SetTexture(linked.icon)
						link.icon:SetDesaturated(false)
						link.name:ClearAllPoints()
						link.name:SetPoint("LEFT", link.iconHolder, "RIGHT", 6, 0)
						link.name:SetPoint("RIGHT", link, "RIGHT", -4, 0)
						link.name:SetJustifyH("LEFT")
						link.name:SetTextColor(0.92, 0.92, 0.92)
						link.name:SetText(linked.name)
						link:Show()
					else
						link.targetID = nil
						link:Hide()
					end
				end
			end

			d.pageText:SetText(selectedIdx.." / "..#state.filtered)
			if selectedIdx <= 1 then d.prevBtn:Disable() else d.prevBtn:Enable() end
			if selectedIdx >= #state.filtered then d.nextBtn:Disable() else d.nextBtn:Enable() end
			if #state.history > 0 then d.backBtn:Show() else d.backBtn:Hide() end

			if selectedProf.disperse then
				PlaceDisperseControls(selectedProf, d, true)
			end
		end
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
	SpellBookFrame:HookScript("OnHide", DeactivatePrimeProfessions)
	SpellBookFrame:HookScript("OnMouseDown", ScheduleProfLevelSync)
	SpellBookProfessionFrame:HookScript("OnShow", ScheduleUpdate)
	SpellBookProfessionFrame:HookScript("OnHide", DeactivatePrimeProfessions)

	if type(_G.SpellBookFrame_Update) == "function" then
		hooksecurefunc("SpellBookFrame_Update", ScheduleUpdate)
	end
	if type(_G.PrimaryProfession_Update) == "function" then
		hooksecurefunc("PrimaryProfession_Update", ScheduleUpdate)
	end
	if type(_G.PrimaryProfGrid_Update) == "function" then
		hooksecurefunc("PrimaryProfGrid_Update", ScheduleUpdate)
	end

	local function HookRetinue()
		local rf = _G.PrimeRetinueFrame
		if rf and not rf.elvPrimeProfHooked then
			rf.elvPrimeProfHooked = true
			rf:HookScript("OnShow", DeactivatePrimeProfessions)
			rf:HookScript("OnHide", ScheduleUpdate)
		end
	end
	HookRetinue()
	SpellBookFrame:HookScript("OnShow", HookRetinue)
	if _G.PrimeRetinueUI and type(_G.PrimeRetinueUI.Open) == "function" then
		hooksecurefunc(_G.PrimeRetinueUI, "Open", function()
			HookRetinue()
			DeactivatePrimeProfessions()
		end)
	end

	local ev = CreateFrame("Frame")
	ev:RegisterEvent("SKILL_LINES_CHANGED")
	ev:RegisterEvent("SPELLS_CHANGED")
	ev:RegisterEvent("PLAYER_REGEN_ENABLED")
	ev:SetScript("OnEvent", function(_, event)
		if event == "PLAYER_REGEN_ENABLED" then
			if not SpellBookFrame or not SpellBookFrame:IsShown() or not ShouldShowPrimeProfessions() then
				HideAllProfSecure()
				return
			end
			ScheduleUpdate()
			return
		end
		if SpellBookFrame and SpellBookFrame:IsShown() then
			ScheduleUpdate()
		end
	end)
end

S:AddCallback("PrimeProfessions", LoadPrimeProfessions)
