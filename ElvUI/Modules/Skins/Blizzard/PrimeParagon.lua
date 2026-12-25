local E, L, V, P, G = unpack(select(2, ...)) --Import: Engine, Locales, PrivateDB, ProfileDB, GlobalDB
local S = E:GetModule("Skins")
local PS = S and S.PrimeSkin
if not PS then return end

--Lua functions
local _G = _G
local ipairs, select, unpack = ipairs, select, unpack
local find = string.find
local math_abs = math.abs

--WoW API
local CreateFrame = CreateFrame

local SkinParagonMenuFrame

local function SkinParagonStatusBar(bar)
	if not bar or bar._elvParagonBar then return end
	bar._elvParagonBar = true
	bar:SetStatusBarTexture(E.media.normTex)
	for i = 1, bar:GetNumRegions() do
		local r = select(i, bar:GetRegions())
		if r and r:IsObjectType("Texture") then
			local layer = r:GetDrawLayer()
			if layer == "BACKGROUND" then
				r:SetTexture(E.media.blankTex)
				r:SetVertexColor(unpack(PS.COL_BAR_BG))
			elseif layer == "OVERLAY" and find(PS.TexLower(r), "white8x8", 1, true) then
				-- Keep the native 1px border textures on OVERLAY, just tint to ElvUI border color
				-- (avoids CreateBackdrop child frame accidentally rendering above the StatusBar/text)
				r:SetVertexColor(0.28, 0.28, 0.28, 0.95)
			end
		end
	end
end

local function SkinParagonAtlasButton(btn, isPrimary)
	if not btn or btn._elvPrimeToggleBtn then return end
	if btn.GetNumRegions then
		for i = 1, btn:GetNumRegions() do
			local r = select(i, btn:GetRegions())
			if r and r:IsObjectType("Texture") then
				local tl = PS.TexLower(r)
				local rw, rh = r:GetSize()
				local isSwatch = (r:GetDrawLayer() == "OVERLAY" and rw >= 8 and rw <= 18 and rh >= 8 and rh <= 18)
				if not isSwatch and (tl == "" or find(tl, PS.ATLAS_TEX_MATCH, 1, true)) then
					PS.KillTexture(r)
				end
			end
		end
	end
	PS.SkinPrimeButton(btn, isPrimary)
end

local function CropParagonIcons(obj)
	if not obj or not obj.GetNumRegions then return end
	for i = 1, obj:GetNumRegions() do
		local r = select(i, obj:GetRegions())
		if r and r:IsObjectType("Texture") then
			local tl = PS.TexLower(r)
			if find(tl, "paragon\\icons", 1, true) or find(tl, "paragon/icons", 1, true) or find(tl, "icons\\", 1, true) then
				r:SetTexCoord(0.08, 0.92, 0.08, 0.92)
			end
		end
	end
end

