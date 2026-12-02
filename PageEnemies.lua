-- Wanted: every enemy player the addon knows, with how often you've met, who won, their guild and where
-- they were last seen. Sort by any column, search by name or guild, and filter to Kill on Sight or
-- Ignored. Click a row for the enemy menu. Across the top: your nemesis (who killed you most), who you
-- killed most, and who you've fought most.

local _, Wanted = ...
local UI = Wanted.UI
local Theme = Wanted.Theme
local W = Wanted.Widgets
local C = Theme.C
local Enemies = Wanted.Enemies
local EnemyMenu = Wanted.EnemyMenu
local private = { filter = nil, sort = "lastSeen", descending = true }
local ROW_HEIGHT = 36
-- The nemesis tiles take the top of the page; everything else sits below them
local TOP = 78
local NEMESES = {
	{ key = "killedYou", label = "Killed you most", color = C.red, note = function(d) return d.losses == 1 and "once" or format("%d times", d.losses) end },
	{ key = "youKilled", label = "You killed most", color = C.green, note = function(d) return d.wins == 1 and "once" or format("%d times", d.wins) end },
	{ key = "fought", label = "Fought most", color = C.gold, note = function(d) return format("%d won, %d lost", d.wins, d.losses) end },
}
local COLUMNS = {
	{ key = "name", label = "Name", x = 42 },
	{ key = "level", label = "Lvl", x = 250 },
	{ key = "guild", label = "Guild", x = 290 },
	{ key = "wins", label = "Won", x = 440 },
	{ key = "losses", label = "Lost", x = 488 },
	{ key = "detections", label = "Seen", x = 536, tip = "How many times Wanted has detected them." },
	{ key = "lastSeen", label = "Last seen", x = 584 },
}

function private.CreateRow(row)
	row.bar = row:CreateTexture(nil, "ARTWORK")
	row.bar:SetPoint("TOPLEFT")
	row.bar:SetPoint("BOTTOMLEFT")
	row.bar:SetWidth(3)
	row.icon = row:CreateTexture(nil, "ARTWORK")
	row.icon:SetSize(22, 22)
	row.icon:SetPoint("LEFT", 12, 0)
	row.name = Theme:Text(row, "body", "")
	row.name:SetPoint("TOPLEFT", 42, -5)
	row.name:SetWidth(200)
	row.sub = Theme:Text(row, "tiny", "")
	row.sub:SetPoint("TOPLEFT", 42, -21)
	row.sub:SetWidth(200)
	row.level = Theme:Text(row, "body", "")
	row.level:SetPoint("LEFT", 250, 0)
	row.guild = Theme:Text(row, "small", "")
	row.guild:SetPoint("LEFT", 290, 0)
	row.guild:SetWidth(142)
	row.wins = Theme:Text(row, "body", "")
	row.wins:SetPoint("LEFT", 440, 0)
	row.losses = Theme:Text(row, "body", "")
	row.losses:SetPoint("LEFT", 488, 0)
	row.seen = Theme:Text(row, "body", "")
	row.seen:SetPoint("LEFT", 536, 0)
	row.last = Theme:Text(row, "small", "")
	row.last:SetPoint("LEFT", 584, 0)
	row.last:SetPoint("RIGHT", -4, 0)
	row.last:SetWordWrap(false)
	-- A name waiting to be seen (typed or imported) has this instead of the columns
	row.remove = W:Button(row, "Remove", "secondary", 70, 22, function(self)
		if self:GetParent().item and self:GetParent().item.pending then
			Enemies:RemovePending(self:GetParent().item.key)
			private.built = false
			private.Refresh()
		end
	end)
	row.remove:SetPoint("RIGHT", -16, 0)
	row.remove:Hide()
	row.waiting = Theme:Text(row, "small", "Not seen yet", C.faint)
	row.waiting:SetPoint("LEFT", 290, 0)
	row.waiting:Hide()
end

---A name waiting to be seen: the name, its reason and a Remove button.
function private.UpdatePendingRow(row, d)
	row.bar:SetColorTexture(C.red[1], C.red[2], C.red[3], 0.5)
	row.icon:Hide()
	row.name:SetText(d.name)
	row.sub:SetText(Theme:Colorize(d.reason and ("KoS: "..d.reason) or "Kill on Sight", C.red))
	for _, key in ipairs({ "level", "guild", "wins", "losses", "seen", "last" }) do
		row[key]:SetText("")
	end
	row.waiting:Show()
	row.remove:Show()
end

