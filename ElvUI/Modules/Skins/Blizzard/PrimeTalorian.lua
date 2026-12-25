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
end

local function SkinTalorianFrame(frame)
	if not frame or not PS.IsEnabled("primeTalorian") then return end
	if frame._elvTalSkinned then return end
	frame._elvTalSkinned = true

	for i = 1, frame:GetNumRegions() do
		local r = select(i, frame:GetRegions())
		if r and r:IsObjectType("Texture") then
			local tl = PS.TexLower(r)
			if find(tl, "talorian_background", 1, true) then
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

	local function SkinChildren()
		for i = 1, frame:GetNumChildren() do
			local c = select(i, frame:GetChildren())
			if c and c:IsObjectType("Button") then
				local nm = c:GetName() or ""
				local w, h = c:GetSize()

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
				elseif w >= 24 and w <= 36 and h >= 24 and h <= 36 then
					-- Close button (32x32)
					if not c._elvTalClose then
						c._elvTalClose = true
						PS.SkinCloseBtn(c, frame, -6, -6)
					end
				else
					local _, txt = PS.GetButtonLabelFS(c)
					txt = txt or ""
					local isPanelBtn = false
					for rIdx = 1, c:GetNumRegions() do
						local r = select(rIdx, c:GetRegions())
						if r and r:IsObjectType("Texture") and find(PS.TexLower(r), "ui-panel-button", 1, true) then
							isPanelBtn = true
							break
						end
					end
					if isPanelBtn or txt == "Наложить сейчас" or txt == "Назад" then
						SkinTalActionButton(c, txt == "Наложить сейчас")
					else
						SkinTalRowButton(c)
					end
				end
			end
		end
	end

	SkinChildren()
	frame:HookScript("OnShow", SkinChildren)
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
