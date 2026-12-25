local E, L, V, P, G = unpack(select(2, ...)) --Import: Engine, Locales, PrivateDB, ProfileDB, GlobalDB
local S = E:GetModule("Skins")
local PS = S and S.PrimeSkin
if not PS then return end

--Lua functions
local _G = _G
local ipairs, select, type, unpack = ipairs, select, type, unpack
local find = string.find
local hooksecurefunc = hooksecurefunc

--WoW API
local CreateFrame = CreateFrame

local function SkinWaveAtlasButton(btn, isPrimary)
	if not btn or btn._elvPrimeToggleBtn then return end
	if btn.GetNumRegions then
		for i = 1, btn:GetNumRegions() do
			local r = select(i, btn:GetRegions())
			if r and r:IsObjectType("Texture") then
				local tl = PS.TexLower(r)
				if tl == "" or find(tl, PS.ATLAS_TEX_MATCH, 1, true) then
					PS.KillTexture(r)
				end
			end
		end
	end
	PS.SkinPrimeButton(btn, isPrimary)
end

local function SkinWaveStatusBar(bar)
	if not bar or bar._elvWaveBar then return end
	bar._elvWaveBar = true
	bar:SetStatusBarTexture(E.media.normTex)
	for i = 1, bar:GetNumRegions() do
		local r = select(i, bar:GetRegions())
		if r and r:IsObjectType("Texture") then
			local layer = r:GetDrawLayer()
			if layer == "BACKGROUND" then
				r:SetTexture(E.media.blankTex)
				r:SetVertexColor(unpack(PS.COL_BAR_BG))
			elseif layer == "OVERLAY" and find(PS.TexLower(r), "white8x8", 1, true) then
				r:SetVertexColor(0.28, 0.28, 0.28, 0.95)
			end
		end
	end
end

local function CropIconsInFrame(f)
	if not f or not f.GetNumRegions then return end
	for i = 1, f:GetNumRegions() do
		local r = select(i, f:GetRegions())
		if r and r:IsObjectType("Texture") then
			local tl = PS.TexLower(r)
			if find(tl, "icons\\", 1, true) or find(tl, "icons/", 1, true) then
				r:SetTexCoord(0.08, 0.92, 0.08, 0.92)
			end
		end
	end
end

local function SkinSlotFrame(slot)
	if not slot or slot._elvWaveSlot then return end
	slot._elvWaveSlot = true
	CropIconsInFrame(slot)
	for i = 1, slot:GetNumRegions() do
		local r = select(i, slot:GetRegions())
		if r and r:IsObjectType("Texture") and find(PS.TexLower(r), "white8x8", 1, true) then
			if r:GetDrawLayer() == "BACKGROUND" then
				r:SetVertexColor(0.05, 0.05, 0.05, 0.90)
			elseif r:GetDrawLayer() == "OVERLAY" then
				r:SetVertexColor(0.28, 0.28, 0.28, 0.90)
			end
		end
	end
end

local function SkinCustomListScrollBar(listFrame)
	if not listFrame or listFrame._elvWaveScroll then return end
	listFrame._elvWaveScroll = true

	-- Tint background track (6px wide WHITE8X8)
	for i = 1, listFrame:GetNumRegions() do
		local r = select(i, listFrame:GetRegions())
		if r and r:IsObjectType("Texture") and r:GetDrawLayer() == "BACKGROUND" and find(PS.TexLower(r), "white8x8", 1, true) then
			local rw = r:GetWidth() or 0
			if rw >= 3 and rw <= 10 then
				r:SetVertexColor(0.03, 0.03, 0.03, 0.90)
			end
		end
	end

	-- Style custom arrow buttons and thumb button
	for i = 1, listFrame:GetNumChildren() do
		local c = select(i, listFrame:GetChildren())
		if c and c:IsObjectType("Button") then
			local cw, ch = c:GetSize()
			if cw <= 14 and ch <= 14 then
				local isUp, isDown = false, false
				for rIdx = 1, c:GetNumRegions() do
					local r = select(rIdx, c:GetRegions())
					if r and r:IsObjectType("Texture") then
						local tl = PS.TexLower(r)
						if find(tl, "arrow-up", 1, true) then isUp = true end
						if find(tl, "arrow-down", 1, true) then isDown = true end
						PS.KillTexture(r)
					end
				end
				if isUp or isDown then
					local arrow = c:CreateTexture(nil, "ARTWORK")
					arrow:SetTexture(E.Media.Textures.ArrowUp)
					arrow:SetRotation(isUp and S.ArrowRotation.up or S.ArrowRotation.down)
					arrow:Size(10, 10)
					arrow:Point("CENTER", c, "CENTER", 0, 0)
					arrow:SetVertexColor(0.85, 0.68, 0.22, 0.90)
					c:HookScript("OnEnter", function() arrow:SetVertexColor(1, 0.85, 0.25, 1) end)
					c:HookScript("OnLeave", function() arrow:SetVertexColor(0.85, 0.68, 0.22, 0.90) end)
				end
			elseif cw <= 14 and ch > 14 then
				for rIdx = 1, c:GetNumRegions() do
					local r = select(rIdx, c:GetRegions())
					if r and r:IsObjectType("Texture") and find(PS.TexLower(r), "white8x8", 1, true) then
						r:SetVertexColor(0.85, 0.68, 0.22, 0.85)
					end
				end
			end
		end
	end
