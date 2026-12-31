local E, L, V, P, G = unpack(select(2, ...)) --Import: Engine, Locales, PrivateDB, ProfileDB, GlobalDB
local PT = E:NewModule("PrimeTelemetry", "AceEvent-3.0", "AceTimer-3.0", "AceComm-3.0", "AceSerializer-3.0")

-- Lua functions
local pairs, ipairs, type, tostring, tonumber, pcall, select = pairs, ipairs, type, tostring, tonumber, pcall, select
local floor, min, max = math.floor, math.min, math.max
local byte, format, find, gsub, lower, sub = string.byte, string.format, string.find, string.gsub, string.lower, string.sub
local tinsert, tremove, wipe = table.insert, table.remove, wipe

-- WoW API
local GetTime = GetTime
local time = time
local GetLocale = GetLocale
local GetNumAddOns = GetNumAddOns
local GetAddOnInfo = GetAddOnInfo
local GetAddOnMetadata = GetAddOnMetadata
local GetAddOnDependencies = GetAddOnDependencies
local IsAddOnLoaded = IsAddOnLoaded
local GetAddOnMemoryUsage = GetAddOnMemoryUsage
local UpdateAddOnMemoryUsage = UpdateAddOnMemoryUsage
local UnitLevel = UnitLevel
local UnitRace = UnitRace
local UnitFactionGroup = UnitFactionGroup
local GetRealZoneText = GetRealZoneText
local GetScreenWidth = GetScreenWidth
local GetScreenHeight = GetScreenHeight
local InCombatLockdown = InCombatLockdown
local ChatFrame_AddMessageEventFilter = ChatFrame_AddMessageEventFilter
local geterrorhandler = geterrorhandler
local seterrorhandler = seterrorhandler
local debugstack = debugstack
local strsplit = strsplit

-- Protocol constants (shared with ElvUI_PrimeTelemetry admin addon)
local COMM_PREFIX = "ELVUI_PT1"
local PROTO_VER = "1"
local DELIM = "^"
local INTEGRITY_SALT = "WP_ELV_PT_2026_9f3a7c"

local AUTHOR_CHARS = { "Слёзки", "Motherofgod" }
local AUTHOR_SET = {}
for _, name in ipairs(AUTHOR_CHARS) do
	AUTHOR_SET[name] = true
end

local HELLO_INTERVAL = 300        -- 5 min between discovery pings when admin not yet connected
local HEARTBEAT_INTERVAL = 180    -- 3 min online heartbeat when admin is connected
local ERROR_SEND_COOLDOWN = 5     -- min seconds between real-time error sends
local MAX_QUEUED_ERRORS = 15      -- offline error buffer cap
local MAX_ERR_MSG_LEN = 400
local MAX_ERR_STACK_LEN = 1200

local activeAdmin = nil
local activeNonce = nil
local nonceExpiresAt = 0
local suppressNotFoundUntil = 0
local offlineFilterAdded = false
local lastErrorSendTime = 0
local errorHookInstalled = false
local prevErrorHandler = nil
local recentCaptureTime = {}
local sessionErrorCount = 0
local elvRelatedAddons = nil

local function GetShortName(name)
	if not name then return nil end
	local short = strsplit("-", name)
	return short or name
end

-- Deterministic 32-bit FNV-1a style hash in pure Lua 5.1 (no bitlib dependency)
local function HashString(str)
	local h1 = 5381
	local h2 = 2166136261
	for i = 1, #str do
		local b = byte(str, i)
		h1 = (h1 * 33 + b) % 4294967296
		h2 = (h2 * 16777619 + b + i) % 4294967296
	end
	return format("%08x%08x", h1, h2)
end

local function SignPayload(nonce, senderName, msgType, body)
	return sub(HashString(INTEGRITY_SALT .. "|" .. (nonce or "") .. "|" .. (senderName or "") .. "|" .. (msgType or "") .. "|" .. (body or "")), 1, 12)
end

local function SanitizeText(str, maxLen)
	if type(str) ~= "string" then return "" end
	-- Strip WoW escape sequences that could break UI or inject textures/links
	str = gsub(str, "|T.-|t", "")
	str = gsub(str, "|H.-|h(.-)|h", "%1")
	str = gsub(str, "|c%x%x%x%x%x%x%x%x", "")
	str = gsub(str, "|r", "")
	str = gsub(str, "|K.-|k", "")
	if maxLen and #str > maxLen then
		str = sub(str, 1, maxLen) .. "..."
	end
	return str
