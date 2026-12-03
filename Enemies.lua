-- Wanted: enemy awareness. Keeps the Nearby list (enemy players seen in the last minute or so, with the
-- ones acting right now marked active), the Kill on Sight and Ignore lists with reasons, and per-enemy
-- statistics: how often seen, wins (your kills of them) and losses (their kills of you).
--
-- The combat log is closed on this client, so enemies are seen through unit tokens: nameplates, target,
-- focus and mouseover, scanned when they appear and once a second while they stay. Their spell casts
-- reveal stealth. Losses come from the death recap, or failing that from the one enemy who had you
-- targeted when you died.

local _, Wanted = ...
local Enemies = Wanted:NewModule("Enemies")
local Store = Wanted.Store
local private = {
	frame = CreateFrame("Frame"),
	nearby = {}, -- guid -> entry
	plates = {}, -- nameplate unit -> true
	targetingMe = {}, -- guid -> time they last had us targeted
	recentCasts = {}, -- guid..spell -> time
	tokens = {}, -- unit token -> { guid, t } the enemy last seen on it, and when (or when its nameplate went)
	removals = {}, -- times of recent nameplate removals (many at once is a loading screen, not stealth)
	lastShared = {}, -- guid -> time we last shared a sighting of them
	newShared = {}, -- sender -> { minute, count } players never seen here their shared sightings added this minute
	targeters = {}, -- guid -> true for enemies targeting us now
	described = {}, -- guid -> the description GetNearby last gave, filled again in place
	lastRecapId = nil,
	listeners = {},
	playerFaction = nil,
}
local SCAN_SECONDS = 1
local EMPTY = {} -- read-only stand-in for a player or statistics not known yet
-- A cast that makes the caster invisible (Vanish, Stealth) arrives when their unit no longer resolves; it's
-- put down to whoever was on that token this recently
local TOKEN_GRACE_SECONDS = 2
-- The game doesn't report Stealth or Vanish at all (not even as a hidden cast): the player's nameplate just
-- goes, and if they were your target, the target is dropped too. A nameplate also goes when the camera turns
-- away or a wall is in the way (the target stays), and both go when someone walks out of view (far away). So
-- only your target counts: nameplate and target gone together while they were within 28 yards and alive.
-- What it was is guessed from who they are.
local CLOSE_DISTANCE_INDEX = 4 -- CheckInteractDistance: within about 28 yards
local CLOSE_FRESH_SECONDS = 1.5 -- "within 28 yards" from the last scan still counts this long
-- The Nearby window's "Nearest" order counts an enemy as close for this long after a scan found them within 28 yards
local NEAR_SECONDS = 10
local VANISH_SETTLE_SECONDS = 0.2 -- nameplates that go together (loading screen, your own teleport) aren't stealth
local MASS_REMOVAL = 3
local STEALTH_REPEAT_SECONDS = 3 -- one alarm per stealth, however many signs of it arrive
local CAST_REPEAT_SECONDS = 1 -- one cast is reported once for every token pointing at the caster, within this long
local CAST_BAR_GRACE_SECONDS = 1.5 -- a cast bar that just ended (Hearthstone, a teleport) explains a vanish
-- Only someone seen acting (casting, or targeting us) this recently is guessed to have stealthed: anyone else going
-- from view close by more likely logged off, zoned or phased
local STEALTH_ACTIVE_SECONDS = 30
local ACTIVE_SECONDS = 10 -- seen acting this recently counts as active
-- Nameplates only exist while a player is on screen, so turning the camera away or stepping behind a wall
-- hides someone who is still around: they count as in sight for a while after the last sighting (settings:
-- inSight), then show shaded (settings: timeout), then leave the list
local DEFAULT_IN_SIGHT = 60
-- On screen now (a unit token showed them in the last scan, so they can be clicked): "in sight". Out of view
-- but seen within the in-sight setting: "nearby".
local VISIBLE_SECONDS = SCAN_SECONDS + 1.5
local DEFAULT_SHADED = 30
local TARGETER_SECONDS = 2.2 -- seen targeting us within this long counts as targeting us now
local LAST_HOUR = 3600
local TARGETING_WINDOW = 6 -- had us targeted within this long before we died
local SHARE_EVERY = 120 -- seconds between shared sightings of the same enemy
local MAX_ZONE_BYTES = 64 -- a shared sighting's zone name longer than this isn't one
local MAX_NEW_SHARED_PER_MINUTE = 40 -- players never seen here that one sender's shared sightings may add a minute
local STORE_EVERY = 5 -- seconds between updates of a nearby enemy's saved record
local RECAP_DELAYS = { 0.5, 2 }
-- Stealth-type abilities by spell id (all ranks); names catch anything the client renumbered
local STEALTH_SPELLS = {
	[1784] = "Stealth", [1785] = "Stealth", [1786] = "Stealth", [1787] = "Stealth",
	[1856] = "Vanish", [1857] = "Vanish", [26889] = "Vanish",
	[5215] = "Prowl", [6783] = "Prowl", [9913] = "Prowl",
	[58984] = "Shadowmeld", [20580] = "Shadowmeld",
	[66] = "Invisibility",
}
local STEALTH_NAMES = { Stealth = true, Vanish = true, Prowl = true, Shadowmeld = true, Invisibility = true }



-- ============================================================================
-- Lifecycle
-- ============================================================================

function Enemies:OnLoad()
	local db = Wanted.db
	db.kos = db.kos or {}
	db.ignore = db.ignore or {}
	db.enemyStats = db.enemyStats or {}
	private.PruneStats(db.enemyStats, db.kos)
end

-- Enemies only ever seen (no fight either way) are dropped from the statistics after this long unseen, then the
-- least recently seen past STATS_MAX. Wins and losses (nemesis and rivals) and Kill on Sight are kept.
Enemies.STATS_MAX = 5000
local STATS_DAYS = 30

function private.PruneStats(allStats, kos)
	local cutoff = GetServerTime() - STATS_DAYS * 86400
	local function SeenOnly(guid, stats)
		return type(stats) ~= "table" or ((stats.wins or 0) == 0 and (stats.losses or 0) == 0 and not kos[guid])
	end
	local dropped, count = 0, 0
	for guid, stats in pairs(allStats) do
		if SeenOnly(guid, stats) and (type(stats) ~= "table" or (stats.last or 0) < cutoff) then
			allStats[guid] = nil
			dropped = dropped + 1
		elseif SeenOnly(guid, stats) then
			count = count + 1
		end
	end
	if count > Enemies.STATS_MAX then
		local list = {}
		for guid, stats in pairs(allStats) do
			if SeenOnly(guid, stats) then
				tinsert(list, guid)
			end
		end
		sort(list, function(a, b) return (allStats[a].last or 0) > (allStats[b].last or 0) end)
		for i = Enemies.STATS_MAX + 1, #list do
			allStats[list[i]] = nil
			dropped = dropped + 1
		end
	end
	if dropped > 0 then
		Wanted:Log("Enemies: dropped %d enemies only ever seen, not for %d days or past the %d most recent", dropped, STATS_DAYS, Enemies.STATS_MAX)
	end
end

function Enemies:OnEnable()
	private.playerFaction = UnitFactionGroup("player")
	for _, event in ipairs({ "NAME_PLATE_UNIT_ADDED", "NAME_PLATE_UNIT_REMOVED", "PLAYER_TARGET_CHANGED", "UPDATE_MOUSEOVER_UNIT", "PLAYER_FOCUS_CHANGED", "UNIT_SPELLCAST_SUCCEEDED", "UNIT_SPELLCAST_STOP", "PLAYER_DEAD", "UNIT_TARGET" }) do
		private.frame:RegisterEvent(event)
	end
	private.frame:SetScript("OnEvent", Wanted:Timed("Enemies events", private.OnEvent))
	-- A recap from before a /reload is an old death's, not the next one's
	private.lastRecapId = private.RecapId()
	C_Timer.NewTicker(SCAN_SECONDS, Wanted:Timed("Enemies scan", private.Tick))
	if TooltipDataProcessor and Enum and Enum.TooltipDataType then
		TooltipDataProcessor.AddTooltipPostCall(Enum.TooltipDataType.Unit, private.OnTooltipUnit)
	end
