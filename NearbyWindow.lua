-- Wanted: the Nearby window. A small movable list of enemy players with four views (Nearby, Last hour,
-- Kill on Sight, Ignored). Left-click a row to target the player, right-click for the menu, Shift-click
-- to toggle Kill on Sight. Rows are secure buttons (targeting needs one), so during combat the rows
-- keep their places and only their text updates; the list is laid out again when combat ends. The zone's fight
-- layer (Shard), when one is known, has a line of its own above the list, with Hop while we're not on it.

local _, Wanted = ...
local Nearby = Wanted:NewModule("NearbyWindow")
local Theme = Wanted.Theme
local W = Wanted.Widgets
local C = Theme.C
local Enemies = Wanted.Enemies
local private = {
	frame = nil,
	rows = {},
	items = {},
	pendingLayout = false,
	pendingShow = nil,
	offset = 0,
	compact = false,
	scaleListeners = {},
	combatFrame = CreateFrame("Frame"),
}
local WIDTH = 260
local HEADER = 58 -- title bar and tabs; the PvP status strip adds PVP_HEIGHT under them when shown
local PVP_HEIGHT = 20
local PVP_UPDATE_SECONDS = 0.5
local LAYER_HEIGHT = 20
local ROW_HEIGHT = 32
local COMPACT_HEIGHT = 20
local MIN_ROWS = 3
local NORMAL_ROWS, COMPACT_ROWS = 10, 16
local MAX_ROWS = COMPACT_ROWS
local COMPACT_ABOVE = 8 -- more enemies than this switches to single-line rows
local FOOTER_GAP = 8 -- space above the footer text (a divider sits in it) and below it
local HELP_HEIGHT = 30 -- the Call for help bar under the Nearby list
local EMOTE_COLUMNS = 4 -- the emote favourites and "..." above Call for help (Emotes)
local EMOTE_GAP = 4
local VIEWS = {
	{ key = "nearby", label = "Nearby" },
	{ key = "hour", label = "Last hour" },
	{ key = "kos", label = "KoS" },
	{ key = "ignore", label = "Ignored" },
}
local EMPTY_TEXT = {
	nearby = "No enemies nearby.",
	hour = "No enemies in the last hour.",
	hourMine = "You have seen no enemies in the last hour.",
	kos = "Nobody on Kill on Sight yet.",
	ignore = "Nobody ignored.",
}

function private.Settings()
	return Wanted.db.settings.detect
end

---What the Nearby window shows (Settings > Nearby window).
function private.Show()
	return Wanted.db.settings.nearby
end



-- ============================================================================
-- Lifecycle
-- ============================================================================

function Nearby:OnEnable()
	private.combatFrame:RegisterEvent("PLAYER_REGEN_ENABLED")
	private.combatFrame:SetScript("OnEvent", function()
		if not private.frame then
			private.Create()
		end
		if private.pendingShow ~= nil then
			private.frame:SetShown(private.pendingShow)
			private.pendingShow = nil
		end
		if private.pendingScale then
			private.pendingScale = nil
			Nearby:SetScale(private.Show().scale)
		end
		if private.pendingLayout then
			Nearby:Refresh()
		end
	end)
	if not InCombatLockdown() then
		private.Create()
	end
	Enemies:OnChange(Wanted:Timed("Nearby enemy change", private.OnEnemyEvent))
	C_Timer.NewTicker(1, Wanted:Timed("Nearby tick", function()
		if private.frame and private.frame:IsShown() then
			local start = Wanted.DEV and debugprofilestop()
			Nearby:Refresh()
			private.CheckAutoHide()
			-- Development builds say where a slow tick went: working out the list, or drawing the rows
			local ms = start and debugprofilestop() - start
			if ms and ms > 10 and private.split then
				Wanted:Log("!! Nearby tick %.0fms: list %.0fms, %d rows %.0fms", ms, private.split.list, private.split.rows, private.split.draw)
			end
		end
		private.MaybeQuietTip()
		-- The emote tip waits its turn behind the quiet mode one
		if private.frame and private.frame:IsShown() and not private.quietTipPending and Enemies:CountNearby() == 0
			and (private.Settings().tab or "nearby") == "nearby" then
			Wanted.Emotes:MaybeTip()
		end
	end))
	-- Stepping out of a sanctuary or getting flagged with enemies already around opens the window then
	private.flagFrame = CreateFrame("Frame")
	for _, event in ipairs({ "PLAYER_FLAGS_CHANGED", "UNIT_FACTION", "ZONE_CHANGED_NEW_AREA", "PLAYER_ENTERING_WORLD" }) do
		private.flagFrame:RegisterEvent(event)
	end
	-- The PvP flag's own event (from build 70170): the moment the flag turns on or off. Older clients don't have it
	if C_EventUtils and C_EventUtils.IsEventValid and C_EventUtils.IsEventValid("PLAYER_PVP_FLAG_CHANGED") then
		private.flagFrame:RegisterEvent("PLAYER_PVP_FLAG_CHANGED")
	end
	private.flagFrame:SetScript("OnEvent", Wanted:Timed("Nearby flag events", function(_, event, unit)
		if event == "UNIT_FACTION" and unit ~= "player" then
			return
		end
		private.OnExposureChanged()
	end))
end

---Opens the window on the Nearby tab when enemies turn up (settings: autoShow), but only while they could
---attack you (Enemies:ShouldAlert).
function private.AutoShow()
	local settings = private.Settings()
	if not settings.autoShow or private.inPvE or not Enemies:ShouldAlert() then
		return
	end
	if settings.tab ~= "nearby" then
		settings.tab = "nearby"
	end
	private.emptySince = nil
	Nearby:SetShown(true)
	if not settings.onlyWhenExposed and not settings.quietTipShown then
		private.quietTipPending = true
	end
end