function private.UpdateRow(row, d)
	if d.pending then
		return private.UpdatePendingRow(row, d)
	end
	row.waiting:Hide()
	row.remove:Hide()
	local barColor = d.kos and C.red or (d.bounty > 0 and C.gold) or (d.nearby and C.green) or C.transparent
	row.bar:SetColorTexture(barColor[1], barColor[2], barColor[3], barColor[4] or 1)
	Theme:SetClassIcon(row.icon, d.class)
	row.name:SetText(Theme:ClassName(d.name, d.class)..(d.nearby and Theme:Colorize("  nearby", C.green) or ""))
	local sub = {}
	if d.kos then
		tinsert(sub, Theme:Colorize(d.reason and ("KoS: "..d.reason) or "Kill on Sight", C.red))
	end
	if d.ignored then
		tinsert(sub, "ignored")
	end
	if d.bounty > 0 then
		tinsert(sub, Theme:Colorize(Wanted.Bounties:FormatMoney(d.bounty).." bounty", C.gold))
	end
	-- Race and class always lead the second line
	tinsert(sub, 1, strtrim((d.race or "").." "..Theme:ClassLabel(d.class)))
	row.sub:SetText(table.concat(sub, "  "))
	row.level:SetText(d.level and tostring(d.level) or (d.skull and "??" or "?"))
	row.guild:SetText(d.guild and ("<"..d.guild..">") or Theme:Colorize("none", C.faint))
	row.wins:SetText(d.wins > 0 and Theme:Colorize(tostring(d.wins), C.green) or Theme:Colorize("0", C.faint))
	row.losses:SetText(d.losses > 0 and Theme:Colorize(tostring(d.losses), C.red) or Theme:Colorize("0", C.faint))
	row.seen:SetText(d.detections)
	row.last:SetText(d.lastSeen and ((d.zone or "?")..", "..Theme:Ago(GetServerTime() - d.lastSeen)) or "")
end

function private.RefreshNemeses()
	local found = Enemies:GetNemeses()
	for _, n in ipairs(NEMESES) do
		local tile, d = private.nemesis[n.key], found[n.key]
		tile.enemy = d
		tile.value:SetText(d and Theme:ClassName(d.name, d.class) or Theme:Colorize("Nobody yet", C.faint))
		tile.note:SetText(d and n.note(d) or "")
	end
end

---The name field is on the Kill on Sight filter, where the nemesis tiles were.
function private.ShowAddPanel(show)
	if not private.addPanel then
		return
	end
	private.addPanel:SetShown(show)
	for _, tile in pairs(private.nemesis) do
		tile:SetShown(not show)
	end
end

---Adds what is typed: a known player goes on Kill on Sight now, any other waits to be seen.
function private.SubmitName()
	local kind, message, guid = Enemies:AddKoSByName(private.nameBox:GetText(), private.reasonBox:GetText())
	private.addMessage:SetText(Theme:Colorize(message, kind and C.green or C.red))
	if kind then
		private.nameBox:SetValue("")
		private.reasonBox:SetValue("")
		private.nameBox:ClearFocus()
		private.reasonBox:ClearFocus()
	end
	if kind == "now" then
		Enemies:OfferGuildKoS(guid)
	elseif kind == "waiting" and Wanted.GuildKoS:Current() and Wanted.GuildKoS:Can("add") then
		private.addMessage:SetText(Theme:Colorize(message.." The guild's list needs a player Wanted has seen.", C.green))
	end
	private.built = false
	private.Refresh()
end

