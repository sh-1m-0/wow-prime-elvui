local E, L, V, P, G = unpack(select(2, ...)) --Import: Engine, Locales, PrivateDB, ProfileDB, GlobalDB
local S = E:GetModule("Skins")
local PS = S and S.PrimeSkin
if not PS then return end

--Lua functions
local _G = _G
local pairs, select, type, unpack = pairs, select, type, unpack
local find = string.find

--WoW API
local CreateFrame = CreateFrame
local hooksecurefunc = hooksecurefunc

local function CropItemIconButton(btn)
	if not btn or btn._elvIconCropped then return end
	btn._elvIconCropped = true
	if btn.GetNumRegions then
		for i = 1, btn:GetNumRegions() do
			local r = select(i, btn:GetRegions())
			if r and r:IsObjectType("Texture") then
				if find(PS.TexLower(r), "icons", 1, true) or r:GetDrawLayer() == "ARTWORK" then
					r:SetTexCoord(0.08, 0.92, 0.08, 0.92)
				end
			end
		end
	end
end

local function SkinIBankScrollBar(sb)
	if not sb or sb._elvIBankSB then return end
	sb._elvIBankSB = true
	if sb.GetNumChildren then
		for i = 1, sb:GetNumChildren() do
			local c = select(i, sb:GetChildren())
			if c and c:IsObjectType("Frame") and not c:IsObjectType("Button") then
				c:Hide()
			end
		end
	end
	PS.SkinScrollBarSafe(sb)
end

local function SkinPrimeItemBankOptions(opt)
	if not opt or not PS.SkinsEnabled() then return end
	if opt._elvIBankOpt then return end
	opt._elvIBankOpt = true

	PS.StripWhiteBorders(opt, false)
	opt:SetTemplate("Transparent")
	opt:SetBackdropColor(0.06, 0.06, 0.06, 0.97)
	opt:SetBackdropBorderColor(unpack(E.media.bordercolor))

	for i = 1, opt:GetNumRegions() do
		local r = select(i, opt:GetRegions())
		if r and r:IsObjectType("FontString") then
			local txt = r:GetText() or ""
			if find(txt, "Масштаб и место", 1, true) then
				r:ClearAllPoints()
				r:Point("TOPLEFT", opt, "TOPLEFT", 18, -73)
				r:Width(194)
				r:SetJustifyH("LEFT")
			end
		end
	end

	for i = 1, opt:GetNumChildren() do
		local c = select(i, opt:GetChildren())
		if c and c.GetObjectType then
			local ot = c:GetObjectType()
			local w, h = c:GetSize()
			if ot == "CheckButton" then
				PS.SkinCheckBoxClean(c)
			elseif ot == "Slider" then
				S:HandleSliderFrame(c)
			elseif ot == "Button" then
				PS.SkinPrimeButton(c, false)
				local _, btxt = PS.GetButtonLabelFS(c)
				if btxt == "Сбросить вид окна" then
					c:Width(168)
				end
			elseif ot == "Frame" then
				if w >= 350 and h <= 28 and PS.HasAtlasTexture(c) then
					PS.SkinSectionHeader(c, 20, nil, 10)
				elseif w >= 150 and w <= 220 and h <= 28 and PS.HasAtlasTexture(c) then
					PS.StripBackdropTextures(c)
					c:SetTemplate("Default")
					c:SetBackdropColor(unpack(PS.COL_BTN_BG))
					for j = 1, c:GetNumChildren() do
						local sub = select(j, c:GetChildren())
						if sub and sub:IsObjectType("Button") then
							local p = sub:GetPoint(1)
							S:HandleNextPrevButton(sub, p == "LEFT" and "left" or "right")
							sub:Size(18, 18)
						end
					end
				end
			end
		end
	end
end

