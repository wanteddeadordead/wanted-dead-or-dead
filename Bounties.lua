-- Wanted: bounties and claims. A bounty is a record naming a target GUID and an amount; a claim is a
-- hunter's record that their honor-credited kill matched an open bounty. A claim's level is computed
-- from the records, never stored: 1 = the hunter's own client, 2 = another client witnessed the same
-- death, 3 = the poster confirmed it. Posters raise, confirm or dispute; hunters pass what is too low.

local _, Wanted = ...
local Bounties = Wanted:NewModule("Bounties")
local Store = Wanted.Store
local Recorder = Wanted.Recorder
local private = {}
local EXPIRY_SECONDS = 7 * 24 * 60 * 60
local MIN_BOUNTY = 10 * 100 -- 10s
-- A hunter's commitment holds this long (renewable); while it does, the poster can't withdraw the bounty
-- A hunt lasts a day: finding one player online in the open world can take days, and Renew starts the day
-- again. Every client must agree on this to agree whether a withdrawal counted, so it only changes with a
-- release everyone takes.
local HUNT_SECONDS = 24 * 60 * 60
Bounties.HUNT_SECONDS = HUNT_SECONDS
Bounties.MIN_BOUNTY = MIN_BOUNTY
-- A death record from another client counts as a witness within this many seconds of the kill
local WITNESS_WINDOW = 30
Bounties.WITNESS_WINDOW = WITNESS_WINDOW
Bounties.EXPIRY_SECONDS = EXPIRY_SECONDS



-- ============================================================================
-- Lifecycle
-- ============================================================================

function Bounties:OnEnable()
	-- Whether a bounty is open depends on bounty records only: its raises (expiry), claims confirmed by the
	-- poster, payments, withdrawals and hunts. Deaths and kills in a busy fight don't change it.
	for _, kind in ipairs({ "bounty", "raise", "claim", "confirm", "payment", "withdraw", "hunt" }) do
		Store:OnRecord(kind, function() private.openCache = nil end)
	end
	Store:OnRecord("kill", private.OnKill)
	Store:OnRecord("death", private.IndexDeath)
	Store:OnRecord("bounty", private.LearnTarget)
	Store:OnRecord("bounty", private.OnBountyNews)
	Store:OnRecord("raise", private.OnBountyNews)
	Store:OnRecord("claim", private.OnClaimNews)
	Store:OnRecord("confirm", private.OnDecisionNews)
end

