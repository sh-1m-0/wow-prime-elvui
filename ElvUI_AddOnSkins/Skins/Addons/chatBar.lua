local E, L, V, P, G = unpack(ElvUI)
local S = E:GetModule("Skins")
local AS = E:GetModule("AddOnSkins")
local TT = E:GetModule("Tooltip")

if not AS:IsAddonLODorEnabled("ChatBar") then return end

local _G = _G
local abs = math.abs

S:AddCallbackForAddon("ChatBar", "ChatBar", function()
	if not E.private.addOnSkins.ChatBar then return end

	local function GetChatBarSettings()
		local db = E.db and E.db.addOnSkins
		local size = (db and type(db.chatBarSize) == "number") and db.chatBarSize or 16
		local spacing = (db and type(db.chatBarSpacing) == "number") and db.chatBarSpacing or 1
		local textPoint = (db and type(db.chatBarTextPoint) == "string") and db.chatBarTextPoint or "CENTER"
		local textX = (db and type(db.chatBarTextXOffset) == "number") and db.chatBarTextXOffset or -1
		local textY = (db and type(db.chatBarTextYOffset) == "number") and db.chatBarTextYOffset or 0
		return size, spacing, textPoint, textX, textY
	end

	if ChatBar_ButtonScale then
		ChatBar_ButtonScale = 1
	end

	ChatBar_UpdateArt = E.noop
	ChatBar_Toggle_LargeButtons = E.noop

	ChatBarFrameBackground:SetOutside()
	ChatBarFrameBackground:SetTemplate("Transparent")

	local initSize = GetChatBarSettings()
	for i = 1, 20 do
		local button = _G["ChatBarFrameButton" .. i]
		local center = _G["ChatBarFrameButton" .. i .. "Center"]
		local highlight = _G["ChatBarFrameButton" .. i .. "Highlight"]
		local flash = _G["ChatBarFrameButton" .. i .. "Flash"]

		button:StripTextures()
		button:SetTemplate()
		button:SetScale(1)
		button:Size(initSize)

		center:SetInside()
		highlight:SetInside()
		flash:SetInside()

		center:SetTexture(1, 1, 1)
		highlight:SetTexture(1, 1, 1, 0.5)
		flash:SetTexture(1, 1, 1, 0.5)

		highlight:SetBlendMode("MOD")
		flash:SetBlendMode("MOD")
	end

	ChatBarFrame:SetScript("OnUpdate", function(self, elapsed)
		if self.slidingEnabled and self.isSliding and self.velocity and self.endsize then
			local currSize = ChatBar_GetSize()

			if abs(currSize - self.endsize) < ConstantSnapLimit then
				ChatBar_SetSize(self.endsize)
				ChatBarFrame.isSliding = nil
				self.velocity = 0

				if ChatBar_VerticalDisplay_Sliding or ChatBar_AlternateDisplay_Sliding or ChatBar_LargeButtons_Sliding then
					if ChatBar_VerticalDisplay_Sliding then
						ChatBar_VerticalDisplay_Sliding = nil
						ChatBar_Toggle_VerticalButtonOrientation()
					elseif ChatBar_AlternateDisplay_Sliding then
						ChatBar_AlternateDisplay_Sliding = nil
						ChatBar_Toggle_AlternateButtonOrientation()
					elseif ChatBar_LargeButtons_Sliding then
						ChatBar_LargeButtons_Sliding = nil
						ChatBar_UpdateButtons()
					end

					ChatBar_UpdateOrientationPoint()
				else
					ChatBar_UpdateOrientationPoint(true)
				end
			else
				local desiredVelocity = ConstantVelocityModifier * (self.endsize - currSize)
				local acceleration = ConstantJerk * (desiredVelocity - self.velocity)

				self.velocity = self.velocity + acceleration * elapsed
				ChatBar_SetSize(currSize + self.velocity * elapsed)
			end

			local barSize, barSpacing = GetChatBarSettings()
			local frame
			for i = 1, CHAT_BAR_MAX_BUTTONS do
				frame = _G["ChatBarFrameButton" .. i]
				if currSize >= (i * (barSize + barSpacing) - barSpacing) then
					frame:Show()
				else
					frame:Hide()
				end
			end
		elseif self.count then
			if self.count > CHAT_BAR_UPDATE_DELAY then
				self.count = nil
				ChatBarFrame.slidingEnabled = true
				ChatBar_UpdateButtons()
			else
				self.count = self.count + 1
			end
		end
	end)

	function ChatBar_UpdateButtonOrientation()
		local _, barSpacing, textPoint, textX, textY = GetChatBarSettings()
		local button = ChatBarFrameButton1
		button:ClearAllPoints()
		button.Text:ClearAllPoints()
		button.Text:SetPoint(textPoint, button, textPoint, textX, textY)

		if ChatBar_VerticalDisplay then
			if ChatBar_AlternateOrientation then
				button:SetPoint("TOP", "ChatBarFrame", "TOP", 0, -barSpacing)
			else
				button:SetPoint("BOTTOM", "ChatBarFrame", "BOTTOM", 0, barSpacing)
			end
		else
			if ChatBar_AlternateOrientation then
				button:SetPoint("RIGHT", "ChatBarFrame", "RIGHT", -barSpacing, 0)
			else
				button:SetPoint("LEFT", "ChatBarFrame", "LEFT", barSpacing, 0)
			end
		end

		for i = 2, CHAT_BAR_MAX_BUTTONS do
			button = _G["ChatBarFrameButton"..i]
			button:ClearAllPoints()
			button.Text:ClearAllPoints()
			button.Text:SetPoint(textPoint, button, textPoint, textX, textY)

			if ChatBar_VerticalDisplay then
				if ChatBar_AlternateOrientation then
					button:SetPoint("TOP", "ChatBarFrameButton"..(i-1), "BOTTOM", 0, -barSpacing)
				else
					button:SetPoint("BOTTOM", "ChatBarFrameButton"..(i-1), "TOP", 0, barSpacing)
				end
			else
				if ChatBar_AlternateOrientation then
					button:SetPoint("RIGHT", "ChatBarFrameButton"..(i-1), "LEFT", -barSpacing, 0)
				else
					button:SetPoint("LEFT", "ChatBarFrameButton"..(i-1), "RIGHT", barSpacing, 0)
				end
			end
		end
	end

	hooksecurefunc("ChatBar_UpdateButtons", function()
		local barSize, barSpacing = GetChatBarSettings()
		local i, buttonIndex = 1, 1

		if not ChatBar_HideAllButtons then
			while ChatBar_ChatTypes[i] and buttonIndex <= 20 do
				if ChatBar_ChatTypes[i].show() then
					_G["ChatBarFrameButton" .. buttonIndex]:Size(barSize)
					_G["ChatBarFrameButton" .. buttonIndex]:SetAlpha(1)
					buttonIndex = buttonIndex + 1
				end

				i = i + 1
			end
		end

		local size = (buttonIndex - 1) * (barSize + barSpacing) + barSpacing
		if ChatBar_VerticalDisplay then
			ChatBarFrame:SetWidth(barSize + (barSpacing * 2))

			if ChatBarFrame:GetTop() then
				ChatBar_StartSlidingTo(size)
			else
				ChatBarFrame:SetHeight(size)
			end
		else
			ChatBarFrame:SetHeight(barSize + (barSpacing * 2))

			if ChatBarFrame:GetRight() then
				ChatBar_StartSlidingTo(size)
			else
				ChatBarFrame:SetWidth(size)
			end
		end

		while buttonIndex <= 20 do
			_G["ChatBarFrameButton" .. buttonIndex]:SetAlpha(0)
			buttonIndex = buttonIndex + 1
		end
	end)

	ChatBar_UpdateButtonOrientation()

	TT:HookScript(ChatBarFrameTooltip, "OnShow", "SetStyle")
end)