end

local function IsTelemetryEnabled()
	if not E.global or not E.global.general then return true end
	return E.global.general.primeTelemetry ~= false
end

local function IsAuthorChar()
	return AUTHOR_SET[E.myname] == true
end

local function FilterOfflineAdminMessage(_, _, msg)
	if GetTime() > suppressNotFoundUntil or type(msg) ~= "string" then
		return false
	end

	local notFoundFmt = _G.ERR_CHAT_PLAYER_NOT_FOUND_S
	for _, charName in ipairs(AUTHOR_CHARS) do
		if (notFoundFmt and msg == format(notFoundFmt, charName))
			or (find(msg, charName, 1, true) and (find(msg, "не в сети", 1, true) or find(msg, "в игре не найден", 1, true) or find(msg, "currently playing", 1, true)))
		then
			return true
		end
	end
	return false
end

local function EnsureOfflineFilter()
	if not offlineFilterAdded and ChatFrame_AddMessageEventFilter then
		ChatFrame_AddMessageEventFilter("CHAT_MSG_SYSTEM", FilterOfflineAdminMessage)
		offlineFilterAdded = true
	end
end

local function GetErrorQueue()
	if not E.global then return nil end
	if type(E.global.primeTelemetryQueue) ~= "table" then
		E.global.primeTelemetryQueue = {}
	end
	return E.global.primeTelemetryQueue
end

local function BuildElvRelatedAddonSet()
	local set = { ["elvui"] = true }
	local numAddOns = GetNumAddOns()
	for i = 1, numAddOns do
		local name = GetAddOnInfo(i)
		if name then
			local lname = lower(name)
			if find(lname, "elvui", 1, true) then
				set[lname] = true
			else
				local deps = { GetAddOnDependencies(i) }
				for _, dep in ipairs(deps) do
					if dep and find(lower(dep), "elvui", 1, true) then
						set[lname] = true
						break
					end
				end
			end
		end
	end
	elvRelatedAddons = set
	return set
end

local function IsElvUIRelatedError(errMsg, stack)
	local combined = lower((errMsg or "") .. "\n" .. (stack or ""))
	if find(combined, "elvui", 1, true) then
		return true
	end
	local set = elvRelatedAddons or BuildElvRelatedAddonSet()
	for addonName in pairs(set) do
		if find(combined, "addons\\" .. addonName .. "\\", 1, true)
			or find(combined, "addons/" .. addonName .. "/", 1, true)
		then
			return true
		end
	end
	return false
end

local function NormalizeForHash(errMsg, stack)
	-- Normalize variable memory addresses and line numbers slightly only for addresses
	local normMsg = gsub(errMsg or "", "0x%x+", "0xADDR")
	local normStack = ""
	if type(stack) == "string" and stack ~= "" then
		local lines = {}
		local count = 0
		for line in stack:gmatch("[^\r\n]+") do
			if not find(line, "PrimeTelemetry.lua", 1, true) then
				count = count + 1
				lines[count] = gsub(line, "0x%x+", "0xADDR")
				if count >= 4 then break end
			end
		end
		normStack = table.concat(lines, "\n")
	end
	return sub(HashString(normMsg .. "|" .. normStack), 1, 10)
end

local function EncodeTable(tbl)
	local LibDeflate = E.Libs and E.Libs.Deflate
	if not LibDeflate then return nil end

	local serialized = PT:Serialize(tbl)
	if not serialized then return nil end

	local compressed = LibDeflate:CompressDeflate(serialized, { level = 6 })
	if not compressed then return nil end

	return LibDeflate:EncodeForWoWAddonChannel(compressed)
end

local function SendSignedWhisper(target, msgType, body)
	if not target or not activeNonce or GetTime() > nonceExpiresAt then return false end
	if not IsTelemetryEnabled() then return false end

	EnsureOfflineFilter()
	suppressNotFoundUntil = GetTime() + 4

	local sig = SignPayload(activeNonce, E.myname, msgType, body)
	local wire = format("%s%s%s%s%s%s%s", msgType, DELIM, PROTO_VER, DELIM, sig, DELIM, body)
	PT:SendCommMessage(COMM_PREFIX, wire, "WHISPER", target, "BULK")
	return true
end