end

local function SkinBackButton(btn, parent)
	if not btn or btn._elvWaveBack then return end
	btn._elvWaveBack = true
	for i = 1, btn:GetNumRegions() do
		local r = select(i, btn:GetRegions())
		if r and r:IsObjectType("Texture") then
			PS.KillTexture(r)
		end
	end
	btn:Size(24, 24)
	btn:ClearAllPoints()
	btn:Point("TOPLEFT", parent, "TOPLEFT", 10, -10)
	btn:SetTemplate("Default")
	btn:SetBackdropColor(unpack(PS.COL_BTN_BG))
	PS.ApplyButtonHover(btn)

	local arrow = btn:CreateTexture(nil, "OVERLAY")
	arrow:SetTexture(E.Media.Textures.ArrowUp)
	arrow:SetRotation(S.ArrowRotation.left)
	arrow:Size(12, 12)
	arrow:Point("CENTER", btn, "CENTER", -1, 0)
	arrow:SetVertexColor(0.95, 0.82, 0.35, 1)
end

local function SkinWavesTab(tab)
	if not tab or tab._elvWaveTab1 then return end
	tab._elvWaveTab1 = true

	for i = 1, tab:GetNumChildren() do
		local c = select(i, tab:GetChildren())
		if c and c.GetObjectType then
			local ot = c:GetObjectType()
			local w, h = c:GetSize()

			if ot == "Button" and PS.HasAtlasTexture(c) then
				local _, txt = PS.GetButtonLabelFS(c)
				SkinWaveAtlasButton(c, txt == "Начать испытание")
			elseif ot == "Frame" then
				if w >= 280 and w <= 310 and h >= 56 and h <= 76 then
					-- Card: Лучшая волна недели
					PS.StripWhiteBorders(c, false)
					c:SetTemplate("Default")
					c:SetBackdropColor(unpack(PS.COL_CARD_BG))
					c:SetBackdropBorderColor(0.28, 0.28, 0.28, 0.90)
					for j = 1, c:GetNumChildren() do
						SkinSlotFrame(select(j, c:GetChildren()))
					end
				elseif w >= 280 and w <= 310 and h >= 80 and h <= 104 then
					-- Card: Следующая награда
					PS.StripWhiteBorders(c, false)
					c:SetTemplate("Default")
					c:SetBackdropColor(unpack(PS.COL_CARD_BG))
					c:SetBackdropBorderColor(0.85, 0.68, 0.22, 0.55)
					for j = 1, c:GetNumChildren() do
						local sub = select(j, c:GetChildren())
						if sub then
							if sub:IsObjectType("StatusBar") then
								SkinWaveStatusBar(sub)
							elseif sub:IsObjectType("Frame") then
								SkinSlotFrame(sub)
							end
						end
					end
				elseif w >= 260 and h >= 180 then
					-- List: Награды недели
					SkinCustomListScrollBar(c)
					for j = 1, c:GetNumChildren() do
						local row = select(j, c:GetChildren())
						if row and row:IsObjectType("Frame") and (row:GetWidth() or 0) >= 240 then
							for k = 1, row:GetNumChildren() do
								local slot = select(k, row:GetChildren())
								if slot and slot:IsObjectType("Frame") then
									SkinSlotFrame(slot)
								end
							end
						end
					end
				end
			end
		end
	end
