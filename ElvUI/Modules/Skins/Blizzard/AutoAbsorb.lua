local E, L, V, P, G = unpack(select(2, ...)) --Import: Engine, Locales, PrivateDB, ProfileDB, GlobalDB
local S = E:GetModule("Skins")

--Lua functions
local _G = _G
local ipairs = ipairs
--WoW API
local CreateFrame = CreateFrame

local TARGET_FRAME_WIDTH = 420
local TARGET_BUTTON_WIDTH = 372
local MAX_TEXT_WIDTH = 370

local function FixRegionsAndButtons(frame)
	if not frame then return end

	for _, region in ipairs({frame:GetRegions()}) do
		if region and region.IsObjectType and region:IsObjectType("FontString") then
			if region:GetStringWidth() > MAX_TEXT_WIDTH then
				region:SetWidth(MAX_TEXT_WIDTH)
				region:SetJustifyH("LEFT")
			end
		end
	end

	for _, child in ipairs({frame:GetChildren()}) do
		if child then
			if child.GetObjectType and child:GetObjectType() == "Button" and child:GetWidth() >= 250 then
				child:SetWidth(TARGET_BUTTON_WIDTH)
			end
			FixRegionsAndButtons(child)
		end
	end
end

local function ApplyFix(frame)
	if not frame then return end

	frame:SetWidth(TARGET_FRAME_WIDTH)
	FixRegionsAndButtons(frame)

	if not frame.__elvuiAbsorbHooked then
		frame:HookScript("OnShow", function(self)
			self:SetWidth(TARGET_FRAME_WIDTH)
			FixRegionsAndButtons(self)
		end)
		frame.__elvuiAbsorbHooked = true
	end
end

local function LoadSkin()
	local frame = _G.CustomAutoAbsorbCfg
	if frame then
		ApplyFix(frame)
		return
	end

	-- Если сервер или UI ещё не создали CustomAutoAbsorbCfg, он подтянется сам при первом открытии
	local watcher = CreateFrame("Frame")
	local elapsed = 0

	local function TryHook()
		local target = _G.CustomAutoAbsorbCfg
		if target then
			ApplyFix(target)
			watcher:UnregisterAllEvents()
			watcher:SetScript("OnUpdate", nil)
			watcher:SetScript("OnEvent", nil)
			watcher:Hide()
			return true
		end
		return false
	end

	watcher:RegisterEvent("PLAYER_ENTERING_WORLD")
	watcher:RegisterEvent("ADDON_LOADED")
	watcher:SetScript("OnEvent", TryHook)
	watcher:SetScript("OnUpdate", function(_, dt)
		elapsed = elapsed + dt
		if elapsed >= 0.5 then
			elapsed = 0
			TryHook()
		end
	end)
end

S:AddCallback("Prime_AutoAbsorb", LoadSkin)