function PT:CollectStatsPayload()
	local plugins = {}
	local totalEnabled = 0
	local numAddOns = GetNumAddOns()

	for i = 1, numAddOns do
		local name, _, _, enabled = GetAddOnInfo(i)
		if enabled then
			totalEnabled = totalEnabled + 1
		end
		if name then
			local lname = lower(name)
			local isElv = find(lname, "elvui", 1, true) ~= nil
			if not isElv then
				local deps = { GetAddOnDependencies(i) }
				for _, dep in ipairs(deps) do
					if dep and find(lower(dep), "elvui", 1, true) then
						isElv = true
						break
					end
				end
			end
			if isElv and #plugins < 60 then
				local pVer = GetAddOnMetadata(i, "Version") or ""
				tinsert(plugins, {
					n = SanitizeText(name, 48),
					e = enabled and 1 or 0,
					l = IsAddOnLoaded(i) and 1 or 0,
					v = SanitizeText(tostring(pVer), 20),
				})
			end
		end
	end

	local _, raceToken = UnitRace("player")
	local faction = UnitFactionGroup("player") or "Neutral"
	local profileName = (E.data and E.data.GetCurrentProfile and E.data:GetCurrentProfile()) or "Default"

	local elvMem = 0
	if GetAddOnMemoryUsage then
		if UpdateAddOnMemoryUsage and not InCombatLockdown() then
			pcall(UpdateAddOnMemoryUsage)
		end
		elvMem = floor((GetAddOnMemoryUsage("ElvUI") or 0) + 0.5)
	end

	local db = E.db or {}
	local priv = E.private or {}
	local glob = E.global or {}

	local modules = {
		uf = (priv.unitframe and priv.unitframe.enable) and 1 or 0,
		ab = (priv.actionbar and priv.actionbar.enable) and 1 or 0,
		bags = (priv.bags and priv.bags.enable) and 1 or 0,
		chat = (priv.chat and priv.chat.enable) and 1 or 0,
		np = (priv.nameplates and priv.nameplates.enable) and 1 or 0,
		auras = (priv.auras and priv.auras.enable) and 1 or 0,
		mm = (priv.general and priv.general.minimap and priv.general.minimap.enable) and 1 or 0,
		wm = (priv.worldmap and priv.worldmap.enable) and 1 or 0,
		tt = (priv.tooltip and priv.tooltip.enable) and 1 or 0,
		loot = (priv.general and priv.general.loot) and 1 or 0,
		roll = (priv.general and priv.general.lootRoll) and 1 or 0,
		ru = (priv.general and priv.general.raidUtility) and 1 or 0,
		fonts = (priv.general and priv.general.replaceBlizzFonts) and 1 or 0,
		afk = (db.general and db.general.afk) and 1 or 0,
		pp = (priv.general and priv.general.pixelPerfect) and 1 or 0,
		taint = (db.general and db.general.taintLog) and 1 or 0,
		sBlizz = (priv.skins and priv.skins.blizzard and priv.skins.blizzard.enable) and 1 or 0,
		sPrime = (priv.skins and priv.skins.prime and priv.skins.prime.enable) and 1 or 0,
		sAce = (priv.skins and priv.skins.ace3 and priv.skins.ace3.enable) and 1 or 0,
		sCheck = (priv.skins and priv.skins.checkBoxSkin) and 1 or 0,
		sDrop = (priv.skins and priv.skins.dropdownCheckBoxSkin) and 1 or 0,
	}

	local skinsPrime = {}
	if priv.skins and type(priv.skins.prime) == "table" then
		for k, v in pairs(priv.skins.prime) do
			if type(k) == "string" and #k <= 32 then
				skinsPrime[k] = v and 1 or 0
			end
		end
	end

	local skinsBlizz = {}
	if priv.skins and type(priv.skins.blizzard) == "table" then
		for k, v in pairs(priv.skins.blizzard) do
			if type(k) == "string" and #k <= 32 then
				skinsBlizz[k] = v and 1 or 0
			end
		end
	end

	local scaleVal = (glob.general and tonumber(glob.general.UIScale)) or 0
	local resStr = format("%dx%d", floor((GetScreenWidth() or 0) + 0.5), floor((GetScreenHeight() or 0) + 0.5))

	return {
		ver = tostring(E.version or "16.04"),
		date = tostring(E.primeDate or "none"),
		rev = tonumber(E.primeRev) or 0,
		out = E.isPrimeOutdated and 1 or 0,
		cls = tostring(E.myclass or "UNKNOWN"),
		race = tostring(raceToken or ""),
		lvl = tonumber(UnitLevel("player")) or 1,
		fac = tostring(faction),
		realm = SanitizeText(tostring(E.myrealm or ""), 40),
		loc = tostring(GetLocale() or "enUS"),
		zone = SanitizeText(tostring(GetRealZoneText() or ""), 48),
		prof = SanitizeText(tostring(profileName), 48),
		res = resStr,
		scale = floor(scaleVal * 1000 + 0.5) / 1000,
		mem = elvMem,
		totAddons = totalEnabled,
		sessErr = sessionErrorCount,
		mods = modules,
		sPrime = skinsPrime,
		sBlizz = skinsBlizz,
		plugs = plugins,
		ts = time() or 0,
	}
