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

local function SkinCDButton(btn, isPrimary)
	if not btn or btn._elvCDBtn then return end
	btn._elvCDBtn = true
	if btn.SetNormalTexture then btn:SetNormalTexture("") end
	if btn.SetPushedTexture then btn:SetPushedTexture("") end
	if btn.SetHighlightTexture then btn:SetHighlightTexture("") end
	if btn.SetDisabledTexture then btn:SetDisabledTexture("") end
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

local function SkinCDRows(scrollChild)
	if not scrollChild or not scrollChild.GetNumChildren then return end
	for i = 1, scrollChild:GetNumChildren() do
		local row = select(i, scrollChild:GetChildren())
		if row and row:IsObjectType("Frame") and not row._elvCDRow then
			row._elvCDRow = true
			for rIdx = 1, row:GetNumRegions() do
				local r = select(rIdx, row:GetRegions())
				if r and r:IsObjectType("Texture") and (r:GetHeight() or 99) <= 2 then
					r:SetVertexColor(0.24, 0.24, 0.24, 0.65)
				end
			end
			for cIdx = 1, row:GetNumChildren() do
				local c = select(cIdx, row:GetChildren())
				if c and c.GetObjectType then
					local ot = c:GetObjectType()
					if ot == "CheckButton" then
						PS.SkinCheckBoxClean(c)
					elseif ot == "Button" then
						SkinCDButton(c, false)
					elseif ot == "Frame" and c.GetBackdrop and c:GetBackdrop() then
						c:SetBackdropBorderColor(0.28, 0.28, 0.28, 0.90)
					end
				end
			end
		end
	end
end

local function SkinPrimeResetCDFrame(frame)
	if not frame or not PS.SkinsEnabled() then return end
	if frame._elvCDSkinned then return end
	frame._elvCDSkinned = true

	PS.StripBackdropTextures(frame)

	for i = 1, frame:GetNumRegions() do
		local r = select(i, frame:GetRegions())
		if r and r:IsObjectType("Texture") then
			local rw, rh = r:GetSize()
			local layer = r:GetDrawLayer()
			if layer == "BACKGROUND" and rh and rh >= 50 and rh <= 70 then
				-- Mute native brown header fill; CreateHeaderStrip provides graphite header
				MuteTex(r)
			elseif layer == "BORDER" and rh and rh <= 2 then
				r:SetVertexColor(unpack(PS.COL_HEADER_LINE))
			end
		elseif r and r:IsObjectType("FontString") and (r:GetText() or "") == "Сброс КД" then
			r:SetTextColor(1, 0.82, 0)
		end
	end

	frame:SetTemplate("Transparent")
	PS.CreateHeaderStrip(frame, 62)

	local scrollChild

	for i = 1, frame:GetNumChildren() do
		local c = select(i, frame:GetChildren())
		if c and c.GetObjectType then
			local ot = c:GetObjectType()
			local w, h = c:GetSize()

			if ot == "Button" then
				local _, txt = PS.GetButtonLabelFS(c)
				txt = txt or ""
				if txt == "" and w >= 24 and w <= 36 and h >= 24 and h <= 36 then
					PS.SkinCloseBtn(c, frame, -8, -8)
				else
					local isPrimary = find(txt, "Сбросить выбранные", 1, true) ~= nil
					SkinCDButton(c, isPrimary)
				end
			elseif ot == "ScrollFrame" then
				scrollChild = c.GetScrollChild and c:GetScrollChild()
				if scrollChild then
					SkinCDRows(scrollChild)
				end
			end
		end
	end

	frame:HookScript("OnShow", function()
		if scrollChild then
			SkinCDRows(scrollChild)
			E:Delay(0.05, function() SkinCDRows(scrollChild) end)
		end
	end)
end

local function LoadSkin()
	if not PS.IsEnabled("primeResetCD") then return end
	local done = false

	local function TrySkin()
		if not done and _G.PrimeResetCDFrame then
			SkinPrimeResetCDFrame(_G.PrimeResetCDFrame)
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

S:AddCallback("Prime_ResetCD", LoadSkin)