---The first time the window opened by itself, once that encounter is over (nobody left, out of combat so it
---can't cover the screen in a fight), offers quiet mode, once.
function private.MaybeQuietTip()
	local settings = private.Settings()
	if not private.quietTipPending or InCombatLockdown() or Enemies:CountNearby() > 0 then
		return
	end
	private.quietTipPending = nil
	if settings.quietTipShown or settings.onlyWhenExposed then
		return
	end
	settings.quietTipShown = true
	W:Dialog({
		title = "Quiet mode",
		text = "Only warn you while you're PvP flagged? Quiet mode keeps alerts and this window silent until you can be attacked. Settings > Alerts changes it later.",
		cancelLabel = "Keep all",
		confirmLabel = "Quiet mode",
		onConfirm = function()
			settings.onlyWhenExposed = true
			Nearby:UpdateExposure()
		end,
	})
end

-- Enemy changes redraw the window at most this often: in a raid they arrive hundreds of times a second, and a
-- redraw for each one froze the game
local REFRESH_DELAY = 0.25

function private.OnEnemyEvent(event, entry)
	if event == "new" then
		private.AutoShow()
	end
	if private.refreshQueued or not private.frame or not private.frame:IsShown() then
		return
	end
	private.refreshQueued = true
	C_Timer.After(REFRESH_DELAY, function()
		private.refreshQueued = false
		if private.frame and private.frame:IsShown() then
			Nearby:Refresh()
		end
	end)
end

---Called when the player's flag or zone may have changed.
---Closes the window in a dungeon or raid, where there's no world PvP, and opens it again on the way out if it
---was open going in. Battlegrounds and arenas keep it.
function private.CheckInstance()
	local inInstance, kind = IsInInstance()
	local pve = inInstance and kind ~= "pvp" and kind ~= "arena"
	if pve and not private.inPvE then
		private.inPvE = true
		private.reopenAfterInstance = Nearby:IsShown() or private.pendingShow == true
		Nearby:SetShown(false)
	elseif not pve and private.inPvE then
		private.inPvE = nil
		if private.reopenAfterInstance then
			Nearby:SetShown(true)
		end
		private.reopenAfterInstance = nil
	end
end

function private.OnExposureChanged()
	private.CheckInstance()
	local exposed = Enemies:ShouldAlert()
	if exposed and not private.wasExposed and Enemies:CountNearby() > 0 then
		private.AutoShow()
	end
	private.wasExposed = exposed
	if Wanted.Alerts then
		Wanted.Alerts:UpdateTargetedHud()
	end
end

---Hides the window once the Nearby list has been empty for a while (settings: autoHide). Only on the
---Nearby tab: someone looking at Last hour or Kill on Sight opened it for that.
function private.CheckAutoHide()
	local settings = private.Settings()
	local after = settings.autoHide or 0
	if after <= 0 or (settings.tab or "nearby") ~= "nearby" or Enemies:CountNearby() > 0 then
		private.emptySince = nil
		return
	end
	local now = GetTime()
	private.emptySince = private.emptySince or now
	if now - private.emptySince >= after then
		private.emptySince = nil
		Nearby:SetShown(false)
	end
end

---Shows or hides the window (after combat, if in combat now).
---Quiet mode was switched: whether you count as exposed may have changed with it.
function Nearby:UpdateExposure()
	private.OnExposureChanged()
end

function Nearby:SetShown(shown)
	if InCombatLockdown() or not private.frame then
		private.pendingShow = shown
		return
	end
	local opening = shown and not private.frame:IsShown()
	local start = opening and Wanted.DEV and debugprofilestop()
	private.frame:SetShown(shown)
	-- Only when it opens: an open window is redrawn by the queued refresh (every new enemy in a raid asks to
	-- show it, and a redraw each was most of a 134ms second)
	if opening then
		local shownAt = start and debugprofilestop()
		Nearby:Refresh()
		-- Development builds say where a slow opening went (the first enemy after a quiet spell opens it)
		local ms = start and debugprofilestop() - start
		if ms and ms > 10 and private.split then
			Wanted:Log("!! Nearby opened in %.0fms: show %.0fms, list %.0fms, %d rows %.0fms (%d laid out again)", ms,
				shownAt - start, private.split.list, private.split.rows, private.split.draw, private.split.relaid or 0)
		end
	end
end

---Sizes the window (its size button, Shift + mouse wheel, Settings), saved for the account, keeping it on screen; after
---combat, if in combat now (its rows are secure buttons).
---@param scale number 0.8 to 1.5
function Nearby:SetScale(scale)
	scale = Theme:ClampScale(scale)
	private.Show().scale = scale
	if InCombatLockdown() or not private.frame then
		private.pendingScale = private.frame ~= nil
	else
		private.Settings().window = Theme:SetFrameScale(private.frame, scale) or private.Settings().window
	end
	private.NotifyScale()
end

---Calls fn(percent) whenever the window's size is set, for the controls that show it (Settings follows the window's).
function Nearby:OnScaleChanged(fn)
	tinsert(private.scaleListeners, fn)
end

---Shows the size saved on the title bar's button and its slider, and tells the listeners.
function private.NotifyScale()
	local percent = floor(Theme:ClampScale(private.Show().scale) * 100 + 0.5)
	if private.sizeButton then
		private.sizeButton:SetText(percent.."%")
	end
	if private.sizePopup and not private.sizePopup.size.pending then
		private.sizePopup.size:SetValue(percent)
	end
	W:RescalePopups()
	for _, fn in ipairs(private.scaleListeners) do
		fn(percent)
	end
end

---One 5% step bigger (delta > 0) or smaller from the size saved, within 80% to 150%.
function private.StepScale(delta)
	local step = Theme.SIZE_STEP
	local percent = floor(Theme:ClampScale(private.Show().scale) * 100 + 0.5) + (delta > 0 and step or -step)
	Nearby:SetScale(percent / 100)
end

---Lays the rows out again (after a display setting changed) and redraws.
function Nearby:ForceLayout()
	for _, row in ipairs(private.rows) do
		row.layoutKey = nil
	end
	Nearby:Refresh()
end

function Nearby:IsShown()
	return private.frame and private.frame:IsShown() or false
end

function Nearby:Toggle()
	Nearby:SetShown(not (private.frame and private.frame:IsShown()))
end



-- ============================================================================
-- Building
-- ============================================================================