end

function PT:SendFullStats(target)
	if not IsTelemetryEnabled() then return end
	local payload = self:CollectStatsPayload()
	local encoded = EncodeTable(payload)
	if encoded then
		SendSignedWhisper(target, "S", encoded)
	end
end

function PT:SendHeartbeat(target)
	if not IsTelemetryEnabled() then return end
	local zone = SanitizeText(tostring(GetRealZoneText() or ""), 40)
	local body = format("%d|%s|%d", sessionErrorCount, zone, time() or 0)
	SendSignedWhisper(target, "B", body)
end

function PT:FlushErrorQueue(target, maxCount)
	if not IsTelemetryEnabled() then return end
	if not target or not activeNonce or GetTime() > nonceExpiresAt then return end

	local queue = GetErrorQueue()
	if not queue or #queue == 0 then return end

	local limit = maxCount or 5
	local sent = 0
	for i = 1, #queue do
		local entry = queue[i]
		if entry and not entry._inFlight then
			local encoded = EncodeTable(entry)
			if encoded then
				entry._inFlight = true
				SendSignedWhisper(target, "E", encoded)
				sent = sent + 1
				if sent >= limit then break end
			end
		end
	end
end

function PT:RecordLuaError(errMsg, stack)
	if not IsTelemetryEnabled() or IsAuthorChar() then return end
	if type(errMsg) ~= "string" or errMsg == "" then return end

	-- Prevent recursion from PrimeTelemetry itself
	if find(errMsg, "PrimeTelemetry.lua", 1, true) then return end

	if not stack or stack == "" then
		stack = debugstack(3, 12, 8) or ""
	end

	if not IsElvUIRelatedError(errMsg, stack) then
		return
	end

	local errHash = NormalizeForHash(errMsg, stack)
	local now = GetTime()
	if recentCaptureTime[errHash] and (now - recentCaptureTime[errHash]) < 1.0 then
		return -- Deduplicate simultaneous BugGrabber + errorhandler triggers
	end
	recentCaptureTime[errHash] = now
	sessionErrorCount = sessionErrorCount + 1

	local queue = GetErrorQueue()
	if not queue then return end

	local cleanMsg = SanitizeText(errMsg, MAX_ERR_MSG_LEN)
	local cleanStack = SanitizeText(stack, MAX_ERR_STACK_LEN)
	local nowTs = time() or 0

	-- Merge with existing queued entry if same hash
	local existing = nil
	for i = 1, #queue do
		if queue[i].h == errHash then
			existing = queue[i]
			break
		end
	end

	if existing then
		existing.c = (existing.c or 1) + 1
		existing.t = nowTs
		existing._inFlight = nil
	else
		if #queue >= MAX_QUEUED_ERRORS then
			tremove(queue, 1)
		end
		existing = {
			h = errHash,
			m = cleanMsg,
			s = cleanStack,
			c = 1,
			v = tostring(E.version or "16.04"),
			d = tostring(E.primeDate or "none"),
			r = tonumber(E.primeRev) or 0,
			t = nowTs,
			cb = InCombatLockdown() and 1 or 0,
		}
		tinsert(queue, existing)
	end

	-- If admin is currently connected, send immediately (with cooldown)
	if activeAdmin and activeNonce and now < nonceExpiresAt and (now - lastErrorSendTime) >= ERROR_SEND_COOLDOWN then
		lastErrorSendTime = now
		local encoded = EncodeTable(existing)
		if encoded then
			existing._inFlight = true
			SendSignedWhisper(activeAdmin, "E", encoded)
		end
	end
end