---What a bounty says about its target (the poster's notes when they posted it), for a client that doesn't know
---them: fills only what this client doesn't know, and a last sighting only if newer than its own, marked as
---seen by the poster. Never counts as this client seeing them.
function private.LearnTarget(bounty, isOwn)
	local d = bounty.data
	if isOwn or type(d.target) ~= "string" or Store:IsTest(bounty) then
		return
	end
	local player = Store:GetPlayer(d.target) or {}
	local info = {}
	local function Fill(key, value, kind)
		if player[key] == nil and type(value) == kind then
			info[key] = value
		end
	end
	Fill("name", d.targetName, "string")
	Fill("class", d.class, "string")
	Fill("race", d.race, "string")
	Fill("level", d.level, "number")
	-- Never the guild: a kill of them would then claim a bounty on that guild on this bounty's word alone
	Fill("faction", d.faction, "string")
	if type(d.seenAt) == "number" and d.seenAt <= GetServerTime() and d.seenAt > (player.lastSeen or 0) then
		info.lastSeen = d.seenAt
		info.seenBy = bounty.origin
		info.zone = type(d.zone) == "string" and d.zone or nil
		info.x = type(d.x) == "number" and d.x or nil
		info.y = type(d.y) == "number" and d.y or nil
		info.mapId = type(d.mapId) == "number" and d.mapId or nil
	end
	if next(info) then
		Store:UpdatePlayer(d.target, info, false)
	end
end

function Bounties:Status()
	local open, mine = 0, 0
	for bounty in Bounties:OpenIterator() do
		open = open + 1
		if bounty.origin == Store:GetOrigin() then
			mine = mine + 1
		end
	end
	local claims = 0
	for _ in Store:Iterator("claim") do
		claims = claims + 1
	end
	return format("Bounties: %d open (%d yours), %d claims.", open, mine, claims)
end



-- ============================================================================
-- Money helpers (plain text, no colour codes)
-- ============================================================================

---Parses "1g 20s", "50s", "1g", "150c" or a bare number of gold into copper.
---@param str string
---@return number? copper
function Bounties:ParseMoney(str)
	str = strlower(strtrim(str or ""))
	if str == "" then
		return nil
	end
	local copper
	if strmatch(str, "^%d+%.?%d*$") then
		copper = floor(tonumber(str) * 10000 + 0.5)
	else
		copper = private.ParseUnits(str)
	end
	-- More than the game's money holds would be refused by everyone else (Store:IsWellFormed)
	return copper and copper <= Store.MAX_COPPER and copper or nil
end

---"1g 20s", "50s" or "150c" in copper, or nil.
function private.ParseUnits(str)
	local copper, matched = 0, false
	for amount, unit in gmatch(str, "(%d+%.?%d*)%s*([gsc])") do
		matched = true
		local n = tonumber(amount)
		if unit == "g" then
			copper = copper + n * 10000
		elseif unit == "s" then
			copper = copper + n * 100
		else
			copper = copper + n
		end
	end
	return matched and floor(copper + 0.5) or nil
end

---Formats copper as "1g 2s 3c".
---@param copper number
---@return string
function Bounties:FormatMoney(copper)
	copper = floor(copper + 0.5)
	local gold = floor(copper / 10000)
	local silver = floor(copper % 10000 / 100)
	copper = copper % 100
	local parts = {}
	if gold > 0 then
		tinsert(parts, gold.."g")
	end
	if silver > 0 then
		tinsert(parts, silver.."s")
	end
	if copper > 0 or #parts == 0 then
		tinsert(parts, copper.."c")
	end
	return table.concat(parts, " ")
end



-- ============================================================================
-- Bounties
-- ============================================================================

---The total amount on a bounty, including the poster's raises (those made by a time, when given).
---@param bounty table
---@param at number? a server time: only raises made at or before it count
---@return number
function Bounties:GetAmount(bounty, at)
	local amount = bounty.data.amount
	-- A record never read (Store:Iterator) can still reach a listener as it arrives
	if type(amount) ~= "number" then
		return 0
	end
	for raise in Store:Iterator("raise") do
		if (not at or raise.t <= at) and private.IsPostersWord(raise, bounty) then
			amount = amount + raise.data.amount
		end
	end
	-- At most what the game's money holds (a record from before the cap can say more)
	return min(amount, Store.MAX_COPPER)
end

---What a claim is owed: the bounty as it stood at the kill. A raise after it doesn't raise what's owed.
---@param claim table
---@return number
function Bounties:GetOwed(claim)
	local bounty = Store:Get(claim.data.bounty)
	if not bounty then
		return 0
	end
	local killT = claim.data.killT
	return Bounties:GetAmount(bounty, type(killT) == "number" and killT or claim.t)
end

---Whether a record about a bounty (a raise, a withdrawal, a payment) is its poster's: anyone else's raise doesn't add
---to what the poster owes, and anyone else's withdrawal or payment record doesn't end the bounty. One in the poster's
---name that isn't their word (Store:Authority: unsigned though they sign, or not checked yet) doesn't count.
---@param record table
---@param bounty table
---@return boolean
function private.IsPostersWord(record, bounty)
	return record.data.bounty == bounty.id and record.origin == bounty.origin and Store:Authority(record) == "ok"
end

---Whether one of our records of a kind is waiting for a fight to end to be signed (Store:NewRecord) and matches.
---@param kind string
---@param match fun(data: table): boolean
---@return boolean
function private.IsWaiting(kind, match)
	for _, waiting in ipairs(Store:GetPending()) do
		if waiting.kind == kind and match(waiting.data) then
			return true
		end
	end
	return false
end

---Forgets which bounties are open, so the next look works it out again (a record held turned out forged).
function Bounties:ForgetOpen()
	private.openCache = nil
end

---A record's signature checked out (Verify): it counts now (Store:Authority), so which bounties are open is worked out
---again, and a bounty or a raise may put one of this client's kills inside a bounty (ClaimLate).
---@param record table
function Bounties:OnVerified(record)
	private.openCache = nil
	if record.kind == "bounty" or record.kind == "raise" then
		private.OnBountyNews(record, false)
	elseif record.kind == "claim" then
		-- It counts now, so it may be the claim that wins the bounty, and news for its poster
		private.OnClaimNews(record, false)
	end
end

---When a bounty expires (raises extend it from the raise).
---@param bounty table
---@return number
function Bounties:GetExpiry(bounty)
	local expiry = bounty.t + EXPIRY_SECONDS
	for raise in Store:Iterator("raise") do
		if private.IsPostersWord(raise, bounty) then
			expiry = max(expiry, raise.t + EXPIRY_SECONDS)
		end
	end
	return expiry
end

---Whether a bounty has a claim that the poster confirmed or that was paid (later step).
---@param bounty table
---@return boolean
function Bounties:IsSettled(bounty)
	for claim in Store:Iterator("claim") do
		if claim.data.bounty == bounty.id and (Bounties:GetClaimLevel(claim) >= 3 or Wanted.Payments:GetForClaim(claim.id)) then
			return true
		end
	end
	-- The poster's own record that they paid (its claim may not be here yet)
	for payment in Store:Iterator("payment") do
		if private.IsPostersWord(payment, bounty) then
			return true
		end
	end
	return false
end

---The best pending claim on a bounty: witnessed (level 2) but not yet confirmed or paid by the poster.
---@param bounty table
---@return table? claim
function Bounties:GetPendingClaim(bounty)
	for claim in Store:Iterator("claim") do
		if claim.data.bounty == bounty.id and Store:Authority(claim) == "ok" and Bounties:ClaimCounts(claim, bounty) and Bounties:GetClaimLevel(claim) == 2 then
			return claim
		end
	end
	return nil
end

---Hunters committed to a bounty at a moment: each hunter's latest hunt record at or before it, if that one
---started a hunt less than HUNT_SECONDS earlier (a stop record ends it).
---@param bounty table
---@param at number? a server time, default now
---@return string[] hunters
function Bounties:GetActiveHunters(bounty, at)
	at = at or GetServerTime()
	local latest = {}
	for hunt in Store:Iterator("hunt") do
		if hunt.data.bounty == bounty.id and hunt.t <= at and Store:Authority(hunt) == "ok" then
			local previous = latest[hunt.origin]
			if not previous or hunt.t > previous.t or (hunt.t == previous.t and hunt.seq > previous.seq) then
				latest[hunt.origin] = hunt
			end
		end
	end
	local hunters = {}
	for origin, hunt in pairs(latest) do
		if not hunt.data.stop and at - hunt.t < HUNT_SECONDS then
			tinsert(hunters, origin)
		end
	end
	sort(hunters)
	return hunters
end

---When this client's hunt on a bounty runs out, or nil if it isn't hunting it.
---@param bounty table
---@return number? serverTime
function Bounties:GetMyHuntEnds(bounty)
	local me = Store:GetOrigin()
	local latest
	for hunt in Store:Iterator("hunt") do
		if hunt.origin == me and hunt.data.bounty == bounty.id and (not latest or hunt.t > latest.t or (hunt.t == latest.t and hunt.seq > latest.seq)) then
			latest = hunt
		end
	end
	if not latest or latest.data.stop or GetServerTime() - latest.t >= HUNT_SECONDS then
		return nil
	end
	return latest.t + HUNT_SECONDS
end

---Whether this client is hunting a bounty now.
---@param bounty table
---@return boolean
function Bounties:IsHunting(bounty)
	local me = Store:GetOrigin()
	for _, origin in ipairs(Bounties:GetActiveHunters(bounty)) do
		if origin == me then
			return true
		end
	end
	return false
end

---Starts (or renews) this client's hunt on a bounty, or stops it.
---@param bounty table
---@param stop boolean?
---@return boolean ok
---@return string? err
function Bounties:Hunt(bounty, stop)
	if bounty.origin == Store:GetOrigin() then
		return false, "you can't hunt your own bounty"
	end
	Store:NewRecord("hunt", { bounty = bounty.id, stop = stop or nil })
	Wanted:Log("Bounties: %s hunting %s", stop and "stopped" or "started", bounty.id)
	return true
end

---Whether the poster withdrew a bounty. A withdrawal made while someone was hunting it does not count,
---judged by the records' own times, so every client reaches the same answer whatever order they arrive in.
---@param bounty table
---@return boolean
function Bounties:IsWithdrawn(bounty)
	return private.WithdrawnAt(bounty) ~= nil
end

---When a bounty's withdrawal that counted was made (the earliest, if several), or nil.
---@param bounty table
---@return number? serverTime
function private.WithdrawnAt(bounty)
	local at = nil
	for withdraw in Store:Iterator("withdraw") do
		if private.IsPostersWord(withdraw, bounty) and (not at or withdraw.t < at) and #Bounties:GetActiveHunters(bounty, withdraw.t) == 0 then
			at = withdraw.t
		end
	end
	return at
end

---Takes down one of our bounties. Only allowed while nobody has claimed it.
---@param bounty table
---@return boolean ok
---@return string? err
function Bounties:Withdraw(bounty)
	if bounty.origin ~= Store:GetOrigin() then
		return false, "only the poster can withdraw a bounty"
	end
	for claim in Store:Iterator("claim") do
		if claim.data.bounty == bounty.id and Store:Authority(claim) == "ok" and Bounties:ClaimCounts(claim, bounty) and Bounties:GetClaimLevel(claim) > 0 then
			return false, "someone has already claimed it"
		end
	end
	local hunters = Bounties:GetActiveHunters(bounty)
	if #hunters > 0 then
		return false, format("%s %s hunting it", table.concat(hunters, ", "), #hunters == 1 and "is" or "are")
	end
	Store:NewRecord("withdraw", { bounty = bounty.id })
	Wanted:Log("Bounties: withdrew %s", bounty.id)
	return true
end

---Whether this client passed on a bounty.
---@param bounty table
---@return boolean
function Bounties:IsPassed(bounty)
	for pass in Store:Iterator("pass") do
		if pass.data.bounty == bounty.id and pass.origin == Store:GetOrigin() then
			return true
		end
	end
	return false
end

---Iterates open bounties: the poster's word (Store:Authority), not expired, not settled.
---@return fun(): table?
function Bounties:OpenIterator()
	local now = GetServerTime()
	local iterator = Store:Iterator("bounty")
	return function()
		local bounty = iterator()
		while bounty and (Store:Authority(bounty) ~= "ok" or Bounties:GetExpiry(bounty) <= now or Bounties:IsSettled(bounty) or Bounties:IsWithdrawn(bounty)) do
			bounty = iterator()
		end
		return bounty
	end
end

---Open bounties on a target.
---@param guid string
---@return table[]
function Bounties:GetOpenForTarget(guid)
	return private.CopyList(private.OpenCache().byTarget[guid])
end

-- Which bounties are open, by target and by guild. Working that out walks every record several times over, and
-- the Nearby window asks for each enemy it lists, so it's kept until any record arrives or a minute passes (or
-- the next bounty expires, if sooner).
local OPEN_CACHE_SECONDS = 60

function private.OpenCache()
	local now = GetServerTime()
	local cache = private.openCache
	if cache and now < cache.validUntil then
		return cache
	end
	cache = { byTarget = {}, byGuild = {}, validUntil = now + OPEN_CACHE_SECONDS }
	for bounty in Bounties:OpenIterator() do
		local target, guild = bounty.data.target, bounty.data.guild
		if target then
			cache.byTarget[target] = cache.byTarget[target] or {}
			tinsert(cache.byTarget[target], bounty)
		end
		if guild then
			cache.byGuild[guild] = cache.byGuild[guild] or {}
			tinsert(cache.byGuild[guild], bounty)
		end
		cache.validUntil = min(cache.validUntil, Bounties:GetExpiry(bounty))
	end
	private.openCache = cache
	return cache
end

function private.CopyList(list)
	local copy = {}
	for i, item in ipairs(list or {}) do
		copy[i] = item
	end
	return copy
end

---This client's own open bounty on a target, if any.
---@param guid string
---@return table?
function Bounties:GetMyOpen(guid)
	for _, bounty in ipairs(Bounties:GetOpenForTarget(guid)) do
		if bounty.origin == Store:GetOrigin() then
			return bounty
		end
	end
	return nil
end

---Open bounties on a whole guild (any member's kill claims them).
---@param guild string
---@return table[]
function Bounties:GetOpenForGuild(guild)
	if not guild then
		return {}
	end
	return private.CopyList(private.OpenCache().byGuild[guild])
end

---This client's own open bounty on a guild, if any.
---@param guild string
---@return table?
function Bounties:GetMyOpenGuild(guild)
	for _, bounty in ipairs(Bounties:GetOpenForGuild(guild)) do
		if bounty.origin == Store:GetOrigin() then
			return bounty
		end
	end
	return nil
end

---Posts a bounty on a guild: the first kill of any one member claims it, once.
---@param guild string
---@param faction string? the guild's faction as seen
---@param amount number copper
---@return table? bounty
---@return string? err
function Bounties:PostGuild(guild, faction, amount)
	if amount < MIN_BOUNTY then
		return nil, "the minimum bounty is "..Bounties:FormatMoney(MIN_BOUNTY)
	elseif amount > Store.MAX_COPPER then
		return nil, "that's more than the game's money holds"
	end
	if Bounties:GetMyOpenGuild(guild) or private.IsWaiting("bounty", function(data) return data.guild == guild end) then
		return nil, "you already have a bounty on <"..guild..">, raise it instead"
	end
	if faction and faction == UnitFactionGroup("player") then
		return nil, "bounties are for the other faction only"
	end
	local bounty = Store:NewRecord("bounty", {
		guild = guild,
		targetName = "<"..guild..">",
		amount = amount,
	})
	Wanted:Log("Bounties: posted %s on guild %s", Bounties:FormatMoney(amount), guild)
	return bounty
end

---Posts a bounty. Returns the record, or nil and a reason.
---@param guid string
---@param name string
---@param amount number copper
---@return table? bounty
---@return string? err
function Bounties:Post(guid, name, amount)
	if amount < MIN_BOUNTY then
		return nil, "the minimum bounty is "..Bounties:FormatMoney(MIN_BOUNTY)
	elseif amount > Store.MAX_COPPER then
		return nil, "that's more than the game's money holds"
	end
	if Bounties:GetMyOpen(guid) or private.IsWaiting("bounty", function(data) return data.target == guid end) then
		-- One bounty per poster per target; more gold goes onto the existing one
		return nil, "you already have a bounty on "..(name or "them")..", raise it instead"
	end
	local player = Store:GetPlayer(guid)
	if player and player.faction and player.faction == UnitFactionGroup("player") then
		return nil, "bounties are for the other faction only"
	end
	Store:UpdatePlayer(guid, { name = name }, false)
	-- What we know about them goes with it, so hunters who never saw them (another realm, or offline at the
	-- time) still know who and where to look (LearnTarget)
	local bounty = Store:NewRecord("bounty", {
		target = guid,
		targetName = name,
		targetGuild = player and player.guild or nil,
		amount = amount,
		level = player and player.level or nil,
		zone = player and player.zone or nil,
		class = player and player.class or nil,
		race = player and player.race or nil,
		faction = player and player.faction or nil,
		seenAt = player and player.lastSeen or nil,
		x = player and player.x or nil,
		y = player and player.y or nil,
		mapId = player and player.mapId or nil,
	})
	Wanted:Log("Bounties: posted %s on %s", Bounties:FormatMoney(amount), name)
	return bounty
end



---Adds to a bounty.
---@param bounty table
---@param amount number copper
---@return table? raise nil when the amount isn't one others would take
function Bounties:Raise(bounty, amount)
	if type(amount) ~= "number" or amount <= 0 or amount ~= floor(amount) or amount > Store.MAX_COPPER then
		return nil
	end
	Wanted:Log("Bounties: raised %s by %s", bounty.id, Bounties:FormatMoney(amount))
	return Store:NewRecord("raise", { bounty = bounty.id, amount = amount })
end

---Hides a bounty from this client's board as too low.
---@param bounty table
function Bounties:Pass(bounty)
	return Store:NewRecord("pass", { bounty = bounty.id })
end

---Confirms or disputes a claim on one of our bounties. Returns false if the claim is not on ours.
---@param claim table
---@param disputed boolean
---@return boolean
function Bounties:Decide(claim, disputed)
	local bounty = Store:Get(claim.data.bounty)
	if not bounty or bounty.origin ~= Store:GetOrigin() then
		return false
	end
	Store:NewRecord("confirm", { claim = claim.id, disputed = disputed or nil })
	if disputed then
		Store:NewRecord("mark", { about = claim.origin, category = "disputed claim", evidence = claim.id })
	end
	return true
end

---Says, as the poster, that a confirmed claim of ours was paid another way (a trade, mail from another character), or
---takes that back (said false). It is the poster's own confirm record carrying said: every version reads the poster's
---latest confirm as their decision, so 1.32.1 and the server see the claim confirmed and still owed, never paid; this one
---stops the reminders for it (SaysPaid). Nothing that measures trust or money counts it: only a payment record pays. Only
---while no payment record pays the claim.
---@param claim table
---@param said boolean
---@return boolean ok
function Bounties:SayPaid(claim, said)
	local bounty = Store:Get(claim.data.bounty)
	if not bounty or bounty.origin ~= Store:GetOrigin() or Bounties:GetClaimLevel(claim) ~= 3 or Wanted.Payments:GetForClaim(claim.id) then
		return false
	end
	Store:NewRecord("confirm", { claim = claim.id, said = said and true or nil })
	return true
end

---When the poster first confirmed a claim (their earliest confirm of it that is their word and not a dispute), or nil: how
---long the hunter has waited, whatever the poster said since.
---@param claim table
---@return number? serverTime
function Bounties:GetConfirmedAt(claim)
	local bounty = Store:Get(claim.data.bounty)
	local first
	for confirm in Store:Iterator("confirm") do
		if bounty and confirm.data.claim == claim.id and confirm.origin == bounty.origin and not confirm.data.disputed
			and Store:Authority(confirm) == "ok" and (not first or confirm.t < first) then
			first = confirm.t
		end
	end
	return first
end

---Whether the poster says a confirmed claim was paid another way: their latest decision on it is a confirm saying so
---(GetDecision: only their own word counts, so one in anybody else's name is ignored).
---@param claim table
---@return boolean
function Bounties:SaysPaid(claim)
	local decision = Bounties:GetDecision(claim)
	return decision ~= nil and not decision.data.disputed and decision.data.said == true
end

---Finds who a typed name means: the current target if it matches, else a player the addon has seen.
---@param name string
---@return string? guid
---@return string? name
---@return string? why when none, if there's more to say than "not seen" (Store:FindPlayerByName)
function Bounties:ResolveName(name)
	name = strtrim(name or "")
	if name == "" then
		return nil, nil
	end
	if not Wanted:InInstance() and UnitExists("target") and UnitIsPlayer("target") then
		local targetName = GetUnitName("target", true)
		if targetName and strlower(targetName) == strlower(name) then
			return UnitGUID("target"), targetName
		end
	end
	local guid, player, why = Store:FindPlayerByName(name)
	return guid, player and player.name, why
end



-- ============================================================================
-- Claims
-- ============================================================================

---A kill of ours matched against open bounties creates claims.
function private.OnKill(kill, isOwn)
	private.IndexOwnKill(kill)
	if not isOwn then
		return
	end
	-- Bounties on this player, and on the guild they belong to
	local matching = Bounties:GetOpenForTarget(kill.data.victim)
	for _, bounty in ipairs(Bounties:GetOpenForGuild(kill.data.victimGuild)) do
		tinsert(matching, bounty)
	end
	for _, bounty in ipairs(matching) do
		if private.FileClaim(bounty, kill) then
			local text = format("killed %s, wanted for %s by %s. Claim filed.", kill.data.victimName or "?", Bounties:FormatMoney(Bounties:GetAmount(bounty)), bounty.origin)
			private.AnnounceClaim("Bounty collected: you "..text, "You "..text)
		end
	end
end

---Files this client's claim on a bounty for one of its kills, unless it can't: the bounty is ours, we already
---claimed it, or this client waits for an update (claims are shared records). Returns the claim filed.
---@param bounty table
---@param kill table
---@return table? claim
function private.FileClaim(bounty, kill)
	local me = Store:GetOrigin()
	-- Your own bounty is not something you can collect on
	if bounty.origin == me or Wanted:GetRequiredUpdate() then
		return nil
	end
	for claim in Store:Iterator("claim") do
		if claim.data.bounty == bounty.id and claim.origin == me then
			return nil
		end
	end
	-- Nor one waiting for the fight to end to be signed
	if private.IsWaiting("claim", function(data) return data.bounty == bounty.id end) then
		return nil
	end
	return Store:NewRecord("claim", {
		bounty = bounty.id,
		kill = kill.id,
		deathId = kill.data.deathId,
		victim = kill.data.victim,
		victimName = kill.data.victimName,
		victimGuild = kill.data.victimGuild,
		zone = kill.data.zone,
		killT = kill.t,
	})
end

---Says a claim was filed in chat and on screen: it's money owed, so it shows even with enemy alerts off (the
---sound still follows mute).
---@param chat string
---@param banner string? the line under the banner's title, default the chat line
function private.AnnounceClaim(chat, banner)
	Wanted:Print(chat)
	local Alerts = Wanted.Alerts
	Alerts:Warn("BOUNTY COLLECTED", banner or chat, Wanted.Theme.C.gold)
	Alerts:Sound("important")
end



-- ============================================================================
-- Late claims: a bounty learned of after the kill
-- ============================================================================

-- A bounty can reach this client after its kill (the sync channel, a peer's resync, the desktop app's
-- catch-up), and a raise it didn't know of can make a kill fall inside it. Each one is checked against this
-- client's own kills once the records arriving with it are in (queued work runs after them), so a withdrawal or
-- payment in the same batch counts.

---This client's own kills by victim GUID and by victim guild: built on first use, kept as kills arrive, built
---again when the records table is replaced (a fresh start).
function private.OwnKills()
	local records = Wanted.db.records
	local index = private.ownKills
	if not index or index.records ~= records then
		index = { records = records, byVictim = {}, byGuild = {} }
		private.ownKills = index
		for kill in Store:Iterator("kill") do
			private.IndexOwnKill(kill)
		end
	end
	return index
end

function private.IndexOwnKill(kill)
	local index = private.ownKills
	if not index or index.records ~= Wanted.db.records or kill.origin ~= Store:GetOrigin() or Store:IsTest(kill) then
		return
	end
	for key, list in pairs({ victim = index.byVictim, victimGuild = index.byGuild }) do
		local value = kill.data[key]
		if type(value) == "string" then
			list[value] = list[value] or {}
			tinsert(list[value], kill)
		end
	end
end

function private.OnBountyNews(record, isOwn)
	local id = record.kind == "bounty" and record.id or record.data.bounty
	if isOwn or type(id) ~= "string" then
		return
	end
	private.lateQueue = private.lateQueue or {}
	if not next(private.lateQueue) then
		Wanted:QueueWork(private.ClaimLateQueued)
	end
	private.lateQueue[id] = true
end

function private.ClaimLateQueued()
	local ids = private.lateQueue or {}
	private.lateQueue = {}
	for id in pairs(ids) do
		local bounty = Store:Get(id)
		if bounty and bounty.kind == "bounty" then
			private.ClaimLate(bounty)
		end
	end
end

---Claims a bounty with this client's latest kill of its target (or a member of its guild) made while it was
---open: at or after it was posted, before it expired or was withdrawn. Not one settled already.
---@param bounty table
---@return table? claim
function private.ClaimLate(bounty)
	if bounty.origin == Store:GetOrigin() or Store:IsTest(bounty) or Store:Authority(bounty) ~= "ok" or Bounties:IsSettled(bounty) then
		return nil
	end
	local index = private.OwnKills()
	local d = bounty.data
	local kills = (type(d.target) == "string" and index.byVictim[d.target]) or (type(d.guild) == "string" and index.byGuild[d.guild])
	if not kills then
		return nil
	end
	local ends = min(Bounties:GetExpiry(bounty), private.WithdrawnAt(bounty) or math.huge)
	local latest = nil
	for _, kill in ipairs(kills) do
		if Store:Get(kill.id) == kill and kill.t >= bounty.t and kill.t < ends and (not latest or kill.t > latest.t) then
			latest = kill
		end
	end
	local claim = latest and private.FileClaim(bounty, latest)
	if claim then
		private.AnnounceClaim(format("You killed %s earlier, and there was a %s bounty on them. Claim filed.", latest.data.victimName or "?", Bounties:FormatMoney(Bounties:GetAmount(bounty))))
	end
	return claim
end

---Other clients that recorded the same death as a claim's kill (same victim, same place, within the window, on a
---guild bounty in that guild, and naming the claim's hunter as the killer or naming no killer: NamesClaimant). Only
---a death record that is its origin's own word counts (Store:IsTrusted): one relayed by another player could be
---forged by them to make a claim look witnessed.
---@param claim table
---@return string[] origins
---@return boolean victimsOwn whether one of them is the victim's own record of the death naming the claim's killer
---@return boolean named whether one of them names the claim's hunter as the killer (the rest name nobody)
---@return number? backedAt the earliest backing death record's own time: of one naming the hunter, when there is one
function Bounties:GetWitnesses(claim)
	local witnesses = {}
	local seen = {}
	local victimsOwn = false
	-- On a guild bounty the witness must have seen the victim in that guild: the hunter's word for it isn't enough
	local bounty = Store:Get(claim.data.bounty)
	local guild = bounty and bounty.data.guild
	local namedAt, quietAt
	for _, death in ipairs(private.DeathsOf(claim.data.victim)) do
		local data = death.data
		local names = private.NamesKiller(data)
		-- A death naming someone else as the killer backs nothing for this claim, and takes nothing from it either: a
		-- record naming anyone can be written by anyone. A copied claim on a bystander's record ranks below one a witness
		-- names (GetWitnessRank)
		local near = death.origin ~= claim.origin and data.victim == claim.data.victim and data.zone == claim.data.zone
			and type(claim.data.killT) == "number" and abs(death.t - claim.data.killT) <= WITNESS_WINDOW and Store:IsTrusted(death)
			and (not guild or data.victimGuild == guild)
		if near and names then
			private.LogNamedKiller(death, claim)
		end
		if near and (not names or private.NamesClaimant(data, claim)) then
			if not seen[death.origin] then
				seen[death.origin] = true
				tinsert(witnesses, death.origin)
			end
			victimsOwn = victimsOwn or private.IsVictimsOwn(death, claim)
			if names then
				namedAt = min(namedAt or death.t, death.t)
			else
				quietAt = min(quietAt or death.t, death.t)
			end
		end
	end
	return witnesses, victimsOwn, namedAt ~= nil, namedAt or quietAt
end

---The death records of one victim, as Store:Iterator("death") would give them (in the order held, none altered), from an
---index by victim: a witness lookup reads that victim's deaths, not every death held. Built on first use, kept as deaths
---arrive (IndexDeath), built again when the records table is replaced (a fresh start); ids of records since pruned are
---dropped as they're found.
---@param victim any
---@return table[] deaths
function private.DeathsOf(victim)
	local records = Wanted.db.records
	local index = private.deathIndex
	if not index or index.records ~= records then
		index = { records = records, byVictim = {}, has = {} }
		private.deathIndex = index
		for death in Store:Iterator("death") do
			private.IndexDeath(death)
		end
	end
	local ids = type(victim) == "string" and index.byVictim[victim]
	local out = {}
	if not ids then
		return out
	end
	local kept = {}
	for _, id in ipairs(ids) do
		local death = records[id]
		-- A record since pruned, or replaced under its id by one about someone else (indexed under them), is let go
		if death and death.kind == "death" and death.data.victim == victim then
			kept[#kept + 1] = id
			-- As Store:Iterator: an altered record is held but never read (a death is no authority record)
			if not death.tampered then
				out[#out + 1] = death
			end
		end
	end
	if #kept < #ids then
		index.byVictim[victim] = kept
	end
	return out
end

---Adds a death record to the victim index, once per id and victim (a record arriving before the index is built is read
---when it is). A record replacing one held under its id (its maker's own copy over a relayed one) is added under its own
---victim.
function private.IndexDeath(death)
	local index = private.deathIndex
	local victim = death.data and death.data.victim
	if not index or index.records ~= Wanted.db.records or index.has[death.id] == victim or type(victim) ~= "string" then
		return
	end
	index.has[death.id] = victim
	local ids = index.byVictim[victim]
	if not ids then
		ids = {}
		index.byVictim[victim] = ids
	end
	ids[#ids + 1] = death.id
end

---Says in the debug log, once per death and claim, which killer name a witness's record gave and the claim's hunter it
---was compared with (an in-game check that the two are written alike: /wanted debug). Only for a trusted death in the
---claim's zone and witness window, and only the last LOGGED_KILLERS pairs are remembered.
-- How many death-and-claim pairs LogNamedKiller remembers having logged (the oldest are forgotten, and may be logged again)
local LOGGED_KILLERS = 64

function private.LogNamedKiller(death, claim)
	local logged = private.loggedKillers
	if not logged then
		logged = { keys = {}, ring = {}, next = 1 }
		private.loggedKillers = logged
	end
	local key = death.id.."\0"..claim.id
	if logged.keys[key] then
		return
	end
	local old = logged.ring[logged.next]
	if old then
		logged.keys[old] = nil
	end
	logged.ring[logged.next], logged.keys[key] = key, true
	logged.next = logged.next % LOGGED_KILLERS + 1
	Wanted:Log("Bounties: %s's record of %s's death names the killer %q (%s); claim %s is by %q: %s", tostring(death.origin),
		tostring(death.data.victimName or death.data.victim), tostring(death.data.killerName), tostring(death.data.killer), claim.id,
		tostring(claim.origin), private.NamesClaimant(death.data, claim) and "the same, it witnesses" or "not the same, it doesn't witness")
end

---Whether a death record names a killer at all (by GUID or by name).
function private.NamesKiller(data)
	return data.killer ~= nil or data.killerName ~= nil
end

---Whether a death record's killer, when it names one, is the claim's hunter (1.33.0): by the name its recorder gave the
---killer, or failing one, by the name the game knows that GUID by. One naming someone else says another player got that
---kill, so it backs nothing for this claim; one naming a killer this client can't tie to the hunter doesn't either. A
---death naming no killer still witnesses, as before.
---@param data table the death record's data
---@param claim table
---@return boolean
function private.NamesClaimant(data, claim)
	if not private.NamesKiller(data) then
		return true
	end
	if data.killerName == claim.origin then
		return true
	end
	-- Its recorder gave no name, or one written another way (a realm): the game's name for that GUID decides
	return type(data.killer) == "string" and type(claim.origin) == "string" and private.GameNames(data.killer, claim.origin)
end

---Whether a death record is the victim's own, naming the claim's killer: its origin is the victim's character (a
---trusted link record of that origin names the victim's GUID, or it's one of this account's characters) and it
---names the killer of the claim's kill. Nobody backs up the one who killed them, so it's the strongest witness.
function private.IsVictimsOwn(death, claim)
	local victim, killer = death.data.victim, death.data.killer
	local kill = type(claim.data.kill) == "string" and Store:Get(claim.data.kill)
	if type(killer) ~= "string" or not kill or kill.data.killer ~= killer then
		return false
	end
	local character = Wanted.db.characters and Wanted.db.characters[victim]
	if character and character.n == death.origin then
		return true
	end
	-- A link only names a GUID, which anyone could write: it counts when the app vouched for it, or the game knows that
	-- GUID by the link's maker's name
	for link in Store:Iterator("link") do
		if link.origin == death.origin and link.data.guid == victim and Store:IsTrusted(link)
			and (link.app or private.GameNames(victim, death.origin)) then
			return true
		end
	end
	return false
end

---Whether the game knows a player's GUID by an origin's name ("First Last", or "Name-Realm" elsewhere).
---@param guid string
---@param origin string
---@return boolean
function private.GameNames(guid, origin)
	-- A killer GUID is a record's word: only one shaped as a player's is asked about, and a client error answers no
	if type(guid) ~= "string" or type(origin) ~= "string" or not strfind(guid, "^Player%-%d+%-%w+$") then
		return false
	end
	local ok, _, _, _, _, _, name, realm = pcall(GetPlayerInfoByGUID, guid)
	if not ok or type(name) ~= "string" or name == "" or (issecretvalue and issecretvalue(name)) then
		return false
	end
	if name == origin then
		return true
	end
	-- Elsewhere an origin carries the realm, without spaces or dashes; the game gives none for our own realm
	if type(realm) ~= "string" or realm == "" or (issecretvalue and issecretvalue(realm)) then
		realm = GetNormalizedRealmName() or GetRealmName() or ""
	end
	return origin == name.."-"..gsub(realm, "[%s%-]", "")
end

-- A witness whose records started less than this long before the kill is new to the network
local NEW_WITNESS_SECONDS = 24 * 60 * 60
-- A witness who has backed up at least this many claims, all by one hunter, only ever backs up that hunter
local LOYAL_WITNESS_CLAIMS = 3

---Whether a witness is new: their first record came less than a day before the kill, or we hold so few of
---their records that we can't tell they've been around, or their chain is numbered by the clock (a fresh one,
---Store:ClockSeq) past where the clock stood a day before the kill, so it started within the day. The first record's
---time is kept with their chain, as the record itself may be pruned; a chain may have started at the base and again
---later (start), and the earliest counts.
function private.IsNewWitness(origin, killT)
	local firstT = Store:GetFirstSeen(origin)
	for _, seq in ipairs({ Store:SeqBase() + 1, Store:GetChainBase(origin) + 1 }) do
		local first = Store:Get(origin..":"..seq)
		-- A restart's first record dated before its own number is made up
		if first and type(first.t) == "number" and (not firstT or first.t < firstT)
			and (seq == Store:SeqBase() + 1 or Store:IsDatedAfterItsNumber(seq, first.t)) then
			firstT = first.t
		end
	end
	if firstT then
		return killT - firstT < NEW_WITNESS_SECONDS
	end
	local seq, dayBefore = Store:GetChainSeq(origin), Store:ClockSeq(killT - NEW_WITNESS_SECONDS)
	return seq - Store:SeqBase() < 10 or (dayBefore > Store:SeqBase() and seq >= dayBefore)
end

---The hunter a witness only ever backs up, when every claim they've witnessed (at least a few) is one hunter's.
function private.OnlyBacks(origin)
	local hunter, count = nil, 0
	for claim in Store:Iterator("claim") do
		for _, w in ipairs(Bounties:GetWitnesses(claim)) do
			if w == origin then
				if hunter and claim.origin ~= hunter then
					return nil
				end
				hunter, count = claim.origin, count + 1
				break
			end
		end
	end
	return count >= LOYAL_WITNESS_CLAIMS and hunter or nil
end

---What should give a poster pause before paying a claim: nobody else recorded the death, or its only witnesses
---are new to the network or only ever back up this hunter. A modified addon can fake a kill; these are the
---signs of it. Empty when the claim looks sound.
---@param claim table
---@return string[] warnings
function Bounties:GetClaimWarnings(claim)
	local warnings = {}
	local witnesses, victimsOwn = Bounties:GetWitnesses(claim)
	if #witnesses == 0 then
		tinsert(warnings, "Nobody else recorded this death: only the bounty hunter's own addon says it happened.")
		return warnings
	end
	-- The victim's own record of who killed them settles it
	if victimsOwn then
		return warnings
	end
	local killT = claim.data.killT or claim.t
	local sound = false
	for _, w in ipairs(witnesses) do
		local loyal = private.OnlyBacks(w)
		if loyal then
			tinsert(warnings, format("%s only ever backs up %s's claims.", w, loyal))
		elseif private.IsNewWitness(w, killT) then
			tinsert(warnings, format("%s is new to the network: their first record came less than a day before the kill.", w))
		else
			sound = true
		end
	end
	-- One sound witness is enough to trust the death happened
	if sound then
		return {}
	end
	return warnings
end

---The death's page on the website, with every record of it from both factions: who the victim's own record
---says killed them, what other players' apps saw, and how well the kill is backed.
---@param claim table
---@return string url
function Bounties:DeathPageURL(claim)
	return format("https://wanteddeadordead.com/death/%s/%d", claim.data.victim or "", claim.data.killT or claim.t)
end

---The claim that gets the bounty. Once the poster has paid (by their own record) or confirmed one, that one: their decision stands, and
---nobody else is owed for the same bounty. Otherwise the first of the witnessed claims that count (ClaimCounts: on its
---target, its kill while the bounty was open) by BetterWitnessed (a witness naming the hunter, then the earliest backing
---death), and failing those (shown as unverified, owed nothing yet) the earliest kill among the rest that count. Every
---hunter can chase a bounty; whoever got the kill first wins it (ties go to the lower id, so every client agrees). A
---claim that isn't its hunter's word (Store:Authority) wins nothing.
---@param bounty table
---@return table? claim
function Bounties:GetWinningClaim(bounty)
	local paid, confirmed, witnessed, lone
	local ranks = {} -- claim -> { tier, backedAt }, worked out once per claim
	for claim in Store:Iterator("claim") do
		-- A claim that doesn't count is passed over before its witnesses are looked up (a confirmed or paid one counts)
		if claim.data.bounty == bounty.id and Store:Authority(claim) == "ok" and Bounties:ClaimCounts(claim, bounty) then
			local level = Bounties:GetClaimLevel(claim)
			-- Only the poster's own record of paying picks a claim: a hunter's record of being paid could be anyone's
			if Wanted.Payments:GetForClaim(claim.id, true) then
				paid = private.EarlierKill(paid, claim)
			elseif level == 3 then
				confirmed = private.EarlierKill(confirmed, claim)
			elseif level > 0 then
				if level == 2 then
					witnessed = private.BetterWitnessed(witnessed, claim, ranks)
				else
					lone = private.EarlierKill(lone, claim)
				end
			end
		end
	end
	return paid or confirmed or witnessed or lone
end

---How a witnessed claim ranks (1.33.0): 2 when a witness names its hunter as the killer, else 1 (only deaths naming
---nobody back it), and when, by the earliest backing death record's own time. The claim's own kill time only finds the
---witness window: one written earlier gains nothing.
---@param claim table
---@return number tier
---@return number backedAt
function Bounties:GetWitnessRank(claim)
	local _, _, named, backedAt = Bounties:GetWitnesses(claim)
	return named and 2 or 1, backedAt or private.KillTime(claim)
end

---Whichever of two witnessed claims (the first may be nil) ranks first: a witness naming its hunter, then the earlier
---backing death, then the lower id (so every client picks the same one when both rest on the same death: GetContest).
function private.BetterWitnessed(best, claim, ranks)
	local function Rank(c)
		ranks[c] = ranks[c] or { Bounties:GetWitnessRank(c) }
		return ranks[c][1], ranks[c][2]
	end
	if not best then
		return claim
	end
	local tier, at = Rank(claim)
	local bestTier, bestAt = Rank(best)
	if tier ~= bestTier then
		return tier > bestTier and claim or best
	elseif at ~= bestAt then
		return at < bestAt and claim or best
	end
	return claim.id < best.id and claim or best
end

---The other hunters whose witnessed claim on a bounty ranks level with the one it goes to (GetWinningClaim): the same
---kind of witness and the same backing death, so nothing tells whose kill it was and the lower claim id won. Only while
---the poster hasn't decided: one name per hunter, sorted.
---@param bounty table
---@return string[] origins
function Bounties:GetContest(bounty)
	local winner = Bounties:GetWinningClaim(bounty)
	local others = {}
	if not winner or Bounties:GetClaimLevel(winner) ~= 2 then
		return others
	end
	local tier, at = Bounties:GetWitnessRank(winner)
	local seen = { [winner.origin] = true }
	for claim in Store:Iterator("claim") do
		if claim.data.bounty == bounty.id and not seen[claim.origin] and Store:Authority(claim) == "ok" and Bounties:ClaimCounts(claim, bounty)
			and Bounties:GetClaimLevel(claim) == 2 then
			local otherTier, otherAt = Bounties:GetWitnessRank(claim)
			if otherTier == tier and otherAt == at then
				seen[claim.origin] = true
				tinsert(others, claim.origin)
			end
		end
	end
	sort(others)
	return others
end

---The poster's warning for a contested claim: "<Name> also claims this kill. Open the death page before you confirm.",
---up to two names, then "and N more". nil when nobody else does.
---@param others string[] origins (GetContest)
---@return string?
function Bounties:ContestText(others)
	if #others == 0 then
		return nil
	end
	local names = {}
	for i = 1, min(#others, 2) do
		names[i] = Store:CleanName(others[i]) or "?"
	end
	local who
	if #others == 1 then
		who = names[1].." also claims"
	elseif #others == 2 then
		who = names[1].." and "..names[2].." also claim"
	else
		who = format("%s, %s and %d more also claim", names[1], names[2], #others - 2)
	end
	return who.." this kill. Open the death page before you confirm."
end

---When a claim's kill was: its killT, or the claim's own time when that isn't a number (older claims have none).
function private.KillTime(claim)
	local killT = claim.data.killT
	return type(killT) == "number" and killT or claim.t
end

---Whichever of two claims (the first may be nil) has the earlier kill, the lower id on a tie.
function private.EarlierKill(best, claim)
	if not best then
		return claim
	end
	local t, bestT = private.KillTime(claim), private.KillTime(best)
	if t < bestT or (t == bestT and claim.id < best.id) then
		return claim
	end
	return best
end

---Whether a claim's kill fell while its bounty was open: at or after it was posted, before it expired or was
---withdrawn, and no later than the claim itself.
---@param claim table
---@param bounty table
---@return boolean
function Bounties:IsInWindow(claim, bounty)
	local killT = private.KillTime(claim)
	return killT >= bounty.t and killT <= claim.t and killT < Bounties:GetExpiry(bounty)
		and killT < (private.WithdrawnAt(bounty) or math.huge)
end

---The poster's decision on a claim: their latest confirm record (by time, then by seq), or nil. Only their word
---decides (Store:Authority): one in their name that isn't signed with their key, or not checked yet, is no decision.
---@param claim table
---@return table? confirm
function Bounties:GetDecision(claim)
	local bounty = Store:Get(claim.data.bounty)
	if not bounty then
		return nil
	end
	local decision
	for confirm in Store:Iterator("confirm") do
		if confirm.data.claim == claim.id and confirm.origin == bounty.origin and Store:Authority(confirm) == "ok"
			and (not decision or confirm.t > decision.t or (confirm.t == decision.t and confirm.seq > decision.seq)) then
			decision = confirm
		end
	end
	return decision
end

---Whether a claim counts for its bounty (1.33.0): it names the bounty's target (on a guild bounty, a member of that guild,
---by the claim's word: its witnesses must say so too, GetWitnesses), and its kill fell while the bounty was open. Every
---claim an honest client files passes; one that doesn't is forged or broken, and wins nothing, blocks nothing and earns
---no rank. Nothing here compares a hunter's claims with each other: a claim relayed in someone's name can't be told from
---theirs on a client that has no key for them, so no claim may make another one stop counting. What the poster confirmed or paid stands whatever it says: their
---word decides who is owed, so a client that let such a claim through before (1.32.1 and older) and this one agree once
---the poster has acted, and nobody is told they owe twice.
---@param claim table
---@param bounty table? the claim's bounty, when the caller has it
---@return boolean
function Bounties:ClaimCounts(claim, bounty)
	bounty = bounty or Store:Get(claim.data.bounty)
	if not bounty or bounty.kind ~= "bounty" or claim.data.bounty ~= bounty.id then
		return false
	end
	if private.PosterStands(claim, bounty) then
		return true
	end
	local d = bounty.data
	local named = (type(d.target) == "string" and claim.data.victim == d.target) or (type(d.guild) == "string" and claim.data.victimGuild == d.guild)
	return named and Bounties:IsInWindow(claim, bounty)
end

---Whether the poster's own word settles a claim: their latest decision on it confirms it (GetDecision), or their own
---payment record pays it.
function private.PosterStands(claim, bounty)
	local decision = Bounties:GetDecision(claim)
	if decision then
		return not decision.data.disputed
	end
	return Wanted.Payments:GetForClaim(claim.id, true) ~= nil
end

---The claim's level: 1 own client, 2 witnessed (a trusted witness, the victim's own record included), 3 confirmed
---by the poster. Disputed returns 0.
---@param claim table
---@return number
function Bounties:GetClaimLevel(claim)
	-- The poster's latest decision stands, so every client agrees whatever order they came in
	local decision = Bounties:GetDecision(claim)
	if decision then
		return decision.data.disputed and 0 or 3
	end
	if #Bounties:GetWitnesses(claim) > 0 then
		return 2
	end
	return 1
end



-- ============================================================================
-- Reminders: claims waiting on the poster
-- ============================================================================

-- A banner shows for about this long (Alerts), so the next one waits for it
local BANNER_SECONDS = 5
-- At most this many banners in this many seconds; the rest are in the login box
local BANNER_CAP, BANNER_CAP_SECONDS = 3, 600
-- How long a claim not witnessed yet is waited on (the witness's record may follow it by a moment)
local WITNESS_WAIT_SECONDS = 120
-- The most announced bounties kept per character
local ANNOUNCED_MAX = 200
-- How soon a banner held back (a fight, an instance, a dialog) is tried again
local RETRY_SECONDS = 5
local WITNESS_RETRY_SECONDS = 15

---This character's saved reminder state (WantedDB.reminders, docs/DATA.md): { askedAt = server time the login box was
---last shown, announced = { [bounty id] = { claim, t } } }. Made when missing or malformed.
---@return table
function Bounties:GetReminderState()
	local db = Wanted.db
	if type(db.reminders) ~= "table" then
		db.reminders = {}
	end
	local me = Store:GetOrigin()
	local state = db.reminders[me]
	if type(state) ~= "table" then
		state = {}
		db.reminders[me] = state
	end
	if type(state.announced) ~= "table" then
		state.announced = {}
	end
	if type(state.askedAt) ~= "number" then
		state.askedAt = nil
	end
	return state
end

---Whether a box or banner may come up now: never in a fight, in an instance, over a dialog, the What's New window or the
---tour, or while an update is required (bounties are paused then).
---@return boolean
function Bounties:CanInterrupt()
	local W, WhatsNew, Tour = Wanted.Widgets, Wanted.WhatsNew, Wanted.Tour
	return not (Wanted:InCombat() or InCombatLockdown() or Wanted:InInstance() or Wanted:GetRequiredUpdate()
		or (W and W:IsDialogShown()) or (WhatsNew and WhatsNew:IsShown()) or (Tour and Tour:IsShown()))
end

---What a claim says was killed, as the reminders name it: "<Guild>" on a guild bounty, else the target's name.
---@param claim table
---@param bounty table
---@return string
function Bounties:GetClaimTarget(claim, bounty)
	if type(bounty.data.guild) == "string" then
		return "<"..(Store:CleanName(bounty.data.guild) or "?")..">"
	end
	return Store:CleanName(bounty.data.targetName) or Store:CleanName(claim.data.victimName) or "?"
end

---The claim a bounty of ours goes to when it's still waiting on us, for the reminders: the one that wins it
---(GetWinningClaim, by the one rule the rows use too: ClaimCounts, then the poster's word, then the witness ranking), not
---paid, whichever of deciding or paying is left.
---@param bounty table
---@param strict boolean? a banner's check of the target (TargetMatches)
---@return table? claim
---@return number? level 1 or 2 (to decide), 3 (confirmed, to pay)
function private.WaitingClaim(bounty, strict)
	local claim = Bounties:GetWinningClaim(bounty)
	-- Paid, or the poster says it was paid another way: nothing left to remind them of
	if not claim or Store:IsTest(claim) or Wanted.Payments:GetForClaim(claim.id) or Bounties:SaysPaid(claim) then
		return nil
	end
	-- The death record is looked for in the one claim picked, not in every claim
	if strict and Bounties:GetClaimLevel(claim) ~= 3 and not private.TargetMatches(claim, bounty, true) then
		return nil
	end
	local level = Bounties:GetClaimLevel(claim)
	return level >= 1 and claim or nil, level
end

---Whether a claim is about the bounty's own target, so nothing in a prompt rests on GetWinningClaim alone: the victim
---is the target, or on a guild bounty the claim says the victim was in that guild. For a banner (strict) a guild claim
---also needs a death record held for its death that says so too; for listing it doesn't, as the record may simply not have
---reached us.
---@param claim table
---@param bounty table
---@param strict boolean?
---@return boolean
function private.TargetMatches(claim, bounty, strict)
	local guild = bounty.data.guild
	if type(guild) ~= "string" then
		return type(bounty.data.target) == "string" and claim.data.victim == bounty.data.target
	end
	if claim.data.victimGuild ~= guild then
		return false
	elseif not strict then
		return true
	elseif type(claim.data.deathId) ~= "string" then
		return false
	end
	for death in Store:Iterator("death") do
		if death.data.deathId == claim.data.deathId and death.data.victimGuild == guild then
			return true
		end
	end
	return false
end

---Whether a claim is still the one waiting on us for a bounty of ours, and at what level: 1 or 2 (to decide), 3 (to
---pay). nil when it is decided, paid, beaten or not on one of our bounties.
---@param claim table
---@return number?
function Bounties:GetWaitingLevel(claim)
	local bounty = type(claim.data.bounty) == "string" and Store:Get(claim.data.bounty)
	if not bounty or bounty.kind ~= "bounty" or bounty.origin ~= Store:GetOrigin() then
		return nil
	end
	local winner, level = private.WaitingClaim(bounty)
	return winner == claim and level or nil
end

---What waits on this character as a poster, oldest first: a claim to confirm or dispute (pay = false) or a confirmed
---claim not paid yet (pay = true), one for each bounty at most (the claim that wins it).
---@return table[] items { claim, bounty, hunter, target, owed, pay, unverified, contested, bannerable, t (the claim's), decidedAt (the confirm's, when pay) }
function Bounties:GetWaiting()
	local me = Store:GetOrigin()
	local items = {}
	for bounty in Store:Iterator("bounty") do
		if bounty.origin == me and not Store:IsTest(bounty) then
			local claim, level = private.WaitingClaim(bounty)
			if claim then
				local decision = level == 3 and Bounties:GetDecision(claim) or nil
				tinsert(items, {
					claim = claim,
					bounty = bounty,
					hunter = Store:CleanName(claim.origin) or "?",
					target = Bounties:GetClaimTarget(claim, bounty),
					owed = Bounties:GetOwed(claim),
					pay = level == 3,
					unverified = level == 1, -- nobody else recorded the death
					contested = level == 2 and #Bounties:GetContest(bounty) > 0, -- another hunter's claim ranks level with it
					bannerable = level == 2 and private.TargetMatches(claim, bounty, true), -- what a banner would be for
					t = claim.t,
					decidedAt = decision and decision.t or claim.t,
				})
			end
		end
	end
	sort(items, function(a, b)
		if a.t ~= b.t then
			return a.t < b.t
		end
		return a.claim.id < b.claim.id
	end)
	return items
end

---A claim on one of our bounties arrived (live, in a sync at login, or from the app's catch-up).
function private.OnClaimNews(claim, isOwn)
	local bountyId = claim.data.bounty
	local bounty = not isOwn and type(bountyId) == "string" and Store:Get(bountyId)
	if bounty and bounty.kind == "bounty" and bounty.origin == Store:GetOrigin() and not Store:IsTest(claim) then
		private.QueueAnnounce(bounty)
	end
end

---Our own decision on a claim: another claim may win the bounty now, and it is news.
function private.OnDecisionNews(confirm, isOwn)
	local claim = isOwn and type(confirm.data.claim) == "string" and Store:Get(confirm.data.claim)
	local bounty = claim and claim.kind == "claim" and Store:Get(claim.data.bounty)
	if bounty and bounty.kind == "bounty" then
		private.QueueAnnounce(bounty)
	end
end

---Has a bounty's winning claim announced once the records arriving with this one are in.
function private.QueueAnnounce(bounty)
	private.announceQueue = private.announceQueue or {}
	private.announceQueue[bounty.id] = private.announceQueue[bounty.id] or GetTime()
	private.FlushLater()
end

---Runs the announcements soon: after the queued work (a claim's witnesses and its poster's decision may be in the same
---batch), or after seconds.
function private.FlushLater(seconds)
	if private.flushPending then
		return
	end
	private.flushPending = true
	local function run()
		private.flushPending = false
		private.Flush()
	end
	if seconds then
		C_Timer.After(seconds, run)
	else
		Wanted:QueueWork(run)
	end
end

---Announces the oldest claim waiting on us that hasn't been (one at a time, each banner shown in full), once nothing
---is in the way. A bounty whose winning claim is already announced, decided, paid or not ours is dropped.
function private.Flush()
	local queue = private.announceQueue
	if not queue or not next(queue) then
		return
	end
	-- Before any claim is read: a fight or an instance is no time for the work, and what's queued waits
	-- The login box tells of it when it is about to show (Payments:IsLoginBoxPending)
	if not Bounties:CanInterrupt() or Wanted.Payments:IsLoginBoxPending() then
		private.FlushLater(RETRY_SECONDS)
		return
	end
	local announced = Bounties:GetReminderState().announced
	local oldest, oldestBounty
	local waitAgain = false
	for id, queuedAt in pairs(queue) do
		local bounty = Store:Get(id)
		local claim, level = nil, nil
		if bounty and bounty.kind == "bounty" and bounty.origin == Store:GetOrigin() and private.BannerFree(announced[id]) then
			claim, level = private.WaitingClaim(bounty, true)
		end
		if not claim or level ~= 2 and level ~= 1 then
			queue[id] = nil
		elseif level == 1 then
			-- Nobody else recorded the death (yet): never a banner, but its witness may be a moment behind it
			if GetTime() - queuedAt < WITNESS_WAIT_SECONDS then
				waitAgain = true
			else
				queue[id] = nil
			end
		elseif not oldest or claim.t < oldest.t or (claim.t == oldest.t and claim.id < oldest.id) then
			oldest, oldestBounty = claim, bounty
		end
	end
	if oldest then
		-- No slot free: it stays queued, unmarked, and shows when one frees
		local wait = private.BannerWait()
		if wait > 0 then
			private.FlushLater(max(wait, RETRY_SECONDS))
			return
		end
		-- One banner for a bounty, and one more each time the poster disputes the claim it was for: the claims that follow
		-- are in the login box
		Bounties:MarkAnnounced(oldestBounty, oldest)
		queue[oldestBounty.id] = nil
		private.TakeBannerSlot()
		private.AnnounceWaiting(oldest, oldestBounty)
	end
	if waitAgain or next(queue) then
		private.FlushLater(oldest and BANNER_SECONDS or WITNESS_RETRY_SECONDS)
	end
end

---Whether a bounty may have a banner, given what it was announced for: nothing yet, or a claim the poster has since
---disputed (one more banner for each claim they dispute: bounded by the poster's own decisions, so a hunter filing claim
---after claim raises nothing).
---@param entry table? the bounty's announced entry ({ claim, t })
---@return boolean
function private.BannerFree(entry)
	if type(entry) ~= "table" then
		return true
	end
	local claim = type(entry.claim) == "string" and Store:Get(entry.claim)
	local decision = claim and claim.kind == "claim" and Bounties:GetDecision(claim)
	return decision and decision.data.disputed and true or false
end

---Remembers that a bounty has had its one banner (or was told of in the login box).
---@param bounty table
---@param claim table
function Bounties:MarkAnnounced(bounty, claim)
	Bounties:GetReminderState().announced[bounty.id] = { claim = claim.id, t = GetServerTime() }
end

---Banners shown in the last BANNER_CAP_SECONDS (GetTime values), oldest first.
function private.RecentBanners()
	local now = GetTime()
	local recent = {}
	for _, at in ipairs(private.bannerTimes or {}) do
		if now - at < BANNER_CAP_SECONDS then
			tinsert(recent, at)
		end
	end
	private.bannerTimes = recent
	return recent
end

---How long until another banner may show: 0 when one may now (at most BANNER_CAP in BANNER_CAP_SECONDS).
---@return number seconds
function private.BannerWait()
	local recent = private.RecentBanners()
	if #recent < BANNER_CAP then
		return 0
	end
	return recent[#recent - BANNER_CAP + 1] + BANNER_CAP_SECONDS - GetTime()
end

---Counts a banner shown now against the cap.
function private.TakeBannerSlot()
	tinsert(private.RecentBanners(), GetTime())
end

---Says a claim on one of our bounties is waiting: the banner with the important sound (it's money owed, so it shows
---with enemy alerts off; the sound still follows mute) and a chat line.
function private.AnnounceWaiting(claim, bounty)
	local hunter = Store:CleanName(claim.origin) or "?"
	local target = Bounties:GetClaimTarget(claim, bounty)
	Wanted:Print("%s claims your %s bounty on %s. Open Wanted, Your bounties, to confirm or dispute.", hunter, Bounties:FormatMoney(Bounties:GetOwed(claim)), target)
	local killed = type(bounty.data.guild) == "string" and ("a member of "..target) or target
	Wanted.Alerts:Warn("YOUR BOUNTY WAS CLAIMED", format("%s killed %s. Confirm or dispute it in Your bounties.", hunter, killed), Wanted.Theme.C.gold)
	Wanted.Alerts:Sound("important")
	Wanted:Log("Bounties: announced claim %s on bounty %s", claim.id, bounty.id)
end

---Forgets the announced bounties that are over: gone, not ours, or settled (a claim confirmed or paid). What is left is
---cut to the newest ANNOUNCED_MAX.
function Bounties:PruneReminders()
	local announced = Bounties:GetReminderState().announced
	local me = Store:GetOrigin()
	local count = 0
	for bountyId, entry in pairs(announced) do
		local bounty = type(bountyId) == "string" and Store:Get(bountyId)
		if type(entry) ~= "table" or type(entry.t) ~= "number" or not bounty or bounty.origin ~= me or Bounties:IsSettled(bounty) then
			announced[bountyId] = nil
		else
			count = count + 1
		end
	end
	if count > ANNOUNCED_MAX then
		local ids = {}
		for id in pairs(announced) do
			tinsert(ids, id)
		end
		sort(ids, function(a, b) return announced[a].t < announced[b].t end)
		for i = 1, count - ANNOUNCED_MAX do
			announced[ids[i]] = nil
		end
	end
end



-- ============================================================================
-- Commands
-- ============================================================================

local function Ago(t)
	local seconds = max(GetServerTime() - t, 0)
	if seconds < 60 then
		return seconds.."s"
	elseif seconds < 3600 then
		return floor(seconds / 60).."m"
	elseif seconds < 86400 then
		return floor(seconds / 3600).."h"
	end
	return floor(seconds / 86400).."d"
end

local function ResolveTarget(nameArg)
	if nameArg == "" then
		if not Wanted:InInstance() and UnitExists("target") and UnitIsPlayer("target") then
			return UnitGUID("target"), GetUnitName("target", true)
		end
		return nil, nil, "no name given and no player targeted"
	end
	local guid, player, why = Store:FindPlayerByName(nameArg)
	if not guid then
		return nil, nil, why or ("no player named "..nameArg.." has been seen; target them first")
	end
	return guid, player.name
end

Wanted:RegisterCommand("post", "Posts a bounty: /wanted post <amount> [name] (name defaults to your target).", function(args)
	local amountStr, nameArg = strmatch(args, "^(%S+)%s*(.*)$")
	local amount = Bounties:ParseMoney(amountStr or "")
	if not amount then
		Wanted:Print("Usage: /wanted post <amount like 1g 20s> [player name]")
		return
	end
	local guid, name, err = ResolveTarget(strtrim(nameArg or ""))
	if not guid then
		Wanted:Print("Cannot post: %s.", err)
		return
	end
	local bounty, postErr = Bounties:Post(guid, name, amount)
	if not bounty then
		Wanted:Print("Cannot post: %s.", postErr)
		return
	end
	Wanted:Print("Bounty posted: %s on %s, expires in 7 days.", Bounties:FormatMoney(amount), name)
end)

Wanted:RegisterCommand("raise", "Adds to a bounty you can see: /wanted raise <amount> <target name>.", function(args)
	local amountStr, nameArg = strmatch(args, "^(%S+)%s*(.*)$")
	local amount = Bounties:ParseMoney(amountStr or "")
	local guid = nameArg and Store:FindPlayerByName(strtrim(nameArg))
	if not amount or not guid then
		Wanted:Print("Usage: /wanted raise <amount> <player name>")
		return
	end
	local target = nil
	for _, bounty in ipairs(Bounties:GetOpenForTarget(guid)) do
		if bounty.origin == Store:GetOrigin() then
			target = bounty
			break
		end
	end
	if not target then
		Wanted:Print("You have no open bounty on that player.")
		return
	end
	Bounties:Raise(target, amount)
	Wanted:Print("Raised the bounty on %s to %s.", target.data.targetName, Bounties:FormatMoney(Bounties:GetAmount(target)))
end)

Wanted:RegisterCommand("pass", "Hides a bounty from your board as too low: /wanted pass <target name>.", function(args)
	local guid = Store:FindPlayerByName(strtrim(args or ""))
	local open = guid and Bounties:GetOpenForTarget(guid) or {}
	if #open == 0 then
		Wanted:Print("No open bounty on that player.")
		return
	end
	Store:NewRecord("pass", { bounty = open[1].id })
	Wanted:Print("Passed on the bounty on %s.", open[1].data.targetName)
end)

Wanted:RegisterCommand("bounties", "Lists open bounties, highest first (your board filters apply).", function()
	local settings = Wanted.db.settings
	local list = {}
	for bounty in Bounties:OpenIterator() do
		local amount = Bounties:GetAmount(bounty)
		if amount >= (settings.minBounty or 0) and not Bounties:IsPassed(bounty) and (not settings.zoneFilter or bounty.data.zone == settings.zoneFilter) then
			tinsert(list, { bounty = bounty, amount = amount })
		end
	end
	for _, entry in ipairs(list) do
		entry.claimed = Bounties:GetPendingClaim(entry.bounty) ~= nil
	end
	sort(list, function(a, b)
		if a.claimed ~= b.claimed then
			return not a.claimed
		end
		return a.amount > b.amount
	end)
	if #list == 0 then
		Wanted:Print("No open bounties.")
		return
	end
	for _, entry in ipairs(list) do
		local bounty = entry.bounty
		local player = Store:GetPlayer(bounty.data.target)
		local seen = player and player.lastSeen and (" seen "..Ago(player.lastSeen).." ago in "..(player.zone or "?")) or ""
		local left = Bounties:GetExpiry(bounty) - GetServerTime()
		local pending = Bounties:GetPendingClaim(bounty)
		local state = pending and format("CLAIMED by %s, awaiting poster", pending.origin) or (Ago(GetServerTime() - left).." left")
		Wanted:Print("%s on %s (%s %s), by %s, %s%s", Bounties:FormatMoney(entry.amount), Store:CleanName(bounty.data.targetName) or "?", player and player.level or "?", player and player.class or "?", bounty.origin, state, pending and "" or seen)
	end
end)

Wanted:RegisterCommand("claims", "Lists claims on your bounties and claims you made.", function()
	local me = Store:GetOrigin()
	local shown = 0
	for claim in Store:Iterator("claim") do
		local bounty = Store:Get(claim.data.bounty)
		if bounty and (bounty.origin == me or claim.origin == me) then
			local level = Bounties:GetClaimLevel(claim)
			local counts = Bounties:ClaimCounts(claim, bounty)
			local levelText = not counts and "doesn't count" or level == 0 and "disputed" or level == 1 and "bounty hunter's word only" or level == 2 and (#Bounties:GetWitnesses(claim).." witness(es)") or "confirmed"
			local decide = bounty.origin == me and counts and level < 3 and level > 0 and (" - /wanted confirm or dispute "..claim.id) or ""
			Wanted:Print("%s: %s killed %s for %s (%s)%s", claim.id, claim.origin, Store:CleanName(claim.data.victimName) or "?", Bounties:FormatMoney(Bounties:GetOwed(claim)), levelText, decide)
			shown = shown + 1
		end
	end
	if shown == 0 then
		Wanted:Print("No claims involve you.")
	end
end)

local function Decide(args, disputed)
	local claimId = strtrim(args or "")
	local claim = Store:Get(claimId)
	local bounty = claim and Store:Get(claim.data.bounty)
	if not claim or claim.kind ~= "claim" or not bounty or bounty.origin ~= Store:GetOrigin() then
		Wanted:Print("That is not a claim on one of your bounties.")
		return
	end
	-- Neither way: confirming would make it owed, and a dispute marks its hunter, whose name anyone can write a claim in
	if not Bounties:ClaimCounts(claim, bounty) then
		Wanted:Print("Claim %s doesn't count for your bounty (not on its target, or a kill outside it): there's nothing to confirm or dispute.", claim.id)
		return
	end
	Bounties:Decide(claim, disputed)
	if disputed then
		Wanted:Print("Disputed claim %s by %s.", claim.id, claim.origin)
	else
		Wanted:Print("Confirmed claim %s: %s is owed %s.", claim.id, claim.origin, Bounties:FormatMoney(Bounties:GetOwed(claim)))
	end
end

Wanted:RegisterCommand("confirm", "Confirms a claim on your bounty: /wanted confirm <claim id>.", function(args)
	Decide(args, false)
end)

Wanted:RegisterCommand("dispute", "Disputes a claim on your bounty: /wanted dispute <claim id>.", function(args)
	Decide(args, true)
end)
