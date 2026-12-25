local E, _, V, P, G = unpack(ElvUI)
local C, L = unpack(E.Config)
local ACH = E.Libs.ACH

local gsub = gsub
local wipe = wipe
local next = next
local type = type
local pcall = pcall
local pairs = pairs
local ipairs = ipairs
local gmatch = gmatch
local tinsert = tinsert
local strfind = strfind
local strjoin = strjoin
local strlower = strlower
local strmatch = strmatch
local strsplit = strsplit

local start = 100
local depth = start + 2
local inline = depth - 1
local results, entries = {}, {}
local sep = ' |cFF888888>|r '

local blockOption = {
	filters = true,
	info = true,
	plugins = true,
	search = true,
	tagGroup = true,
	modulecontrol = true,
	profiles = true
}

local typeInvalid = {
	description = true,
	header = true
}

local typeValue = {
	multiselect = true,
	select = true,
}

local nameIndex = {
	[L["General"]] = 1,
	[L["Global"]] = 0
}

E.Options.args.search = ACH:Group(L["Search"], nil, 4)
local Search = E.Options.args.search.args

function C:Search_DisplayResults(groups, section)
	if groups.entries then
		groups.entries.section = section
	end

	local index = groups.index or start
	groups.index = nil

	for name, group in pairs(groups) do
		if name ~= 'entries' then
			local sub = ACH:Group(name, nil, nameIndex[name] or index, 'tab')
			sub.inline = index == inline
			section[name] = sub

			C:Search_DisplayResults(group, sub.args)
		end
	end

	if groups.entries then
		C:Search_DisplayButtons(groups.entries)
	end
end

function C:Search_ButtonFunc()
	if self.option then
		E.Libs.AceConfigDialog:SelectGroup('ElvUI', strsplit(',', self.option.location))
	end
end

function C:Search_DisplayButtons(buttons)
	local section = buttons.section
	buttons.section = nil

	for _, data in next, buttons do
		local button = ACH:Execute(data.clean, nil, nil, C.Search_ButtonFunc, nil, nil, 1.5)
		button.location = data.location
		section[data.name] = button
	end
end

function C:Search_AddButton(location, name)
	local group, index, clean = results, start, name
	for groupName in gmatch(name, '(.-)'..sep) do
		if index > depth then break end

		-- button name
		clean = gsub(clean, '^' .. E:EscapeString(groupName) .. sep, '')

		-- sub groups
		if not group[groupName] then group[groupName] = { index = index } end
		group = group[groupName]

		index = index + 1
	end

	-- sub buttons
	local count, entry = (entries.count or 0) + 1, { name = name, clean = clean, location = location }
	entries.count, entries[count] = count, entry

	-- linking
	if not group.entries then group.entries = {} end
	group.entries[count] = entry
end

local WHATS_NEW_TEXT = table.concat({
	"|cff1784d1• Настройки и единый стиль скинов WoW Prime|r",
	"  — В /ec → Скины добавлен раздел «WoW Prime» с общим тумблером и отдельным включением/отключением для каждого кастомного скина.",
	"  — Кастомные окна переведены на единую графитово-золотую палитру в стиле книги заклинаний и синхронный скининг без видимого «мигания» при открытии.",
	"",
	"|cff1784d1• Новые скины окон WoW Prime|r",
	"  — Центр WoW Prime (/hub): оформлено меню и добавлен кастомный логотип WoW Prime.",
	"  — Перки, Банк предметов, Кладбоша, Парагон / Бонусы: полная переработка под ElvUI, убран чёрный квадрат у уведомлений прогресса, исправлена полоска опыта Парагона, расширены нижние кнопки в перках и убрано подлагивание вкладки бонусов.",
	"  — Путеводитель по приключениям: аккуратный скин с сохранением иконок, карт и рамок качества на предметах.",
	"  — Испытание волн и Мировые боссы: заскинены обе вкладки, 3D-превью, статистика Carnage и окна подтверждения; исправлено наложение текста отката на кнопку.",
	"  — Игрок против игрока (Поля боя / Арены / Горнило): заскинено окно PrimeBG, все 6 вкладок, итоги матча и приглашение в бой; исправлено наложение таймера Озера Ледяных Оков на блок ранга арены.",
	"  — Атлас поглощения: заскинены все вкладки, колонки и фильтры; окно и колонка «Зоны» расширены, а шрифты выровнены, чтобы длинные названия не слипались со счётчиками.",
	"  — Артефактное оружие, Аксессуары спины, Ступени Титана, Сброс КД и Талориан (спутник): заскинены окна, карточки, меню телепортов/баффера и диалоги; в «Ступенях Титана» расширена панель описания, чтобы текст не выходил за границы.",
	"",
	"|cff1784d1• Теги|r",
	"  — Добавлен тег [paragon:smartlevel] — показывает уровень Paragon, а если его нет (обычные игроки, NPC, боссы), автоматически выводит обычный уровень (или ?? для боссов).",
	"  — Теги Paragon на рамке игрока ([paragon:level], [paragon:smartlevel], [paragon:color-level], [paragon:short] и др.) стали интерактивными: при наведении показывается подробная подсказка (текущий бонус, прогресс до следующего порога, рамка портрета и свободные очки), ЛКМ открывает окно Paragon, ПКМ — меню игрока.",
	"  — Заполнены и переведены недостающие описания тегов в /ec → Доступные теги (включая все теги Paragon и [name:ilvl]), добавлены поля быстрого копирования тегов Paragon в разделе тегов уровня.",
	"",
	"|cff1784d1• Локализация плагинов ElvUI|r",
	"  — ElvUI Enhanced: выполнен полный перевод плагина на русский язык (более 105 строк во всех вкладках настроек, инфо-текстах и почте), переведены выпадающие списки позиций и направлений роста, исправлены ошибки старого перевода.",
	"  — ElvUI AddOnSkins: допереведены все оставшиеся настройки, включая «Встраивание аддонов» (Embed Settings), шаблоны, полосы DBM/BigWigs, ChatBar и позиции текста.",
	"  — ElvUI Enhanced Friends List: полностью переведены все настройки списка друзей (онлайн/офлайн, цвета локаций и уровней, текстуры статусов), добавлены отсутствующие ключи и исправлены опечатки.",
	"",
	"|cff1784d1• Исправления|r",
	"  — Книга заклинаний: исправлены баги в бою (возврат старого оформления и пропадание интерфейса) — добавлена предсборка вне боя и полная защита от combat lockdown.",
	"  — Таланты: убрано просвечивание и наслоение старого окна талантов позади тройного окна.",
	"  — Гильдия: исправлены кнопки «События» и «Журнал опыта» в журнале гильдии, которые слетали после перезахода.",
}, "\n")