end

function Enemies:Status()
	local nearby = 0
	for _ in pairs(private.nearby) do
		nearby = nearby + 1
	end
	return format("Enemies: %d nearby, %d on Kill on Sight, %d ignored.", nearby, Enemies:Count(Wanted.db.kos), Enemies:Count(Wanted.db.ignore))
end

function Enemies:Count(tbl)
	local n = 0
	for _ in pairs(tbl) do
		n = n + 1
	end
	return n
end

---Registers a function called as (event, entry) for "new", "update", "removed", "stealth", "shared".
function Enemies:OnChange(func)
	tinsert(private.listeners, func)
end

local function Fire(event, entry)
	for _, func in ipairs(private.listeners) do
		func(event, entry)
	end
end

function private.Settings()
	return Wanted.db.settings.detect
end

function private.Readable(value)
	if value == nil or (issecretvalue and issecretvalue(value)) then
		return nil
	end
	return value
end



-- ============================================================================
-- Events
-- ============================================================================

function private.OnEvent(_, event, arg1, _, arg3)
	if event == "NAME_PLATE_UNIT_REMOVED" then
		-- Forgotten wherever it goes (no unit is read for that), so the scan never asks about a token that went inside
		private.plates[arg1] = nil
	end
	if Wanted:InInstance() and event ~= "PLAYER_DEAD" then
		-- No unit in an instance is read: their identity is secret there, and nothing there is world PvP (a
		-- battleground's enemies, a mind-controlled party member)
		return
	end
	if not private.Settings().enabled then
		return
	end
	if event == "NAME_PLATE_UNIT_ADDED" then
		private.plates[arg1] = true
		private.Scan(arg1)
	elseif event == "NAME_PLATE_UNIT_REMOVED" then
		private.OnPlateRemoved(arg1)
	elseif event == "PLAYER_TARGET_CHANGED" then
		private.Scan("target")
	elseif event == "UPDATE_MOUSEOVER_UNIT" then
		private.Scan("mouseover")
	elseif event == "PLAYER_FOCUS_CHANGED" then
		private.Scan("focus")
	elseif event == "UNIT_SPELLCAST_SUCCEEDED" then
		private.OnCast(arg1, arg3)
	elseif event == "UNIT_SPELLCAST_STOP" then
		private.OnCastBarEnd(arg1)
	elseif event == "PLAYER_DEAD" then
		private.OnPlayerDead()
	elseif event == "UNIT_TARGET" then
		-- An enemy changed target: check at once rather than on the next scan
		if arg1 == "target" or arg1 == "focus" or (type(arg1) == "string" and strfind(arg1, "^nameplate%d+$")) then
			private.Scan(arg1)
			private.UpdateTargeters()
		end
	end
end

---Who has us targeted right now (seen doing so in the last couple of seconds), and tells listeners when that
---changes: "targeted" with the new list, and "newTargeter" for each enemy who just started.
function private.UpdateTargeters()
	local now = GetTime()
	local current = {}
	local changed = false
	for guid, entry in pairs(private.nearby) do
		if entry.targetingMe and now - entry.targetingMe < TARGETER_SECONDS then
			current[guid] = true
			if not private.targeters[guid] then
				changed = true
				Fire("newTargeter", entry)
			end
		end
	end
	for guid in pairs(private.targeters) do
		if not current[guid] then
			changed = true
		end
	end
	private.targeters = current
	if changed then
		Fire("targeted", nil)
	end
end

---The enemies targeting us now, as Describe() results, Kill on Sight and bounty targets first.
---@return table[]
function Enemies:GetTargeters()
	local list = {}
	for guid in pairs(private.targeters) do
		tinsert(list, Enemies:Describe(guid))
	end
	-- Most dangerous first: Kill on Sight and bounty targets, then anyone casting, then by level. Distance would
	-- be better, but this client doesn't tell addons how far away an enemy player is.
	local function Rank(d)
		if d.kos or d.bounty > 0 then
			return 0
		end
		return d.active and 1 or 2
	end
	sort(list, function(a, b)
		local ar, br = Rank(a), Rank(b)
		if ar ~= br then
			return ar < br
		end
		if (a.level or 0) ~= (b.level or 0) then
			return (a.level or 0) > (b.level or 0)
		end
		return a.name < b.name
	end)
	return list
end

function private.Tick()
	private.Prune(GetTime())
	if not private.Settings().enabled then
		return
	end
	if Wanted:InInstance() then
		-- No unit is read in an instance (see OnEvent); the nameplates seen before are gone by the time we're out
		wipe(private.plates)
		return
	end
	for unit in pairs(private.plates) do
		if UnitExists(unit) then
			private.Scan(unit)
		else
			private.plates[unit] = nil
		end
	end
	private.Scan("target")
	private.Scan("focus")
	-- Enemies nobody has seen for the in-sight time plus the shaded time leave the Nearby list
	local now = GetTime()
	local timeout = private.InSightSeconds() + (private.Settings().timeout or DEFAULT_SHADED)
	for guid, entry in pairs(private.nearby) do
		if now - entry.lastSeen > timeout then
			private.nearby[guid] = nil
			Fire("removed", entry)
		end
	end
	for guid, t in pairs(private.targetingMe) do
		if now - t > 60 then
			private.targetingMe[guid] = nil
		end
	end
	private.UpdateTargeters()
end



-- ============================================================================
-- Seeing enemies
-- ============================================================================

---Lets go of what's only kept for a moment: casts already reported, when each enemy was last shared, nameplate
---removals. A long session would otherwise keep everyone ever seen.
function private.Prune(now)
	for key, t in pairs(private.recentCasts) do
		if now - t >= CAST_REPEAT_SECONDS then
			private.recentCasts[key] = nil
		end
	end
	for guid, t in pairs(private.lastShared) do
		if now - t > SHARE_EVERY then
			private.lastShared[guid] = nil
		end
	end
	private.PruneRemovals(now)
end

---Drops nameplate removals too old to be part of one going together (OnPlateRemoved).
function private.PruneRemovals(now)
	for i = #private.removals, 1, -1 do
		if now - private.removals[i] > VANISH_SETTLE_SECONDS * 2 then
			tremove(private.removals, i)
		end
	end
end

---Looks at a unit; if it's an enemy player, updates the Nearby list and returns its entry.
function private.Scan(unit)
	if not unit or not private.Readable(UnitExists(unit)) or not private.Readable(UnitIsPlayer(unit)) then
		return nil
	end
	if not private.Readable(UnitIsEnemy("player", unit)) then
		return nil
	end
	-- Hostile for now but of our own faction (a duel, mind control): not an enemy player
	local faction = private.Readable(UnitFactionGroup(unit))
	if faction and faction == private.playerFaction then
		return nil
	end
	local guid = private.Readable(UnitGUID(unit))
	local name = private.Readable(GetUnitName(unit, true))
	if not guid or not name then
		return nil
	end
	if Wanted.db.ignore[guid] then
		return nil
	end
	local now = GetTime()
	local token = private.tokens[unit]
	if token then
		token.guid, token.t = guid, now
	else
		private.tokens[unit] = { guid = guid, t = now }
	end
	local entry = private.nearby[guid]
	local isNew = not entry
	if isNew then
		entry = { guid = guid, firstSeen = now, detected = GetServerTime() }
		-- The sighting before this meeting, kept before the saved record is overwritten below (the tooltip's "Last seen")
		local before, beforeStats = Store:GetPlayer(guid), Enemies:GetStats(guid)
		local at = before and before.lastSeen or beforeStats and beforeStats.last
		if at then
			entry.prev = { t = at, zone = before and before.zone, x = before and before.x, y = before and before.y }
		end
		private.nearby[guid] = entry
	end
	entry.name = name
	entry.unit = unit
	entry.lastSeen = now
	if private.IsClose(unit) then
		entry.closeAt = now -- for telling stealth from walking out of view (OnPlateRemoved)
	end
	local _, class = UnitClass(unit)
	entry.class = private.Readable(class) or entry.class
	local level = private.Readable(UnitLevel(unit))
	entry.level = (level and level > 0) and level or entry.level
	entry.skull = level == -1
	local race, raceFile = UnitRace(unit)
	entry.race = private.Readable(race) or entry.race
	entry.raceFile = private.Readable(raceFile) or entry.raceFile
	entry.guild = Wanted.Recorder:GetUnitGuild(unit) or entry.guild

	local zone, x, y, mapId = Wanted.Recorder:GetPosition()
	entry.zone, entry.x, entry.y, entry.mapId = zone, x, y, mapId
	-- Someone who has us targeted is a likely killer if we die
	local ok, targetsMe = pcall(UnitIsUnit, unit.."target", "player")
	if ok and private.Readable(targetsMe) then
		private.targetingMe[guid] = now
		entry.targetingMe = now
	elseif ok and not (issecretvalue and issecretvalue(targetsMe)) and targetsMe == false then
		-- Seen targeting someone else: they've stopped targeting us (a secret answer is never compared)
		entry.targetingMe = nil
	end
	-- Keep the saved player current (the Last hour list and the map read it), at most every few seconds
	if not entry.lastStored or now - entry.lastStored >= STORE_EVERY then
		entry.lastStored = now
		Store:UpdatePlayer(guid, {
			name = name,
			class = entry.class,
			level = entry.level,
			race = entry.race,
			guild = entry.guild or false,
			faction = faction or (private.playerFaction == "Horde" and "Alliance" or "Horde"),
			zone = zone,
			mapId = mapId,
			x = x,
			y = y,
			ownSeen = GetServerTime(), -- this client's own sighting (a shared one never sets it)
		})
	end
	if isNew then
		local stats = Enemies:GetStats(guid, true)
		stats.detections = (stats.detections or 0) + 1
		stats.first = stats.first or GetServerTime()
		stats.last = GetServerTime()
		stats.name = name
		-- A name waiting to be seen (imported, or typed) goes on Kill on Sight now, so the first alert is that one
		local pending = Wanted.db.kosPending[strlower(name)]
		if pending and not Wanted.db.kos[guid] then
			Enemies:SetKoS(guid, name, true)
			Enemies:SetReason(guid, pending.reason)
			Wanted.db.kosPending[strlower(name)] = nil
			Wanted:Log("Enemies: %s, added by name (%s), is on Kill on Sight now", name, tostring(pending.from))
		end
		Fire("new", entry)
		private.Share(entry)
	else
		Enemies:GetStats(guid, true).last = GetServerTime()
		Fire("update", entry)
		if GetTime() - (private.lastShared[guid] or 0) > SHARE_EVERY then
			private.Share(entry)
		end
	end
	return entry
end

---"Vanish", "Stealth"... for a stealth-type spell, or nil.
function private.StealthKind(spellID)
	local kind = STEALTH_SPELLS[spellID]
	if not kind and C_Spell and C_Spell.GetSpellName then
		local spellName = private.Readable(C_Spell.GetSpellName(spellID))
		kind = spellName and STEALTH_NAMES[spellName] and spellName or nil
	end
	return kind
end

---Whether a unit is within about 28 yards; nil when the game won't say. Not asked in a fight: the client refuses
---CheckInteractDistance then (ADDON_ACTION_BLOCKED, "Interface action failed because of an AddOn", the siege of
---2026-10-16), and a pcall doesn't stop the block; the last answer before the fight stands (closeAt).
function private.IsClose(unit)
	if InCombatLockdown and InCombatLockdown() then
		return nil
	end
	local ok, close = pcall(CheckInteractDistance, unit, CLOSE_DISTANCE_INDEX)
	return ok and private.Readable(close) or nil
end

---A nameplate went. The unit still answers for this moment: if it was your target, close and alive, they may
---have gone into stealth. Decided a moment later, once it's clear the target went too and it wasn't every
---nameplate going at once.
function private.OnPlateRemoved(unit)
	local known = private.tokens[unit]
	local now = GetTime()
	private.PruneRemovals(now)
	tinsert(private.removals, now)
	if not known then
		return
	end
	known.t = now
	local entry = private.nearby[known.guid]
	if not entry or private.Readable(UnitGUID("target")) ~= known.guid or private.Readable(UnitIsDeadOrGhost(unit)) then
		return
	end
	local close = private.IsClose(unit) == true or (entry.closeAt and now - entry.closeAt <= CLOSE_FRESH_SECONDS)
	if not close then
		return
	end
	C_Timer.After(VANISH_SETTLE_SECONDS, function()
		local together = 0
		for i = #private.removals, 1, -1 do
			if GetTime() - private.removals[i] > VANISH_SETTLE_SECONDS * 2 then
				tremove(private.removals, i)
			else
				together = together + 1
			end
		end
		if together >= MASS_REMOVAL or private.Readable(UnitIsDeadOrGhost("player")) or private.Readable(UnitOnTaxi("player")) then
			return
		end
		-- Still targeted means the camera turned or a wall got in the way
		if private.Readable(UnitGUID("target")) == entry.guid then
			return
		end
		private.GuessStealth(entry)
	end)
end

---Raises the stealth alarm for an enemy who vanished close by after being seen acting, named for what their class
---could have used; nothing for a class without a stealth ability (a night elf's Shadowmeld alone is too weak a sign).
function private.GuessStealth(entry)
	local kind = entry.class == "ROGUE" and "Stealth" or entry.class == "DRUID" and "Prowl"
		or entry.class == "MAGE" and "Invisibility" or nil
	local now = GetTime()
	if not kind or (entry.stealthed and now - entry.stealthed < STEALTH_REPEAT_SECONDS) then
		return
	end
	local active = max(entry.lastActive or -math.huge, entry.targetingMe or -math.huge)
	if now - active > STEALTH_ACTIVE_SECONDS then
		return
	end
	if entry.castBarEndAt and now - entry.castBarEndAt <= CAST_BAR_GRACE_SECONDS then
		-- Hearthstone or a teleport finishing, not stealth
		return
	end
	entry.stealthed = now
	entry.stealthKind = kind
	Fire("stealth", entry)
end

---The nearby enemy last seen on a token that no longer resolves, if that was only a moment ago.
function private.LastOnToken(unit)
	local known = private.tokens[unit]
	if not known or GetTime() - known.t > TOKEN_GRACE_SECONDS then
		return nil
	end
	return private.nearby[known.guid]
end

---An enemy's cast bar ended (the spell is hidden): remembered, since one that just finished a Hearthstone or a
---teleport disappears the same way a stealthed one does.
function private.OnCastBarEnd(unit)
	if type(unit) ~= "string" or not (unit == "target" or unit == "focus" or strfind(unit, "^nameplate%d+$")) then
		return
	end
	local entry = private.Scan(unit) or private.LastOnToken(unit)
	if entry then
		entry.castBarEndAt = GetTime()
	end
end

function private.OnCast(unit, spellID)
	if type(unit) ~= "string" or not (unit == "target" or unit == "focus" or unit == "mouseover" or strfind(unit, "^nameplate%d+$")) then
		return
	end
	-- Enemy spells are hidden from addons on Forever (a secret value); a readable one is still checked
	spellID = private.Readable(spellID)
	local entry = private.Scan(unit) or private.LastOnToken(unit)
	if not entry then
		return
	end
	entry.lastActive = GetTime()
	if type(spellID) ~= "number" then
		return
	end
	local key = entry.guid..":"..spellID
	local now = GetTime()
	-- One cast is reported once for every token pointing at the caster
	if private.recentCasts[key] and now - private.recentCasts[key] < CAST_REPEAT_SECONDS then
		return
	end
	private.recentCasts[key] = now
	local kind = private.StealthKind(spellID)
	if kind then
		entry.stealthed = now
		entry.stealthKind = kind
		Fire("stealth", entry)
	end
end



-- ============================================================================
-- Wins and losses
-- ============================================================================

---Enemy statistics (created on demand when create is set).
---@param guid string
---@param create boolean?
---@return table?
function Enemies:GetStats(guid, create)
	local stats = Wanted.db.enemyStats[guid]
	if not stats and create then
		stats = { wins = 0, losses = 0, detections = 0 }
		Wanted.db.enemyStats[guid] = stats
	end
	return stats
end

---Called by the recorder when the player kills an enemy.
---@param guid string
function Enemies:NoteWin(guid)
	local stats = Enemies:GetStats(guid, true)
	stats.wins = (stats.wins or 0) + 1
	stats.lastWin = GetServerTime()
	Wanted:Log("Enemies: win against %s", guid)
end

function private.OnPlayerDead()
	if IsInInstance() then
		return
	end
	-- Dying in a duel to the death: the opponent isn't a killer to warn about. Its recap is noted as read, so a later
	-- death without a recap of its own doesn't take it
	if Wanted.Duels and Wanted.Duels:Involves(UnitGUID("player")) then
		C_Timer.After(RECAP_DELAYS[#RECAP_DELAYS], function() private.lastRecapId = private.RecapId() end)
		return
	end
	-- Take the suspects now: the scan keeps running while we wait for the recap
	local suspects = {}
	local now = GetTime()
	for guid, t in pairs(private.targetingMe) do
		if now - t <= TARGETING_WINDOW then
			tinsert(suspects, guid)
		end
	end
	C_Timer.After(RECAP_DELAYS[1], function() private.ResolveDeath(suspects, 1) end)
end

---The id of the latest death recap, from its link, or nil.
function private.RecapId()
	if not (C_DeathRecap and C_DeathRecap.GetRecapLink) then
		return nil
	end
	local ok, link = pcall(C_DeathRecap.GetRecapLink)
	link = ok and private.Readable(link)
	return type(link) == "string" and tonumber(strmatch(link, "death:(%d+)")) or nil
end

---The killing blow of the latest death recap, as a GUID and name, if it names a player.
function private.KillerFromRecap()
	if not (C_DeathRecap and C_DeathRecap.GetRecapEvents) then
		return nil, "unavailable"
	end
	local id = private.RecapId()
	if id and id == private.lastRecapId then
		return nil, "stale"
	end
	private.lastRecapId = id
	local ok, events = pcall(C_DeathRecap.GetRecapEvents)
	if not ok or type(events) ~= "table" or (issecrettable and issecrettable(events)) then
		return nil, "unreadable"
	end
	local blow = events[1]
	if type(blow) ~= "table" or (issecrettable and issecrettable(blow)) then
		return nil, "empty"
	end
	local sourceGUID = private.Readable(blow.sourceGUID)
	if type(sourceGUID) == "string" and strfind(sourceGUID, "^Player%-") then
		return sourceGUID, "recap"
	end
	-- A hunter's or warlock's pet: its owner, if they and the pet are in view
	if type(sourceGUID) == "string" and strfind(sourceGUID, "^Pet%-") then
		local owner = private.OwnerOf(sourceGUID)
		if owner then
			return owner, "pet"
		end
		return nil, "pet out of view"
	end
	return nil, "not a player"
end

---The enemy player in view who owns the pet with this GUID: the pet must be in view too (a nameplate, the target,
---focus or mouseover), as the game only says who owns a unit it can show.
function private.OwnerOf(petGUID)
	local units = { "target", "focus", "mouseover" }
	if C_NamePlate and C_NamePlate.GetNamePlates then
		local ok, plates = pcall(C_NamePlate.GetNamePlates)
		for _, plate in ipairs(ok and type(plates) == "table" and plates or {}) do
			local unit = plate.namePlateUnitToken
			if type(unit) == "string" then
				tinsert(units, unit)
			end
		end
	end
	local petUnit = nil
	for _, unit in ipairs(units) do
		if private.Readable(UnitGUID(unit)) == petGUID then
			petUnit = unit
			break
		end
	end
	if not petUnit or not UnitIsOwnerOrControllerOfUnit then
		return nil
	end
	for _, unit in ipairs(units) do
		local guid = private.Readable(UnitGUID(unit))
		if unit ~= petUnit and type(guid) == "string" and strfind(guid, "^Player%-") then
			local ok, owns = pcall(UnitIsOwnerOrControllerOfUnit, unit, petUnit)
			if ok and private.Readable(owns) then
				return guid
			end
		end
	end
	return nil
end

function private.ResolveDeath(suspects, attempt)
	local killer, how = private.KillerFromRecap()
	if not killer and how == "stale" and attempt < #RECAP_DELAYS then
		C_Timer.After(RECAP_DELAYS[attempt + 1] - RECAP_DELAYS[attempt], function() private.ResolveDeath(suspects, attempt + 1) end)
		return
	end
	if not killer and how ~= "not a player" and how ~= "stale" and #suspects == 1 then
		-- The recap couldn't say (or names a pet out of view): the one enemy who had us targeted is the likely killer.
		-- Not when it still shows an earlier death: then it hasn't caught up, and may yet name someone else.
		killer, how = suspects[1], how == "pet out of view" and "pet guess" or "targeting"
	end
	Wanted:Log("Enemies: death, killer %s (%s)", tostring(killer), how)
	private.lastDeath = killer and { guid = killer, how = how, t = GetTime() } or nil
	if killer and (how == "recap" or how == "pet") then
		-- The death recap named them, or their pet in view: our own death record names them too (Recorder)
		private.lastKiller = { guid = killer, t = GetTime() }
	end
	if killer then
		local stats = Enemies:GetStats(killer, true)
		stats.losses = (stats.losses or 0) + 1
		stats.lastLoss = GetServerTime()
		local entry = private.nearby[killer]
		Fire("killedby", entry or { guid = killer, name = stats.name or (Store:GetPlayer(killer) or {}).name })
	end
end



-- ============================================================================
-- Kill on Sight and Ignore
-- ============================================================================

function Enemies:IsKoS(guid)
	return guid and Wanted.db.kos[guid] ~= nil
end

function Enemies:IsIgnored(guid)
	return guid and Wanted.db.ignore[guid] ~= nil
end

---@param guid string
---@param name string
---@param on boolean
function Enemies:SetKoS(guid, name, on)
	if on then
		Wanted.db.kos[guid] = Wanted.db.kos[guid] or { name = name, t = GetServerTime() }
		Wanted.db.ignore[guid] = nil
	else
		Wanted.db.kos[guid] = nil
	end
	Fire("lists", nil)
end

---Puts a whole guild on your own Kill on Sight (every member alerts as Kill on Sight), or takes it off.
---@param guild string
---@param on boolean
---@param reason string?
function Enemies:SetKoSGuild(guild, on, reason)
	if type(guild) ~= "string" or guild == "" then
		return
	end
	if on then
		Wanted.db.kosGuilds[guild] = Wanted.db.kosGuilds[guild] or { t = GetServerTime() }
		if reason and reason ~= "" then
			Wanted.db.kosGuilds[guild].reason = reason
		end
	else
		Wanted.db.kosGuilds[guild] = nil
	end
	Fire("lists", nil)
end

-- A typed name: one or two parts (a name and a surname on Forever), each 2 to 12 letters, then an optional "-Realm".
-- Bytes of 128 and up are the letters of accented names in UTF-8; a character counts once however many bytes it has.
local NAME_PART_MIN, NAME_PART_MAX = 2, 12
local MAX_REASON = 80

local function IsNamePart(part)
	if not part or strfind(part, "[^A-Za-z\128-\255]") then
		return false
	end
	local letters = #(gsub(part, "[\128-\191]", ""))
	return letters >= NAME_PART_MIN and letters <= NAME_PART_MAX
end

-- The game spells a name with a capital first letter, accented ones too: a typed lower-case Latin-1 letter
-- (a-grave to thorn, not the division sign) becomes its capital, as the game's names are compared by lower-casing
local function Capitalize(part)
	part = gsub(part, "^\195([\160-\190])", function(second)
		return second == "\183" and nil or "\195"..string.char(second:byte() - 32)
	end)
	return (gsub(part, "^%l", strupper))
end

---Reads a typed player name: "Name", "First Last" or either with "-Realm". Returns the name as the game spells it,
---with a realm only when one was typed, or nil and what is wrong.
---@param text string
---@return string? name
---@return string? err
function Enemies.ParseKoSName(text)
	text = strtrim(type(text) == "string" and text or "")
	if text == "" then
		return nil, "Type a player's name."
	end
	local base, realm = strmatch(text, "^([^%-]+)%-([^%-]+)$")
	if not base then
		if strfind(text, "%-") then
			return nil, "Use Name or Name-Realm, with one dash."
		end
		base = text
	end
	local first, last, extra = strmatch(strtrim(base), "^(%S+)%s*(%S*)%s*(.*)$")
	if extra ~= "" then
		return nil, "A name is one or two words of letters."
	end
	if not IsNamePart(first) or (last ~= "" and not IsNamePart(last)) then
		return nil, format("Names are letters only, %d to %d for each part.", NAME_PART_MIN, NAME_PART_MAX)
	end
	local name = Capitalize(first)..(last ~= "" and (" "..Capitalize(last)) or "")
	if realm then
		realm = gsub(realm, "%s+", "")
		if realm == "" or strfind(realm, "[^%w'\128-\255]") or #realm > 32 then
			return nil, "That realm name isn't one the game uses."
		end
		-- Your own realm is no part of a name the game gives for a player here
		local own = GetNormalizedRealmName and GetNormalizedRealmName()
		if not (own and strlower(own) == strlower(realm)) then
			name = name.."-"..realm
		end
	end
	return name
end

---The name this client can vouch for: the game's own for the player, else the stored one when this client saw them.
---A stored name can be a peer's word even when the game names the player now, so it is never taken on its own.
function private.KnownName(guid, player)
	if type(player) ~= "table" then
		return nil
	end
	return Store:GameName(guid) or (player.ownSeen ~= nil and type(player.name) == "string" and player.name) or nil
end

---The player this client knows by a typed name: nil when none, or nil and why when the name can't be told apart.
---With a realm the whole name must match; without one a name matches in any realm, and a lone first name matches
---when exactly one known player has it (never a guess between several).
---@return string? guid
---@return string? why
function private.FindKnownByName(name)
	local lower = strlower(name)
	local hasRealm = strfind(lower, "%-") ~= nil
	local found, count = nil, 0
	for guid, player in pairs(Wanted.db.players) do
		local known = private.KnownName(guid, player)
		if known then
			local full = strlower(known)
			local nameOnly = strmatch(full, "^([^%-]+)") or full
			local first = strmatch(nameOnly, "^(%S+)")
			if full == lower or (not hasRealm and (nameOnly == lower or (not strfind(lower, " ") and first == lower))) then
				found, count = guid, count + 1
			end
		end
	end
	if count > 1 then
		return nil, "several players you know are called that; target the one you mean"
	end
	return found
end

---Puts a typed player on Kill on Sight. A player Wanted already knows goes on at once; any other waits in
---WantedDB.kosPending and goes on the first time this client sees them itself (never from a peer's sighting).
---@param text string "Name" or "Name-Realm"
---@param reason string?
---@return string? kind "now", "waiting" or "already"; nil when refused
---@return string message what to tell the player
---@return string? guid the player, when known
function Enemies:AddKoSByName(text, reason)
	local name, err = Enemies.ParseKoSName(text)
	if not name then
		return nil, err
	end
	reason = strtrim(type(reason) == "string" and reason or "")
	reason = gsub(reason, "[%c|]", "")
	-- Cut on a character, not in the middle of an accented letter's bytes
	local cut = MAX_REASON
	while cut > 0 and string.byte(reason, cut + 1) and string.byte(reason, cut + 1) >= 128 and string.byte(reason, cut + 1) < 192 do
		cut = cut - 1
	end
	reason = strsub(reason, 1, cut)
	local guid, why = private.FindKnownByName(name)
	if why then
		return nil, format("%s: %s.", name, why)
	end
	if guid then
		local player = Wanted.db.players[guid]
		local known = private.KnownName(guid, player) or name
		if player.faction and player.faction == private.playerFaction then
			return nil, format("%s is on your own faction.", known)
		end
		if Wanted.db.kos[guid] then
			return "already", format("%s is already on Kill on Sight.", Wanted.db.kos[guid].name or name), guid
		end
		Enemies:SetKoS(guid, known, true)
		Enemies:SetReason(guid, reason)
		return "now", format("%s is on Kill on Sight.", known), guid
	end
	-- A lone first name would wait for a sighting it can never match: unseen players need both parts
	if not strfind((gsub(name, "%-.*$", "")), " ") then
		return nil, "Type the first and last name."
	end
	local key = strlower(name)
	if Wanted.db.kosPending[key] then
		return "already", format("%s is already waiting to be seen.", name)
	end
	Wanted.db.kosPending[key] = { name = name, reason = reason ~= "" and reason or nil, t = GetServerTime(), from = "typed" }
	Fire("lists", nil)
	return "waiting", format("%s isn't known to Wanted yet. They go on Kill on Sight the first time you see them.", name)
end

---Removes a name waiting to be seen.
---@param key string the lower-case name
function Enemies:RemovePending(key)
	Wanted.db.kosPending[key] = nil
	Fire("lists", nil)
end

---The names waiting to be seen, as rows for the Kill on Sight list.
---@return table[]
function Enemies:GetPending()
	local list = {}
	for key, entry in pairs(Wanted.db.kosPending) do
		if type(entry) == "table" then
			tinsert(list, { pending = true, key = key, name = entry.name or key, reason = entry.reason, from = entry.from, t = entry.t })
		end
	end
	return list
end

---"Name" or "Name - reason" from the slash command.
---@param args string
---@return string name
---@return string reason
function Enemies.SplitKoSCommand(args)
	args = strtrim(args or "")
	local name, reason = strmatch(args, "^(.-)%s+%-%s+(.*)$")
	if not name then
		return args, ""
	end
	return strtrim(name), strtrim(reason)
end

---Adds by name and says what happened in chat, offering the guild's list for a player Wanted knows.
---@return boolean ok
function Enemies:RunAddKoS(text, reason)
	local kind, message, guid = Enemies:AddKoSByName(text, reason)
	Wanted:Print("%s", message)
	if kind == "now" and guid and Wanted.EnemyMenu then
		Enemies:OfferGuildKoS(guid)
	elseif kind == "waiting" and Wanted.GuildKoS and Wanted.GuildKoS:Current() and Wanted.GuildKoS:Can("add") then
		Wanted:Print("Your guild's Kill on Sight needs a player Wanted has seen: add them there after you do.")
	end
	return kind ~= nil
end

---Asks whether to add a known player to the guild's Kill on Sight, when the guild uses it and this rank may add.
---@param guid string
function Enemies:OfferGuildKoS(guid)
	local book = Wanted.GuildKoS and Wanted.GuildKoS:Current()
	if book and book.settings.enabled and Wanted.GuildKoS:Can("add") then
		local d = Enemies:Describe(guid)
		if not d.guildKos then
			Wanted.EnemyMenu:AddToGuildKoS(d, false)
		end
	end
end

function Enemies:SetReason(guid, reason)
	local kos = Wanted.db.kos[guid]
	if kos then
		kos.reason = reason ~= "" and reason or nil
		Fire("lists", nil)
	end
end

function Enemies:SetIgnored(guid, name, on)
	if on then
		Wanted.db.ignore[guid] = { name = name, t = GetServerTime() }
		Wanted.db.kos[guid] = nil
		local entry = private.nearby[guid]
		private.nearby[guid] = nil
		if entry then
			Fire("removed", entry)
		end
	else
		Wanted.db.ignore[guid] = nil
	end
	Fire("lists", nil)
end

---Takes an enemy off the Nearby list until they're seen again.
function Enemies:RemoveNearby(guid)
	local entry = private.nearby[guid]
	private.nearby[guid] = nil
	if entry then
		Fire("removed", entry)
	end
end

function Enemies:ClearNearby()
	wipe(private.nearby)
	Fire("lists", nil)
end



-- ============================================================================
-- Lists for the interface
-- ============================================================================

---Everything known about an enemy, merged from the Nearby entry, the player store and the lists.
---@param guid string
---How long an enemy out of view still counts as in sight.
function private.InSightSeconds()
	return private.Settings().inSight or DEFAULT_IN_SIGHT
end

---@return table
function Enemies:Describe(guid)
	return private.Fill({}, guid)
end

---Fills a description of an enemy (Describe) into d, setting every field, so a table filled before holds nothing
---stale.
function private.Fill(d, guid)
	local entry = private.nearby[guid]
	local player = Store:GetPlayer(guid) or EMPTY
	local stats = Enemies:GetStats(guid) or EMPTY
	local kos = Wanted.db.kos[guid]
	local bounty = 0
	for _, b in ipairs(Wanted.Bounties:GetOpenForTarget(guid)) do
		bounty = bounty + Wanted.Bounties:GetAmount(b)
	end
	local guild = entry and entry.guild or player.guild or nil
	for _, b in ipairs(Wanted.Bounties:GetOpenForGuild(guild)) do
		bounty = bounty + Wanted.Bounties:GetAmount(b)
	end
	d.guid = guid
	d.name = entry and entry.name or player.name or stats.name or (kos and kos.name) or "?"
	d.class = entry and entry.class or player.class
	-- A skull was once saved as level -1
	local savedLevel = type(player.level) == "number" and player.level > 0 and player.level or nil
	d.level = entry and entry.level or savedLevel
	d.skull = (entry and entry.skull) or (not d.level and player.level == -1) or nil
	d.race = entry and entry.race or player.race
	d.guild = guild or nil
	d.zone = entry and entry.zone or player.zone
	d.mapId = entry and entry.mapId or player.mapId
	d.x = entry and entry.x or player.x
	d.y = entry and entry.y or player.y
	d.lastSeen = entry and (GetServerTime() - (GetTime() - entry.lastSeen)) or player.lastSeen or stats.last
	d.nearby = entry ~= nil
	-- Visible: on screen in the last scan. In sight (the setting): seen that recently, shown as nearby once
	-- out of view. Active: casting or targeting us lately.
	d.visible = entry and GetTime() - entry.lastSeen <= VISIBLE_SECONDS or false
	d.inSight = entry and GetTime() - entry.lastSeen < private.InSightSeconds() or false
	d.goneFor = entry and floor(GetTime() - entry.lastSeen) or nil
	-- Close: within about 28 yards at a scan in the last NEAR_SECONDS (the game says so only out of combat)
	d.close = entry and entry.closeAt and GetTime() - entry.closeAt <= NEAR_SECONDS or false
	d.active = entry and ((entry.lastActive and GetTime() - entry.lastActive < ACTIVE_SECONDS) or (entry.targetingMe and GetTime() - entry.targetingMe < ACTIVE_SECONDS)) or false
	d.stealthed = entry and entry.stealthed and GetTime() - entry.stealthed < 30
	d.stealthKind = entry and entry.stealthKind
	d.targetingMe = entry and entry.targetingMe and GetTime() - entry.targetingMe < 5
	-- The unit token that showed them last (for widgets that draw secret values such as health)
	d.unit = entry and entry.unit
	-- A whole guild on your own list, then the guild's shared Kill on Sight, count as Kill on Sight too, each marked
	local kosGuild = not kos and guild and Wanted.db.kosGuilds[guild] or nil
	local guildKos = not kos and not kosGuild and Wanted.GuildKoS and Wanted.GuildKoS:Match(guid, guild) or nil
	d.kos = kos ~= nil or kosGuild ~= nil or guildKos ~= nil
	d.kosGuild = kosGuild ~= nil
	d.guildKos = guildKos ~= nil
	d.reason = kos and kos.reason or (kosGuild and kosGuild.reason) or (guildKos and guildKos.reason)
	-- Wanted by their kills alone (Reputation), { rank, kills, ... } or nil
	d.outlaw = Wanted.Reputation:GetOutlaw(guid)
	d.ignored = Wanted.db.ignore[guid] ~= nil
	d.wins = stats.wins or 0
	d.losses = stats.losses or 0
	d.detections = stats.detections or 0
	d.bounty = bounty
	d.firstSeen = entry and entry.firstSeen
	return d
end

---The Nearby list: Kill on Sight and bounty targets first, then whoever is acting, then newest first.
---@return table[]
---Who the death recap says killed us, if we died in the last maxAge seconds: a GUID, or nil. Only the recap
---counts; the enemy who had us targeted is only a likely killer.
---@param maxAge number
---@return string?
function Enemies:GetLastKiller(maxAge)
	local k = private.lastKiller
	if k and GetTime() - k.t <= maxAge then
		return k.guid
	end
	return nil
end

---Who the latest death named and how: { guid, how = "recap" | "targeting", t = GetTime() }, or nil.
---@return table?
function Enemies:GetLastDeath()
	return private.lastDeath
end

---When an enemy player was last in view (GetTime()), or nil if none is on the Nearby list.
---@return number?
function Enemies:LastEnemySeen()
	local last = nil
	for _, entry in pairs(private.nearby) do
		if not last or entry.lastSeen > last then
			last = entry.lastSeen
		end
	end
	return last
end

---How many enemies are on the Nearby list: #GetNearby() without describing each of them.
---@return number
function Enemies:CountNearby()
	local count = 0
	for _ in pairs(private.nearby) do
		count = count + 1
	end
	return count
end

---Calls func(entry) for each enemy on the nearby list: { guid, name, lastSeen (GetTime), mapId, x, y (where the player
---stood when they were last scanned), ... }. Read only: the entries are Enemies' own.
---@param func function
---A nearby enemy's health changed: someone is fighting them, so they're in the fight here now (fightAt). The client
---gives no positions, no combat log and no distance in a fight, so this is how an enemy in the fight here is told
---from a nameplate 50 yards off (Recorder's census).
---@param unit string
function Enemies:NoteHealthChange(unit)
	local guid = private.Readable(UnitGUID(unit))
	local entry = guid and private.nearby[guid]
	if entry then
		entry.fightAt = GetTime()
	end
end

function Enemies:EachNearby(func)
	for _, entry in pairs(private.nearby) do
		func(entry)
	end
end

---The Nearby window's list in an order: "threat" (the default: Kill on Sight and bounty targets first, then who's
---acting, then who's in sight, then who's gone; newest detection first within each), "nearest" (close, then on
---screen, then in sight, then gone; the game gives addons no distance, only these steps) or "seen" (most recently
---seen first).
---@param order string?
function Enemies:GetNearby(order)
	-- Asked for at every redraw of the Nearby window, several times a second in a fight: each enemy's description
	-- is kept while they're on the list and filled again in place
	local described = private.described
	for guid in pairs(described) do
		if not private.nearby[guid] then
			described[guid] = nil
		end
	end
	local list = {}
	for guid in pairs(private.nearby) do
		described[guid] = private.Fill(described[guid] or {}, guid)
		tinsert(list, described[guid])
	end
	-- Kill on Sight and bounty targets first, then who's acting, then who's in sight, then who's gone; newest
	-- detection first within each
	local function Rank(d)
		local rank = d.active and 1 or (d.inSight and 2 or 3)
		if d.kos or d.bounty > 0 then
			rank = rank - 3
		end
		return rank
	end
	-- Newest detection first, then by GUID, so rows seen in the same moment keep their places between refreshes
	local function Newer(a, b)
		if (a.firstSeen or 0) ~= (b.firstSeen or 0) then
			return (a.firstSeen or 0) > (b.firstSeen or 0)
		end
		return a.guid < b.guid
	end
	local function Near(d)
		return d.close and 1 or (d.visible and 2 or (d.inSight and 3 or 4))
	end
	if order == "seen" then
		sort(list, function(a, b)
			if (a.goneFor or math.huge) ~= (b.goneFor or math.huge) then
				return (a.goneFor or math.huge) < (b.goneFor or math.huge)
			end
			return Newer(a, b)
		end)
	elseif order == "nearest" then
		sort(list, function(a, b)
			local ai, bi = Near(a), Near(b)
			if ai ~= bi then
				return ai < bi
			end
			if (a.goneFor or math.huge) ~= (b.goneFor or math.huge) then
				return (a.goneFor or math.huge) < (b.goneFor or math.huge)
			end
			return Newer(a, b)
		end)
	else
		sort(list, function(a, b)
			local ai, bi = Rank(a), Rank(b)
			if ai ~= bi then
				return ai < bi
			end
			return Newer(a, b)
		end)
	end
	return list
end

---When this client itself saw each enemy in the last hour, from the sightings ring and the Nearby list: guid ->
---{ t = server time, s = our newest ring sighting of them or nil }. Own ring entries have no sharer (`by`); a sighting
---shared by another Wanted user never counts, even when it is newer than ours and has replaced the saved player's
---lastSeen. (The saved `ownSeen` is read by GetLastHour.)
---@return table<string, table>
function private.OwnLastHour()
	local own = {}
	local now = GetServerTime()
	for sighting in Store:SightingIterator() do
		local t, guid = sighting.t, sighting.guid
		if not sighting.by and guid and type(t) == "number" and t <= now and now - t <= LAST_HOUR and t > (own[guid] and own[guid].t or 0) then
			own[guid] = { t = t, s = sighting }
		end
	end
	for guid, entry in pairs(private.nearby) do
		local t = now - (GetTime() - entry.lastSeen)
		if t > (own[guid] and own[guid].t or 0) then
			own[guid] = { t = t, s = own[guid] and own[guid].s }
		end
	end
	return own
end

---Enemies seen in the last hour, newest first. Own and shared sightings, or with mineOnly just the enemies this client
---saw itself (each listed with the time it saw them): the saved ownSeen, an own ring entry or the Nearby list,
---whichever is newest. The place shown is ours too: when a newer shared sighting replaced the saved place, it is
---our newest ring sighting's, or none.
---@param mineOnly boolean?
---@return table[]
function Enemies:GetLastHour(mineOnly)
	local list, seen = {}, {}
	local now = GetServerTime()
	local own = mineOnly and private.OwnLastHour() or nil
	for guid, player in pairs(Wanted.db.players) do
		local at = player.lastSeen
		if own then
			local saved = type(player.ownSeen) == "number" and player.ownSeen <= now and player.ownSeen or nil
			at = max(own[guid] and own[guid].t or 0, saved or 0)
			at = at > 0 and at or nil
		end
		if at and now - at <= LAST_HOUR and player.faction and player.faction ~= private.playerFaction and not Wanted.db.ignore[guid] and strfind(guid, "^Player%-") then
			seen[guid] = true
			local d = Enemies:Describe(guid)
			if own and not d.nearby then
				d.lastSeen = at
				if (player.lastSeen or 0) > at then
					-- A newer shared sighting replaced the saved place: it was never ours
					local s = own[guid] and own[guid].s
					d.zone, d.x, d.y, d.mapId = s and s.zone or nil, s and s.x or nil, s and s.y or nil, s and s.mapId or nil
				end
			end
			tinsert(list, d)
		end
	end
	for guid in pairs(private.nearby) do
		if not seen[guid] then
			tinsert(list, Enemies:Describe(guid))
		end
	end
	sort(list, function(a, b) return (a.lastSeen or 0) > (b.lastSeen or 0) end)
	return list
end

---Whether enemy players can attack you right now: PvP flagged (or in a free-for-all area), and not in a
---sanctuary. Alerts and the Nearby window stay quiet otherwise, when the player chooses (settings:
---onlyWhenExposed); detection itself keeps running either way.
---@return boolean
function Enemies:IsExposed()
	if UnitIsPVPSanctuary and private.Readable(UnitIsPVPSanctuary("player")) then
		return false
	end
	if UnitIsPVPFreeForAll and private.Readable(UnitIsPVPFreeForAll("player")) then
		return true
	end
	return private.Readable(UnitIsPVP("player")) and true or false
end

---Whether alerts and the Nearby window should speak up now.
---@return boolean
function Enemies:ShouldAlert()
	local settings = private.Settings()
	return settings.enabled and not Wanted:InInstance() and (not settings.onlyWhenExposed or Enemies:IsExposed())
end

function Enemies:GetKoSList()
	local list = {}
	for guid in pairs(Wanted.db.kos) do
		tinsert(list, Enemies:Describe(guid))
	end
	sort(list, function(a, b) return (a.lastSeen or 0) > (b.lastSeen or 0) end)
	return list
end

function Enemies:GetIgnoreList()
	local list = {}
	for guid, info in pairs(Wanted.db.ignore) do
		local d = Enemies:Describe(guid)
		d.name = d.name ~= "?" and d.name or info.name
		tinsert(list, d)
	end
	sort(list, function(a, b) return a.name < b.name end)
	return list
end

---Every enemy the addon knows, for the statistics page.
---@param filter string? "kos" | "ignored" | nil
---@return table[]
function Enemies:GetAll(filter)
	local list = {}
	local guids = {}
	for guid, player in pairs(Wanted.db.players) do
		if player.faction and player.faction ~= private.playerFaction then
			guids[guid] = true
		end
	end
	for guid in pairs(Wanted.db.enemyStats) do
		guids[guid] = true
	end
	for guid in pairs(Wanted.db.kos) do
		guids[guid] = true
	end
	for guid in pairs(Wanted.db.ignore) do
		guids[guid] = true
	end
	-- A listed guild's members: every one the records know, also those only other Wanted users have seen
	local kosGuilds = Wanted.db.kosGuilds
	local function InListedGuild(guid)
		local player = Wanted.db.players[guid]
		return player and player.guild and kosGuilds[player.guild] ~= nil
	end
	if filter == "kos" and next(kosGuilds) then
		for guid in pairs(Wanted.db.players) do
			if InListedGuild(guid) then
				guids[guid] = true
			end
		end
	end
	for guid in pairs(guids) do
		if strfind(guid, "^Player%-") and (not filter or (filter == "kos" and (Wanted.db.kos[guid] or InListedGuild(guid))) or (filter == "ignored" and Wanted.db.ignore[guid])) then
			tinsert(list, Enemies:Describe(guid))
		end
	end
	return list
end


---Your nemesis and rivals, from your wins and losses: who killed you most, who you killed most, and who you've
---fought most (both added up). Ties go to the one seen last. Each is an enemy as Describe gives it, or nil.
---@return table { killedYou, youKilled, fought }
function Enemies:GetNemeses()
	-- From the plain counts first: describing an enemy looks up their bounties, so only the three picked are
	local best = {}
	local function Consider(key, guid, stats, n)
		local cur = best[key]
		if n > 0 and (not cur or n > cur.n or (n == cur.n and (stats.last or 0) > (cur.last or 0))) then
			best[key] = { guid = guid, n = n, last = stats.last }
		end
	end
	for guid, stats in pairs(Wanted.db.enemyStats) do
		if strfind(guid, "^Player%-") then
			local wins, losses = stats.wins or 0, stats.losses or 0
			Consider("killedYou", guid, stats, losses)
			Consider("youKilled", guid, stats, wins)
			Consider("fought", guid, stats, wins + losses)
		end
	end
	local function Describe(key)
		return best[key] and Enemies:Describe(best[key].guid) or nil
	end
	return { killedYou = Describe("killedYou"), youKilled = Describe("youKilled"), fought = Describe("fought") }
end

-- ============================================================================
-- Tooltip
-- ============================================================================

local WIN_COLOR, LOSS_COLOR = "ff40e040", "ffff4040"

---The two tooltip lines for an enemy's record: your wins and losses against them, and where they were last seen.
---A pure function of the record, for the tooltip hook. Zone text can come from a peer's sighting, so it's cleaned here
---too (no control characters or "|").
---@param record { wins: number?, losses: number?, lastSeen: number?, zone: string?, x: number?, y: number? }
---@param now number server time
---@return string? record "Wins: 2  Losses: 0", nil when both are 0
---@return string? seen "Last seen 5d ago in Valley of Strength (40, 71)", nil with no earlier sighting
function Enemies:RecordLines(record, now)
	local wins, losses = tonumber(record.wins) or 0, tonumber(record.losses) or 0
	local counts
	if wins > 0 or losses > 0 then
		counts = format("Wins: |c%s%d|r  Losses: |c%s%d|r", WIN_COLOR, floor(wins), LOSS_COLOR, floor(losses))
	end
	local seen
	if type(record.lastSeen) == "number" and record.lastSeen == record.lastSeen then
		seen = "Last seen "..Wanted.Theme:Ago(now - record.lastSeen)
		local zone = Store:CleanName(record.zone)
		if zone then
			seen = seen.." in "..zone
			if private.Percent(record.x) and private.Percent(record.y) then
				seen = format("%s (%d, %d)", seen, floor(record.x + 0.5), floor(record.y + 0.5))
			end
		end
	end
	return counts, seen
end

function private.OnTooltipUnit(tooltip)
	if tooltip ~= GameTooltip or not private.Settings().tooltipRecord or not TooltipUtil or not TooltipUtil.GetDisplayedUnit or Wanted:InInstance() then
		return
	end
	local _, unit = TooltipUtil.GetDisplayedUnit(tooltip)
	-- The game can hand over a secret unit token, which UnitIsPlayer refuses from addon code
	if not unit or (issecretvalue and issecretvalue(unit)) or not private.Readable(UnitIsPlayer(unit)) or not private.Readable(UnitIsEnemy("player", unit)) then
		return
	end
	local name = private.Readable(GetUnitName(unit, true))
	local guid = private.Readable(UnitGUID(unit))
	if not name or not guid then
		return
	end
	local faction = private.Readable(UnitFactionGroup(unit))
	if faction and faction == private.playerFaction then
		return
	end
	local stats = Enemies:GetStats(guid)
	-- The sighting before this meeting: the nearby entry holds it, since the scan this hover causes has already
	-- stamped the saved record with now (or will, depending on which runs first)
	local entry = private.nearby[guid]
	local prev = entry and entry.prev
	if not entry then
		local player = Store:GetPlayer(guid)
		prev = player and player.lastSeen and { t = player.lastSeen, zone = player.zone, x = player.x, y = player.y } or nil
	end
	local counts, seen = Enemies:RecordLines({
		wins = stats and stats.wins, losses = stats and stats.losses,
		lastSeen = prev and prev.t, zone = prev and prev.zone, x = prev and prev.x, y = prev and prev.y,
	}, GetServerTime())
	if counts then
		tooltip:AddLine(counts, 1, 1, 1)
	end
	if seen then
		tooltip:AddLine(seen, 0.7, 0.7, 0.7)
	end
end



-- ============================================================================
-- Sharing
-- ============================================================================

function private.Share(entry)
	if not private.Settings().share or not Wanted.Sync or IsInInstance() then
		return
	end
	private.lastShared[entry.guid] = GetTime()
	local stealthed = entry.stealthed and GetTime() - entry.stealthed < 30 or nil
	local d = Enemies:Describe(entry.guid)
	Wanted.Sync:QueueSighting({
		g = entry.guid, n = entry.name, c = entry.class, l = entry.level, r = entry.race, u = entry.guild,
		z = entry.zone, m = entry.mapId, x = entry.x, y = entry.y, s = stealthed,
	}, d.kos or d.bounty > 0 or stealthed or false)
end

---A sighting another Wanted user shared.
---@param data table
---@param sender string
function Enemies:OnSharedSighting(data, sender)
	if type(data.g) ~= "string" or not strfind(data.g, "^Player%-") then
		return
	end
	-- The name the game read on them here stands, then the name already held; a peer's is taken only for a player
	-- not named yet (a peer could otherwise rename one and hand their name to another, so a bounty typed by name lands
	-- on the wrong player; two players under one name are refused instead, Store:FindPlayerByName)
	local player = Store:GetPlayer(data.g)
	local name = Store:GameName(data.g) or (player and player.name) or Store:CleanName(data.n)
	if not name then
		return
	end
	if player and player.faction == private.playerFaction then
		return
	end
	-- Players never seen here are taken from one sender only so fast: a flood of made-up ones would fill the saved
	-- players (walked by the last hour list, the map and every name lookup)
	if not player and not private.UnderNewPlayerCap(sender) then
		return
	end
	-- Where, as only numbers and a short name: a peer can send anything, and the map, Hotspots and the alerts use it.
	-- A position is both coordinates (0 to 100) or neither.
	local zone = type(data.z) == "string" and #data.z <= MAX_ZONE_BYTES and Store:CleanName(data.z) or nil
	local mapId = type(data.m) == "number" and data.m == data.m and data.m or nil
	local x, y = data.x, data.y
	if not (private.Percent(x) and private.Percent(y)) then
		x, y = nil, nil
	end
	-- Class, race and guild as text go into tooltips, the Nearby rows and the lines "Tell your party" sends to chat:
	-- no escape codes or control characters, and a class only the game has. The guild is the sender's word alone, so
	-- it's kept as a hint, never as the guild: that would put the player on Kill on Sight or under a guild bounty on
	-- any peer's say-so (Describe, GetKnownGuild). Only a guild the game read on the unit counts.
	Store:UpdatePlayer(data.g, {
		name = name,
		class = private.KnownClass(data.c) and data.c or nil,
		level = type(data.l) == "number" and data.l or nil,
		race = Store:CleanName(data.r),
		guildHint = Store:CleanName(data.u),
		faction = player and player.faction or (private.playerFaction == "Horde" and "Alliance" or "Horde"),
		zone = zone,
		mapId = mapId,
		x = x,
		y = y,
		seenBy = sender,
	})
	Store:AddSighting(data.g, zone, x, y, mapId, sender)
	-- p: the sender is calling a posse against them (Posse); the caller is the sender, whom the game names
	local posse = type(data.p) == "table" and { why = type(data.p.k) == "string" and data.p.k or "wanted" } or nil
	Fire("shared", { guid = data.g, name = name, by = sender, zone = zone, x = x, y = y, stealthed = data.s == true or nil, posse = posse })
end

---Whether a value is a map coordinate: a number from 0 to 100.
function private.Percent(value)
	return type(value) == "number" and value >= 0 and value <= 100
end

---Whether a value is a class file name the game knows (ROGUE, MAGE...): the class colours are keyed by them.
function private.KnownClass(class)
	return type(class) == "string" and RAID_CLASS_COLORS ~= nil and RAID_CLASS_COLORS[class] ~= nil
end

---Whether a sender may still introduce a player not seen here this minute. A batch of shared sightings names a
---dozen or so and goes out every couple of minutes, so a fight names far fewer than this.
function private.UnderNewPlayerCap(sender)
	local minute = floor(GetTime() / 60)
	local entry = private.newShared[sender]
	if not entry or entry.minute ~= minute then
		entry = { minute = minute, count = 0 }
		private.newShared[sender] = entry
	end
	entry.count = entry.count + 1
	if entry.count == MAX_NEW_SHARED_PER_MINUTE + 1 then
		Wanted:Log("!! Enemies: %s shared over %d players never seen here this minute; ignoring the rest", tostring(sender), MAX_NEW_SHARED_PER_MINUTE)
	end
	return entry.count <= MAX_NEW_SHARED_PER_MINUTE
end

Wanted:RegisterCommand("kos", "Puts a player on Kill on Sight by name: /wanted kos Name, or /wanted kos Name - reason", function(args)
	local name, reason = Enemies.SplitKoSCommand(args)
	if name == "" then
		Wanted:Print("Usage: /wanted kos Name, or /wanted kos Name - reason. A name or Name-Realm, letters only; a player Wanted hasn't seen needs first and last name, and goes on Kill on Sight the first time you see them.")
		return
	end
	Enemies:RunAddKoS(name, reason)
end)
