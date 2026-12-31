local E, L, V, P, G = unpack(select(2, ...)) --Import: Engine, Locales, PrivateDB, ProfileDB, GlobalDB
local S = E:GetModule("Skins")
local PS = S and S.PrimeSkin
if not PS then return end

--Lua functions
local _G = _G
local select, unpack = select, unpack
local find = string.find

--WoW API
local CreateFrame = CreateFrame

local function MuteTex(r)
	if not r then return end
	r:SetTexture(nil)
	r:SetAlpha(0)
	r.SetTexture = E.noop
	r.SetAlpha = E.noop
end

local function SkinTalActionButton(btn, isPrimary)
	if not btn or btn._elvTalAction then return end
	btn._elvTalAction = true
	if btn.SetNormalTexture then btn:SetNormalTexture(""); btn.SetNormalTexture = E.noop end
	if btn.SetPushedTexture then btn:SetPushedTexture(""); btn.SetPushedTexture = E.noop end
	if btn.SetHighlightTexture then btn:SetHighlightTexture(""); btn.SetHighlightTexture = E.noop end
	if btn.SetDisabledTexture then btn:SetDisabledTexture(""); btn.SetDisabledTexture = E.noop end
	if btn.GetNumRegions then
		for i = 1, btn:GetNumRegions() do
			local r = select(i, btn:GetRegions())
			if r and r:IsObjectType("Texture") then
				MuteTex(r)
			end
		end
	end
	PS.SkinPrimeButton(btn, isPrimary)
end

local function SkinTalHeaderBar(bar)
	if not bar or bar._elvTalHeaderBar then return end
	bar._elvTalHeaderBar = true
	for i = 1, bar:GetNumRegions() do
		local r = select(i, bar:GetRegions())
		if r and r:IsObjectType("Texture") then
			local tl = PS.TexLower(r)
			if find(tl, PS.ATLAS_TEX_MATCH, 1, true) then
				local rw, rh = r:GetSize()
				if r:GetDrawLayer() == "ARTWORK" and (rw or 0) <= 12 and (rh or 0) <= 12 then
					r:SetVertexColor(1, 0.82, 0, 1)
				else
					MuteTex(r)
				end
			end
		elseif r and r:IsObjectType("FontString") then
			r:SetTextColor(1, 0.82, 0)
		end
	end
	bar:SetTemplate("Default")
	bar:SetBackdropColor(0.12, 0.12, 0.12, 0.88)
	bar:SetBackdropBorderColor(unpack(E.media.bordercolor))
	if not bar._elvGoldLine then
		local line = bar:CreateTexture(nil, "OVERLAY")
		line:SetTexture(E.media.blankTex)
		line:SetVertexColor(unpack(PS.COL_GOLD_LINE))
		line:SetHeight(1)
		line:SetPoint("BOTTOMLEFT", bar, "BOTTOMLEFT", 1, 1)
		line:SetPoint("BOTTOMRIGHT", bar, "BOTTOMRIGHT", -1, 1)
		bar._elvGoldLine = line
	end
end

local function SkinTalRowButton(btn)
	if not btn or btn._elvTalRow then return end
	btn._elvTalRow = true
	for i = 1, btn:GetNumRegions() do
		local r = select(i, btn:GetRegions())
		if r and r:IsObjectType("Texture") then
			local layer = r:GetDrawLayer()
			local tl = PS.TexLower(r)
			if layer == "HIGHLIGHT" and find(tl, "white8x8", 1, true) then
				r:SetVertexColor(0.85, 0.68, 0.22, 0.16)
			elseif layer == "ARTWORK" then
				if find(tl, "icons\\", 1, true) or find(tl, "icons/", 1, true) then
					r:SetTexCoord(0.08, 0.92, 0.08, 0.92)
				elseif find(tl, "white8x8", 1, true) then
					-- Buff checkbox square background
					r:SetVertexColor(0.12, 0.12, 0.12, 0.95)
				end
			end
		end
	end
	if btn.GetNumChildren then
		for i = 1, btn:GetNumChildren() do
			local ch = select(i, btn:GetChildren())
			if ch and ch:IsObjectType("Frame") and ch.GetNumRegions then
				for rIdx = 1, ch:GetNumRegions() do
					local r = select(rIdx, ch:GetRegions())
					if r and r:IsObjectType("Texture") then
						local tl = PS.TexLower(r)
						if find(tl, "icons\\", 1, true) or find(tl, "icons/", 1, true) then
							r:SetTexCoord(0.08, 0.92, 0.08, 0.92)
						end
					end
				end
			elseif ch and ch:IsObjectType("Button") and PS.HasAtlasTexture(ch) then
				local _, subTxt = PS.GetButtonLabelFS(ch)
				SkinTalActionButton(ch, subTxt == "Наложить сейчас")
			end
		end
	end
