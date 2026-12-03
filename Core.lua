-- Wanted: bounty board and reputation for world PvP, shared peer to peer between players running it.
-- Core: load order, saved variables, settings and the /wanted command.

local ADDON_NAME, Wanted = ...
_G.Wanted = Wanted

Wanted.VERSION = C_AddOns and C_AddOns.GetAddOnMetadata(ADDON_NAME, "Version") or "?"
Wanted.FOLDER = ADDON_NAME
-- Features built but switched off for now: flip one to true to turn it on
Wanted.FEATURES = {
	chatEmblems = false, -- players' calling-card emblems before what they say in chat (Achievements; Settings: Emblems in chat)
}
---Whether a version is a development build: deployed with a "-dev" version (scripts/deploy.sh). A copy
---straight from GitHub, which the packager hasn't stamped, is not one.
function Wanted:IsDevVersion(version)
	return strfind(tostring(version), "%-dev") ~= nil
end
-- Only development builds have the test data commands (/wanted simulate, /wanted purge); released versions don't.
Wanted.DEV = Wanted:IsDevVersion(Wanted.VERSION)
-- The newest release another player's client has reported, when it is newer than this one
Wanted.newerVersion = nil
-- Beta: a label in the window, a one-time welcome, and bug reports
Wanted.BETA = false
-- The saved data layout. Bump it only together with an upgrade step in MIGRATIONS (see docs/DATA.md).
Wanted.DB_VERSION = 3
-- Which game world the saved data belongs to. The first time a release for the live game loads beta data,
-- it keeps the settings and drops the rest (docs/DATA.md). From 1.29.0, the launch release, it is "live".
Wanted.WORLD = "live"
-- WoW Forever's launch (2026-11-04 15:00 PST): the live world's data starts then
Wanted.LAUNCH_AT = 1793833200
-- The beta servers closed 2026-10-23 at about 17:00 UTC (the last beta record). In the live world anything dated before
-- 2026-10-24 00:00 UTC is the beta's; anything since is live, so realms that open before LAUNCH_AT lose nothing.
Wanted.BETA_CLOSED_AT = 1792800000
-- The first release for the live world. One before it still holds the beta's characters, chains, keys and bounties
-- (a player who hasn't updated): in the live world nothing it sends is taken in (Wanted:IsBetaRelease).
Wanted.FIRST_LIVE_VERSION = "1.29.0"
-- Feature toggles, not settings. Since 2026-11-20 the game scrambles creature layers, so influence races and guild wars
-- can't be judged fairly: both are switched off, whatever the site sends. Off means nothing of the feature runs, shows,
-- writes a line for the app or answers a sync message; what is saved for them is kept as it is.
Wanted.RACES_ON = false
Wanted.WARS_ON = false

local DEFAULTS = {
	version = Wanted.DB_VERSION,
	settings = {
		minBounty = 0, -- copper; the board hides bounties under this
		zoneFilter = nil, -- a zone name, or nil for all
		announce = false, -- nothing is announced in public chat (decided 2026-09-24)
		showPassed = false,
		emotes = { -- the emote buttons in the Nearby window (Emotes)
			enabled = true,
			tipShown = false,
			state = { lol = "fav", flex = "fav", doom = "fav", rude = "fav", train = "fav", violin = "fav", bye = "fav" },
		},
		boardSort = "amount", -- the board's order: amount, newest, name, zone or seen (Model.BOARD_SORTS)
		minimap = { angle = 200, hide = false },
		iconStyle = "crest", -- class icon style (Theme.ICON_STYLES)
		callingCards = true, -- the calling card: its tab and window, piece toasts, card art and card data (CallingCard)
		showTools = false, -- the Tools page (network details, test data, debug log)
		discordJoined = false, -- the player said they joined the WoW: Forever [PvP] Discord, for the setup checklist (Setup)
		proofShots = true, -- a stamped screenshot when your kill claims a bounty (Proof)
		liveLog = true, -- combat logging on in the open world, written out during fights, for the app (LiveLog)
		appPrompt = true, -- the popup at login offering the desktop app when it isn't set up (PageWeb)
		raidToasts = true, -- a toast when another Wanted player of your faction forms or plans a world PvP raid (Raids)
		bridge = true, -- carry bounty notices to and from Battle.net friends on the other faction (Bridge)
		honorScout = true, -- read players' lifetime honorable kills when you target or mouse over them (HonorScout)
		sigBackground = true, -- check other players' record signatures in the background, one a second (Verify)
		signatureChat = true, -- players' signature badges (a cosmetic, from the site) before what they say in chat
		warHud = true, -- the war HUD in a war's zone (WarHUD)
		zoneHud = true, -- who holds the zone you are in, its protection and what is next (ZoneHUD)
		zoneHudScale = 1, -- its size, 0.8 to 1.5 (Theme:ClampScale)
		raceHud = true, -- the race HUD in a race's zone (RacesHUD)
		hudHint = false, -- the one-time chat line on how to bring a hidden HUD back (HudKit)
		warMap = true, -- guild wars on the world map (WarMap)
		raceMap = true, -- tonight's races on the world map (WarMap)
		minimapWar = true, -- war and race points on the minimap (MinimapPins)
		statsMap = true, -- each zone's holder, kills and busyness on the world map (StatsMap)
		warBanner = true, -- the holder's banner on coming into a campaign zone (WarBanner)
		warToasts = true, -- guild war notifications: toasts, chat lines and the war's announcements (WarAlerts)
		ranks = { -- players' Blizzard PvP ranks as Wanted players share them, where they show (Ranks)
			tooltip = true,
			target = true,
			nameplates = true,
			chat = false, -- "[R7]" at the start of what they say
			nearby = true,
			who = true,
			-- The number on nameplates: where (Ranks.PLATE_ANCHORS), offsets in pixels, scale, and what it shows
			plate = { anchor = "centre", x = 0, y = 0, scale = 1, badge = true, number = true },
			-- The label at the target frame (Ranks.TARGET_ANCHORS)
			targetLabel = { anchor = "above", x = 0, y = 0, scale = 1 },
		},
		streaks = { -- kill streak and multi-kill callouts (Streaks)
			callout = true, -- the big text in the middle of the screen
			sound = true,
			announce = "none", -- "none", "party" or "guild"; never a public channel
		},
		nearby = { -- what the Nearby window shows
			layout = "auto", -- "auto" (compact above 8 enemies), "normal" or "compact"
			icon = true,
			className = true,
			level = true,
			guild = true,
			bounty = true,
			kos = true, -- Kill on Sight tag and reason
			state = true, -- active / in sight / not seen
			record = true, -- wins-losses
			health = true,
			tint = true, -- class colour wash
			targeting = true, -- ">" when they target you
			fade = true, -- shade enemies out of sight
			pvp = true, -- your own PvP status under the tabs
			opacity = 1,
			sort = "threat", -- "threat" (Kill on Sight and bounties, then who's fighting), "nearest" or "seen"
			hourScope = "mine", -- the Last hour tab: "mine" (enemies this client saw itself) or "everyone" (shared sightings too)
			scale = 1, -- its size, 0.8 to 1.5 (Theme:ClampScale)
		},
		detect = {
			enabled = true,
			alerts = "all", -- "all" enemies, "important" (Kill on Sight, bounties, stealth) or "none"
			sound = true,
			stealth = true,
			inSight = 60, -- seconds an enemy who drops out of view still shows as in sight (they're likely still around)
			timeout = 30, -- then seconds they stay on the Nearby list, shaded, before leaving it
			risingAlerts = true, -- warn when a zone fills up with enemies fast (Hotspots)
			risingMin = 10, -- enemies in 5 minutes a zone needs for that warning: 5, 10, 15 or 25 (Hotspots:GetRisingMin)
			risingSkipCities = true, -- no rising warning for the other side's capital cities (ZoneLinks:IsEnemyCity)
			risingNearOnly = false, -- rising warnings only for your zone and the zones next to it (ZoneLinks:Near)
			onlyWhenExposed = false, -- quiet mode: alerts and the Nearby window only while you can be attacked
			quietTipShown = false, -- the one-time tip offering quiet mode after the first encounter
			autoHide = 300, -- seconds with no enemies before the Nearby window hides (0 = never)
			autoShow = true, -- open the Nearby window when an enemy appears
			share = true, -- tell other Wanted users about enemies seen
			sharedAlerts = true, -- alert when others see a Kill on Sight or bounty target
			mapPins = true,
			tooltipRecord = true, -- your wins and losses against an enemy, and where they were last seen, on their tooltip (Enemies)
			deathCard = true, -- a card naming who killed you, with Kill on Sight, Post a bounty and their file (DeathCard)
			deathCardPos = nil,
			targetWarn = true, -- warning while an enemy has you targeted
			targetSound = true,
			sounds = { enemy = "wanted", important = "wanted", stealth = "wanted", targeted = "wanted" }, -- each alert's sound (Alerts:GetSoundChoice)
			targetHold = true, -- keep it up while targeted (otherwise a few seconds)
			targetNames = true, -- list who in the warning (off: just TARGETED; the Nearby window shows who)
			hudPos = nil,
			hudScale = 1, -- the TARGETED warning's size, 0.8 to 1.5
			window = nil,
			tab = "nearby",
		},
		window = nil, -- { point, x, y }
		-- The window's size (UI): windowScale, in screen pixels, made once from uiScale (up to 1.30.1, kept for older
		-- versions) when the window is first made. No defaults: a save without either is a fresh install's.
		windowScale = nil,
		uiScale = nil,
		lastPage = nil, -- the window's page when last open (UI); Home when there's none
	},
	kos = {}, -- guid -> { name, reason, t }
	kosGuilds = {}, -- guild name -> { reason, t }: every member is Kill on Sight (Enemies:SetKoSGuild)
	kosPending = {}, -- lower-case name -> { name, reason, t, from }: imported Kill on Sight waiting to be seen (KoSImport)
	spyImportHinted = false, -- the one-time "bring Spy's Kill on Sight over" hint was shown (KoSImport)
	seenNotices = {}, -- bounty id -> amount of the bounties on this player already announced (Bridge)
	bountyRequests = {}, -- request id -> bounty asked for from Discord, waiting to be asked on its character (Catchup)
	requestAnswers = {}, -- request id -> { state = "posted"|"discarded"|"refused", reason, t }, read by the app (Catchup)
	farPeers = {}, -- name -> { realm, seen } players on other realm names linked by whisper (Sync realm links)
	reportsRead = {}, -- ticket number -> the developers' message id the player opened in game, read by the app (ReportAnswers)
	reportsTold = {}, -- ticket number -> the message id the chat line was said for, so it isn't repeated (ReportAnswers)
	appNudgedAt = nil, -- server time of the last "no Wanted app detected" line (PageWeb), once a day
	recentPeers = {}, -- name -> seen: the last players heard on the sync channel, to whisper if locked out of it
	homeCheck = { wait = 5 * 60, tried = 0 }, -- trying the main sync channel again while it turns us away (Sync CheckMain)
	syncChannelState = { mainRefused = false, mainOpen = false, at = 0, epoch = 0 }, -- what the main channel last did, for the app
	channel = nil, -- { name, realm, members, t }: the sync channel's size as the game last said (read by the app)
	posterShots = {}, -- { t, who, l, top, r, b }: poster pictures for the app to upload (Poster)
	reports = {}, -- "<origin>:report:<at>" -> a wrong tip or a bug the player reported, for the app to send on (Report)
	ignore = {}, -- guid -> { name, t }
	enemyStats = {}, -- guid -> { wins, losses, detections, first, last }
	-- This account's signing seed and its characters' public keys (Signing; docs/DATA.md)
	signing = { pub = {} },
	keys = {}, -- origin -> { keyedAt, appAt, resetAt, list = { { pk, kid, src, g, firstAt, lastHeard } } }: other players' keys (KeyBook)
	sigChecked = {}, -- record id -> true (its signature checked out, or it's our own signed record) or false (it failed) (Verify)
	sigPre = {}, -- record id -> true: an authority record held before its origin's first key was learned (KeyBook)
}

local private = {
	frame = CreateFrame("Frame"),
	modules = {}, -- name -> module, in load order
	loaded = false,
}



-- ============================================================================
-- Module registration
-- ============================================================================

---Registers a module; its OnLoad runs once the saved data is ready, its OnEnable at PLAYER_LOGIN.
---@param name string
---@return table
function Wanted:NewModule(name)
	assert(not Wanted[name], "duplicate module "..name)
	local module = {}
	Wanted[name] = module
	tinsert(private.modules, module)
	return module
end

---Calls funcName on every module that has it, each on its own: one module's error goes to the game's error handler
---(and the dev log) without stopping the modules after it. Without an error handler (the tests) errors stop the load.
function private.CallModules(funcName)
	for _, module in ipairs(private.modules) do
		if module[funcName] then
			if geterrorhandler then
				xpcall(module[funcName], private.ReportError, module)
			else
				module[funcName](module)
			end
		end
	end
end

---Hands an error to whatever error handler is set at the time (WatchErrors puts its own in front).
function private.ReportError(err)
	return geterrorhandler()(err)
end



-- ============================================================================
-- Saved data
-- ============================================================================

local function CopyDefaults(target, defaults)
	for key, value in pairs(defaults) do
		if type(value) == "table" then
			if type(target[key]) ~= "table" then
				target[key] = {}
			end
			CopyDefaults(target[key], value)
		elseif target[key] == nil then
			target[key] = value
		end
	end
end

-- Upgrades between saved data layouts. MIGRATIONS[n] turns a layout n-1 table into layout n, in place,
-- keeping everything it can. Saved data is never wiped for being old. Add a step here, bump DB_VERSION, and
-- add a test that loads a table in the old layout (docs/DATA.md).
local MIGRATIONS = {
	-- 1.4.0: the server chooses the sync channel, and nobody uses passwords. A channel saved by 1.3.x (picked by an
	-- addon, with a password) is dropped; the one that isn't the main channel is remembered once, to be left.
	[2] = function(db)
		local old = db.syncChannel
		if type(old) == "table" and type(old.n) == "string" and old.n ~= "WantedNetHorde" and old.n ~= "WantedNetAlliance" then
			db.oldSyncChannel = old.n
		end
		db.syncChannel = nil
		db.homeCheck = nil
		if type(db.settings) == "table" then
			db.settings.channelMoves = nil
		end
	end,
	-- 1.19.0: what this client found checking a record's signature is kept outside the record (WantedDB.sigChecked,
	-- sigPre). A 1.18 client stores records with whatever fields a peer's fill carried, so an sv or pre held on a
	-- record could be anyone's: cleared.
	[3] = function(db)
		if type(db.records) == "table" then
			for _, record in pairs(db.records) do
				if type(record) == "table" then
					record.sv, record.pre = nil, nil
				end
			end
		end
	end,
}

---Loads (or starts) the saved data, upgrading an older layout step by step. Data saved by a newer version
---(someone went back to an older release) is left exactly as it is: this session runs on a scratch copy and
---saves nothing, so going forward again finds it intact.
function Wanted:LoadSavedData()
	if type(WantedDB) ~= "table" then
		WantedDB = { version = Wanted.DB_VERSION }
		Wanted.freshInstall = true -- a first install: the welcome, not what's new
	end
	-- Tables saved before the layout was numbered are layout 1
	local version = tonumber(WantedDB.version) or 1
	private.newerData = nil
	local db = WantedDB
	if version > Wanted.DB_VERSION then
		private.newerData = version
		db = { version = Wanted.DB_VERSION }
	else
		for step = version + 1, Wanted.DB_VERSION do
			if MIGRATIONS[step] then
				MIGRATIONS[step](WantedDB)
			end
			WantedDB.version = step
		end
		WantedDB.version = Wanted.DB_VERSION
		private.EnterWorld(WantedDB)
		WantedDB.accountMark = WantedDB.accountMark or private.NewAccountMark()
	end
	CopyDefaults(db, DEFAULTS)
	Wanted.db = db
	private.FixSettings(db)
	private.CheckRequiredUpdate(db)
end

-- What survives the move from the beta to the live game: the player's settings, not the beta's characters. Kill on
-- Sight and Ignore (kos, kosGuilds, kosPending, guildKos, ignore) are the beta's characters too, and go. What's new
-- seen stays, so the update shows the launch's notes and not again every pinned one already read.
local KEPT_FOR_NEW_WORLD = { version = true, settings = true, welcomed = true, tour = true, whatsNewSeen = true,
	accountMark = true, devLog = true }

local MARK_CHARS = "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789"

---A random id for this WoW account's saved data. The desktop app finds it in the saved file and leaves the
---account's link code under it (the !!WantedLink addon), so every character links itself (Store:AutoLink).
function private.NewAccountMark()
	local out = {}
	for i = 1, 16 do
		local n = math.random(#MARK_CHARS)
		out[i] = strsub(MARK_CHARS, n, n)
	end
	return table.concat(out)
end

---Drops the beta's data the first time a release for the live game loads it, keeping the settings (decided
---with the maintainer 2026-09-26 for the launch reset). Data saved in the live world is never touched: liveSince
---says it was, as world alone can't (a beta release, rolled back to, writes world = "beta" over it).
function private.EnterWorld(db)
	local saved = db.world or "beta"
	if saved == "beta" and Wanted.WORLD ~= "beta" and not db.liveSince then
		for key in pairs(db) do
			if not KEPT_FOR_NEW_WORLD[key] then
				db[key] = nil
			end
		end
	end
	db.world = Wanted.WORLD
	if Wanted.WORLD == "live" and type(db.liveSince) ~= "number" then
		db.liveSince = GetServerTime()
	end
end

---Whether this session is running without saving because the saved data came from a newer version.
---@return number? layout the saved data's layout, when newer
function Wanted:GetNewerSavedLayout()
	return private.newerData
end

function private.LoadDB()
	Wanted:LoadSavedData()
end

---Small corrections to settings that don't need a layout change.
function private.FixSettings(db)
	-- Square and Classic icons are no longer offered (the same artwork as Crest on this client)
	local iconStyle = db.settings.iconStyle
	if iconStyle == "square" or iconStyle == "classic" then
		db.settings.iconStyle = "crest"
	end
	-- The first default was a minute; gone enemies now leave sooner
	local detect = db.settings.detect
	if detect and not detect.timeoutV2 then
		detect.timeoutV2 = true
		if detect.timeout == 60 then
			detect.timeout = 30
		end
	end
end



-- ============================================================================
-- Chat output
-- ============================================================================

private.capture = nil

function Wanted:Print(fmt, ...)
	local msg = select("#", ...) > 0 and format(fmt, ...) or fmt
	if private.capture then
		tinsert(private.capture, msg)
		return
	end
	DEFAULT_CHAT_FRAME:AddMessage("|cffffd100Wanted:|r "..msg)
end

---Runs a function and returns the lines it would have printed instead of printing them.
---@param func function
---@return string[]
function Wanted:CapturePrints(func)
	local lines = {}
	private.capture = lines
	local ok, err = pcall(func)
	private.capture = nil
	if not ok then
		tinsert(lines, "error: "..tostring(err))
	end
	return lines
end



-- ============================================================================
-- Debug log
-- ============================================================================

private.log = {}
private.logPos = 0
local MAX_LOG = 300

private.problems = {} -- errors and blocked actions this session, for bug reports
local MAX_PROBLEMS = 20

---Notes an error or a blocked action for the bug report.
function Wanted:NoteProblem(text)
	if #private.problems >= MAX_PROBLEMS then
		tremove(private.problems, 1)
	end
	tinsert(private.problems, date("%H:%M:%S").." "..tostring(text))
	Wanted:Log("Problem: %s", tostring(text))
end

function Wanted:GetProblems()
	return private.problems
end

-- What Wanted last did to its windows, newest last, for blocked-action reports: the client often can't name what
-- it blocked
private.trail = {}
private.trailPos = 0
local MAX_TRAIL = 8

---Notes a window action for the next blocked-action report. A repeat of the last one is counted, not added.
---@param what string a fixed label, e.g. "Nearby: redraw in combat" (built once, so it costs nothing to note)
function Wanted:Trail(what)
	local last = private.trail[private.trailPos]
	if last and last.what == what then
		last.count, last.t = last.count + 1, GetTime()
		return
	end
	private.trailPos = private.trailPos % MAX_TRAIL + 1
	local entry = private.trail[private.trailPos] or {}
	entry.what, entry.count, entry.t = what, 1, GetTime()
	private.trail[private.trailPos] = entry
end

---"Nearby: row emptied in combat 0.1s ago; Nearby: redraw in combat x12 0.3s ago; ...", newest first.
function private.TrailText()
	local parts, now = {}, GetTime()
	for i = 0, MAX_TRAIL - 1 do
		local entry = private.trail[(private.trailPos - 1 - i) % MAX_TRAIL + 1]
		if entry then
			tinsert(parts, format("%s%s %.1fs ago", entry.what, entry.count > 1 and " x"..entry.count or "", now - entry.t))
		end
	end
	return #parts > 0 and table.concat(parts, "; ") or "nothing yet"
end

---Where in Wanted's code a blocked action was asked for. The event fires inside the blocked call, so the stack
---holds the caller; none of Wanted's files on it means the client blocked it later, laying frames out.
function private.BlockedFrom()
	local stack = debugstack and debugstack(3, 12, 0) or ""
	-- The game's own function the call went into, when the stack starts there: [C]: in function 'Hide'
	local places = { strmatch(stack, "^%[C%]: in function [`'\"]?([%w_:%.]+)") }
	for file, line in string.gmatch(stack, ADDON_NAME.."[/\\]([^\"%]:]+)[\"%]]*:(%d+)") do
		if #places < 5 then
			tinsert(places, file..":"..line)
		end
	end
	return #places > 0 and table.concat(places, " < ") or "no Wanted code on the stack"
end

---Wraps an event handler or timer so development builds can time it (Debug.lua); released builds get it as is.
---@param label string
---@param func function
---@return function
function Wanted:Timed(label, func)
	return func
end

---Appends a line to the debug log, and in development builds to the client's log file on disk (Logs\General.log):
---every player's copy writing its chatter to disk would be wasted work.
function Wanted:Log(fmt, ...)
	local msg = select("#", ...) > 0 and format(fmt, ...) or fmt
	local line = date("%H:%M:%S").." "..msg
	private.logPos = private.logPos % MAX_LOG + 1
	private.log[private.logPos] = line
	if Wanted.DEV and C_Log and C_Log.LogMessage then
		C_Log.LogMessage("WANTED "..line)
	end
end

---The last lines of the debug log, oldest first.
---@param count number?
---@return string[]
function Wanted:GetLogLines(count)
	count = min(count or MAX_LOG, MAX_LOG)
	local lines = {}
	for i = count - 1, 0, -1 do
		local index = (private.logPos - i - 1) % MAX_LOG + 1
		if private.log[index] then
			tinsert(lines, private.log[index])
		end
	end
	return lines
end

---Prints the last lines of the debug log.
function Wanted:PrintLog(count)
	local lines = Wanted:GetLogLines(count or 30)
	if #lines == 0 then
		Wanted:Print("Debug log is empty.")
		return
	end
	for _, line in ipairs(lines) do
		Wanted:Print("%s", line)
	end
end



-- ============================================================================
-- Slash command
-- ============================================================================

private.commands = {}

---Parses "1.2.3", "1.2.3-beta.4" or "1.2.3-alpha.4", with or without a leading "v" (anything after, like
---"-dev", is ignored).
---@param version any
---@return table? { major, minor, patch, stage (1 alpha, 2 beta, 3 release), pre }
function Wanted:ParseVersion(version)
	if type(version) ~= "string" or #version > 32 then
		return nil
	end
	-- Released versions carry the tag's "v" (v0.1.0-beta.1); development ones don't
	local major, minor, patch, rest = strmatch(version, "^v?(%d+)%.(%d+)%.(%d+)(.*)$")
	if not major then
		return nil
	end
	local stage, pre = 3, 0
	local alpha, beta = strmatch(rest, "^%-alpha%.(%d+)"), strmatch(rest, "^%-beta%.(%d+)")
	if alpha then
		stage, pre = 1, tonumber(alpha)
	elseif beta then
		stage, pre = 2, tonumber(beta)
	end
	return { tonumber(major), tonumber(minor), tonumber(patch), stage, pre }
end

---Whether a message saying it came from this version is, in the live world, from a beta release: one before
---FIRST_LIVE_VERSION, or one that says no version. Never in the beta.
---@param version any
---@return boolean
function Wanted:IsBetaRelease(version)
	return Wanted.WORLD == "live" and (not Wanted:ParseVersion(version) or Wanted:IsNewerVersion(Wanted.FIRST_LIVE_VERSION, version))
end

---Whether a version is a release (tagged and published) rather than a development build ("-dev"). Only
---releases tell anyone to update: a build on a developer's PC is not out.
---@param version any
---@return boolean
function Wanted:IsRelease(version)
	return Wanted:ParseVersion(version) ~= nil and not strfind(version, "%-dev")
end

---Whether version a is newer than version b. False when either can't be read.
function Wanted:IsNewerVersion(a, b)
	local pa, pb = Wanted:ParseVersion(a), Wanted:ParseVersion(b)
	if not pa or not pb then
		return false
	end
	for i = 1, 5 do
		if pa[i] ~= pb[i] then
			return pa[i] > pb[i]
		end
	end
	return false
end

---This build's version as shown in the window: one "v", and a daily data build (v1.27.3-data.20261018) as its code
---version, since only the site's snapshot changed.
---@param version any
---@return string
function Wanted:VersionLabel(version)
	local text = gsub(gsub(tostring(version or "?"), "^v", ""), "%-data%.%d+$", "")
	return "v"..text
end

---Formats a parsed version back into text, so nothing a peer sent is shown as is.
function private.VersionText(parsed)
	local text = format("%d.%d.%d", parsed[1], parsed[2], parsed[3])
	if parsed[4] == 1 then
		return text.."-alpha."..parsed[5]
	elseif parsed[4] == 2 then
		return text.."-beta."..parsed[5]
	end
	return text
end

-- The newest version wins: once another player's client reports a newer release, the shared side of Wanted
-- (bounties, claims, payments, sync) pauses until this client is updated, so old and new never write
-- different things to the same network. What only reads the game (Nearby window, alerts, hotspots, map)
-- keeps working. Anyone can claim any version number, so a claim has to look like a real release and come from
-- several players (VERSION_VOTES), and a lock lifts when nobody on that version has been seen for three days.
local REQUIRED_KEEP_SECONDS = 3 * 24 * 60 * 60

-- One player can claim any version, so a newer one locks only once this many players have said they run it, and only
-- a few minor versions ahead (the next major's first few too). A lock from before these rules (one player's word)
-- lifts at the next load. A player's word counts for an hour.
local VERSION_VOTES = 3
local MAX_MINOR_AHEAD = 2
local VERSION_VOTE_SECONDS = 60 * 60

---Whether a reported version could be a real release after ours.
function private.IsPlausibleUpdate(version)
	local theirs, ours = Wanted:ParseVersion(version), Wanted:ParseVersion(Wanted.VERSION)
	if not theirs or not ours then
		return false
	end
	return (theirs[1] == ours[1] and theirs[2] <= ours[2] + MAX_MINOR_AHEAD)
		or (theirs[1] == ours[1] + 1 and theirs[2] <= MAX_MINOR_AHEAD)
end

---Counts a player saying they run a version, by minor version (a player's latest word for each counts, for an hour):
---one player naming many versions holds one vote in each. Returns how many players lately said they run that minor
---version, and the newest version enough of them (VERSION_VOTES) run at least.
---@param text string the version
---@param sender string?
---@return number votes
---@return string version
function private.VoteVersion(text, sender)
	local parsed = Wanted:ParseVersion(text)
	local key = parsed[1].."."..parsed[2]
	-- In saved data, so a /reload doesn't lose them (CheckRequiredUpdate tidies them at load)
	local votes = Wanted.db.versionVotes
	local entry = votes[key]
	if not entry then
		entry = {}
		votes[key] = entry
	end
	local now = GetServerTime()
	if type(sender) == "string" then
		if not entry[sender] then
			Wanted:Log("Version: %s says they run %s", sender, text)
		end
		entry[sender] = { v = text, t = now }
	end
	local versions = {}
	for who, said in pairs(entry) do
		if now - said.t > VERSION_VOTE_SECONDS then
			entry[who] = nil
		else
			versions[#versions + 1] = said.v
		end
	end
	sort(versions, function(a, b) return Wanted:IsNewerVersion(a, b) end)
	return #versions, versions[min(#versions, VERSION_VOTES)] or text
end

---The desktop app's version, if it's set up on this computer: it writes it into !!WantedLink (WantedAppInfo)
---as it runs. Nil without the app.
---@return string?
function Wanted:AppVersion()
	local info = WantedAppInfo
	if type(info) == "table" and Wanted:ParseVersion(info.running) then
		return info.running
	end
	return nil
end

-- The app says when it last ran, to the half hour (from 0.2.1). Longer ago than this, it isn't running.
local APP_STALE_SECONDS = 3 * 60 * 60

-- When the game read !!WantedLink: at login or /reload only, like every addon file. It loads before this addon
-- ("!!" sorts first), so this is the moment its "seen" was current.
local APP_INFO_READ_AT = GetServerTime()

---How long ago the app last ran, when it had already stopped by the time the game read its file: it said so on
---quitting (stopped, from app 0.2.55), or its time is stale; nil when it was running then, isn't set up, or is too
---old to say (before 0.2.1). The file is read only at login or /reload,
---so hours into a session its time is old even while the app runs: it's judged against the moment it was read.
---@return number? seconds
function Wanted:AppNotRunningFor()
	local info = WantedAppInfo
	if type(info) ~= "table" or not Wanted:AppVersion() then
		return nil
	end
	local seen = tonumber(info.seen)
	if info.stopped == 1 or info.stopped == true then
		-- The app said it quit (from 0.2.55; it writes again without this when it starts), however fresh its time
		-- (2026-10-17: "app is quit, reloaded, still shows running")
		return max(1, GetServerTime() - (seen or GetServerTime()))
	end
	if not seen or APP_INFO_READ_AT - seen <= APP_STALE_SECONDS then
		return nil
	end
	return GetServerTime() - seen
end

---Whether the Wanted app is on this computer: it says its version, or it wrote this account a catch-up.
---@return boolean
function Wanted:HasApp()
	return Wanted:AppVersion() ~= nil or (Wanted.Challenges ~= nil and Wanted.Challenges:HasApp())
end

---The one sentence for a feature the app carries, when there is no app: what needs it, and what to do.
---@param what string "Saving a calling card", "Uploading your poster"
---@return string
function Wanted:NeedsApp(what)
	return what.." needs the Wanted app on this computer. Get it at wanteddeadordead.com/app, start it, then /reload."
end

---How many apps the network has running, for development builds to show; nil when the app hasn't said.
---@return number?
function Wanted:AppsRunning()
	local info = WantedAppInfo
	local n = type(info) == "table" and tonumber(info.apps)
	return n and n > 0 and floor(n) or nil
end

---The Wanted desktop app writes its own version and the newest one out into !!WantedLink (WantedAppInfo).
---When it's behind, says so once a login: most players are in game, not looking at the tray. The versions
---are rebuilt from what they parse to, so nothing another addon put there is shown as is.
---@return boolean told
function Wanted:CheckAppVersion()
	local info = WantedAppInfo
	if type(info) ~= "table" then
		return false
	end
	local running, latest = Wanted:ParseVersion(info.running), Wanted:ParseVersion(info.latest)
	if not running or not latest or not Wanted:IsNewerVersion(info.latest, info.running) then
		return false
	end
	Wanted:Print("The Wanted app %s is out (you have %s). Get it from the app's tray menu or wanteddeadordead.com/app.",
		private.VersionText(latest), private.VersionText(running))
	return true
end

---Another player's client reported its version. A newer, plausible one that enough players report means this client
---must update.
---@param version any
---@param sender string? who said it; nobody's word alone locks anything
function Wanted:NoteVersion(version, sender)
	if not Wanted:IsRelease(version) or not Wanted:IsNewerVersion(version, Wanted.VERSION) or not Wanted.db then
		return
	end
	if not private.IsPlausibleUpdate(version) then
		Wanted:Log("Version %s reported, too far ahead to be real; ignored", tostring(version))
		return
	end
	local text = private.VersionText(Wanted:ParseVersion(version))
	local required = Wanted.db.requiredVersion
	-- Anyone on the locked version, or a newer patch of it, keeps the lock fresh (it lapses when nobody on it is seen)
	local lockedAt = required and Wanted:ParseVersion(required.version)
	local parsed = Wanted:ParseVersion(text)
	if lockedAt and parsed[1] == lockedAt[1] and parsed[2] == lockedAt[2] and not Wanted:IsNewerVersion(required.version, text) then
		required.seen = GetServerTime()
	end
	if required and not Wanted:IsNewerVersion(text, required.version) then
		return
	end
	local votes
	votes, text = private.VoteVersion(text, sender)
	if votes < VERSION_VOTES then
		return
	end
	if required and not Wanted:IsNewerVersion(text, required.version) then
		-- The vote still lands on the version already required (a newer patch heard from one player doesn't move
		-- it): no new lock, no repeat of the notice (2026-10-17: it was said again at every peer)
		required.seen, required.votes = GetServerTime(), votes
		return
	end
	Wanted.db.requiredVersion = { version = text, seen = GetServerTime(), votes = votes }
	Wanted:Log("!! Version: %s is newer than ours; shared features wait for the update", text)
	Wanted.newerVersion = text
	private.TellUpdate()
	if Wanted.UI and Wanted.UI.Refresh then
		Wanted.UI:Refresh()
	end
end

local DOWNLOAD_URL = "https://www.curseforge.com/wow/addons/wanted-dead-or-dead"

---Says this client is behind and where to get the new one: when a newer release is first seen, and at each
---login until it's updated.
function private.TellUpdate()
	Wanted:Print("Your version is outdated. Wanted %s is out; download it from %s. Bounties, claims and sharing are paused until you update. The Nearby window, alerts, hotspots and the map keep working.",
		Wanted:GetRequiredUpdate(), DOWNLOAD_URL)
end

---At login: repeats the update notice while this client is behind.
---@return boolean told
function Wanted:RemindUpdate()
	if not Wanted:GetRequiredUpdate() then
		return false
	end
	private.TellUpdate()
	return true
end

---The version this client has to update to before its shared side works again, or nil.
---@return string?
function Wanted:GetRequiredUpdate()
	local required = Wanted.db and Wanted.db.requiredVersion
	return required and required.version or nil
end

---Keeps the saved version votes sound: { ["major.minor"] = { [player] = { v, t } } }, each vote for an hour.
function private.TidyVersionVotes(db)
	if type(db.versionVotes) ~= "table" then
		db.versionVotes = {}
	end
	local now = GetServerTime()
	for key, entry in pairs(db.versionVotes) do
		if type(key) ~= "string" or type(entry) ~= "table" then
			db.versionVotes[key] = nil
		else
			for who, said in pairs(entry) do
				if type(who) ~= "string" or type(said) ~= "table" or type(said.v) ~= "string" or type(said.t) ~= "number"
					or now - said.t > VERSION_VOTE_SECONDS or said.t > now + 3600 then
					entry[who] = nil
				end
			end
			if not next(entry) then
				db.versionVotes[key] = nil
			end
		end
	end
end

---Lifts the update lock once this client is on that version, or when nobody on it has been seen for a while; also one
---no longer plausible from the version running, or one from before locks needed several players.
function private.CheckRequiredUpdate(db)
	private.TidyVersionVotes(db)
	local required = db.requiredVersion
	if not required then
		return
	end
	if not Wanted:IsNewerVersion(required.version, Wanted.VERSION) or GetServerTime() - (required.seen or 0) > REQUIRED_KEEP_SECONDS
		or not private.IsPlausibleUpdate(required.version) or (tonumber(required.votes) or 0) < VERSION_VOTES then
		db.requiredVersion = nil
		return
	end
	Wanted.newerVersion = required.version
end

-- Commands that change shared records; paused while an update is required
local SHARED_COMMANDS = { post = true, raise = true, pass = true, confirm = true, dispute = true, pay = true, link = true }

---Registers a /wanted subcommand.
---@param name string
---@param help string
---@param func fun(args: string)
function Wanted:RegisterCommand(name, help, func)
	private.commands[name] = { help = help, func = func }
end

---Runs a subcommand by name.
---@param cmd string
---@param args string
function Wanted:RunCommand(cmd, args)
	local info = private.commands[cmd]
	if info and SHARED_COMMANDS[cmd] and Wanted:GetRequiredUpdate() then
		Wanted:Print("Update Wanted to %s first: bounties, claims and payments are paused until you do.", Wanted:GetRequiredUpdate())
	elseif info then
		info.func(args or "")
	else
		Wanted:Print("No such view: %s", tostring(cmd))
	end
end

-- ============================================================================
-- Ruleset
-- ============================================================================

-- Wanted runs on the PvP ruleset only. On a Normal-ruleset character it stays idle: no module starts, so nothing is
-- recorded, shown or shared, and the account's data (shared with its PvP characters) is left as it is.
local IDLE_MESSAGE = "Wanted is for the PvP ruleset. This character plays on Normal, so Wanted stays idle here: nothing is recorded or shared. Your PvP characters' data is untouched."

---A realm's ruleset, "pvp" or "normal": by the app's map from wanteddeadordead.com (realm number to ruleset), else by
---the realm's name ("PvE" in it means Normal). Anything unknown is PvP.
---@param id number? the realm number (Wanted:RealmID())
---@param name string? the realm's name
---@param map table? the catch-up's rulesets
---@return string
function Wanted.RulesetFor(id, name, map)
	local known = type(map) == "table" and id and map[tostring(id)]
	if known == "pvp" or known == "normal" then
		return known
	end
	if type(name) == "string" and strfind(strlower(name), "pve", 1, true) then
		return "normal"
	end
	return "pvp"
end

---The realm number in a player GUID ("Player-6932-0A1B2C3D"), or nil.
---@param guid any
---@return number?
function private.RealmOfGUID(guid)
	if (issecretvalue and issecretvalue(guid)) or type(guid) ~= "string" then
		return nil
	end
	local id = tonumber(strmatch(guid, "^Player%-(%d+)%-"))
	return id and id > 0 and id or nil
end

---A realm name that can be used: a non-empty string of at most MAX_REALM_BYTES.
local MAX_REALM_BYTES = 64
function private.CleanRealmName(name)
	if (issecretvalue and issecretvalue(name)) or type(name) ~= "string" or name == "" or #name > MAX_REALM_BYTES then
		return nil
	end
	return name
end

---Our realm's number. Since 2026-11-20 the game answers GetRealmID() with 0 and GetRealmName() with "", but the
---player's own GUID still names the realm, so that is where the number comes from.
---@return number? id
function Wanted:RealmID()
	return private.RealmOfGUID(UnitGUID("player"))
end

---Takes in the realm the app's catch-up says this account is on ({ id, name }; the name may be ""), kept for RealmName
---while the catch-up's own table is let go. Anything malformed is left out.
---@param realm any
function Wanted:NoteAppRealm(realm)
	private.appRealm = nil
	if type(realm) == "table" and type(realm.id) == "number" and realm.id > 0 and realm.id < 1e9 then
		private.appRealm = { id = realm.id, name = private.CleanRealmName(realm.name) }
	end
end

---Our realm's name when anything knows it: the game's, else the app's for this realm number, else the one saved for it
---(a blank never replaces a name saved for the same number). Nil when unknown.
---@return string?
function Wanted:RealmName()
	local name = private.CleanRealmName(GetRealmName and GetRealmName())
	if name then
		return name
	end
	local id = Wanted:RealmID()
	if not id then
		return nil
	end
	local app, saved = private.appRealm, Wanted.db and Wanted.db.realm
	if app and app.id == id and app.name then
		return app.name
	end
	if type(saved) == "table" and saved.id == id then
		return private.CleanRealmName(saved.name)
	end
	return nil
end

---The ruleset of the character logging in, noting its realm for the app (the server learns realm names from it).
---The saved name is kept while the number is the same one, so a blank answer never wipes it.
function private.LoginRuleset()
	local id = Wanted:RealmID()
	local catchup = type(WantedAppCatchup) == "table" and WantedAppCatchup[Wanted.db.accountMark]
	Wanted:NoteAppRealm(type(catchup) == "table" and catchup.realm or nil)
	local saved = type(Wanted.db.realm) == "table" and Wanted.db.realm or {}
	local name
	if id then
		name = Wanted:RealmName() or ""
		Wanted.db.realm = { id = id, name = name }
	else
		name = private.CleanRealmName(GetRealmName and GetRealmName()) or private.CleanRealmName(saved.name) or ""
		Wanted.db.realm = { id = saved.id, name = name }
	end
	return Wanted.RulesetFor(id or saved.id, name, type(catchup) == "table" and catchup.rulesets or nil)
end

function private.OnSlashCommand(input)
	if Wanted.idle then
		Wanted:Print(IDLE_MESSAGE)
		return
	end
	local cmd, args = strmatch(strtrim(input or ""), "^(%S*)%s*(.*)$")
	cmd = strlower(cmd)
	if cmd == "" then
		if Wanted.UI and Wanted.UI.Toggle then
			Wanted.UI:Toggle()
			return
		end
		cmd = "status"
	end
	local info = private.commands[cmd]
	if not info then
		Wanted:Print("Commands:")
		local names = {}
		for name in pairs(private.commands) do
			tinsert(names, name)
		end
		sort(names)
		for _, name in ipairs(names) do
			Wanted:Print("  /wanted %s - %s", name, private.commands[name].help)
		end
		return
	end
	Wanted:RunCommand(cmd, args)
end

SLASH_WANTED1 = "/wanted"
SlashCmdList["WANTED"] = private.OnSlashCommand

Wanted:RegisterCommand("debug", "Prints the last lines of the debug log (/wanted debug 100 for more).", function(args)
	Wanted:PrintLog(tonumber(args) or (private.capture and 300) or 30)
end)

Wanted:RegisterCommand("status", "Shows the version and what is stored.", function()
	local db = Wanted.db
	local settings = db.settings
	Wanted:Print("v%s, data layout %d, faction %s.", Wanted.VERSION, db.version, UnitFactionGroup("player") or "?")
	-- The desktop app's restore sets WantedRestoreFilled when the game didn't load the saved data itself
	local restored = type(WantedRestoreFilled) == "table" and WantedRestoreFilled.WantedDB
	Wanted:Print("Saved data: %s.", restored and "restored by the desktop app (the game didn't load it)" or "loaded by the game")
	Wanted:Print("Board filter: minimum %s, zone %s. Announce new bounties: %s.", settings.minBounty > 0 and GetCoinTextureString(settings.minBounty) or "none", settings.zoneFilter or "all", settings.announce and "yes" or "no")
	for _, module in ipairs(private.modules) do
		if module.Status then
			Wanted:Print("  %s", module:Status())
		end
	end
end)



-- ============================================================================
-- Error capture (for bug reports)
-- ============================================================================

---Notes Lua errors that come from this addon's files, then hands every error on to whatever handler was
---there before (the default one, or an error-collecting addon), so nothing else changes.
function private.WatchErrors()
	if not geterrorhandler or not seterrorhandler then
		return
	end
	local previous = geterrorhandler()
	seterrorhandler(function(err, ...)
		if type(err) == "string" and strfind(err, "AddOns[/\\]"..ADDON_NAME.."[/\\]") then
			pcall(Wanted.NoteProblem, Wanted, err)
		end
		if previous then
			return previous(err, ...)
		end
	end)
end



-- ============================================================================
-- Lifecycle
-- ============================================================================

---What was going on when the client blocked something: the blocked function is often UNKNOWN on this
---client, so combat, what the mouse was over and which windows were open are the clues.
function private.BlockContext()
	local parts = { InCombatLockdown() and "in combat" or "out of combat" }
	local ok, text = pcall(function()
		local foci = GetMouseFoci and GetMouseFoci() or (GetMouseFocus and { GetMouseFocus() }) or {}
		local focus = foci[1]
		if focus and focus.GetDebugName then
			tinsert(parts, "mouse over "..tostring(focus:GetDebugName()))
		end
		if WorldMapFrame and WorldMapFrame:IsShown() then
			tinsert(parts, "world map open")
		end
		if Wanted.NearbyWindow and Wanted.NearbyWindow.IsShown and Wanted.NearbyWindow:IsShown() then
			tinsert(parts, "Nearby window open")
		end
		if Wanted.UI and Wanted.UI.IsShown and Wanted.UI:IsShown() then
			tinsert(parts, "Wanted window open")
		end
		return table.concat(parts, ", ")
	end)
	return ok and text or table.concat(parts, ", ")
end

-- ============================================================================
-- Fights and background work
-- ============================================================================

-- In a fight the addon keeps recording and does nothing else it can put off: sync work waits until combat has
-- been over a few seconds, then runs a few milliseconds a frame so it never stalls the game.
local COMBAT_SETTLE_SECONDS = 3
local WORK_MS_PER_FRAME = 3
private.inCombat = false
private.combatGen = 0
private.combatEndListeners = {}
private.work, private.workHead, private.workTail = {}, 1, 0
private.workFrame = CreateFrame("Frame")
private.workFrame:Hide()

---Whether the player is in a fight (and for a few seconds after), when only recording should happen.
---@return boolean
function Wanted:InCombat()
	return private.inCombat
end

---Whether the player is in any instance (dungeon, raid, battleground, arena, scenario): there the game keeps other
---units' identity secret, so Wanted reads no other unit, and nothing there is world PvP.
---@return boolean
function Wanted:InInstance()
	return IsInInstance() == true
end

-- What a reload the game blocked says (a typed /reload runs from the game's own chat code), and what a button says
-- where it doesn't ask for one at all
local RELOAD_REFUSED = "The game didn't allow a reload here. Type /reload."
local RELOAD_NOT_BY_BUTTON = "A button can't reload in a fight or inside an instance. Type /reload."
-- How long after a reload button's click a blocked Reload() is that click's (Core's ADDON_ACTION_BLOCKED branch)
local RELOAD_BLOCK_SECONDS = 2

---Whether a reload button may reload now. On 2026-11-26 the client blocked the report dialog's Reload now (ReloadUI)
---inside a dungeon, out of combat ("The client blocked Reload()"); C_UI.Reload's API documentation lists no
---restriction, so this goes by what was seen: not in combat and not in an instance.
---@return boolean
function Wanted:CanReload()
	return not InCombatLockdown() and not Wanted:InInstance()
end

---Reloads the UI for a button the player clicked: where CanReload says no, it says to type /reload instead. A
---blocked reload right after (ADDON_ACTION_BLOCKED for Reload()) says the same, rather than the generic line.
---@param reload function? ReloadUI or C_UI.Reload (C_UI.Reload when nil)
---@return boolean asked whether the reload was asked for
function Wanted:Reload(reload)
	if not Wanted:CanReload() then
		Wanted:Print(RELOAD_NOT_BY_BUTTON)
		return false
	end
	private.reloadAskedAt = GetTime()
	;(reload or C_UI.Reload)()
	return true
end

---Whether the player is in a battleground or arena: the game blocks addon messages and hides chat text from addons
---there, and world PvP (kills, sightings, bounties, alerts) doesn't count.
---@return boolean
function Wanted:InPvPMatch()
	local _, kind = IsInInstance()
	return kind == "pvp" or kind == "arena"
end

---Registers a function called once each fight is over.
---@param func function
function Wanted:OnCombatEnd(func)
	tinsert(private.combatEndListeners, func)
end

---Queues work to run between frames, a little at a time, and never during a fight.
---@param func function
function Wanted:QueueWork(func)
	private.workTail = private.workTail + 1
	private.work[private.workTail] = func
	private.workFrame:Show()
end

---How many pieces of queued work are waiting.
---@return number
function Wanted:QueuedWork()
	return private.workTail - private.workHead + 1
end

---Sets the work done with a frame's time left once the queue is empty: func(ms) does up to ms milliseconds and says
---whether there's more. Signature checks (Crypto) run there: they take many frames, and work in the queue makes the
---sync hold what arrives, so they don't go in it.
---@param func fun(ms: number): boolean
function Wanted:SetIdleWork(func)
	private.idleWork = func
	private.idleMore = true
	private.workFrame:Show()
end

---Runs queued work for up to ms milliseconds (none during a fight), then the idle work with what's left. The work
---frame calls it every frame.
---@param ms number
function Wanted:DoQueuedWork(ms)
	if private.inCombat then
		return
	end
	local start = debugprofilestop()
	while private.workHead <= private.workTail and debugprofilestop() - start < ms do
		local func = private.work[private.workHead]
		private.work[private.workHead] = nil
		private.workHead = private.workHead + 1
		func()
	end
	if private.workHead > private.workTail then
		private.work, private.workHead, private.workTail = {}, 1, 0
		if private.idleWork and private.idleMore then
			private.idleMore = private.idleWork(ms - (debugprofilestop() - start))
		end
		if not private.idleMore then
			private.workFrame:Hide()
		end
	end
end

---Wakes the idle work after it said it had nothing more to do.
function Wanted:WakeIdleWork()
	private.idleMore = true
	private.workFrame:Show()
end

private.workFrame:SetScript("OnUpdate", function()
	Wanted:DoQueuedWork(WORK_MS_PER_FRAME)
end)

function private.OnCombatChanged(inCombat)
	private.combatGen = private.combatGen + 1
	if inCombat then
		if not private.inCombat then
			Wanted:Log("Combat: recording only until the fight is over")
		end
		private.inCombat = true
		return
	end
	local gen = private.combatGen
	C_Timer.After(COMBAT_SETTLE_SECONDS, function()
		if gen ~= private.combatGen or not private.inCombat then
			return
		end
		private.inCombat = false
		Wanted:Log("Combat: over, %d pieces of work to catch up on", Wanted:QueuedWork())
		for _, func in ipairs(private.combatEndListeners) do
			func()
		end
	end)
end

private.frame:RegisterEvent("ADDON_LOADED")
private.frame:RegisterEvent("PLAYER_LOGIN")
private.frame:RegisterEvent("PLAYER_REGEN_DISABLED")
private.frame:RegisterEvent("PLAYER_REGEN_ENABLED")
-- These name the function the client refused, which the popup on this client does not
private.frame:RegisterEvent("ADDON_ACTION_BLOCKED")
private.frame:RegisterEvent("ADDON_ACTION_FORBIDDEN")
private.frame:SetScript("OnEvent", function(_, event, arg1, arg2)
	if event == "ADDON_LOADED" and arg1 == ADDON_NAME then
		private.WatchErrors()
		private.LoadDB()
		Wanted:Log("Loaded v%s, data layout %d", Wanted.VERSION, Wanted.db.version)
		private.CallModules("OnLoad")
		private.loaded = true
	elseif event == "PLAYER_LOGIN" then
		Wanted:Log("Login as %s (%s)", UnitName("player"), UnitFactionGroup("player") or "?")
		if private.newerData then
			Wanted:Print("Your saved data is from a newer version of Wanted. Update the addon to use it; until then nothing you do this session is saved, and your data is left as it is.")
		end
		if private.LoginRuleset() == "normal" then
			Wanted.idle = true
			Wanted:Log("Normal ruleset (realm %s): idle", tostring(Wanted.db.realm.id))
			C_Timer.After(6, function() Wanted:Print(IDLE_MESSAGE) end)
			return
		end
		private.CallModules("OnEnable")
		Wanted:RemindUpdate()
		Wanted:CheckAppVersion()
		-- A moment after the loading screen, so it isn't lost behind it
		C_Timer.After(6, function() Wanted:PromptForApp() end)
		-- Minutes in with no app detected: the one line on what it brings (PageWeb)
		C_Timer.After(Wanted:AppNudgeSeconds(), function() Wanted:NudgeForApp() end)
	elseif event == "PLAYER_REGEN_DISABLED" or event == "PLAYER_REGEN_ENABLED" then
		private.OnCombatChanged(event == "PLAYER_REGEN_DISABLED")
	elseif event == "ADDON_ACTION_BLOCKED" or event == "ADDON_ACTION_FORBIDDEN" then
		if arg1 == ADDON_NAME then
			Wanted:NoteProblem(format("%s: %s (%s) from %s; last: %s", event, tostring(arg2), private.BlockContext(),
				private.BlockedFrom(), private.TrailText()))
			-- A reload one of our buttons just asked for (Wanted:Reload): the plain answer, once
			local asked = private.reloadAskedAt
			if asked and GetTime() - asked <= RELOAD_BLOCK_SECONDS and tostring(arg2):find("Reload", 1, true) then
				private.reloadAskedAt = nil
				Wanted:Print(RELOAD_REFUSED)
			else
				Wanted:Print("The client blocked %s. /wanted bug makes a report you can send.", tostring(arg2))
			end
		end
	end
end)