local function SkinPrimeItemBank(frame)
	if not frame or not PS.SkinsEnabled() then return end
	if frame._elvIBankMain then return end
	frame._elvIBankMain = true

	local pib = _G.PRIME_ItemBank

	PS.StripBackdropTextures(frame)
	frame:SetTemplate("Transparent")
	PS.CreateHeaderStrip(frame, 58)

	local closeBtn
	local tabBtns = {}
	local filterBtns = {}
	local optBtn

	for i = 1, frame:GetNumChildren() do
		local c = select(i, frame:GetChildren())
		if c and c.GetObjectType then
			local ot = c:GetObjectType()
			local w, h = c:GetSize()
			local cname = c:GetName()

			if ot == "Button" then
				local _, txt = PS.GetButtonLabelFS(c)
				txt = txt or ""
				if txt == "" and w <= 30 and h <= 30 then
					closeBtn = c
					PS.SkinCloseBtn(c, frame, -8, -8)
				else
					local p, _, _, x = c:GetPoint(1)
					x = tonumber(x) or 0

					if find(txt, "Тировые", 1, true) or (w == 150 and h == 28 and p == "TOPLEFT" and x >= 70 and x <= 90) then
						PS.SkinPrimeButton(c, false)
						PS.AddActiveBar(c)
						tabBtns[1] = c
					elseif find(txt, "Обычные", 1, true) or (w == 150 and h == 28 and p == "TOPLEFT" and x >= 225 and x <= 250) then
						PS.SkinPrimeButton(c, false)
						PS.AddActiveBar(c)
						tabBtns[2] = c
					elseif txt == "Все" or find(txt, "Все (", 1, true) or (w == 150 and h == 28 and p == "TOPLEFT" and x >= 380 and x <= 405) then
						PS.SkinPrimeButton(c, false)
						PS.AddActiveBar(c)
						tabBtns[3] = c
					elseif txt == "Мой класс" then
						PS.SkinPrimeButton(c, false)
						filterBtns.myClass = c
					elseif txt == "Можно поглотить" then
						PS.SkinPrimeButton(c, false)
						filterBtns.absorb = c
					elseif txt == "Улучшения" then
						PS.SkinPrimeButton(c, false)
						filterBtns.upOnly = c
					elseif txt == "Настройки" then
						PS.SkinPrimeButton(c, false)
						optBtn = c
					else
						PS.SkinPrimeButton(c, false)
						for rIdx = 1, c:GetNumRegions() do
							local r = select(rIdx, c:GetRegions())
							if r and r:IsObjectType("Texture") and find(PS.TexLower(r), "scrolldown", 1, true) then
								r:SetTexture(E.Media.Textures.ArrowUp)
								r:SetRotation(S.ArrowRotation.down)
								r:SetVertexColor(0.85, 0.85, 0.85, 1)
								r:Size(12, 12)
								r:ClearAllPoints()
								r:Point("RIGHT", c, "RIGHT", -7, 0)
								c._elvDropArrow = r
							end
						end
						if c._elvDropArrow then
							c:HookScript("OnEnter", function(self)
								if self._elvDropArrow then
									self._elvDropArrow:SetVertexColor(unpack(PS.COL_GOLD))
								end
							end)
							c:HookScript("OnLeave", function(self)
								if self._elvDropArrow then
									self._elvDropArrow:SetVertexColor(0.85, 0.85, 0.85, 1)
								end
							end)
						end
					end
				end
			elseif ot == "EditBox" then
				PS.StripWhiteBorders(c, false)
				c:SetTemplate("Default")
				c:SetBackdropColor(unpack(PS.COL_BAR_BG))
				c:HookScript("OnEditFocusGained", function(self)
					self:SetBackdropBorderColor(unpack(PS.COL_GOLD))
				end)
				c:HookScript("OnEditFocusLost", function(self)
					self:SetBackdropBorderColor(unpack(E.media.bordercolor))
				end)
			elseif ot == "Frame" then
				if cname == "PrimeItemBankOptions" then
					SkinPrimeItemBankOptions(c)
				elseif w == 46 and h == 46 then
					PS.StripWhiteBorders(c, false)
					c:SetTemplate("Default")
					c:SetBackdropBorderColor(unpack(PS.COL_GOLD_LINE))
					CropItemIconButton(c)
					c:ClearAllPoints()
					c:Point("TOPLEFT", frame, "TOPLEFT", 14, -7)
					c:Size(44, 44)
				elseif h <= 26 and w >= 250 and PS.HasAtlasTexture(c) then
					PS.SkinSectionHeader(c, 20, nil, 10)
				elseif w == 170 and h <= 10 then
					PS.StripWhiteBorders(c, false)
					c:SetTemplate("Transparent")
					c:SetBackdropColor(0.06, 0.06, 0.06, 0.97)
				elseif w >= 300 and w <= 320 and h >= 370 then
					PS.StripWhiteBorders(c, true)
					c:SetTemplate("Default")
					c:SetBackdropColor(unpack(PS.COL_PANEL_BG))
					for j = 1, c:GetNumChildren() do
						local sub = select(j, c:GetChildren())
						if sub and sub.GetObjectType then
							local sot = sub:GetObjectType()
							local sw, sh = sub:GetSize()
							if sot == "Button" then
								if sub:GetName() == "PrimeItemBankDetailIcon" then
									CropItemIconButton(sub)
								else
									local _, stxt = PS.GetButtonLabelFS(sub)
									PS.SkinPrimeButton(sub, stxt == "Надеть предмет")
								end
							elseif sot == "Frame" and sw >= 250 and sh <= 14 then
								PS.StripWhiteBorders(sub, false)
								sub:SetTemplate("Default")
								sub:SetBackdropColor(unpack(PS.COL_BAR_BG))
								for k = 1, sub:GetNumRegions() do
									local sr = select(k, sub:GetRegions())
									if sr and sr:IsObjectType("Texture") and find(PS.TexLower(sr), "ui-statusbar", 1, true) then
										sr:SetTexture(E.media.normTex)
									end
								end
							end
						end
					end
				elseif w >= 540 and h >= 360 then
					for j = 1, c:GetNumChildren() do
						local sub = select(j, c:GetChildren())
						if sub and sub:IsObjectType("Button") then
							local sw, sh = sub:GetSize()
							if sw >= 480 and sh >= 40 and sh <= 50 then
								for k = 1, sub:GetNumRegions() do
									local sr = select(k, sub:GetRegions())
									if sr and sr:IsObjectType("Texture") and sr:GetDrawLayer() == "BACKGROUND" and find(PS.TexLower(sr), "white8x8", 1, true) then
										sr:SetVertexColor(0.09, 0.09, 0.09, 0.80)
									end
								end
							end
						end
					end
				end
			end
		end
	end

	local function FixHeaderTexts()
		for i = 1, frame:GetNumRegions() do
			local r = select(i, frame:GetRegions())
			if r and r:IsObjectType("FontString") then
				local txt = r:GetText() or ""
				local p1, _, rp1 = r:GetPoint(1)
				if txt == "Банк предметов" then
					r:ClearAllPoints()
					r:Point("TOP", frame, "TOP", 0, -11)
				elseif find(txt, "Хранилище оружия", 1, true) then
					r:ClearAllPoints()
					r:Point("TOP", frame, "TOP", 0, -35)
				elseif find(txt, "Занято:", 1, true) or (p1 == "BOTTOMRIGHT" and rp1 == "TOPRIGHT") then
					r:ClearAllPoints()
					if closeBtn then
						r:Point("RIGHT", closeBtn, "LEFT", -14, 0)
					else
						r:Point("TOPRIGHT", frame, "TOPRIGHT", -44, -20)
					end
				end
			end
		end
	end
	FixHeaderTexts()

	SkinIBankScrollBar(_G.PrimeItemBankScrollScrollBar)
	SkinIBankScrollBar(_G.PrimeItemBankGridScrollBar)
	CropItemIconButton(_G.PrimeItemBankDetailIcon)
	CropItemIconButton(_G.PrimeItemBankWornIcon)
	for i = 1, 12 do
		CropItemIconButton(_G["PrimeItemBankRow" .. i])
	end
	for i = 1, 80 do
		local cell = _G["PrimeItemBankCell" .. i]
		if not cell then break end
		CropItemIconButton(cell)
	end

	local function SyncIBankStates()
		FixHeaderTexts()
		if type(pib) ~= "table" then return end
		for idx, btn in pairs(tabBtns) do
			PS.SetPrimeToggleState(btn, pib.tab == idx)
		end
		if filterBtns.myClass then PS.SetPrimeToggleState(filterBtns.myClass, pib.myClass) end
		if filterBtns.absorb then PS.SetPrimeToggleState(filterBtns.absorb, pib.absorb) end
		if filterBtns.upOnly then PS.SetPrimeToggleState(filterBtns.upOnly, pib.upOnly) end
		if optBtn and _G.PrimeItemBankOptions then
			PS.SetPrimeToggleState(optBtn, _G.PrimeItemBankOptions:IsShown())
		end
	end

	if type(pib) == "table" then
		if type(pib.TabState) == "function" then hooksecurefunc(pib, "TabState", SyncIBankStates) end
		if type(pib.Refresh) == "function" then hooksecurefunc(pib, "Refresh", SyncIBankStates) end
		if type(pib.ToggleOptions) == "function" then
			hooksecurefunc(pib, "ToggleOptions", function()
				if _G.PrimeItemBankOptions then SkinPrimeItemBankOptions(_G.PrimeItemBankOptions) end
				SyncIBankStates()
			end)
		end
		if type(pib.CreateOptions) == "function" then
			hooksecurefunc(pib, "CreateOptions", function()
				if _G.PrimeItemBankOptions then SkinPrimeItemBankOptions(_G.PrimeItemBankOptions) end
			end)
		end
	end

	frame:HookScript("OnShow", function()
		if _G.PrimeItemBankOptions then SkinPrimeItemBankOptions(_G.PrimeItemBankOptions) end
		SyncIBankStates()
	end)
	SyncIBankStates()
end

local function LoadSkin()
	if not PS.IsEnabled("primeItemBank") then return end
	local doneIBank = false
	local hookedCreate = false

	local function TrySkin()
		if not doneIBank then
			if _G.PrimeItemBankFrame then
				SkinPrimeItemBank(_G.PrimeItemBankFrame)
				doneIBank = true
			elseif not hookedCreate and type(_G.PRIME_ItemBank) == "table" and type(_G.PRIME_ItemBank.Create) == "function" then
				hookedCreate = true
				hooksecurefunc(_G.PRIME_ItemBank, "Create", function()
					if _G.PrimeItemBankFrame then
						SkinPrimeItemBank(_G.PrimeItemBankFrame)
						doneIBank = true
					end
				end)
			end
		end
		if _G.PrimeItemBankOptions and not _G.PrimeItemBankOptions._elvIBankOpt then
			SkinPrimeItemBankOptions(_G.PrimeItemBankOptions)
		end
		return doneIBank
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

S:AddCallback("Prime_ItemBank", LoadSkin)