function private.Create()
	if private.frame then
		return
	end
	local frame = CreateFrame("Frame", "WantedNearbyFrame", UIParent)
	frame:SetSize(WIDTH, private.Header() + ROW_HEIGHT * MIN_ROWS + 8)
	frame:SetFrameStrata("MEDIUM")
	frame:SetClampedToScreen(true)
	frame:SetMovable(true)
	frame:EnableMouse(true)
	Theme:Skin(frame, C.bg, C.borderLight)
	-- Its size (Settings) first: the saved place is in the window's own units at that size
	frame:SetScale(Theme:ClampScale(private.Show().scale))
	local saved = private.Settings().window
	if saved and saved.point then
		frame:SetPoint(saved.point, UIParent, saved.point, saved.x, saved.y)
	else
		frame:SetPoint("TOPLEFT", 20, -220)
	end
	frame:Hide()

	-- Title row: drag handle, title and count, buttons
	local header = CreateFrame("Frame", nil, frame)
	header:SetPoint("TOPLEFT", 1, -1)
	header:SetPoint("TOPRIGHT", -1, -1)
	header:SetHeight(26)
	Theme:Fill(header, C.titleBar)
	header:EnableMouse(true)
	header:RegisterForDrag("LeftButton")
	header:SetScript("OnDragStart", function()
		if not InCombatLockdown() then
			frame:StartMoving()
		end
	end)
	header:SetScript("OnDragStop", function()
		frame:StopMovingOrSizing()
		local point, _, _, x, y = frame:GetPoint(1)
		private.Settings().window = { point = point, x = x, y = y }
	end)
	local mark = header:CreateTexture(nil, "ARTWORK")
	mark:SetSize(3, 14)
	mark:SetPoint("LEFT", 8, 0)
	Theme:Paint(mark, C.accent, 1)
	private.title = Theme:Text(header, "heading", "")
	private.title:SetPoint("LEFT", mark, "RIGHT", 7, 0)
	local close = W:Button(header, "X", "ghost", 22, 22, function() Nearby:SetShown(false) end)
	close:SetPoint("RIGHT", -2, 0)
	W:AttachTooltip(close, "Hide", "Wanted opens it again when the next enemy shows up (Settings to change).")
	local main = W:Button(header, "W", "ghost", 22, 22, function() Wanted.UI:Toggle() end)
	main:SetPoint("RIGHT", close, "LEFT", -2, 0)
	W:AttachTooltip(main, "Open Wanted", "The bounty board, your bounties, enemies and settings.")
	private.mute = W:Button(header, "", "ghost", 50, 22, function()
		Wanted.Alerts:SetMuted(not Wanted.Alerts:IsMuted())
		Nearby:Refresh()
	end)
	private.mute:SetPoint("RIGHT", main, "LEFT", -2, 0)
	W:AttachTooltip(private.mute, "Sound", "Turn alert sounds off or on for this session.")
	local clear = W:Button(header, "Clear", "ghost", 44, 22, function()
		Enemies:ClearNearby()
		Nearby:Refresh()
	end)
	clear:SetPoint("RIGHT", private.mute, "LEFT", -2, 0)
	private.clear = clear
	-- The order of the list: Threat, Nearest, Last seen, a click steps to the next, remembered
	private.sort = W:Button(header, "", "ghost", 62, 22, function()
		local _, next = private.Sorts()
		private.Show().sort = next.key
		Nearby:Refresh()
	end)
	private.sort:SetPoint("RIGHT", clear, "LEFT", -2, 0)
	-- Whose sightings the Last hour tab lists: Mine or Everyone, a click switches, remembered
	private.scope = W:Button(header, "", "ghost", 62, 22, function()
		private.Show().hourScope = private.HourMine() and "everyone" or "mine"
		Nearby:Refresh()
	end)
	private.scope:SetPoint("RIGHT", clear, "LEFT", -2, 0)
	W:AttachTooltip(private.scope, "Whose sightings", "Mine: enemies you saw yourself in the last hour. Everyone: those other Wanted users shared with you too. Click to switch.")
	W:AttachTooltip(private.sort, "Sort", "Threat: Kill on Sight and bounties first, then who's fighting, then who's in sight. Nearest: within about 28 yards, then on screen, then in sight (the game gives addons no exact distance). Last seen: most recently seen first. Click for the next.")
	-- The title stops at the buttons, whatever its length
	private.title:SetPoint("RIGHT", private.sort, "LEFT", -4, 0)
	private.title:SetJustifyH("LEFT")
	private.title:SetWordWrap(false)
	W:AttachTooltip(clear, "Clear", "Empty the Nearby list. Enemies still around come back on their next sighting.")

	-- View tabs
	-- 55 wide: W:Tabs fits the labels in what the four take, leaving room at the right for the size button
	private.tabs = W:Tabs(frame, VIEWS, function(key)
		private.Settings().tab = key
		Nearby:Refresh()
	end, 55)
	private.tabs:SetPoint("TOPLEFT", 1, -28)
	for _, button in ipairs(private.tabs.buttons) do
		button:SetHeight(24)
		button.label:SetFontObject(Theme.Fonts.small)
	end
	private.tabs:Select(private.Settings().tab or "nearby", true)

	-- The window's size, right of the tabs (the title bar has no room): the size shown, a click opens its slider.
	-- Shift + mouse wheel over the window changes it too. Not secure, so the button works in combat (the size waits); the wheel does nothing then.
	local sizeButton = W:Button(frame, "", "ghost", 40, 24, function() end)
	sizeButton:SetPoint("TOPRIGHT", -1, -28)
	sizeButton.label:SetFontObject(Theme.Fonts.small)
	private.sizeButton = sizeButton
	private.sizePopup = W:SizePopup(sizeButton, "Window size", Theme.SIZE_LOW, Theme.SIZE_HIGH, function(scale)
		Nearby:SetScale(scale)
	end)
	W:Explain(sizeButton, "Window size", "Click for the slider. Shift + mouse wheel over the window changes it too, in 5% steps (not in a fight). A size set in a fight applies when it ends. Settings, Nearby window has it as Window size.", "ANCHOR_BOTTOM")
	private.NotifyScale()

	-- Your PvP status, under the tabs: can enemies attack you right now?
	local pvp = CreateFrame("Frame", nil, frame)
	pvp:SetPoint("TOPLEFT", 1, -HEADER + 2)
	pvp:SetPoint("TOPRIGHT", -1, -HEADER + 2)
	pvp:SetHeight(PVP_HEIGHT)
	pvp.bg = Theme:Fill(pvp, C.transparent)
	pvp.dot = pvp:CreateTexture(nil, "ARTWORK")
	pvp.dot:SetSize(7, 7)
	pvp.dot:SetPoint("LEFT", 10, 0)
	pvp.text = Theme:Text(pvp, "small", "")
	pvp.text:SetPoint("LEFT", pvp.dot, "RIGHT", 7, 0)
	pvp:EnableMouse(true)
	W:AttachTooltip(pvp, "Your PvP status", "Whether enemy players can attack you: PvP ON, or Free-for-all (anyone can attack you), or a Sanctuary (no PvP here). When the flag is wearing off, how long until it's gone. Hide it in Settings > Nearby window.")
	local elapsed = PVP_UPDATE_SECONDS
	pvp:SetScript("OnUpdate", function(_, delta)
		elapsed = elapsed + delta
		if elapsed >= PVP_UPDATE_SECONDS then
			elapsed = 0
			private.UpdatePvP()
		end
	end)
	private.pvp = pvp

	-- The zone's fight layer, under the PvP status: placed and shown at layout, out of combat
	local layer = CreateFrame("Frame", nil, frame)
	layer:SetPoint("TOPLEFT", 1, -HEADER + 2)
	layer:SetPoint("TOPRIGHT", -1, -HEADER + 2)
	layer:SetHeight(LAYER_HEIGHT)
	Theme:Fill(layer, { C.gold[1], C.gold[2], C.gold[3], 0.12 })
	layer.dot = layer:CreateTexture(nil, "ARTWORK")
	layer.dot:SetSize(7, 7)
	layer.dot:SetPoint("LEFT", 10, 0)
	layer.dot:SetColorTexture(C.gold[1], C.gold[2], C.gold[3], 1)
	layer.text = Theme:Text(layer, "small", "")
	layer.text:SetPoint("LEFT", layer.dot, "RIGHT", 7, 0)
	layer.text:SetPoint("RIGHT", -8, 0)
	layer.text:SetJustifyH("LEFT")
	layer.text:SetWordWrap(false)
	-- Hop: onto the zone's target layer, the fight's, when we're not on it (Shard); Stay while holding
	-- the hop's group
	layer.hop = W:Button(layer, "Hop", "chip", 44, 16, function()
		local why = Wanted.Shard:Holding() and Wanted.Shard:Stay() or Wanted.Shard:Hop()
		if why then
			Wanted:Print("%s", why)
		end
	end)
	layer.hop.label:SetFontObject(Wanted.Theme.Fonts.small)
	layer.hop:SetPoint("RIGHT", -4, 0)
	W:AttachTooltip(layer.hop, "Hop to the fight's layer", "The fight is on another copy of this zone. Hop asks a Wanted player of your side on that layer for a group invite: your addon accepts it, holds the group so the move sticks, then leaves it, unless you click Stay. One hop every ten minutes; not in a fight, while dead, or in a group.")
	layer.hop:Hide()
	layer:Hide()
	private.layer = layer

	-- Scroll with the wheel (not in combat: the rows are secure and can't be re-pointed then)
	frame:EnableMouseWheel(true)
	frame:SetScript("OnMouseWheel", function(_, delta)
		-- Shift + wheel sizes the window, not in combat (Shift may be held or bound to something then); the plain wheel
		-- scrolls
		if IsShiftKeyDown() then
			if not InCombatLockdown() then
				private.StepScale(delta)
			end
			return
		end
		if InCombatLockdown() then
			return
		end
		private.offset = max(0, private.offset - delta * 3)
		Nearby:Refresh()
	end)
	private.footer = Theme:Text(frame, "tiny", "")
	private.footer:SetPoint("BOTTOMLEFT", 10, FOOTER_GAP)
	private.footer:SetWidth(WIDTH - 20)
	-- Wrapping stays on: with it off the client puts the whole footer on one line, ignoring line breaks. The
	-- class lines are built three classes long, short enough never to wrap themselves.
	private.footer:SetWordWrap(true)
	private.footer:SetJustifyV("BOTTOM")
	private.footer:SetSpacing(2)
	-- Call for help: always there on the Nearby tab (the window can't change size in combat, when it's needed)
	private.help = W:Button(frame, "Call for help", "danger", WIDTH - 12, 24, function(self)
		-- The hover tooltip would sit over the enemy rows while choosing
		GameTooltip:Hide()
		Wanted.EnemyMenu:ShowHelpMenu(private.help)
	end)
	W:AttachTooltip(private.help, "Call for help", "Where you are and who's around, for Local Defense (typed into your chat box: press Enter to send), your party or raid, or your guild.")
	-- Emote favourites and the "..." pop-out, above Call for help (macro buttons: made now, out of combat)
	local emoteWidth = floor((WIDTH - 12 - (EMOTE_COLUMNS - 1) * EMOTE_GAP) / EMOTE_COLUMNS)
	private.emoteButtons = {}
	for i = 1, Wanted.Emotes.MAX_FAVOURITES do
		private.emoteButtons[i] = Wanted.Emotes:CreateButton(frame, emoteWidth)
		private.emoteButtons[i]:Hide()
	end
	private.emoteMore = Wanted.Emotes:CreateMoreButton(frame, emoteWidth)
	private.emoteMore:Hide()
	private.emoteWidth = emoteWidth
	private.footerLine = Theme:Line(frame)
	private.footerLine:SetPoint("LEFT", 1, 0)
	private.footerLine:SetPoint("RIGHT", -1, 0)
	private.footerLine:SetPoint("BOTTOM", private.footer, "TOP", 0, FOOTER_GAP / 2)
	private.empty = Theme:Text(frame, "small", "", C.faint)
	private.empty:SetPoint("TOP", 0, -private.Header() - 14)
	private.empty:SetJustifyH("CENTER")

	for i = 1, MAX_ROWS do
		private.rows[i] = private.CreateRow(frame, i)
	end
	private.frame = frame
end

---Places a row for normal (two lines) or compact (one line) layout. Out of combat only.
---Height above the first row: the title bar and tabs, and the PvP strip when it's shown.
function private.Header()
	return HEADER + (private.Show().pvp ~= false and PVP_HEIGHT or 0) + (private.layerShown and LAYER_HEIGHT or 0)
end

---What a row's layout depends on, so a change re-lays it.
function private.LayoutKey(compact)
	return (compact and "c" or "n")..(private.Show().icon and "i" or "")..(private.Show().pvp ~= false and "p" or "")..(private.layerShown and "r" or "")
end

---The layer line's text and its button: the hop under way, or the zone's target layer while we're not on it ("The
---fight is on layer 3, you're on 5" with Hop), else that we're on the fight's layer; nil when there's none of that.
---@return string? text
---@return string? button "Hop" or "Stay"
function private.LayerText()
	local Shard = Wanted.Shard
	local text, button = Shard:Line(Shard:Zone())
	if button then
		return Theme:Colorize(text, C.amber), button
	end
	return text and Theme:Colorize(text, C.faint) or nil, nil
end

local function Readable(value)
	if issecretvalue and issecretvalue(value) then
		return nil
	end
	return value
end

---Your own PvP status: sanctuary, free-for-all, flagged (with the countdown when it's wearing off) or not.
---@return string text
---@return table color
---@return boolean? flagged
function Nearby:GetPvPStatus()
	if UnitIsPVPSanctuary and Readable(UnitIsPVPSanctuary("player")) then
		return "Sanctuary", C.blue, false
	elseif UnitIsPVPFreeForAll and Readable(UnitIsPVPFreeForAll("player")) then
		return "Free-for-all PvP", C.red, true
	elseif Readable(UnitIsPVP("player")) then
		if IsPVPTimerRunning and Readable(IsPVPTimerRunning()) then
			local seconds = floor((Readable(GetPVPTimer()) or 0) / 1000)
			return format("PvP ON, off in %d:%02d", floor(seconds / 60), seconds % 60), C.amber, true
		end
		return "PvP ON", C.red, true
	end
	return "PvP off", C.faint, false
end

function private.UpdatePvP()
	local text, color, flagged = Nearby:GetPvPStatus()
	local strip = private.pvp
	strip.text:SetText(text)
	strip.text:SetTextColor(color[1], color[2], color[3])
	strip.dot:SetColorTexture(color[1], color[2], color[3], 1)
	strip.bg:SetColorTexture(color[1], color[2], color[3], flagged and 0.12 or 0)
end

function private.LayoutRow(row, index, compact)
	local showIcon = private.Show().icon
	local height = compact and COMPACT_HEIGHT or ROW_HEIGHT
	row:SetHeight(height)
	row:ClearAllPoints()
	row:SetPoint("TOPLEFT", 1, -private.Header() - (index - 1) * height)
	row:SetPoint("TOPRIGHT", -1, -private.Header() - (index - 1) * height)
	row.name:ClearAllPoints()
	row.right:ClearAllPoints()
	row.icon:ClearAllPoints()
	local textX = showIcon and (compact and 27 or 32) or 10
	if compact then
		row.icon:SetSize(14, 14)
		row.icon:SetPoint("LEFT", 8, 0)
		row.name:SetPoint("LEFT", textX, 0)
		row.right:SetPoint("RIGHT", -8, 0)
		row.sub:Hide()
	else
		row.icon:SetSize(20, 20)
		row.icon:SetPoint("LEFT", 7, 0)
		row.name:SetPoint("TOPLEFT", textX, -4)
		row.right:SetPoint("TOPRIGHT", -8, -5)
		row.sub:ClearAllPoints()
		row.sub:SetPoint("BOTTOMLEFT", textX, 5)
		row.sub:SetWidth(WIDTH - textX - 10)
		row.sub:Show()
	end
	row.compact = compact
	row.layoutKey = private.LayoutKey(compact)
end

function private.CreateRow(parent, index)
	local row = CreateFrame("Button", nil, parent, "SecureActionButtonTemplate")
	row:SetHeight(ROW_HEIGHT)
	row:SetPoint("TOPLEFT", 1, -private.Header() - (index - 1) * ROW_HEIGHT)
	row:SetPoint("TOPRIGHT", -1, -private.Header() - (index - 1) * ROW_HEIGHT)
	-- Act on the mouse release whatever the "cast on key down" setting says: with that setting on, a secure
	-- button otherwise waits for a press that a release-only button never gets, and nothing happens
	row:RegisterForClicks("AnyUp")
	row:SetAttribute("useOnKeyDown", false)
	row:SetAttribute("type1", "macro")
	row:SetAttribute("macrotext1", "")
	-- Shift-click and Ctrl-click are list actions, not targeting
	row:SetAttribute("shift-type1", "")
	row:SetAttribute("ctrl-type1", "")
	-- The player the row targets, and one written in during combat as text only (false when none)
	row.guid, row.textGuid = false, false
	row.bg = Theme:Fill(row, index % 2 == 0 and C.rowAlt or C.transparent)
	-- A faint wash of the player's class colour
	row.tint = row:CreateTexture(nil, "BACKGROUND", nil, 1)
	row.tint:SetAllPoints()
	row.hover = Theme:Fill(row, C.hover, "BACKGROUND")
	-- Everything in the row is shown once, here, and faded in and out from then on: inside a secure button, the
	-- game blocks showing or hiding anything in combat (UNKNOWN() blocked, issue #79)
	row.hover:SetAlpha(0)
	row.bar = row:CreateTexture(nil, "ARTWORK")
	row.bar:SetPoint("TOPLEFT")
	row.bar:SetPoint("BOTTOMLEFT")
	row.bar:SetWidth(3)
	row.icon = row:CreateTexture(nil, "ARTWORK")
	row.icon:SetSize(16, 16)
	row.name = Theme:Text(row, "body", "")
	row.name:SetPoint("TOPLEFT", 30, -4)
	row.name:SetWidth(140)
	row.right = Theme:Text(row, "small", "")
	row.right:SetPoint("TOPRIGHT", -8, -5)
	row.right:SetJustifyH("RIGHT")
	row.sub = Theme:Text(row, "tiny", "")
	row.sub:SetPoint("BOTTOMLEFT", 32, 5)
	row.sub:SetWidth(WIDTH - 42)
	-- Health is a secret value on this client: a status bar can draw it without the addon reading it
	row.health = CreateFrame("StatusBar", nil, row)
	row.health:SetPoint("BOTTOMLEFT", 3, 0)
	row.health:SetPoint("BOTTOMRIGHT", 0, 0)
	row.health:SetHeight(3)
	row.health:SetStatusBarTexture("Interface\\Buttons\\WHITE8X8")
	row.health:SetStatusBarColor(C.green[1], C.green[2], C.green[3], 0.85)
	row.health.bg = row.health:CreateTexture(nil, "BACKGROUND")
	row.health.bg:SetAllPoints()
	row.health.bg:SetColorTexture(0, 0, 0, 0.5)
	-- Shown once, here, and faded in and out from then on: inside a secure button, the game blocks Show and Hide
	-- on it in combat
	row.health:SetAlpha(0)
	row:SetScript("OnEnter", function(self)
		Wanted:Trail("Nearby: row hovered")
		self.hover:SetAlpha(1)
		if self.info then
			GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
			GameTooltip:SetText(Theme:ClassName(self.info.name, self.info.class))
			Wanted.EnemyMenu:AddTooltip(self.info)
			GameTooltip:AddLine(" ")
			GameTooltip:AddLine(self.clickable and "Click: target   Right-click: menu   Shift-click: Kill on Sight" or "Right-click: menu (targeting returns after combat)", C.faint[1], C.faint[2], C.faint[3], true)
			GameTooltip:Show()
		end
	end)
	row:SetScript("OnLeave", function(self)
		self.hover:SetAlpha(0)
		GameTooltip:Hide()
	end)
	row:HookScript("PostClick", function(self, button)
		local info = self.info
		Wanted:Trail("Nearby: row clicked")
		if not info then
			return
		end
		if button == "RightButton" then
			Wanted.EnemyMenu:Show(info)
		elseif IsShiftKeyDown() then
			Enemies:SetKoS(info.guid, info.name, not info.kos)
			Nearby:Refresh()
		elseif IsControlKeyDown() then
			Enemies:SetIgnored(info.guid, info.name, not info.ignored)
			Nearby:Refresh()
		end
	end)
	return row
end

---The macro that targets a player. Names on this client are "First Last"; the lines are tried in turn and
---each only runs while nothing is targeted yet. The name is cleaned here too, so a name saved before names were
---cleaned on the way in can't add a line.
function private.TargetMacro(name)
	name = Wanted.Store:CleanName(name)
	if not name then
		return ""
	end
	local first = strmatch(name, "^(%S+)")
	return table.concat({
		"/cleartarget",
		"/targetexact "..name,
		"/targetexact [noexists] "..gsub(name, " ", "-"),
		"/targetexact [noexists] "..first,
		"/target [noexists] "..name,
	}, "\n")
end



-- ============================================================================
-- Drawing
-- ============================================================================

---Whether the Last hour tab shows only what this client saw itself (the default) or everyone's sightings.
function private.HourMine()
	return private.Show().hourScope ~= "everyone"
end

function private.GetItems(view)
	if view == "hour" then
		return Enemies:GetLastHour(private.HourMine())
	elseif view == "kos" then
		return Enemies:GetKoSList()
	elseif view == "ignore" then
		return Enemies:GetIgnoreList()
	end
	return Enemies:GetNearby(private.Show().sort)
end

-- The Nearby list's orders, as the header's Sort button steps through them
local SORTS = { { key = "threat", label = "Threat" }, { key = "nearest", label = "Nearest" }, { key = "seen", label = "Last seen" } }

---The order shown and the next one: { key, label } each.
function private.Sorts()
	local current = private.Show().sort or "threat"
	for i, s in ipairs(SORTS) do
		if s.key == current then
			return s, SORTS[i % #SORTS + 1]
		end
	end
	return SORTS[1], SORTS[2]
end

function Nearby:Refresh()
	if not private.frame then
		return
	end
	local view = private.Settings().tab or "nearby"
	-- The Sort button says the order shown, on the Nearby tab only
	if private.sort then
		private.sort:SetText((private.Sorts()).label)
		private.sort:SetShown(view == "nearby")
		private.title:SetPoint("RIGHT", view == "nearby" and private.sort or (view == "hour" and private.scope or private.clear), "LEFT", -4, 0)
	end
	if private.scope then
		private.scope:SetText(private.HourMine() and "Mine" or "Everyone")
		private.scope:SetShown(view == "hour")
	end
	local t0 = Wanted.DEV and debugprofilestop()
	local items = private.GetItems(view)
	local t1 = t0 and debugprofilestop()
	local inCombat = InCombatLockdown()
	local label = VIEWS[1].label
	for _, v in ipairs(VIEWS) do
		if v.key == view then
			label = v.label
		end
	end
	-- Just the count: "(2 in sight)" didn't fit beside the buttons, and shaded rows already show who's gone
	-- The count alone on the Nearby tab (the tab under it says Nearby, beside the Sort button); elsewhere the view's name
	-- too when there's room beside the buttons
	local count = Theme:Colorize(tostring(#items), C.muted)
	Theme:FitText(private.title, private.title:GetWidth(), view == "nearby" and { count } or { format("%s  %s", label, count), count })
	private.mute:SetText(Wanted.Alerts:IsMuted() and "Muted" or "Sound")
	private.mute:SetStyle(Wanted.Alerts:IsMuted() and "danger" or "ghost")
	private.tabs:Select(view, true)
	private.empty:SetText(#items == 0 and EMPTY_TEXT[view == "hour" and private.HourMine() and "hourMine" or view] or "")
	local layerText, hopButton = private.LayerText()
	if private.layerShown and layerText then
		-- Shown until the next layout: in a fight the line keeps its last text rather than leave a gap
		private.layer.text:SetText(layerText)
	end

	if inCombat then
		-- Rows keep their players; new players only fill empty rows, as text (not clickable until combat ends)
		Wanted:Trail("Nearby: redraw in combat")
		private.pendingLayout = true
		local byGuid = {}
		for _, info in ipairs(items) do
			byGuid[info.guid] = info
		end
		local placed = {}
		for _, row in ipairs(private.rows) do
			local guid = row.guid or row.textGuid
			if guid and byGuid[guid] then
				private.Draw(row, byGuid[guid])
				placed[guid] = true
			elseif guid then
				-- A text row whose player left is free for the next one
				Wanted:Trail("Nearby: row emptied in combat")
				row.textGuid = false
				private.Draw(row, nil)
			end
		end
		for _, info in ipairs(items) do
			if not placed[info.guid] then
				for _, row in ipairs(private.rows) do
					if not row.guid and not row.textGuid then
						Wanted:Trail("Nearby: row filled in combat")
						row.textGuid = info.guid
						private.Draw(row, info)
						break
					end
				end
			end
		end
		private.NoteSplit(t0, t1, #items)
		return
	end

	Wanted:Trail("Nearby: layout")
	private.pendingLayout = false
	local layout = private.Show().layout or "auto"
	local compact = layout == "compact" or (layout == "auto" and #items > COMPACT_ABOVE)
	Theme:Paint(private.frame._bg, C.bg, (C.bg[4] or 1) * (private.Show().opacity or 1))
	local capacity = compact and COMPACT_ROWS or NORMAL_ROWS
	local rowHeight = compact and COMPACT_HEIGHT or ROW_HEIGHT
	private.offset = min(private.offset, max(#items - capacity, 0))
	local numRows = min(max(#items - private.offset, MIN_ROWS), capacity)
	local overflow = #items > capacity
	-- The footer (position and classes) gets the height its text needs, so it never runs into the rows
	private.footer:SetText(overflow and private.FooterText(items, capacity) or "")
	private.footerLine:SetShown(overflow)
	local footerHeight = overflow and (ceil(private.footer:GetStringHeight()) + FOOTER_GAP * 2) or 8
	local showHelp = view == "nearby"
	private.help:SetShown(showHelp)
	if showHelp then
		private.help:ClearAllPoints()
		private.help:SetPoint("BOTTOM", 0, footerHeight)
		footerHeight = footerHeight + HELP_HEIGHT
	end
	footerHeight = footerHeight + private.LayoutEmotes(showHelp, footerHeight)
	private.pvp:SetShown(private.Show().pvp ~= false)
	private.layerShown = layerText ~= nil
	private.layer:SetShown(private.layerShown)
	local hopping = hopButton ~= nil
	private.layer.hop:SetShown(hopping)
	private.layer.hop:SetText(hopButton or "Hop")
	local anchor = hopping and private.layer.hop or private.layer
	private.layer.text:SetPoint("RIGHT", anchor, anchor ~= private.layer and "LEFT" or "RIGHT", anchor ~= private.layer and -4 or -8, 0)
	if layerText then
		private.layer:ClearAllPoints()
		private.layer:SetPoint("TOPLEFT", 1, -private.Header() + LAYER_HEIGHT + 2)
		private.layer:SetPoint("TOPRIGHT", -1, -private.Header() + LAYER_HEIGHT + 2)
		private.layer.text:SetText(layerText)
	end
	private.empty:ClearAllPoints()
	private.empty:SetPoint("TOP", 0, -private.Header() - 14)
	private.frame:SetHeight(private.Header() + numRows * rowHeight + footerHeight)
	local relaid = 0
	for i, row in ipairs(private.rows) do
		if row.layoutKey ~= private.LayoutKey(compact) then
			private.LayoutRow(row, i, compact)
			relaid = relaid + 1
		end
		local info = items[i + private.offset]
		row.textGuid = false
		row.guid = info and info.guid or false
		local macro = info and private.TargetMacro(info.name) or ""
		if row:GetAttribute("macrotext1") ~= macro then
			row:SetAttribute("macrotext1", macro)
		end
		row.clickable = info ~= nil
		private.Draw(row, info)
		row:SetShown(i <= numRows)
	end
	private.NoteSplit(t0, t1, numRows, relaid)
end

---Development builds: how a refresh's time split between working out the list and drawing the rows.
function private.NoteSplit(t0, t1, rows, relaid)
	if t0 then
		private.split = { list = t1 - t0, draw = debugprofilestop() - t1, rows = rows, relaid = relaid }
	end
end

---Places the emote favourites and "..." in rows above Call for help (Nearby tab, emotes on), or hides them.
---Out of combat only. Returns the height they take. Only laid out again when something changed: doing it at every
---refresh made new texts and tooltips for every emote, several times a second in a fight.
function private.LayoutEmotes(show, bottom)
	show = show and Wanted.Emotes:IsEnabled()
	local changes, state = Wanted.Emotes:GetChanges()
	local last = private.emoteLayout
	if last and last.show == show and last.bottom == bottom and last.changes == changes and last.state == state then
		return last.height
	end
	local height = private.PlaceEmotes(show, bottom)
	private.emoteLayout = { show = show, bottom = bottom, changes = changes, state = state, height = height }
	return height
end

function private.PlaceEmotes(show, bottom)
	local Emotes = Wanted.Emotes
	local favourites = show and Emotes:GetFavourites() or {}
	for i, button in ipairs(private.emoteButtons) do
		Emotes:SetButtonEmote(button, favourites[i])
		button:SetShown(favourites[i] ~= nil)
	end
	private.emoteMore:SetShown(show)
	if not show then
		Emotes:HideFlyout()
		return 0
	end
	Emotes:LayoutFlyout()
	local slots = #favourites + 1
	local rows = ceil(slots / EMOTE_COLUMNS)
	local step = Emotes.BUTTON_HEIGHT + EMOTE_GAP
	for i = 1, slots do
		local button = i <= #favourites and private.emoteButtons[i] or private.emoteMore
		local column, row = (i - 1) % EMOTE_COLUMNS, floor((i - 1) / EMOTE_COLUMNS)
		button:ClearAllPoints()
		button:SetPoint("BOTTOMLEFT", 6 + column * (private.emoteWidth + EMOTE_GAP), bottom + 2 + (rows - 1 - row) * step)
	end
	return rows * step + 2
end

---Fades a row's contents: full strength for someone in sight, shaded once they're gone. The row itself is
---a secure button, so the fade goes on its regions rather than the row.
function private.SetFade(row, alpha)
	for _, region in ipairs({ row.name, row.right, row.sub, row.bar, row.tint }) do
		region:SetAlpha(alpha)
	end
	row.fade = alpha
	private.ShowIcon(row, row.iconShown)
	private.ShowHealth(row, row.healthShown)
end

---Shows or hides a row's class icon by its alpha, never Show or Hide (blocked in combat inside a secure button).
function private.ShowIcon(row, shown)
	row.iconShown = shown
	row.icon:SetAlpha(shown and (row.fade or 1) or 0)
end

---Shows or hides a row's health bar by its alpha, never Show or Hide (blocked in combat inside a secure button).
function private.ShowHealth(row, shown)
	if shown ~= row.healthShown then
		Wanted:Trail(shown and "Nearby: health bar shown" or "Nearby: health bar faded out")
	end
	row.healthShown = shown
	row.health:SetAlpha(shown and (row.fade or 1) or 0)
end

---"11-26 of 38. Wheel to scroll." plus the classes, so a big group is visible even when not all listed.
function private.FooterText(items, capacity)
	local first = private.offset + 1
	local last = min(private.offset + capacity, #items)
	local classes = {}
	for _, info in ipairs(items) do
		local class = info.class or "?"
		classes[class] = (classes[class] or 0) + 1
	end
	local list = {}
	for class, count in pairs(classes) do
		tinsert(list, { class = class, count = count })
	end
	sort(list, function(a, b) return a.count > b.count end)
	-- Three classes a line, laid out here: left to the text's own wrapping, a count and its class could land on
	-- different lines
	local lines, line = {}, {}
	for i = 1, min(#list, 6) do
		local entry = list[i]
		tinsert(line, Theme:ClassName(entry.count.." "..Theme:ClassLabel(entry.class ~= "?" and entry.class or nil), entry.class))
		if #line == 3 then
			tinsert(lines, table.concat(line, "  "))
			line = {}
		end
	end
	if #line > 0 then
		tinsert(lines, table.concat(line, "  "))
	end
	local scroll = InCombatLockdown() and " Scroll after combat." or ""
	return format("%d-%d of %d.%s\n%s", first, last, #items, scroll, table.concat(lines, "\n"))
end

function private.Draw(row, info)
	row.info = info
	local show = private.Show()
	if not info then
		row.name:SetText("")
		row.right:SetText("")
		row.sub:SetText("")
		row.bar:SetColorTexture(0, 0, 0, 0)
		row.tint:SetColorTexture(0, 0, 0, 0)
		private.ShowHealth(row, false)
		row.iconShown = false
		private.SetFade(row, 1)
		return
	end
	-- The icon stays shown (SetClassIcon only shows it) and fades in and out with iconShown, set before SetFade
	row.iconShown = show.icon and info.class ~= nil
	if row.iconShown then
		Theme:SetClassIcon(row.icon, info.class)
	end
	local classColor = info.class and RAID_CLASS_COLORS and RAID_CLASS_COLORS[info.class]
	if show.targeting and info.targetingMe then
		-- Someone targeting you stands out from the whole list
		row.tint:SetColorTexture(C.red[1], C.red[2], C.red[3], 0.28)
	elseif show.tint and classColor then
		row.tint:SetColorTexture(classColor.r, classColor.g, classColor.b, 0.14)
	else
		row.tint:SetColorTexture(0, 0, 0, 0)
	end
	local now = GetServerTime()
	local name = Theme:ClassName(info.name, info.class)
	if show.targeting and info.targetingMe then
		name = Theme:Colorize("> ", C.red)..name
	end
	row.name:SetText(name)
	-- Right side: bounty, then level and class
	local rightParts = {}
	if show.bounty and info.bounty > 0 then
		tinsert(rightParts, Theme:Colorize(Wanted.Bounties:FormatMoney(info.bounty), C.gold))
	end
	if info.outlaw then
		tinsert(rightParts, Theme:Colorize(info.outlaw.rank, C.amber))
	end
	local rankTag = Wanted.Ranks:NearbyTag(info.name)
	if rankTag then
		tinsert(rightParts, Theme:Colorize(rankTag, C.gold))
	end
	if row.compact and show.state and info.nearby and not info.inSight and not info.active then
		tinsert(rightParts, Theme:Colorize(format("%ds", info.goneFor or 0), C.faint))
	end
	local levelText = ""
	if show.level then
		levelText = info.level and tostring(info.level) or (info.skull and "??" or "")
	end
	if show.className and not row.compact and info.class then
		levelText = strtrim(levelText.." "..Theme:ClassLabel(info.class))
	end
	if levelText ~= "" then
		tinsert(rightParts, levelText)
	end
	row.right:SetText(table.concat(rightParts, "  "))
	-- Second line
	local sub = {}
	if show.state then
		if info.nearby then
			if info.active then
				tinsert(sub, Theme:Colorize("active", C.green))
			elseif info.visible then
				tinsert(sub, Theme:Colorize("in sight", C.blue))
			elseif info.inSight then
				-- Out of view, so they can't be clicked, but likely still around
				tinsert(sub, Theme:Colorize("nearby", C.blue))
			else
				tinsert(sub, Theme:Colorize(format("not seen for %ds", info.goneFor or 0), C.faint))
			end
		elseif info.lastSeen then
			tinsert(sub, Theme:Ago(now - info.lastSeen))
		end
	end
	if info.stealthed then
		tinsert(sub, Theme:Colorize(strlower(info.stealthKind or "stealth"), C.amber))
	end
	if show.kos and info.kos then
		tinsert(sub, Theme:Colorize(info.reason and ("KoS: "..info.reason) or "Kill on Sight", C.red))
	end
	if show.guild and info.guild then
		tinsert(sub, "<"..info.guild..">")
	end
	if show.record and (info.wins > 0 or info.losses > 0) then
		tinsert(sub, format("%d-%d", info.wins, info.losses))
	end
	row.sub:SetText(table.concat(sub, "  "))
	local stateColor = info.active and C.green or ((info.inSight or not info.nearby) and C.blue) or C.faint
	local barColor = (show.kos and info.kos and C.red) or (show.bounty and info.bounty > 0 and C.gold) or (info.outlaw and C.amber) or stateColor
	row.bar:SetColorTexture(barColor[1], barColor[2], barColor[3], barColor[4] or 1)
	-- Out of sight on the Nearby list: shaded until they're back or dropped
	private.SetFade(row, (show.fade and info.nearby and not info.inSight and not info.active) and 0.4 or 1)
	-- Only while the unit token still points at this player
	local unit = info.unit
	-- In instances the game keeps GUIDs secret, and comparing one is an error: Readable makes it nil
	if show.health and info.nearby and info.inSight and unit and Readable(UnitGUID(unit)) == info.guid then
		-- The minimum sits below 0, so a target just killed never puts the bar at its minimum, where the game can
		-- hide the fill itself: a hide inside a secure button that combat blocks (issue #79, not confirmed in game)
		row.health:SetMinMaxValues(-1, UnitHealthMax(unit))
		row.health:SetValue(UnitHealth(unit))
		private.ShowHealth(row, true)
	else
		private.ShowHealth(row, false)
	end
end

Wanted:RegisterCommand("nearby", "Shows or hides the Nearby window.", function()
	Nearby:Toggle()
end)
