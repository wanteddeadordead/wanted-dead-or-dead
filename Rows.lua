-- Wanted: the bounty row used on the board and the "your bounties" page, the tooltip that explains a
-- row, and what each row button does (with a confirmation where the action matters).

local _, Wanted = ...
local Rows = {}
Wanted.Rows = Rows
local Theme = Wanted.Theme
local W = Wanted.Widgets
local C = Theme.C
local Store = Wanted.Store
local Bounties = Wanted.Bounties
local Payments = Wanted.Payments
local Reputation = Wanted.Reputation
local Model = Wanted.Model

local ACTION_BUTTONS = {
	raise = { label = "Raise", style = "secondary", tip = "Add gold to your bounty." },
	withdraw = { label = "Withdraw", style = "ghost", tip = "Take your bounty down. Only possible while nobody is hunting or has claimed it." },
	hunt = { label = "Hunt", style = "primary", tip = "Tell everyone you're going after this target. For the next 24 hours the poster can't withdraw the bounty." },
	stophunt = { label = "Stop", style = "ghost", tip = "Stop hunting. The poster can withdraw the bounty again once nobody is hunting it." },
	renew = { label = "Renew", style = "secondary", tip = "Start your 24 hours again, keeping the bounty locked while you hunt." },
	pass = { label = "Pass", style = "ghost", tip = "Hide this bounty from your board, e.g. because it pays too little." },
	confirm = { label = "Confirm", style = "success", tip = "Agree the kill happened. You then owe the bounty hunter the bounty." },
	dispute = { label = "Dispute", style = "danger", tip = "Say the claim is false. It goes on the bounty hunter's record and the bounty opens again." },
	deathpage = { label = "Death page", style = "ghost", tip = "The address of every record of this death on wanteddeadordead.com, to copy into a browser." },
	pay = { label = "Pay", style = "primary", tip = "Fill in a mail to the bounty hunter at a mailbox. You check it and press Send." },
	unsay = { label = "Not paid", style = "ghost", tip = "I have not paid after all: Wanted reminds you to pay again." },
}
local ROW_HEIGHT = 50
Rows.HEIGHT = ROW_HEIGHT



-- ============================================================================
-- Row
-- ============================================================================

function Rows:Create(row)
	row.money = Theme:Text(row, "money", "")
	row.money:SetPoint("LEFT", 14, 0)
	row.money:SetWidth(118)
	row.name = Theme:Text(row, "body", "")
	row.name:SetPoint("TOPLEFT", 140, -9)
	row.name:SetWidth(250)
	row.detail = Theme:Text(row, "tiny", "")
	row.detail:SetPoint("TOPLEFT", 140, -29)
	row.detail:SetWidth(252)
	row.pill = W:Pill(row)
	row.pill:SetPoint("TOPLEFT", 404, -8)
	row.seen = Theme:Text(row, "tiny", "")
	row.seen:SetPoint("TOPLEFT", 404, -30)
	row.seen:SetWidth(150)
	row.buttons = {}
	for slot = 1, 2 do
		local button = W:Button(row, "", "secondary", 76, 26)
		if slot == 1 then
			button:SetPoint("RIGHT", -8, 0)
		else
			button:SetPoint("RIGHT", row.buttons[1], "LEFT", -6, 0)
		end
		button:SetScript("OnClick", function(self)
			if self.action and row.info then
				Rows:DoAction(self.action, row.info)
			end
		end)
		button:HookScript("OnEnter", function(self)
			row.highlight:Show()
		end)
		row.buttons[slot] = button
	end
end

