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
	"|cff1784d1• Окно профессий — новый дизайн и компактный режим|r",
	"  — Полностью переработана раскладка окна профессий: полоска навыка на всю ширину, кнопка ссылки на профессию справа от неё и единая кнопка «Фильтр» (объединяет «Есть материалы», подклассы, ячейки и сброс).",
	"  — Добавлен переключатель Расширенный (24 строки) / Компактный (12 строк) рядом с кнопкой закрытия с сохранением выбора.",
	"  — Автоматический компактный режим в аукционе: окно профессии больше не закрывается и не вытесняет аукцион, а открывается рядом справа для удобного поиска реагентов по Shift+ЛКМ.",
	"  — Адаптирована кастомная профессия «Расщепление эссенций» (чекбокс «Звуковой сигнал», кнопки «Выбрать несколько / Распылить / Выход» и чистый фон без лишних текстур).",
	"",
	"|cff1784d1• Коллекция символов и Таланты|r",
	"  — Новое окно коллекции символов WoW Prime встроено прямо в широкое окно талантов (640×566) без скачков размера при переключении Таланты / Символы.",
	"  — Добавлена нижняя 2-колоночная панель «Большие / Малые символы» с иконками, подсказками, Shift+ЛКМ (линк в чат) и Shift+ПКМ (снятие символа); в бою колесо и панель остаются доступными.",
	"  — Восстановлен Shift+ЛКМ для отправки ссылки в чат на свои таланты, таланты питомца и таланты осматриваемого игрока; исправлено почернение вкладок при возврате из символов.",
	"",
	"|cff1784d1• Обновлённые скины и функции WoW Prime|r",
	"  — Путеводитель по приключениям: возвращены иконки в результатах поиска и портреты боссов, исправлен слой выпадающего поиска, обновлены карточки подземелий/рейдов, полоса прогресса каталога и вкладки.",
	"  — Ссылки на перки в чате: добавлены кликабельные ссылки на перки по всем каналам чата (вставка через Shift+ЛКМ и просмотр).",
	"  — Талориан, Кладбоша, Центр WoW Prime и Поиск подземелий: обновлены скины (зелёные полосы и Баффер у Талориана, активная подсветка вкладок Мифик+ и Испытаний в LFD, исправлена Lua-ошибка в LFD).",
	"",
	"|cff1784d1• Исправления|r",
	"  — Глобальный фикс лимита FrameLevel = 128 в 9 окнах (книга заклинаний, профессии, спутники, свита, гильдия, PrimeBG, руны, персонаж, осмотр): убрано затемнение и пропадание кликов, меню перенесены на слой DIALOG.",
	"  — Книга заклинаний и Профессии: исправлены клики по защищённым кнопкам, сброс статуса профессий высоких рангов и работа вкладок книги заклинаний в бою.",
	"  — Стыковка окон: окна больше не накладываются друг на друга при открытии, Примерочная автоматически стыкуется рядом с окном персонажа; убрано просвечивание слотов экипировки поверх других окон.",
	"  — ElvUI Enhanced: исправлено отображение уровней заданий в журнале квестов.",
}, "\n")

function C:Search_AddResults(whatsNew)
	wipe(results)
	wipe(entries)

	if whatsNew then
		local title = format("%s — ElvUI %s (%s)", L["Whats New"], E.version or "16.04", E.primeDate or "31.12.2026")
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
			if E.Options.args.general then
				C.SearchCache.general = {
					L["General"] .. sep .. E.NewSign .. (L["Blizzard Improvements"] or "Улучшения Blizzard"),
				}
			end
			if E.Options.args.enhanced then
				C.SearchCache.enhanced = {
					"Enhanced" .. sep .. E.NewSign .. "Уровни заданий",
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