function C:Search_AddResults(whatsNew)
	wipe(results)
	wipe(entries)

	if whatsNew then
		local title = format("%s — ElvUI %s (%s)", L["Whats New"], E.version or "16.04", E.primeDate or "25.12.2026")
		Search.whatsNewHeader = {
			order = 1,
			type = 'header',
			name = title,
		}
		Search.whatsNewDesc = {
			order = 2,
			type = 'description',
			fontSize = 'medium',
			name = WHATS_NEW_TEXT,
		}
		if not next(C.SearchCache) then
			C.SearchCache.skins = {
				L["Skins"] .. sep .. E.NewSign .. "WoW Prime",
			}
			if E.Options.args.tagGroup then
				C.SearchCache.tagGroup = {
					(L["Available Tags"] or "Доступные теги") .. sep .. E.NewSign .. "[paragon:smartlevel] / Paragon",
				}
			end
			if E.Options.args.enhanced then
				C.SearchCache.enhanced = {
					"Enhanced" .. sep .. E.NewSign .. "Русская локализация",
				}
			end
			if E.Options.args.addOnSkins then
				C.SearchCache.addOnSkins = {
					"Скины аддонов" .. sep .. E.NewSign .. "Русская локализация",
				}
			end
			if E.Options.args.enhanceFriendsList then
				C.SearchCache.enhanceFriendsList = {
					"Список друзей" .. sep .. E.NewSign .. "Русская локализация",
				}
			end
		end
		if next(C.SearchCache) then
			Search.whatsNewLinksHeader = {
				order = 50,
				type = 'header',
				name = L["Shortcuts"],
			}
		end
	end

	for location, names in pairs(C.SearchCache) do
		if type(names) == 'table' then
			for _, name in ipairs(names) do
				C:Search_AddButton(location, name)
			end
		else
			C:Search_AddButton(location, names)
		end
	end

	C:Search_DisplayResults(results, Search)
end

function C:Search_ClearResults()
	wipe(C.SearchCache)
	wipe(Search)

	C.SearchText = ''
end

function C:Search_FindText(text, whatsNew)
	if whatsNew then
		return strfind(text, E.NewSign, nil, true)
	else
		return strfind(strlower(E:StripString(text)), C.SearchText, nil, true)
	end
end

function C:Search_GetReturn(value, ...)
	if type(value) == 'function' then
		local success, arg1 = pcall(value, ...)
		if success then
			return arg1
		end
	else
		return value
	end
end

-- если hidden задан функцией, поиск показывает опцию:
-- доступа к её info-таблице нет
function C:Search_IsHidden(info)
	if type(info.hidden) == 'boolean' then
		return info.hidden
	end
end

function C:Search_Config(tbl, loc, locName, whatsNew)
	if not whatsNew and C.SearchText == '' then return end

	for option, infoTable in pairs(tbl or E.Options.args) do
		if not blockOption[option] and (whatsNew or not (typeInvalid[infoTable.type] or C:Search_IsHidden(infoTable))) then
			local location, locationName = loc and (infoTable.type == 'group' and not infoTable.inline and strjoin(',', loc, option) or loc) or option
			local name = C:Search_GetReturn(infoTable.name, option)
			if type(name) == 'string' then -- bad apples
				locationName = locName and (strmatch(name, '%S+') and strjoin(sep, locName, name) or locName) or name
				if C:Search_FindText(name, whatsNew) then
					if not C.SearchCache[location] then
						C.SearchCache[location] = locationName
					elseif type(C.SearchCache[location]) == 'table' then
						tinsert(C.SearchCache[location], locationName)
					else
						C.SearchCache[location] = { C.SearchCache[location], locationName }
					end
				else
					local values = (typeValue[infoTable.type] and not infoTable.dialogControl) and C:Search_GetReturn(infoTable.values, option)
					if values then
						for _, subName in next, values do
							if type(subName) == 'string' and C:Search_FindText(subName, whatsNew) then
								C.SearchCache[location] = locationName
								break -- only need one
							end
						end
					end
				end
			end

			-- process objects (sometimes without a locationName)
			if type(infoTable) == 'table' and infoTable.args then
				C:Search_Config(infoTable.args, location, locationName, whatsNew)
			end
		end
	end
end