---Fills a row for a bounty.
function Rows:UpdateBounty(row, info)
	row.info = info
	-- A row that showed a claim (Your hunts) drops the claim's tooltip
	if row.tooltipTitle then
		Rows:ExplainClaim(row)
	end
	local player = info.player
	row.money:SetText(Theme:Money(info.amount))
	if info.guild then
		local members = #Model:GetGuildMembers(info.guild)
		row.name:SetText(Theme:Colorize("<"..Theme:Plain(info.guild)..">", C.amber).."  "..Theme:Colorize(format("any member, %d seen", members), C.muted))
	else
		local who = Theme:ClassName(info.targetName, player and player.class)
		local level = player and player.level and ("Level "..(player.level > 0 and player.level or "??")) or "Level ?"
		local class = player and Theme:ClassLabel(player.class) or ""
		local guild = player and player.guild and ("  <"..player.guild..">") or ""
		row.name:SetText(who.."  "..Theme:Colorize(strtrim(level.." "..class)..guild, C.muted))
	end
	row.detail:SetText(Model:GetDetail(info))
	local label, color = Model:GetStateLabel(info)
	row.pill:Set(label, color)
	local seen = Model:GetLastSeen(info)
	row.seen:SetText(seen and ("Seen "..seen) or "Not seen yet")
	-- Buttons fill from the right: the main action is always right-most
	local actions = info.actions or {}
	for slot = 1, 2 do
		local button = row.buttons[slot]
		local action = actions[#actions - slot + 1]
		if action then
			local def = ACTION_BUTTONS[action]
			button.action = action
			button:SetText(def.label)
			button:SetStyle(def.style)
			local tip = def.tip
			-- Deciding on a claim: say when the hunter has a screenshot of the kill
			if (action == "confirm" or action == "dispute") and info.claim and Wanted.Proof:Get(info.claim.id) then
				tip = tip..format("\n\n%s has a screenshot of the kill. Ask for it in the bounty's post in %s on the WoW: Forever [PvP] Discord.", info.hunter, Wanted.Proof.DISCORD_CHANNEL)
			end
			W:AttachTooltip(button, def.label, tip)
			button:Show()
		else
			button.action = nil
			button:Hide()
		end
	end
end

---Fills a row for one of the player's claims as a hunter.
function Rows:UpdateClaim(row, item)
	row.info = nil
	local player = item.player
	row.money:SetText(Theme:Money(item.amount))
	local who = Theme:ClassName(item.targetName, player and player.class)
	local guildBounty = item.bounty.data.guild and ("  for the <"..Theme:Plain(item.bounty.data.guild).."> bounty") or ""
	row.name:SetText(who.."  "..Theme:Colorize((player and player.level and ("Level "..(player.level > 0 and player.level or "??")) or "")..guildBounty, C.muted))
	local parts = {}
	if item.test then
		tinsert(parts, "Test data")
	end
	tinsert(parts, "Bounty from "..item.poster)
	tinsert(parts, "killed "..Theme:Ago(GetServerTime() - item.t))
	row.detail:SetText(table.concat(parts, "  -  "))
	row.pill:Set(item.label, item.color)
	row.seen:SetText("")
	Rows:ExplainClaim(row, item)
	for _, button in ipairs(row.buttons) do
		button:Hide()
	end
end



-- ============================================================================
-- Tooltip
-- ============================================================================

-- What each claim state means, for the claim row's tooltip. A claim the poster hasn't decided on says Wanted reminds
-- the poster (Payments: the login box and the mailbox prompt)
local CLAIM_HINTS = {
	Paid = "The gold arrived.",
	Confirmed = "The poster agreed. Wanted reminds them at login and at mailboxes until they pay.",
	Witnessed = "Another player saw it. Waiting for the poster to confirm; Wanted reminds them when they log in.",
	Unverified = "Nobody else saw it. Waiting for the poster to confirm; Wanted reminds them when they log in.",
	Disputed = "The poster says it didn't happen.",
	Overdue = "Still unpaid 2 days after the claim.",
	Contested = "Another bounty hunter claims the same kill, backed by the same witness. The poster decides whose it was.",
	["Not counted"] = "This claim doesn't count for the bounty: it isn't on the bounty's target, or the kill was outside the bounty's time.",
	Beaten = "Another bounty hunter got the kill first.",
	["Poster says it was paid"] = "Check your mail and trades. If nothing arrived, tell the poster.",
}
-- The claims still waiting on the poster, whose tooltip also says when the poster was last seen
local WAITING_LABELS = { Confirmed = true, Witnessed = true, Unverified = true, Overdue = true, Contested = true, ["Poster says it was paid"] = true }

---When the poster last made a record this client holds, for a tooltip line: "Poster last active: 3 days ago", or nil
---when none is held.
---@param poster string
---@return string?
function Rows:PosterActivity(poster)
	local last = Store:GetLastActive(poster)
	if not last or last <= 0 then
		return nil
	end
	local days = floor(max(GetServerTime() - last, 0) / 86400)
	return "Poster last active: "..(days < 1 and "today" or days == 1 and "1 day ago" or (days.." days ago"))
end

---A claim row explains its state on hover (a bounty row shows the bounty tooltip instead: see UpdateBounty).
---@param row table
---@param item table? a claim item, or nil for a row now showing a bounty
function Rows:ExplainClaim(row, item)
	local hint = item and CLAIM_HINTS[item.label]
	-- A claim the poster says was paid: how long since they confirmed it comes first
	if hint and item.label == "Poster says it was paid" and type(item.confirmedAt) == "number" then
		local days = floor(max(GetServerTime() - item.confirmedAt, 0) / 86400)
		hint = format("Confirmed %s. Poster says it was paid. %s", days < 1 and "today" or days == 1 and "1 day ago" or (days.." days ago"), hint)
	end
	local active = hint and WAITING_LABELS[item.label] and Rows:PosterActivity(item.poster)
	W:Explain(row, hint and item.label, hint and active and (hint.."\n"..active) or hint, "ANCHOR_RIGHT")
end

---A tooltip line saying a record is signed, or its signature is bad (1.19.0), or that it doesn't count yet or at all
---(1.19.3: not checked yet, or unsigned in a keyed player's name), when that's known.
local function AddSignature(record)
	local label = Wanted.Verify:Label(record)
	if label then
		local color = label == "Signed" and C.green or label == "Bad signature" and C.red or C.muted
		GameTooltip:AddDoubleLine(" ", label, 1, 1, 1, color[1], color[2], color[3])
	end
end

function Rows:ShowBountyTooltip(row, info)
	local player = info.player
	GameTooltip:SetOwner(row, "ANCHOR_CURSOR_RIGHT", 16, 0)
	if info.guild then
		GameTooltip:SetText("<"..Theme:Plain(info.guild)..">", C.amber[1], C.amber[2], C.amber[3])
		GameTooltip:AddLine("A bounty on the whole guild: the first kill of any member claims it.", C.muted[1], C.muted[2], C.muted[3], true)
		local members = Model:GetGuildMembers(info.guild)
		for i = 1, min(#members, 6) do
			local member = members[i]
			GameTooltip:AddDoubleLine(Theme:ClassName(member.name or "?", member.class).."  "..(member.level or "?"), member.lastSeen and ((member.zone or "?")..", "..Theme:Ago(GetServerTime() - member.lastSeen)) or "", 1, 1, 1, C.muted[1], C.muted[2], C.muted[3])
		end
		if #members > 6 then
			GameTooltip:AddLine(format("and %d more seen", #members - 6), C.faint[1], C.faint[2], C.faint[3])
		end
	else
		GameTooltip:SetText(Theme:ClassName(info.targetName, player and player.class))
	end
	if player then
		if player.guild then
			GameTooltip:AddLine("<"..player.guild..">", C.amber[1], C.amber[2], C.amber[3])
		end
		GameTooltip:AddLine(format("Level %s %s, %s", player.level or "?", Theme:ClassLabel(player.class), player.faction or "?"), C.muted[1], C.muted[2], C.muted[3])
		if player.lastSeen then
			local where = player.zone or "?"
			if player.x then
				where = format("%s (%.1f, %.1f)", where, player.x, player.y)
			end
			GameTooltip:AddLine("Last seen "..where..", "..Theme:Ago(GetServerTime() - player.lastSeen), C.muted[1], C.muted[2], C.muted[3])
		end
	end
	GameTooltip:AddLine(" ")
	GameTooltip:AddDoubleLine("Bounty", Theme:Money(info.amount), 1, 1, 1, 1, 1, 1)
	GameTooltip:AddDoubleLine("Posted by", info.mine and "you" or info.poster, 1, 1, 1, C.text[1], C.text[2], C.text[3])
	AddSignature(info.bounty)
	if not info.mine then
		Reputation:AddTrustLines("Poster trust", Reputation:GetPosterTrust(Reputation:GetTally(info.poster)))
	end
	if info.hunters and #info.hunters > 0 then
		GameTooltip:AddDoubleLine("Hunting now", table.concat(info.hunters, ", "), 1, 1, 1, C.blue[1], C.blue[2], C.blue[3])
	end
	if info.claim then
		GameTooltip:AddLine(" ")
		GameTooltip:AddDoubleLine("Claimed by", info.hunter, 1, 1, 1, C.text[1], C.text[2], C.text[3])
		AddSignature(info.claim)
		local witnesses = Bounties:GetWitnesses(info.claim)
		GameTooltip:AddLine(#witnesses > 0 and ("Seen by "..table.concat(witnesses, ", ")) or "Nobody else saw the kill", C.muted[1], C.muted[2], C.muted[3], true)
		Reputation:AddTrustLines("Bounty hunter trust", Reputation:GetHunterTrust(Reputation:GetTally(info.hunter)))
		local contest = info.contest and Bounties:ContestText(info.contest)
		if contest then
			GameTooltip:AddLine(contest, C.amber[1], C.amber[2], C.amber[3], true)
		end
		if Wanted.Proof:Get(info.claim.id) then
			GameTooltip:AddLine(format("%s's client saved a screenshot of the kill. Ask for it in the bounty's post in %s on the WoW: Forever [PvP] Discord.", info.hunter, Wanted.Proof.DISCORD_CHANNEL), C.green[1], C.green[2], C.green[3], true)
		end
	end
	-- Records about it whose signature failed are never read, so nothing else shows them
	local bad = info.bounty and Wanted.Verify:CountBad(info.bounty) or 0
	if bad > 0 then
		GameTooltip:AddLine(format("Bad signature: %d record%s about this bounty %s forged and left out.", bad, bad == 1 and "" or "s", bad == 1 and "was" or "were"), C.red[1], C.red[2], C.red[3], true)
	end
	GameTooltip:Show()
end



-- ============================================================================
-- Actions
-- ============================================================================

local UI -- set lazily (loaded after this file)

local function Done(text, color)
	UI = UI or Wanted.UI
	UI:Toast(text, color or C.green)
	UI:Refresh()
end

---Who a claim says was killed: the target's name, or for a guild bounty the member who died, with the guild.
local function Killed(info, name)
	if info.guild and info.claim and info.claim.data.victimName then
		return format("%s of <%s>", Theme:Plain(info.claim.data.victimName), Theme:Plain(info.guild))
	end
	return name
end

-- The death page's address in a dialog: what it holds and how to copy it
local DEATH_PAGE_TIP = { "The death's page", "Every record of this death on wanteddeadordead.com, from both factions, including who the victim's own record says killed them. Click the address, Ctrl+C, and paste it into a browser." }

---@param after function? called once a Confirm is answered yes (the mailbox prompt goes on to ask for the payment)
function Rows:DoAction(action, info, after)
	local W = Wanted.Widgets
	local name = Theme:ClassName(info.targetName, info.player and info.player.class)
	if action == "raise" then
		W:Dialog({
			title = "Raise the bounty",
			text = format("Your bounty on %s stands at %s. How much do you want to add?", name, Theme:Money(info.amount)),
			input = { placeholder = "e.g. 50s or 1g" },
			confirmLabel = "Raise",
			validate = function(value)
				local amount = Bounties:ParseMoney(value)
				if not amount or amount <= 0 then
					return "Type an amount like 50s, 1g or 1g 50s."
				end
			end,
			onConfirm = function(value)
				local amount = Bounties:ParseMoney(value)
				Bounties:Raise(info.bounty, amount)
				Done(format("Raised the bounty on %s to %s.", info.targetName, Bounties:FormatMoney(info.amount + amount)))
			end,
		})
	elseif action == "withdraw" then
		W:Dialog({
			title = "Withdraw this bounty?",
			text = format("Your %s bounty on %s comes off the board for everyone. Nobody has claimed it, so nothing is owed.", Theme:Money(info.amount), name),
			confirmLabel = "Withdraw",
			confirmStyle = "danger",
			onConfirm = function()
				local ok, err = Bounties:Withdraw(info.bounty)
				if ok then
					Done(format("Withdrew your bounty on %s.", info.targetName), C.muted)
				else
					Done("Couldn't withdraw: "..tostring(err)..".", C.red)
				end
			end,
		})
	elseif action == "hunt" then
		local ok, err = Bounties:Hunt(info.bounty)
		if ok then
			Done(format("You're hunting %s for 24 hours.", info.targetName))
		else
			Done("Couldn't start the hunt: "..tostring(err)..".", C.red)
		end
	elseif action == "renew" then
		local ok, err = Bounties:Hunt(info.bounty)
		if ok then
			Done(format("Renewed your hunt on %s for another 24 hours.", info.targetName))
		else
			Done("Couldn't renew the hunt: "..tostring(err)..".", C.red)
		end
	elseif action == "stophunt" then
		Bounties:Hunt(info.bounty, true)
		Done(format("Stopped hunting %s.", info.targetName), C.muted)
	elseif action == "pass" then
		Bounties:Pass(info.bounty)
		Done(format("Passed on the bounty on %s. Tick Show passed to see it again.", info.targetName), C.muted)
	elseif action == "confirm" then
		local killed = Killed(info, name)
		-- A claim on someone other than the bounty's target is never confirmed by accident: the box says who died, and
		-- offers no Confirm (1.33.0: such a claim doesn't count, Bounties:ClaimCounts, so it shouldn't get here)
		local victim = info.claim.data.victim
		if (info.targetGuid and victim ~= info.targetGuid) or (info.guild and info.claim.data.victimGuild and info.claim.data.victimGuild ~= info.guild) then
			W:Dialog({
				title = "Not this bounty's kill",
				text = format("%s's claim says they killed %s, not %s, so it doesn't claim this bounty and there's nothing to confirm.",
					info.hunter, Theme:Plain(Store:CleanName(info.claim.data.victimName) or victim or "?"), info.guild and ("a member of <"..Theme:Plain(info.guild)..">") or Theme:Plain(info.targetName or "?")),
				confirmLabel = "Close",
			})
			return
		end
		local warnings = Bounties:GetClaimWarnings(info.claim)
		local caution = #warnings > 0 and ("\n\n"..Theme:Colorize("Before you pay: "..table.concat(warnings, " "), C.amber)) or ""
		local contest = info.contest and Bounties:ContestText(info.contest)
		if contest then
			caution = caution.."\n\n"..Theme:Colorize(contest, C.amber)
		end
		W:Dialog({
			title = "Confirm the kill",
			text = format("You agree %s killed %s, and you owe them %s. Pay at a mailbox with Fill in the mail, so the payment is tracked.%s%s\n\nEvery record of this death:",
				info.hunter, killed, Theme:Money(info.owed), caution,
				Wanted.Proof:Get(info.claim.id) and format("\n\n%s has a screenshot of the kill.", info.hunter) or ""),
			input = { value = Bounties:DeathPageURL(info.claim), copy = true, tip = DEATH_PAGE_TIP },
			confirmLabel = "Confirm",
			confirmStyle = "success",
			onConfirm = function()
				Bounties:Decide(info.claim, false)
				Done(format("Confirmed. You owe %s %s. Pay at a mailbox with Fill in the mail, so the payment is tracked.", info.hunter, Bounties:FormatMoney(info.owed)))
				if after then
					after()
				end
			end,
		})
	elseif action == "deathpage" and info.claim then
		W:Dialog({
			title = "The death's page",
			text = format("Every record of %s's death:", Killed(info, name)),
			input = { value = Bounties:DeathPageURL(info.claim), copy = true, tip = DEATH_PAGE_TIP },
			confirmLabel = "Close",
		})
	elseif action == "dispute" then
		W:Dialog({
			title = "Dispute the claim",
			text = format("%s's claim on %s goes on their record as disputed, and your bounty opens again. Only dispute a claim you believe is false.", info.hunter, Killed(info, name))
				..(Wanted.Proof:Get(info.claim.id) and format("\n\n%s saved a screenshot of this kill. Check the bounty's post in %s on the WoW: Forever [PvP] Discord first.", info.hunter, Wanted.Proof.DISCORD_CHANNEL) or ""),
			confirmLabel = "Dispute",
			confirmStyle = "danger",
			onConfirm = function()
				Bounties:Decide(info.claim, true)
				Done(format("Disputed %s's claim.", info.hunter), C.amber)
			end,
		})
	elseif action == "pay" then
		if MailFrame and MailFrame:IsShown() then
			local ok, err = Payments:Prefill(info.claim)
			if ok then
				Wanted.UI:GetFrame():Hide()
				print(format("|cffffd100Wanted:|r Mail to %s filled in with %s. Check it and press Send.", info.hunter, Bounties:FormatMoney(info.owed)))
			else
				Done("Could not fill in the mail: "..tostring(err), C.red)
			end
		else
			W:Dialog({
				title = "Pay "..info.hunter,
				text = "Open a mailbox, then press Pay again. Paying this way records the payment for both of you.",
				confirmLabel = "OK",
				extra = { label = "I already paid", onClick = function() Payments:AskSaidPaid(info.claim, info.hunter, info.owed) end },
			})
		end
	elseif action == "unsay" and info.claim then
		W:Dialog({
			title = "I have not paid after all",
			text = format("Take back that you paid %s %s. Wanted reminds you to pay again, at login and at mailboxes.", info.hunter, Theme:Money(info.owed)),
			confirmLabel = "Not paid",
			onConfirm = function()
				if Bounties:SayPaid(info.claim, false) then
					Done(format("You owe %s %s again.", info.hunter, Bounties:FormatMoney(info.owed)), C.amber)
				end
			end,
		})
	end
end