local function SkinParagonSettingsPanel(panel)
	if not panel or not PS.SkinsEnabled() then return end
	if not panel._elvParagonSetMain then
		panel._elvParagonSetMain = true
		PS.StripBackdropTextures(panel)
		PS.StripWhiteBorders(panel, true)
		panel:SetTemplate("Transparent")
		panel:SetBackdropColor(0.06, 0.06, 0.06, 0.97)
	end

	local visited = {}
	local function SkinTree(f, depth)
		if not f or visited[f] or depth > 8 then return end
		visited[f] = true

		if f.GetScrollChild then
			local sc = f:GetScrollChild()
			if sc then SkinTree(sc, depth + 1) end
		end

		if not f.GetNumChildren then return end
		for i = 1, f:GetNumChildren() do
			local c = select(i, f:GetChildren())
			if c and c.GetObjectType then
				local ot = c:GetObjectType()
				local w, h = c:GetSize()
				if ot == "CheckButton" then
					PS.SkinCheckBoxClean(c)
				elseif ot == "Slider" then
					if not c._elvParagonSl then
						c._elvParagonSl = true
						if w > h then
							PS.StripBackdropTextures(c)
							PS.StripWhiteBorders(c, false)
							c:SetTemplate("Default")
							c:SetBackdropColor(unpack(PS.COL_BAR_BG))
							c:Height(10)
							local p1, rel1, rp1, x1, y1 = c:GetPoint(1)
							if p1 and rel1 and rp1 and (tonumber(x1) or 0) > 0 then
								c:ClearAllPoints()
								c:Point(p1, rel1, rp1, (tonumber(x1) or 0) + 12, tonumber(y1) or 0)
								c:Width(w - 12)
							end
							local thumb = c.GetThumbTexture and c:GetThumbTexture()
							if thumb then
								thumb:SetTexture(E.media.blankTex)
								thumb:SetVertexColor(unpack(PS.COL_GOLD))
								thumb:SetSize(8, 12)
							end
						else
							PS.StripBackdropTextures(c)
							PS.StripWhiteBorders(c, false)
							c:Width(8)
							c:SetTemplate("Default")
							c:SetBackdropColor(unpack(PS.COL_BAR_BG))
							local thumb = c.GetThumbTexture and c:GetThumbTexture()
							if thumb then
								thumb:SetTexture(E.media.blankTex)
								thumb:SetVertexColor(unpack(PS.COL_GOLD))
								thumb:SetWidth(6)
							end
						end
					end
				elseif ot == "Button" then
					local isWideHeader = (h >= 16 and h <= 36 and (w == 0 or w >= 200))
					if isWideHeader and PS.HasAtlasTexture(c) then
						PS.SkinSectionHeader(c, 14, 24, 8)
					elseif isWideHeader and not c._elvPrimeSecHdr and not c._elvPrimeToggleBtn then
						if c.GetNumRegions then
							for rIdx = 1, c:GetNumRegions() do
								local r = select(rIdx, c:GetRegions())
								if r and r:IsObjectType("Texture") then
									PS.KillTexture(r)
								end
							end
						end
						PS.SkinSectionHeader(c, 14, 24, 8)
					elseif PS.HasAtlasTexture(c) then
						for rIdx = 1, c:GetNumRegions() do
							local r = select(rIdx, c:GetRegions())
							if r and r:IsObjectType("Texture") then
								local rw, rh = r:GetSize()
								if rw >= 8 and rw <= 18 and rh >= 8 and rh <= 18 and math_abs(rw - rh) <= 3 then
									r:SetDrawLayer("OVERLAY")
								end
							end
						end
						SkinParagonAtlasButton(c, false)
					elseif not c._elvParagonOptBtn and w > 24 and h >= 14 and h <= 34 then
						c._elvParagonOptBtn = true
						PS.StripBackdropTextures(c)
						PS.StripWhiteBorders(c, false)
						c:SetTemplate("Default")
						c:SetBackdropColor(unpack(PS.COL_BTN_BG))
						PS.ApplyButtonHover(c)
					end
					SkinTree(c, depth + 1)
				elseif ot == "Frame" or ot == "ScrollFrame" then
					if ot == "Frame" and h >= 16 and h <= 36 and (w == 0 or w >= 160) and PS.HasAtlasTexture(c) then
						PS.SkinSectionHeader(c, 14, 24, 8)
					end
					SkinTree(c, depth + 1)
				end
			end
		end
	end
	SkinTree(panel, 0)
end