end

local function SkinBossesTab(tab)
	if not tab or tab._elvWaveTab2 then return end
	tab._elvWaveTab2 = true

	local subTabs = {}

	for i = 1, tab:GetNumChildren() do
		local c = select(i, tab:GetChildren())
		if c and c.GetObjectType then
			local ot = c:GetObjectType()
			local w, h = c:GetSize()

			if ot == "Button" and PS.HasAtlasTexture(c) then
				local _, txt = PS.GetButtonLabelFS(c)
				if w >= 75 and w <= 110 and h >= 20 and h <= 30 then
					-- Sub-tabs: Выбор / Очередь / Carnage
					SkinWaveAtlasButton(c, false)
					PS.AddActiveBar(c)
					subTabs[#subTabs + 1] = c
				else
					-- Action button: Вызвать / Откат / Carnage через ...
					SkinWaveAtlasButton(c, true)
					if w >= 250 and h >= 28 then
						c:SetHeight(28)
						c:ClearAllPoints()
						c:Point("BOTTOMLEFT", tab, "BOTTOMLEFT", 336, 14)
					end
				end
			elseif ot == "Frame" then
				if w >= 260 and w <= 310 and h >= 95 and h <= 130 and PS.HasAtlasTexture(c) then
					-- Card: Статистика Carnage
					PS.StripBackdropTextures(c)
					c:SetTemplate("Default")
					c:SetBackdropColor(unpack(PS.COL_PANEL_BG))
					c:SetBackdropBorderColor(0.28, 0.28, 0.28, 0.90)
					for j = 1, c:GetNumChildren() do
						local sub = select(j, c:GetChildren())
						if sub and sub:IsObjectType("Frame") and PS.HasAtlasTexture(sub) then
							PS.StripBackdropTextures(sub)
							sub:SetTemplate("Default")
							sub:SetBackdropColor(unpack(PS.COL_CARD_BG))
							sub:SetBackdropBorderColor(0.28, 0.28, 0.28, 0.85)
						end
					end
				elseif w >= 260 and h >= 250 and h <= 320 then
					-- Boss list container
					SkinCustomListScrollBar(c)
				elseif w >= 260 and h >= 330 then
					-- Boss detail pane (3D model, abilities, reward, cooldown hint)
					local function FixBossHintPos()
						for rIdx = 1, c:GetNumRegions() do
							local r = select(rIdx, c:GetRegions())
							if r and r:IsObjectType("FontString") then
								local txt = r:GetText() or ""
								local rw, rh = r:GetSize()
								if find(txt, "Вызов только", 1, true) or find(txt, "Откат", 1, true) or (rw >= 200 and rh >= 24) then
									if not r._elvHintLocked then
										r._elvHintLocked = true
										hooksecurefunc(r, "SetPoint", function(self)
											if self._elvPlacing then return end
											self._elvPlacing = true
											self:ClearAllPoints()
											self:SetPoint("BOTTOMLEFT", tab, "BOTTOMLEFT", 338, 50)
											self._elvPlacing = nil
										end)
									end
									r._elvPlacing = true
									r:ClearAllPoints()
									r:SetPoint("BOTTOMLEFT", tab, "BOTTOMLEFT", 338, 50)
									r._elvPlacing = nil
								end
							end
						end
					end
					FixBossHintPos()
					c:HookScript("OnShow", FixBossHintPos)
					for j = 1, c:GetNumChildren() do
						local sub = select(j, c:GetChildren())
						if sub and sub:IsObjectType("Frame") then
							local sw, sh = sub:GetSize()
							if sw >= 250 and sh >= 150 then
								-- 3D model container
								for rIdx = 1, sub:GetNumRegions() do
									local r = select(rIdx, sub:GetRegions())
									if r and r:IsObjectType("Texture") and r:GetDrawLayer() == "OVERLAY" and find(PS.TexLower(r), "white8x8", 1, true) then
										r:SetVertexColor(0.28, 0.28, 0.28, 0.90)
									end
								end
							elseif sw <= 40 and sh <= 40 then
								-- Reward slot
								SkinSlotFrame(sub)
							elseif sw >= 100 and sh >= 20 and sh <= 32 then
								-- Ability row
								for k = 1, sub:GetNumChildren() do
									SkinSlotFrame(select(k, sub:GetChildren()))
								end
							end
						end
					end
				elseif w >= 28 and w <= 42 and h >= 28 and h <= 42 then
					-- Carnage reward slots
					SkinSlotFrame(c)
				end
			end
		end
	end

	if #subTabs > 0 then
		local function SyncSubTabs(activeBtn)
			for _, sb in ipairs(subTabs) do
				PS.SetPrimeToggleState(sb, sb == activeBtn)
			end
		end
		for _, sb in ipairs(subTabs) do
			sb:HookScript("OnClick", function(self)
				SyncSubTabs(self)
			end)
		end
		SyncSubTabs(subTabs[1])
	end
end

local function SkinWaveTrialFrame(frame)
	if not frame or not PS.SkinsEnabled() then return end
	if frame._elvWaveTrialSkinned then return end
	frame._elvWaveTrialSkinned = true

	PS.StripBackdropTextures(frame)
	frame:SetTemplate("Transparent")
	PS.CreateHeaderStrip(frame, 44)

	-- Hide native 1px header line since CreateHeaderStrip draws a clean full-width divider
	for i = 1, frame:GetNumRegions() do
		local r = select(i, frame:GetRegions())
		if r and r:IsObjectType("Texture") and find(PS.TexLower(r), "white8x8", 1, true) and (r:GetHeight() or 0) <= 2 then
			PS.KillTexture(r)
		end
	end

	local tabWavesBtn, tabBossesBtn, tabWavesPane, tabBossesPane

	for i = 1, frame:GetNumChildren() do
		local c = select(i, frame:GetChildren())
		if c and c.GetObjectType then
			local ot = c:GetObjectType()
			local w, h = c:GetSize()

			if ot == "Button" then
				local _, txt = PS.GetButtonLabelFS(c)
				txt = txt or ""
				if txt == "" and w >= 24 and w <= 36 and h >= 24 and h <= 36 then
					-- Distinguish Close button (AtlasTexture) vs Back button (PrevPage-Up)
					local isBack = false
					for rIdx = 1, c:GetNumRegions() do
						local r = select(rIdx, c:GetRegions())
						if r and r:IsObjectType("Texture") and find(PS.TexLower(r), "prevpage", 1, true) then
							isBack = true
							break
						end
					end
					if isBack then
						SkinBackButton(c, frame)
					else
						PS.SkinCloseBtn(c, frame, -8, -8)
					end
				elseif txt == "Испытание волн" then
					SkinWaveAtlasButton(c, false)
					PS.AddActiveBar(c)
					tabWavesBtn = c
				elseif txt == "Мировые боссы" then
					SkinWaveAtlasButton(c, false)
					PS.AddActiveBar(c)
					tabBossesBtn = c
				end
			elseif ot == "Frame" and w >= 600 and h >= 440 then
				-- Identify Waves pane vs Bosses pane by FontString text
				local isWaves, isBosses = false, false
				for rIdx = 1, c:GetNumRegions() do
					local r = select(rIdx, c:GetRegions())
					if r and r:IsObjectType("FontString") then
						local t = r:GetText() or ""
						if find(t, "Прогресс недели", 1, true) then isWaves = true end
						if find(t, "Мировые боссы", 1, true) then isBosses = true end
					end
				end
				if isWaves then
					tabWavesPane = c
					SkinWavesTab(c)
				elseif isBosses then
					tabBossesPane = c
					SkinBossesTab(c)
				end
			end
		end
	end

	local function SyncMainTabs()
		local bossesShown = tabBossesPane and tabBossesPane:IsShown()
		if tabWavesBtn then PS.SetPrimeToggleState(tabWavesBtn, not bossesShown) end
		if tabBossesBtn then PS.SetPrimeToggleState(tabBossesBtn, bossesShown) end
	end

	if tabWavesBtn then tabWavesBtn:HookScript("OnClick", SyncMainTabs) end
	if tabBossesBtn then tabBossesBtn:HookScript("OnClick", SyncMainTabs) end
	if tabWavesPane then tabWavesPane:HookScript("OnShow", SyncMainTabs) end
	if tabBossesPane then tabBossesPane:HookScript("OnShow", SyncMainTabs) end
	frame:HookScript("OnShow", SyncMainTabs)
	SyncMainTabs()

	-- Skin WaveTrial confirmation popups ("Мировой босс", "Начать испытание", AskStop/AskLeave, etc.)
	local function SkinWaveConfirmDialog(dlg)
		if not dlg or dlg._elvWaveDlg or dlg == frame then return end
		local w, h = dlg:GetSize()
		if not (w >= 280 and w <= 560 and h >= 140 and h <= 360) then return end
		if not PS.HasAtlasTexture(dlg) then return end

		-- Verify it's a confirmation dialog (has AtlasTexture buttons inside)
		local hasActionBtn = false
		for i = 1, dlg:GetNumChildren() do
			local c = select(i, dlg:GetChildren())
			if c and c:IsObjectType("Button") and PS.HasAtlasTexture(c) then
				hasActionBtn = true
				break
			end
		end
		if not hasActionBtn then return end

		dlg._elvWaveDlg = true
		PS.StripBackdropTextures(dlg)
		dlg:SetTemplate("Transparent")
		dlg:SetBackdropColor(0.06, 0.06, 0.06, 0.96)
		PS.CreateHeaderStrip(dlg, 36)

		for i = 1, dlg:GetNumChildren() do
			local c = select(i, dlg:GetChildren())
			if c and c:IsObjectType("Button") then
				local cw, ch = c:GetSize()
				local _, txt = PS.GetButtonLabelFS(c)
				txt = txt or ""
				if txt == "" and cw >= 20 and cw <= 36 and ch >= 20 and ch <= 36 then
					PS.SkinCloseBtn(c, dlg, -8, -6)
				elseif PS.HasAtlasTexture(c) then
					local isCancel = (txt == "Отмена" or txt == "Нет" or txt == "Закрыть")
					SkinWaveAtlasButton(c, not isCancel)
				end
			end
		end
	end

	local function ScanWaveDialogs()
		for _, host in ipairs({ UIParent, frame }) do
			if host and host.GetNumChildren then
				for i = 1, host:GetNumChildren() do
					local c = select(i, host:GetChildren())
					if c and c:IsObjectType("Frame") and not c._elvWaveDlg then
						SkinWaveConfirmDialog(c)
					end
				end
			end
		end
	end

	frame._elvScanDialogs = ScanWaveDialogs
	ScanWaveDialogs()
	frame:HookScript("OnShow", ScanWaveDialogs)

	local lastUIParentCount = -1
	local lastFrameCount = -1
	frame:HookScript("OnUpdate", function(self)
		local uc = UIParent:GetNumChildren()
		local fc = self:GetNumChildren()
		if uc ~= lastUIParentCount or fc ~= lastFrameCount then
			lastUIParentCount = uc
			lastFrameCount = fc
			ScanWaveDialogs()
		end
	end)
end

local function LoadSkin()
	if not PS.IsEnabled("primeWaveTrial") then return end
	local done = false
	local hooked = false

	local function TrySkin()
		if not done and _G.WaveTrialFrame then
			SkinWaveTrialFrame(_G.WaveTrialFrame)
			done = true
		end
		if not hooked and type(_G.WaveTrial) == "table" then
			hooked = true
			for _, fn in ipairs({ "Open", "Toggle", "AskStop", "AskLeave", "RequestSummon", "RequestStart" }) do
				if type(_G.WaveTrial[fn]) == "function" then
					hooksecurefunc(_G.WaveTrial, fn, function()
						if _G.WaveTrialFrame then
							SkinWaveTrialFrame(_G.WaveTrialFrame)
							done = true
							if _G.WaveTrialFrame._elvScanDialogs then
								_G.WaveTrialFrame._elvScanDialogs()
							end
						end
					end)
				end
			end
		end
		return done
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

S:AddCallback("Prime_WaveTrial", LoadSkin)