function private.Refresh()
	if not private.list then
		return
	end
	-- The rows stand through a refresh nothing the player did asked for (UI:IsPassiveRefresh): they're built when
	-- the page is opened, and at a new filter, sort or search. Those on screen are drawn again, so "4m ago" stays true.
	if private.built and UI:IsPassiveRefresh() then
		private.list:Draw()
		return
	end
	private.built = true
	private.RefreshNemeses()
	local items = Enemies:GetAll(private.filter)
	local search = strlower(strtrim(private.search:GetText() or ""))
	if search ~= "" then
		local filtered = {}
		for _, d in ipairs(items) do
			if strfind(strlower(d.name), search, 1, true) or (d.guild and strfind(strlower(d.guild), search, 1, true)) then
				tinsert(filtered, d)
			end
		end
		items = filtered
	end
	local key, descending = private.sort, private.descending
	sort(items, function(a, b)
		local av, bv = a[key], b[key]
		if type(av) == "string" or type(bv) == "string" then
			av, bv = strlower(tostring(av or "")), strlower(tostring(bv or ""))
		else
			av, bv = av or 0, bv or 0
		end
		if av == bv then
			return a.name < b.name
		end
		if descending then
			return av > bv
		end
		return av < bv
	end)
	for _, header in ipairs(private.headers) do
		local arrow = header.key == key and (descending and "  v" or "  ^") or ""
		header:SetText(strupper(header.labelText)..arrow)
		header.fs:SetTextColor(unpack(header.key == key and C.text or C.faint))
	end
	local players = #items
	-- Names waiting to be seen follow the players, on the Kill on Sight list only
	local waiting = 0
	if private.filter == "kos" then
		local pending = Enemies:GetPending()
		sort(pending, function(a, b) return strlower(a.name) < strlower(b.name) end)
		for _, d in ipairs(pending) do
			if search == "" or strfind(strlower(d.name), search, 1, true) then
				tinsert(items, d)
				waiting = waiting + 1
			end
		end
	end
	private.count:SetText(format("%d enem%s%s", players, players == 1 and "y" or "ies", waiting > 0 and format(", %d not seen yet", waiting) or ""))
	private.ShowAddPanel(private.filter == "kos")
	local importable = Wanted.KoSImport and Wanted.KoSImport:SpyCountCached() or 0
	private.import:SetText(format("Import Kill on Sight (%d)", importable))
	private.import:SetShown(importable > 0)
	private.count:ClearAllPoints()
	private.count:SetPoint("RIGHT", importable > 0 and private.import or private.nearby, "LEFT", -12, 0)
	local hints = {
		kos = "Right-click an enemy in the Nearby window or click one here, then Kill on Sight.",
		ignored = "Ignored enemies never trigger alerts.",
	}
	private.list:SetItems(items, "No enemies yet.", private.filter and hints[private.filter] or "Enemy players you see appear here, with wins and losses.")
end