SkinParagonMenuFrame = function(frame)
	if not frame or not PS.SkinsEnabled() then return end
	if frame._elvParagonMenu then return end
	frame._elvParagonMenu = true

	PS.StripBackdropTextures(frame)
	frame:SetTemplate("Transparent")
	PS.CreateHeaderStrip(frame, 42)

	for i = 1, frame:GetNumRegions() do
		local r = select(i, frame:GetRegions())
		if r and r:IsObjectType("Texture") and find(PS.TexLower(r), "white8x8", 1, true) and r:GetHeight() <= 2 then
			r:SetVertexColor(unpack(PS.COL_HEADER_LINE))
		end
	end

	local stepBtns = {}

	for i = 1, frame:GetNumChildren() do
		local c = select(i, frame:GetChildren())
		if c and c.GetObjectType then
			local ot = c:GetObjectType()
			local w, h = c:GetSize()
			local cname = c:GetName()

			if cname == "ParagonMenuGearButton" then
				SkinParagonAtlasButton(c, false)
				c:Size(24, 24)
				c:ClearAllPoints()
				c:Point("TOPRIGHT", frame, "TOPRIGHT", -38, -8)
				for rIdx = 1, c:GetNumRegions() do
					local r = select(rIdx, c:GetRegions())
					if r and r:IsObjectType("Texture") and find(PS.TexLower(r), "gear", 1, true) then
						r:Size(16, 16)
						r:ClearAllPoints()
						r:Point("CENTER", c, "CENTER", 0, 0)
					end
				end
				c:HookScript("OnClick", function()
					if _G.ParagonSettingsPanel then
						SkinParagonSettingsPanel(_G.ParagonSettingsPanel)
					end
				end)
			elseif cname == "ParagonSettingsPanel" then
				SkinParagonSettingsPanel(c)
				c:HookScript("OnShow", SkinParagonSettingsPanel)
			elseif ot == "StatusBar" then
				SkinParagonStatusBar(c)
			elseif ot == "Frame" then
				if h <= 22 and w >= 140 and PS.HasAtlasTexture(c) then
					PS.SkinSectionHeader(c, 14, 24, 8)
				elseif w >= 150 and h >= 40 and h <= 54 then
					PS.StripWhiteBorders(c, false)
					c:SetTemplate("Default")
					c:SetBackdropColor(unpack(PS.COL_CARD_BG))
					for j = 1, c:GetNumChildren() do
						local sub = select(j, c:GetChildren())
						if sub and sub:IsObjectType("Button") then
							SkinParagonAtlasButton(sub, false)
						end
					end
				end
			elseif ot == "Button" then
				local _, txt = PS.GetButtonLabelFS(c)
				txt = txt or ""
				if txt == "" and w >= 24 and w <= 36 and h >= 24 and h <= 36 then
					PS.SkinCloseBtn(c, frame, -8, -8)
				elseif w >= 140 and h >= 40 and h <= 54 then
					CropParagonIcons(c)
					for rIdx = 1, c:GetNumRegions() do
						local r = select(rIdx, c:GetRegions())
						if r and r:IsObjectType("Texture") and r:GetDrawLayer() == "BACKGROUND" and find(PS.TexLower(r), "white8x8", 1, true) then
							r:SetVertexColor(unpack(PS.COL_CARD_BG))
						end
					end
					for j = 1, c:GetNumChildren() do
						local sub = select(j, c:GetChildren())
						if sub and sub:IsObjectType("Button") then
							SkinParagonAtlasButton(sub, false)
						end
					end
				elseif w == 26 and h == 18 and (txt == "1" or txt == "5" or txt == "10" or txt == "50") then
					SkinParagonAtlasButton(c, false)
					stepBtns[#stepBtns + 1] = c
				else
					SkinParagonAtlasButton(c, txt == "Принять")
				end
			end
		end
	end

	if #stepBtns > 0 then
		local function SyncStepBtns(clicked)
			for _, sb in ipairs(stepBtns) do
				PS.SetPrimeToggleState(sb, sb == clicked)
			end
		end
		for _, sb in ipairs(stepBtns) do
			sb:HookScript("OnClick", function(self)
				SyncStepBtns(self)
			end)
		end
		SyncStepBtns(stepBtns[1])
	end
end

local function SkinAbsorbAndParagonTab(absorbFrame)
	if not absorbFrame or not PS.SkinsEnabled() then return end
	if absorbFrame._elvBonusTabSkinned then return end
	absorbFrame._elvBonusTabSkinned = true

	PS.SkinScrollBarSafe(_G.AbsorbScrollScrollBar)

	local tabAbsorb, tabParagon
	for i = 1, absorbFrame:GetNumChildren() do
		local c = select(i, absorbFrame:GetChildren())
		if c and c.GetObjectType then
			local ot = c:GetObjectType()
			local w, h = c:GetSize()
			if ot == "Button" then
				local _, txt = PS.GetButtonLabelFS(c)
				if txt == "Поглощение" then
					SkinParagonAtlasButton(c, false)
					PS.AddActiveBar(c)
					tabAbsorb = c
				elseif txt == "Paragon" then
					SkinParagonAtlasButton(c, false)
					PS.AddActiveBar(c)
					tabParagon = c
				elseif w >= 300 and h >= 18 and h <= 24 then
					for j = 1, c:GetNumChildren() do
						local sub = select(j, c:GetChildren())
						if sub and sub:IsObjectType("Button") and (sub:GetText() == "Надеть" or sub:GetWidth() >= 44) then
							if not sub._elvAbsorbRowBtn then
								sub._elvAbsorbRowBtn = true
								S:HandleButton(sub, true)
								sub:SetBackdropColor(unpack(PS.COL_BTN_BG))
							end
						end
					end
				end
			end
		end
	end

	local pf = _G.ParagonFrame
	if pf then
		if not pf._elvParagonTabSkinned then
			pf._elvParagonTabSkinned = true
			PS.StripBackdropTextures(pf)
			PS.StripWhiteBorders(pf, false)
			pf:SetTemplate("Default")
			pf:SetBackdropColor(unpack(PS.COL_PANEL_BG))
		end

		local subTabStats, subTabLog, statsPane, logPane

		local function SkinParagonPaneRecursive(container, depth)
			if not container or depth > 6 then return end
			local curChildren = container.GetNumChildren and container:GetNumChildren() or 0
			if depth == 0 and container._elvPaneSkinnedCount == curChildren and curChildren > 0 then
				return
			end
			if depth == 0 then
				container._elvPaneSkinnedCount = curChildren
			end

			if not container._elvDivTinted and container.GetNumRegions then
				container._elvDivTinted = true
				for rIdx = 1, container:GetNumRegions() do
					local r = select(rIdx, container:GetRegions())
					if r and r:IsObjectType("Texture") and find(PS.TexLower(r), "white8x8", 1, true) and r:GetHeight() <= 2 then
						r:SetVertexColor(unpack(PS.COL_HEADER_LINE))
					end
				end
			end
			if container.GetScrollChild then
				local sc = container:GetScrollChild()
				if sc then SkinParagonPaneRecursive(sc, depth + 1) end
			end
			if curChildren == 0 then return end
			for j = 1, curChildren do
				local sub = select(j, container:GetChildren())
				if sub and sub.GetObjectType then
					local sot = sub:GetObjectType()
					if sot == "StatusBar" then
						if not sub._elvParagonBar then
							SkinParagonStatusBar(sub)
						end
					elseif sot == "Slider" then
						if not sub._elvPrimeSB then
							PS.SkinScrollBarSafe(sub)
						end
					elseif sot == "Frame" then
						local sw, sh = sub:GetSize()
						if not sub._elvPrimeSecHdr and sh <= 22 and sw >= 180 and PS.HasAtlasTexture(sub) then
							PS.SkinSectionHeader(sub, 14, 24, 8)
						elseif not sub._elvPrimeSecHdr then
							SkinParagonPaneRecursive(sub, depth + 1)
						end
					elseif sot == "ScrollFrame" then
						SkinParagonPaneRecursive(sub, depth + 1)
					elseif sot == "Button" and not sub._elvParagonRowDone then
						sub._elvParagonRowDone = true
						local _, stxt = PS.GetButtonLabelFS(sub)
						stxt = stxt or ""
						if stxt == "Меню Paragon" or stxt == "По сумме" or stxt == "По числу" or stxt == "По времени" or stxt == "Обновить" or stxt == "Очистить журнал" or PS.HasAtlasTexture(sub) then
							SkinParagonAtlasButton(sub, stxt == "Меню Paragon")
							if stxt == "Меню Paragon" and not sub._elvMenuClickHooked then
								sub._elvMenuClickHooked = true
								sub:HookScript("OnClick", function()
									if _G.ParagonMenuFrame then
										SkinParagonMenuFrame(_G.ParagonMenuFrame)
									end
								end)
							end
						else
							CropParagonIcons(sub)
						end
					end
				end
			end
		end

		local function RefreshParagonFrame()
			if not (subTabStats and subTabLog and statsPane and logPane) then
				for i = 1, pf:GetNumChildren() do
					local c = select(i, pf:GetChildren())
					if c and c.GetObjectType then
						local ot = c:GetObjectType()
						if ot == "Button" then
							local _, txt = PS.GetButtonLabelFS(c)
							if txt == "Характеристики" then
								SkinParagonAtlasButton(c, false)
								PS.AddActiveBar(c)
								subTabStats = c
							elseif txt == "Журнал опыта" then
								SkinParagonAtlasButton(c, false)
								PS.AddActiveBar(c)
								subTabLog = c
							end
						elseif ot == "Frame" and c:GetHeight() >= 200 then
							local isStats, isLog = false, false
							for rIdx = 1, c:GetNumRegions() do
								local r = select(rIdx, c:GetRegions())
								if r and r:IsObjectType("FontString") then
									local t = r:GetText() or ""
									if find(t, "Уровень Paragon", 1, true) then isStats = true end
									if find(t, "Сортировка", 1, true) or find(t, "Журнал", 1, true) then isLog = true end
								end
							end
							if isStats then statsPane = c
							elseif isLog then logPane = c
							elseif not statsPane then statsPane = c
							elseif not logPane and c ~= statsPane then logPane = c
							end
						end
					end
				end
			end

			if statsPane then SkinParagonPaneRecursive(statsPane, 0) end
			if logPane then SkinParagonPaneRecursive(logPane, 0) end

			local statsShown = (statsPane and statsPane:IsShown()) and true or false
			local logShown = (logPane and logPane:IsShown()) and true or false
			if not statsShown and not logShown then statsShown = true end
			if subTabStats then PS.SetPrimeToggleState(subTabStats, statsShown) end
			if subTabLog then PS.SetPrimeToggleState(subTabLog, logShown) end
		end

		RefreshParagonFrame()

		if not pf._elvParagonHooks then
			pf._elvParagonHooks = true
			pf:HookScript("OnShow", RefreshParagonFrame)
			if subTabStats then
				subTabStats:HookScript("OnClick", function()
					RefreshParagonFrame()
					E:Delay(0.01, RefreshParagonFrame)
				end)
			end
			if subTabLog then
				subTabLog:HookScript("OnClick", function()
					RefreshParagonFrame()
					E:Delay(0.01, RefreshParagonFrame)
				end)
			end
		end
	end

	local function SyncTopTabs()
		local paragonShown = _G.ParagonFrame and _G.ParagonFrame:IsShown()
		if tabParagon then PS.SetPrimeToggleState(tabParagon, paragonShown) end
		if tabAbsorb then PS.SetPrimeToggleState(tabAbsorb, not paragonShown) end
	end
	if tabAbsorb then tabAbsorb:HookScript("OnClick", SyncTopTabs) end
	if tabParagon then tabParagon:HookScript("OnClick", SyncTopTabs) end
	if _G.ParagonFrame then
		_G.ParagonFrame:HookScript("OnShow", SyncTopTabs)
		_G.ParagonFrame:HookScript("OnHide", SyncTopTabs)
	end
	absorbFrame:HookScript("OnShow", SyncTopTabs)
	SyncTopTabs()
end

local function LoadSkin()
	if not PS.IsEnabled("primeParagon") then return end
	local doneBonusTab = false
	local doneParagonMenu = false

	local function TrySkin()
		if not doneBonusTab and _G.AbsorbFrame then
			SkinAbsorbAndParagonTab(_G.AbsorbFrame)
			doneBonusTab = true
		end
		if not doneParagonMenu and _G.ParagonMenuFrame then
			SkinParagonMenuFrame(_G.ParagonMenuFrame)
			doneParagonMenu = true
		end
		return doneBonusTab and doneParagonMenu
	end

	if TrySkin() then return end

	local watcher = CreateFrame("Frame")
	local function Check()
		if TrySkin() then
			watcher:UnregisterAllEvents()
			watcher:SetScript("OnUpdate", nil)
			watcher:SetScript("OnEvent", nil)
			watcher:Hide()
		end
	end
	watcher:RegisterEvent("PLAYER_ENTERING_WORLD")
	watcher:RegisterEvent("ADDON_LOADED")
	watcher:SetScript("OnEvent", Check)
	watcher:SetScript("OnUpdate", Check)
end

S:AddCallback("Prime_Paragon", LoadSkin)