end

local function SkinTalorianFrame(frame)
	if not frame or not PS.IsEnabled("primeTalorian") then return end
	if frame._elvTalSkinned then return end
	frame._elvTalSkinned = true

	for i = 1, frame:GetNumRegions() do
		local r = select(i, frame:GetRegions())
		if r and r:IsObjectType("Texture") then
			local tl = PS.TexLower(r)
			if find(tl, "talorian_background", 1, true) or find(tl, PS.ATLAS_TEX_MATCH, 1, true) then
				MuteTex(r)
			elseif find(tl, "white8x8", 1, true) and (r:GetHeight() or 99) <= 2 then
				-- CreateHeaderStrip already draws a clean divider line
				MuteTex(r)
			end
		elseif r and r:IsObjectType("FontString") and (r:GetText() or "") == "Талориан" then
			r:SetTextColor(1, 0.82, 0)
		end
	end

	PS.StripBackdropTextures(frame)
	frame:SetTemplate("Transparent")
	PS.CreateHeaderStrip(frame, 36)

	local function SkinChildren(parent, depth)
		parent = parent or frame
		depth = depth or 0
		if depth > 4 or not parent.GetNumChildren then return end
		for i = 1, parent:GetNumChildren() do
			local c = select(i, parent:GetChildren())
			if c and c.GetObjectType then
				local ot = c:GetObjectType()
				local w, h = c:GetSize()

				if ot == "Button" then
					local nm = c:GetName() or ""
					if nm == "PrimeCompanionNameTalorianButton" then
						if not c._elvTalRename then
							c._elvTalRename = true
							c:Size(22, 22)
							c:ClearAllPoints()
							c:Point("TOPLEFT", frame, "TOPLEFT", 10, -7)
							c:SetTemplate("Default")
							c:SetBackdropColor(unpack(PS.COL_BTN_BG))
							c:SetBackdropBorderColor(0.28, 0.28, 0.28, 0.90)
							PS.ApplyButtonHover(c)
							for rIdx = 1, c:GetNumRegions() do
								local r = select(rIdx, c:GetRegions())
								if r and r:IsObjectType("Texture") then
									local tl = PS.TexLower(r)
									if find(tl, "icons\\", 1, true) then
										r:SetTexCoord(0.08, 0.92, 0.08, 0.92)
										r:ClearAllPoints()
										r:SetInside(c, 2, 2)
									elseif find(tl, "quickslot", 1, true) then
										MuteTex(r)
									end
								end
							end
						end
					elseif parent == frame and w >= 22 and w <= 36 and h >= 22 and h <= 36 then
						-- Close button (24x24 or 32x32)
						if not c._elvTalClose then
							c._elvTalClose = true
							PS.SkinCloseBtn(c, frame, -6, -6)
						end
					else
						local _, txt = PS.GetButtonLabelFS(c)
						txt = txt or ""
						local isPanelBtn = PS.HasAtlasTexture(c)
						if not isPanelBtn then
							for rIdx = 1, c:GetNumRegions() do
								local r = select(rIdx, c:GetRegions())
								if r and r:IsObjectType("Texture") and find(PS.TexLower(r), "ui-panel-button", 1, true) then
									isPanelBtn = true
									break
								end
							end
						end
						if isPanelBtn or txt == "Наложить сейчас" or txt == "Назад" or txt == "Вернуть все обычные" or txt == "Вернуть" then
							SkinTalActionButton(c, txt == "Наложить сейчас")
						else
							SkinTalRowButton(c)
						end
					end
				elseif ot == "Frame" then
					if w >= 160 and h >= 18 and h <= 32 and PS.HasAtlasTexture(c) then
						SkinTalHeaderBar(c)
					else
						SkinChildren(c, depth + 1)
					end
				elseif ot == "ScrollFrame" then
					SkinChildren(c, depth + 1)
				end
			end
		end
	end

	local lastCount = -1
	local function SyncSkin()
		SkinChildren(frame, 0)
		lastCount = frame:GetNumChildren()
	end

	SyncSkin()
	frame:HookScript("OnShow", SyncSkin)
	frame:HookScript("OnUpdate", function(self)
		local nc = self:GetNumChildren()
		if nc ~= lastCount then
			SyncSkin()
		end
	end)
end

local function LoadSkin()
	if not PS.IsEnabled("primeTalorian") then return end
	local done = false

	local function TrySkin()
		if not done and _G.TalorianFrame then
			SkinTalorianFrame(_G.TalorianFrame)
			done = true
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

S:AddCallback("Prime_Talorian", LoadSkin)