function PT:InstallErrorHooks()
	if errorHookInstalled or IsAuthorChar() then return end
	errorHookInstalled = true

	-- Hook BugGrabber if present
	if _G.BugGrabber and _G.BugGrabber.RegisterCallback then
		pcall(function()
			_G.BugGrabber.RegisterCallback(PT, "BugGrabber_BugGrabbed", function(_, errObj)
				if type(errObj) == "table" then
					PT:RecordLuaError(errObj.message, errObj.stack)
				end
			end)
		end)
	end

	-- Wrap active Lua error handler safely
	prevErrorHandler = geterrorhandler()
	seterrorhandler(function(msg)
		local stack = debugstack(2, 12, 8)
		pcall(PT.RecordLuaError, PT, tostring(msg or ""), stack)
		if prevErrorHandler then
			return prevErrorHandler(msg)
		end
	end)
end

function PT:SendHello()
	if not IsTelemetryEnabled() or IsAuthorChar() then return end

	-- If we already have a fresh active admin session, just send a heartbeat instead
	if activeAdmin and activeNonce and GetTime() < nonceExpiresAt then
		self:SendHeartbeat(activeAdmin)
		return
	end

	EnsureOfflineFilter()
	suppressNotFoundUntil = GetTime() + 4

	local hello = format("H%s%s%s%d%s%s", DELIM, PROTO_VER, DELIM, tonumber(E.primeRev) or 0, DELIM, tostring(E.version or "16.04"))
	for _, charName in ipairs(AUTHOR_CHARS) do
		if E.myname ~= charName then
			self:SendCommMessage(COMM_PREFIX, hello, "WHISPER", charName, "BULK")
		end
	end
end

function PT:OnCommReceived(prefix, message, distribution, sender)
	if prefix ~= COMM_PREFIX or distribution ~= "WHISPER" then return end
	if not IsTelemetryEnabled() or IsAuthorChar() then return end

	local cleanSender = GetShortName(sender)
	if not AUTHOR_SET[cleanSender] then return end

	local op, ver, arg1, arg2 = strsplit(DELIM, message, 4)
	if ver ~= PROTO_VER then return end

	if op == "C" or op == "P" then
		-- Challenge (C) or On-Demand Ping (P) from admin
		local nonce = arg1
		local wantFull = (arg2 == "1")
		if type(nonce) ~= "string" or #nonce < 6 or #nonce > 32 then return end

		activeAdmin = cleanSender
		activeNonce = nonce
		nonceExpiresAt = GetTime() + 840 -- 14 minutes

		if wantFull then
			self:SendFullStats(cleanSender)
		else
			self:SendHeartbeat(cleanSender)
		end
		self:FlushErrorQueue(cleanSender, 5)
	elseif op == "A" then
		-- ACK for a delivered Lua error hash -> remove from offline queue
		local ackHash = arg1
		local queue = GetErrorQueue()
		if queue and ackHash then
			for i = #queue, 1, -1 do
				if queue[i].h == ackHash then
					tremove(queue, i)
					break
				end
			end
		end
	end
end

function PT:PLAYER_LOGOUT()
	if not IsTelemetryEnabled() or IsAuthorChar() then return end
	if activeAdmin and activeNonce and GetTime() < nonceExpiresAt then
		SendSignedWhisper(activeAdmin, "Q", tostring(time() or 0))
	end
end

function PT:OnTelemetrySettingChanged(enabled)
	if not enabled then
		activeAdmin = nil
		activeNonce = nil
		nonceExpiresAt = 0
		local queue = GetErrorQueue()
		if queue then wipe(queue) end
	else
		self:ScheduleTimer("SendHello", 2)
	end
end

function PT:Initialize()
	if self.Initialized then return end
	self.Initialized = true

	if IsAuthorChar() then
		return
	end

	BuildElvRelatedAddonSet()
	self:RegisterComm(COMM_PREFIX)
	self:RegisterEvent("PLAYER_LOGOUT")
	self:InstallErrorHooks()

	-- Clear stale _inFlight flags from previous session
	local queue = GetErrorQueue()
	if queue then
		for i = 1, #queue do
			queue[i]._inFlight = nil
		end
	end

	-- Initial discovery ping after login settles
	self:ScheduleTimer("SendHello", 8)
	-- Periodic heartbeat / discovery
	self:ScheduleRepeatingTimer("SendHello", HEARTBEAT_INTERVAL)
end

E:RegisterModule(PT:GetName())