UI:RegisterPage("enemies", {
	group = "World PvP",
	title = "Enemies",
	order = 2,
	badge = function()
		local nearby = Enemies:CountNearby()
		return nearby > 0 and nearby or nil
	end,
	menuLabel = "Enemies",
	tabLabel = "Enemies",
	tabs = { "hotspots", "enemies", "guildkos", "activity" },
	build = function(container, width, height)
		private.nemesis = {}
		local tileWidth = floor((width - 24) / 3)
		local previous
		for _, n in ipairs(NEMESES) do
			local tile = W:StatTile(container, n.label, n.color)
			tile:SetWidth(tileWidth)
			if previous then
				tile:SetPoint("LEFT", previous, "RIGHT", 12, 0)
			else
				tile:SetPoint("TOPLEFT")
			end
			tile.value:SetWidth(tileWidth - 32)
			tile.value:SetJustifyH("LEFT")
			tile.value:SetWordWrap(false)
			tile.note:ClearAllPoints()
			tile.note:SetPoint("TOPRIGHT", -12, -12)
			tile:EnableMouse(true)
			tile:SetScript("OnMouseUp", function(self)
				if self.enemy then
					EnemyMenu:Show(self.enemy)
				end
			end)
			tile:SetScript("OnEnter", function(self)
				GameTooltip:SetOwner(self, "ANCHOR_BOTTOM")
				if self.enemy then
					GameTooltip:SetText(Theme:ClassName(self.enemy.name, self.enemy.class))
					EnemyMenu:AddTooltip(self.enemy)
				else
					GameTooltip:SetText(n.label)
					GameTooltip:AddLine("From your own wins and losses against enemy players.", 1, 1, 1, true)
				end
				GameTooltip:Show()
			end)
			tile:SetScript("OnLeave", function() GameTooltip:Hide() end)
			private.nemesis[n.key] = tile
			previous = tile
		end

		-- Add a name: shown in place of the tiles on the Kill on Sight filter
		local panel = CreateFrame("Frame", nil, container)
		panel:SetPoint("TOPLEFT")
		panel:SetPoint("TOPRIGHT")
		panel:SetHeight(TOP - 8)
		panel:Hide()
		private.addPanel = panel
		local label = W:SectionLabel(panel, "Add a name")
		label:SetPoint("TOPLEFT", 0, -2)
		private.nameBox = W:Input(panel, 190, "Name or Name-Realm", function() private.addMessage:SetText("") end)
		private.nameBox:SetPoint("TOPLEFT", 0, -20)
		private.reasonBox = W:Input(panel, 270, "Reason (optional)")
		private.reasonBox:SetMaxLetters(80)
		private.reasonBox:SetPoint("LEFT", private.nameBox, "RIGHT", 8, 0)
		local add = W:Button(panel, "Add", "primary", 70, 28, private.SubmitName)
		add:SetPoint("LEFT", private.reasonBox, "RIGHT", 8, 0)
		private.nameBox.onEnter = private.SubmitName
		private.reasonBox.onEnter = private.SubmitName
		W:AttachTooltip(add, "Add a name", "Puts a player on Kill on Sight by name (/wanted kos Name works too). A player Wanted already knows goes on at once. Any other waits, and goes on the first time you see them yourself, not from another player's sighting. A name nobody sees in 30 days is dropped.")
		private.addMessage = Theme:Text(panel, "small", "")
		private.addMessage:SetPoint("TOPLEFT", private.nameBox, "BOTTOMLEFT", 0, -6)
		private.addMessage:SetPoint("RIGHT", panel, "RIGHT", -12, 0)
		private.addMessage:SetJustifyH("LEFT")
		private.addMessage:SetWordWrap(false)

		local filter = W:Segmented(container, {
			{ key = "all", label = "All enemies" },
			{ key = "kos", label = "Kill on Sight" },
			{ key = "ignored", label = "Ignored", tip = { "Ignored", "Ignored enemies never trigger alerts." } },
		}, function(key)
			private.filter = key ~= "all" and key or nil
			private.Refresh()
		end, 108)
		filter:SetPoint("TOPLEFT", 0, -TOP)
		filter:Select("all", true)
		private.search = W:Input(container, 170, "Search name or guild", function() private.Refresh() end)
		private.search:SetPoint("LEFT", filter, "RIGHT", 12, 0)
		local nearby = W:Button(container, "Nearby window", "secondary", 130, 26, function() Wanted.NearbyWindow:Toggle() end)
		private.nearby = nearby
		nearby:SetPoint("TOPRIGHT", 0, -TOP)
		W:AttachTooltip(nearby, "Nearby window", "The small list of enemies around you. Also right-click the minimap button, or /wanted nearby.")
		-- Only when Spy or True Spy is installed with players Wanted doesn't have (KoSImport)
		private.import = W:Button(container, "Import Kill on Sight", "secondary", 190, 26, function()
			Wanted.KoSImport:Run()
			private.Refresh()
		end)
		private.import:SetPoint("RIGHT", nearby, "LEFT", -8, 0)
		W:AttachTooltip(private.import, "Import Kill on Sight", "Brings Spy's and True Spy's Kill on Sight lists over, with their reasons. Players Wanted hasn't seen yet go on Kill on Sight the first time it sees them.")
		private.count = Theme:Text(container, "small", "")

		local headerBar = CreateFrame("Frame", nil, container)
		headerBar:SetPoint("TOPLEFT", 0, -TOP - 40)
		headerBar:SetPoint("TOPRIGHT", 0, -TOP - 40)
		headerBar:SetHeight(24)
		local line = Theme:Line(headerBar)
		line:SetPoint("BOTTOMLEFT")
		line:SetPoint("BOTTOMRIGHT")
		private.headers = {}
		for _, col in ipairs(COLUMNS) do
			local header = CreateFrame("Button", nil, headerBar)
			header:SetHeight(24)
			header:SetPoint("LEFT", col.x, 0)
			header.fs = W:SectionLabel(header, col.label)
			header.fs:SetPoint("LEFT")
			header:SetFontString(header.fs)
			header:SetWidth(60)
			header.key = col.key
			header.labelText = col.label
			if col.tip then
				W:Explain(header, col.label, col.tip)
			end
			header:SetScript("OnClick", function()
				if private.sort == col.key then
					private.descending = not private.descending
				else
					private.sort = col.key
					private.descending = col.key ~= "name" and col.key ~= "guild"
				end
				private.Refresh()
			end)
			tinsert(private.headers, header)
		end

		local listTop = TOP + 68
		local list = W:List(container, ROW_HEIGHT, floor((height - listTop) / ROW_HEIGHT), private.CreateRow, private.UpdateRow)
		list:SetPoint("TOPLEFT", 0, -listTop)
		list:SetPoint("TOPRIGHT", 0, -listTop)
		list.onClick = function(d)
			if not d.pending then
				EnemyMenu:Show(d)
			end
		end
		list.onEnter = function(row, d)
			if d.pending then
				GameTooltip:SetOwner(row, "ANCHOR_CURSOR_RIGHT", 16, 0)
				GameTooltip:SetText(d.name)
				GameTooltip:AddLine("Not seen yet. They go on Kill on Sight the first time you see them yourself.", 1, 1, 1, true)
				GameTooltip:Show()
				return
			end
			GameTooltip:SetOwner(row, "ANCHOR_CURSOR_RIGHT", 16, 0)
			GameTooltip:SetText(Theme:ClassName(d.name, d.class))
			EnemyMenu:AddTooltip(d)
			GameTooltip:AddLine("Click for options", C.faint[1], C.faint[2], C.faint[3])
			GameTooltip:Show()
		end
		private.list = list
	end,
	refresh = private.Refresh,
})
