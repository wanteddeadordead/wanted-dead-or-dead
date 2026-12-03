# Changelog

## [Unreleased]

- Mousing over an enemy player now adds two lines to their tooltip: your wins and losses against them, and where and how long ago you last saw them on an earlier visit (sightings under 10 minutes apart count as one visit, so it is never "just now"). Settings, Sharing and display: Show my record on enemy tooltips. Untested in game.
- You can put a player on Kill on Sight by typing their name. On Enemies, under Kill on Sight, the Add a name box takes a name, Name-Realm if you need the realm, and an optional reason. Or type /wanted kos Name, or /wanted kos Name - reason. A name is one or two words of letters, 2 to 12 letters each. A player Wanted already knows goes on Kill on Sight at once (a first name alone works when exactly one known player has it). Any other name needs the first and last name, waits, shown in the list as Not seen yet with a Remove button, and goes on Kill on Sight the first time you see that player yourself. A sighting another Wanted user shares never does it, and a name nobody sees in 30 days is dropped. When your guild uses Guild Kill on Sight and your rank can add to it, you are asked whether to add a known player to the guild's list too, with the officer review if the guild uses it. Untested in game.

## [1.33.0] - 2026-11-29

- Wanted now counts each character's honorable kills by where you earned them: in the world, or in battlegrounds and arenas. It counts from the day you install this version; kills from before, or made without Wanted running, are in neither. /wanted hksplit shows your numbers. The Wanted app sends them to wanteddeadordead.com for its World HKs ladder (needs a Wanted app that reads them).
- When a hunter claims one of your bounties, a banner with a sound says so (Your bounty was claimed), with a chat line naming the hunter, the amount and the target. It comes once per bounty (once more each time you dispute the claim it was for), at most three in ten minutes, and only for a claim on the bounty's target that another player's record of the death backs up. It waits out a fight, an instance and Wanted's own dialog boxes.
- At your first login of a session, about 20 seconds in, one box lists what waits on you as a poster: claims to confirm or dispute (marked unverified when nobody else saw the kill) and payments you owe, oldest first (three, then how many more). Open Your bounties or Later; it comes at most once every six hours per character.
- At a mailbox you get one box a visit when you owe a hunter: Fill in the mail fills in the recipient, subject and amount, and you press Send. After it sends, the next payment you owe is offered. When only a claim another player's record backs waits, the box offers to review it and goes on to the payment once you confirm. Not now ends the mailbox boxes until your next login or /reload. There is no setting for these reminders: they stop when you confirm and pay, or dispute.
- The hunter's claim tooltip says the poster is reminded at login and at mailboxes, and shows when the poster was last active, if you hold a record of theirs.
- The Confirm box, its message and the Pay message name the amount owed at the kill, not the bounty's current amount with later raises. The Overdue hint no longer says "Confirmed" for a claim that wasn't: it says it is still unpaid 2 days after the claim.
- A bounty claim counts only when it names the bounty's target (on a guild bounty, a member of that guild) and its kill came while the bounty was open. A claim that doesn't count can't win the bounty, block a withdrawal, add to a hunter's record, or be confirmed or disputed, and a hunter's own one shows Not counted. A death record that names a different player as the killer no longer witnesses a claim, and takes no witness away from anyone else's claim either. A hunter's several claims on one bounty count once for their record. Among witnessed claims, one with a witness that names the hunter as the killer comes first, then the one whose witness saw the death first; the kill time a claim gives no longer decides it. When two claims rest on the same death and nothing names either hunter, your bounty's row and the Confirm box say who else claims the kill and to open the death page first, and the hunter who lost only on that tie sees Contested instead of Beaten. A claim you already confirmed or paid stands as it is. The reminders, the login box, the mailbox boxes and Your bounties all name the same claim, and the boxes say (contested) when another hunter ties it.
- The Pay box has I already paid, for a bounty you paid another way (a trade, or mail from another character). It asks once, then stops the reminders for that claim, and the hunter's row says Poster says it was paid until their mailbox sees the money. It counts as no payment on anyone's record. Your bounties can take it back (Not paid). Bounties should be paid with Wanted's mail fill-in, so the payment is tracked for both of you: the Confirm box and the Pay boxes say so.
- If a claim names someone other than your bounty's target, the Confirm box says who it says died and has no Confirm button.

## [1.32.1] - 2026-11-28

- The Nearby window has a size button beside its tabs (click it for the slider), and Shift + mouse wheel over the window changes its size in 5% steps; Settings, Nearby window shows the same size. The wheel does nothing in a fight; a size set with the button then applies when it ends.
- While a developer's answer to your report is unread, the Website & app tab shows a count beside its name, as the Settings menu entry already did.

## [1.32.0] - 2026-11-27

- When the developers answer a bug report, feature idea or tip you sent, or change its status, the game tells you at the next login or /reload (needs Wanted app 0.2.66 or newer). Chat gives one line without the text, the Dashboard a line while an answer is unread, and Website & app a Your reports card; click an answer to read the reply and get the ticket's address to answer on the website. /wanted reports opens it. Opening an answer marks it read on the website.

## [1.31.0] - 2026-11-27

- The main window has a size control in its title bar, and Shift + mouse wheel over the window changes its size in 5% steps. Sizes now go from 75% to 150% and look the same at any game UI scale. Your window keeps the size it has now, unless it was larger than the screen: then it shrinks to fit.
- Settings is an entry of its own at the foot of the menu, above Poker and Safety, instead of a tab under You. Website & app and Tools are its tabs now, after Settings; You keeps the calling card and the Wanted poster.
- The settings on the Alerts, Nearby window, Sharing and display and Ranks tabs are grouped under headings, with related options next to each other.
- After a bug report, feature idea or tip report is saved and the Wanted app is running, the dialog has a Reload now button that sends it at once, and says it is otherwise sent at your next /reload or logout. Where a reload would send nothing (no app, an old app, the app not running) it has no such button. In a fight or inside an instance it has none either, because the game refused that reload inside a dungeon; typing /reload still works. If the game blocks the reload anyway, chat says to type /reload instead of the general "client blocked" line.
- In a fight or inside an instance, the Duels page's Reload button and the poster's Send it now button no longer try to reload: they say to type /reload.
- The Nearby window's Last hour tab has a Mine / Everyone switch. Mine, the default, lists only the enemies you saw yourself in the last hour; Everyone also lists those other Wanted users shared with you, as before.

## [1.30.1] - 2026-11-27

- In a battleground, Wanted no longer causes "The client blocked ListChannelByName()" and "Interface action failed because of an AddOn": it asks for its sync channel's member count once the game lifts its chat lockdown.
- Lines in chat channels (General, Trade, LocalDefense and the like) could vanish during a battleground, a boss fight or any other time the game locks chat down.
- Greeting players on other realms no longer runs in one burst, which the game could cut off with "script ran too long" and which could cause a hitch. Each greet now goes in its own frame, and none go inside an instance or after a fight starts.
- An error in boss fights for players in the Wanted community is gone: the game hides the community's member list during an encounter, and the cross-faction bridge now skips that round instead of failing.

## [1.30.0] - 2026-11-25

- Races and guild wars are switched off, with their HUDs, map points, settings, tour stops and the Guild Wars page, until there is a fair way to run them: since 2026-11-20 the game no longer lets an addon tell layers apart. Bounties, kills, sightings, enemies, Kill on Sight, raids and duels work as before, and War Marks you have earned are kept. /wanted new says why.
- Realm links work again. The game stopped giving addons the realm's name and number on 2026-11-20, so Wanted did not know which realm you are on: links to players on other realms were not made, and characters on a Normal realm were not idle. Wanted now takes the realm number from your own character.
- The layer number, the "Big fight on layer" alert and the Hop button are gone. Since 2026-11-20 the game no longer lets an addon tell layers apart, so a layer shown now would be wrong. Hops are refused, and your sightings, kills and deaths no longer carry a layer.
- Characters on a Normal realm are idle again (Wanted starts nothing there) once the Wanted app has run.

## [1.29.7] - 2026-11-25

- The RISING FAST warning now starts at 10 enemies in 5 minutes instead of 5, and Settings has a "Warn from" choice of 5, 10, 15 or 25, a switch to skip enemy capital cities (on) and a switch to warn only about your zone and the zones next to it (off).
- The bug report dialog first asks you to turn Wanted off in the addon list, /reload and check whether the problem is still there, before you describe it.
- Bug reports, feature ideas and tip reports keep the line breaks you type; before, they were joined into one line.
- After a bug report, feature idea or tip report is saved, the dialog shows an address on wanteddeadordead.com/me/reports where you can follow it once the Wanted app has sent it. The Report a bug window says the same.

## [1.29.6] - 2026-11-22

- Short freezes when other players share sightings are gone: the list of outlaws was worked out again from every kill and death held, in one go, inside whatever asked for it (around 30 ms with 11,000 records). It is now worked out a little each frame, and the last list stands until the new one is ready. The first list is still worked out at login, so an outlaw you meet right away is announced.
- The check for zones getting busier (every 30 seconds) no longer reads every record held to find the last hour's kills and deaths (9 to 16 ms with 11,000 records): the list is kept up as kills and deaths arrive. The map's markers and stats read the same list.
- Opening the window, changing page and its 15-second refresh are faster: the Dashboard's strip built a row for every kill, death and sighting held and sorted them all to show the newest one (around 70 ms with 11,000 records). It now looks for the newest one only.
- The Enemies page builds its list when you open it, search, sort, filter or change a Kill on Sight or ignore list, and no longer every 15 seconds and at every sighting, kill or death that arrives while it is open (over 100 ms each time with 3,000 enemies known). The times shown ("4m ago") stay current; open the page again, or sort it, for new enemies and the latest counts.

## [1.29.5] - 2026-11-21

- The Dashboard is now the first entry in the menu, with Guild Wars under it. The window opens on the page you left it on, or on the Dashboard when there is none; it no longer switches to Guild Wars.
- Hunters, warlocks and shamans without the Wanted app: Your setup now says that killing blows by your pet or summons (totems included) count as assists without the app, which reads them from the combat log.
- Enter in the box of a bug report, a feature idea or a tip report starts a new line instead of sending it. Press Send to send.

## [1.29.4] - 2026-11-18

- Address boxes in dialogs select their text when they open and on a click, so Ctrl+C copies it.
- Kill proof now points to the WoW: Forever [PvP] Discord (discord.gg/WoWForeverUS): post the screenshot in #bounty-board, in the post for that bounty, not in #pvp-salt.
- Your setup has an optional fifth step, joining the WoW: Forever [PvP] Discord: it stays grey until you click I've joined on the Website & app page, and doesn't stop "Your setup: all set".

## [1.29.3] - 2026-11-17

- The race HUD no longer makes the game stutter every second in a zone where a race is running.
- When one player asks the sync channel for missing records, about one player now answers instead of nearly everyone who holds them. Players wait longer to answer the more players are in the channel, an answer still waiting to be sent is dropped once another player's answer is heard, and an answer's parts are sent together so the others hear it sooner.
- A badge you already held is no longer announced as newly earned after a login without the Wanted app.

## [1.29.2] - 2026-11-14

- The zone stats box and the war box on the world map are smaller on the windowed map and fade while your cursor is over them, so they no longer hide the map. The stats box's kills line is shorter and no longer cut off.
- Wanted's text now follows the game's Text Size setting (Options > Accessibility), like the rest of the interface.
- The Poker page's table card no longer draws its blinds and seats line under the Invite box.
- Sync no longer asks the channel for the same missing records over and over when many players are online (at most one request every ten seconds, and one have answers a newcomer), so it no longer fills its send queue and pauses itself for ten minutes.
- A player who holds the records someone asks for now answers once, unless another player's answer is heard first, and those answers get their share of what Sync may send, where before they were never sent on a busy channel.
- Guild wars in Europe are fought on Europe's evening: the war time page offers Europe's half hours when the website sends them.

## [1.29.1] - 2026-11-04

- The Wanted Battle.net group was lost with the beta, so there is a new one: join it from Settings (Sharing and display) or `/wanted community` (blizzard.com/invite/ZxKoEx3h9aV). It carries bounty notices and the fight layer between Horde and Alliance.

## [1.29.0] - 2026-11-04

- WoW Forever is live, and this is Wanted's release for the live realms. Update before you log in.
- The first time you log in with 1.29.0, the beta's data on your computer is cleared, once: records, bounties, the players and enemies you saw, sightings, your Kill on Sight and Ignore lists, the guilds you marked Kill on Sight, and guild Kill on Sight lists. Your settings stay, and so do your link to the website and the app.
- The beta season stays on wanteddeadordead.com under past seasons. Season 1 starts at launch and nothing from the beta counts in it. Everyone who played Wanted in the beta keeps the Founding Hunter badge.
- Players still on 1.28 or older are told to update, and nothing they share reaches you until they do: they are still on the beta's records and bounties.

## [1.28.1] - 2026-10-23

- War and race points on the minimap: in the zone you are in, a war's towers, inhibitors and keep and tonight's race points show as small seals in the world map's colours, hidden in instances. On by default; Settings, map section, "War and race points on the minimap", or the Wanted button's menu on the world map. New file: restart the client after updating.

## [1.28.0] - 2026-10-23

- A Show calling cards setting (Settings, Alerts), on by default: off removes the Calling card tab and its window, the toasts for new pieces and the card art on badge toasts, What's new and death cards, and drops the card data held in memory (your saved card picks stay). Off applies at once; turning it on brings your card back at the next /reload.
- Opening the world map is lighter: the last hour's kills and deaths are read once for the markers, Current stats and the zone counts instead of once each, and kills and deaths that arrive while the map is open redraw it once after a second instead of once each.
- Capture fronts and siege nights are retired: the capture HUD and bar, the points on the world map and minimap, the Siege page and the Dashboard's Upcoming sieges card, their settings and /wanted points. Influence races and guild wars take their place. Rally leaders are retired too: Lead the rally here, Skull and Flare, the rally marker on the map and the rally line in Nearby (which keeps the fight layer and Hop). Layers are now read, shared and hopped to on every client, with no switch (they waited behind the siege switch); Settings, Layers, has the fight layer's announcement.
- Guild wars, where wanteddeadordead.com runs them, under the Guild Wars menu entry. Zones shows who holds each zone, since when, its protection and what's next. Each war of your guild gets its own tab, named by its zone: declare (the checklist, the stake and your chance in the draw), the draw, picking the time or accepting it, the roster, the battle and the result. War Marks shows your purse, today's earnings against the cap of 150, and the guild's treasury and tax. Guild lets the guild master choose the war officers. In a war's zone, a HUD shows both guilds, the clock, the lanes and the keep. The world map and OpenMap's map show the war's lanes and races' flags, a banner names the holder as you come into a zone, and toasts follow each step of the war. Needs the Wanted app; new files: restart the client after updating.
- Zones on the world map, the zone banner and the HUD show the holding guild's own crest, and so do the war screens. A war's keep is the defending guild's crest, with a ring for sealed, open or fallen.
- Your guild's tabard goes with your roster report, so the site can show your guild's crest.
- The world map shows tonight's three race zones all day: their three points, grey and labelled with the race time, turning to the holders' colours while the race runs, also on a race zone that has no war (Moonglade), and as a flag on the continent map.
- Current stats on the world map: each zone's holder, the kills seen there in the last hour, who is ahead and whether it is busy now, as a badge on the continent's map and a plate on the zone's.
- A Wanted button on the world map, in the corner with the map's own buttons: left click shows or hides everything Wanted draws there, right click opens a menu with a checkbox for enemy sightings, current stats, guild wars and races, plus Open Wanted and Map settings. It replaces the separate capture fronts and guild wars buttons. New file: restart the client after updating.
- Zone HUD: in a campaign zone while wars are on, a small frame shows who holds the zone, since when, its protection, and what comes next there. The war and race HUDs take its place when they show. Off, and sized, in Settings, Guild wars. New file: restart the client after updating.
- The zone, race and war HUDs move and hide alike: drag one where you want it (Settings, Reset HUD positions puts them back), fold it to one line with its chevron, hide it with its X or /wanted hud (all) or /wanted hud zone, race or war; each is also a switch in Settings. New file: restart the client after updating.
- Thank you to everyone who helped test Wanted during the beta. The beta ends on Friday, October 23, and this is the last beta release.
- Tooltips take EllesmereUI's look: a dark box with a gold title and a light body. Buttons that are greyed out now say why when you hover them, and an empty list's how-to sits behind a small (i) after its text. New textures: restart the client after updating.
- Every control in EllesmereUI's style: checkboxes, dropdowns with a chevron and the current choice marked in their menu, segmented controls with rounded ends, darker text fields, section headers with a rule, centred dialogs, and a value box beside each slider where you can type a number. Borders are a faint white that sits on any felt, and greyed-out buttons fade further.
- The interface text is set in Inter, a clear screen face with tall lowercase letters, Russian names included. New font files: restart the client after updating.
- Larger text: nothing is smaller than 12, and body text and labels are 13.
- A theme applies at once: choosing one in Settings re-colours the window, its controls and the Nearby window straight away, with no reload. Its accent also takes over two red bars that were only decoration, and buttons take dark text on an accent where white wouldn't be readable.
- A UI size setting, 80% to 150%, in Settings, Theme: it sizes the window with its popups and menus, keeps the window on screen, and is saved for the whole account. The Nearby window and the TARGETED warning each have their own size in their own settings (the Nearby window's applies after combat if you're in one).
- Settings in EllesmereUI's rows: one option per row with a switch, its help on the label, and a scroll bar when a tab runs long. What the Nearby window shows in each row and where ranks show are each one dropdown of checkboxes; the TARGETED warning, the streak callout and the rank labels keep their finer settings behind a cog.
- The beta notice under the title bar is now the tooltip of a BETA tag beside the brand, so pages get its room back.
- Influence races: where wanteddeadordead.com runs them, a Guild Wars menu entry, the window's main page. Its Tonight tab shows the evening's three races, the live one's influence by faction, its three points and who holds them, both sides' guilds, and tomorrow's zones. A race HUD shows in the race's zone while it runs, and standing on a race point counts your presence for the site. Needs the Wanted app; new files: restart the client after updating.
- Live race numbers: during a race, Wanted players in its zone tell their own side once a minute what they've counted (kills, minutes on the points, the point they're on). Your side's influence then shows live (provisional) on the Tonight tab and the race HUD, and each point says how many of your side are on it.
- Three influence races a night, at 7:00, 7:50 and 8:40 PM ET, with three points in each zone. The middle point counts 20% more.
- Step bars: hosting a poker table, leading a raid and your setup on Website & app show where you are on the guild-war step bar, done steps ticked green with the choice made under them ("Cash game", "6 seats, 30 s"), each step's rule on hover. On the poker host form a done step is a click back to it.
- Raids: the how-it-works block and the subtitle are gone. Each part is now the tooltip of what it explains (Form raid, Now, Later, Close raid, Form raid now), the form is half as tall, and more raids fit in the list. Toasts and the Announce and Whisper dialogs are shorter.
- Poker: hosting a table explains each choice on hover (Cash game, Tournament, People, Practice, Chips, Gold, the password) in place of the notes under them. The review is a short row per choice, each with its rules on hover. Its step numbers no longer repeat. A gold table's host still sees the two lines that matter: you hold the money, and your client deals. The table window's status line and settings are shorter, with the rest on hover.
- Dashboard: the setup card is one line of marks, with each step's fix in its mark's tooltip. Without the app, the challenges panel is one line (what the app adds is behind an (i), and how to get or update it is on the button), so the raids and the strip move up. The raid cards, hot zone, daily challenge, rank band and footer keep their hints in tooltips. The app's start-up hint now covers the Mac (Wanted, in Applications).
- Progress: no subtitles under the tabs. Challenges keeps its rules behind an (i) on the week card, with what the points are for, the week's end and the streak hint on hover. The empty state no longer says challenges give a rank (they haven't since 1.10.0). Leaderboards say what they rank by on each button. Calendar, Rank and Gear move their notes into tooltips (the cap tile, battleground weekends, capped ranks, where the rank vendors are). Duels shows short states (Fight report waiting, Needs the Wanted app, Partial), with the full reason on hover.
- Bounties: the Board, Your bounties and Your hunts lose their subtitles and how-to lines. How bounties work sits behind an (i) by Post a bounty, the form says "Not seen yet" or "Going rate: 50s" with the rest on hover, each tab says what lands in it, and a claim's state is explained when you hover its row. The form is shorter, so the list gets a row more.
- Enemies, Hotspots, Guild KoS, Activity and the Nearby window: no subtitles or note lines. Column headers, filters and tabs explain themselves on hover; Hotspots reads "3 busy now" and "Fight layer: unknown"; Guild KoS shows the guild and its mode in a word, with who may change the list on hover and an amber (i) when the game hides rank permissions. The Nearby window's PvP strip says "PvP ON", "Free-for-all PvP" or "Sanctuary", with the meaning on hover, and Local Defense in the menus loses "(press Enter)" to its tooltip.
- You: no subtitles under the tabs. Website & app, Calling card and Tools keep each card's explanation behind an (i) by its label. Long labels are short (Login reminder), with the rest on hover. The calling card and its editor say Sample card or Needs the Wanted app to save, with the steps on hover. The app reminder tells Mac users where to find the app.
- Settings: each section's explanation sits behind an (i) by its header, or on the row it explains (Still nearby for, Then shaded for, Announce streaks to, the nameplates and sound picks). The BattleTag note before joining the Wanted community stays on screen.
- Frames and dialogs: the death card says "Probably <name>", with why on hover. The target file and the bug report window are shorter, the fight layer warning just says /wanted hop, and the old beta welcome is gone (the tour covers it). The emote tip's missing word is fixed.
- Poker's menu entry sits at the foot of the menu, directly above Safety.
- Duels: the gear view takes the game's own look, with a dressing-room model in their items and item levels as the game loads them.

## [1.27.4] - 2026-10-18

- When the player who killed you has designed a calling card on the website, your death card shows it: their background, border, plate, emblem and name, with three of their stats.
- A Sort button at the top of the Nearby window steps through Threat (the usual order), Nearest and Last seen, and remembers your choice. On the Nearby tab the header shows just the count, so it fits beside the button.
- The version in the menu shows one "v", without the daily data build's suffix.
- On a raid card, the warning that you can't invite gets its own line above the buttons, and the card grows to fit it.

## [1.27.3] - 2026-10-17

- Window themes, one for each poker felt: Stormwind, Orgrimmar, Elwynn Forest, Durotar, Stranglethorn Vale, Winterspring, Tanaris, Undercity, Ironforge and Darnassus. The felt fills the window behind see-through panels, and each theme brings its own colours. Your side's capital is the default; pick another in Settings, on the new Theme tab (the felt changes at once, its colours after a reload).
- A new look in the style of EllesmereUI: the selected menu entry carries an accent bar and a fading glow, tabs are words with an accent underline, buttons have a fine white edge that brightens under the mouse, and sliders and scroll bars are thin bars with a square thumb. The brand is set in the Rye western face.
- The window is larger, the size of EllesmereUI's, so the Settings tabs and the capture fronts card fit inside it.
- The poker table's felt follows the window theme: choose it in Settings, Theme (the table's Felt button opens it).
- Kill proof sits beside the display options, and class icons moved to the Theme tab.

## [1.27.2] - 2026-10-17

- Kills, deaths and assists reach the website within a minute with the Wanted app running: each new record is also written to the game's log file, where the app reads it, as it already did for capture point presence. Before, they waited for a /reload or logout.
- Kill and death records note who was around when they happened: how many enemy players were in view, how many of them were close or in the fight, and how many of your own side. The website uses it to learn how much numbers decide fights, without counting from the kills themselves.

## [1.27.1] - 2026-10-17

- On a capture point, "stealthed", "mounted" and the other reasons your presence doesn't count clear the moment they stop (the game's stealth, mount, form, away and death events), and within 3 seconds at worst, instead of up to 30.
- The site's daily snapshot, a small data addon beside Wanted (WantedDeadOrDead_Data): without the Wanted app you now see today's challenges and hot zones, the calendar, badges, medals and calling-card looks, other players' PvP ranks, the siege and the fronts, and players on other realm names to link with. With the app nothing changes: its fresher data wins, unless it hasn't run for six hours. New folder: restart the client after updating.
- Capture point presence reaches the website live: each 30-second sample at a point is also written to the game's log file, where the Wanted app (0.2.56 or newer) reads it within a minute. Before, the site learned who stood on a point only after a /reload or logout, so its siege and "current layer" ran behind the game.
- The last round of a siege ends as the website ends it: a quarter hour after the last progress at any point of the front, not before the window closes and an hour after it at the latest. The HUD says how long overtime has left ("ends in 4:10 unless a point moves"); it used to say overtime for at least a quarter hour after the site had called the siege over.
- A capture fronts button on the world map itself, top right under the game's own buttons: click to hide or show the fronts (the checkbox in the map's filter menu was easy to miss, and some clients have no filter menu).
- Players without the Wanted app on another realm name get bridged too: a hello on the channel names a few of its sender's live links on other realm names, and every Wanted player who hears it greets them like the app's directory, so the realm link forms through their own realm's peers. Bounties, kills, sightings and poker tables cross without anyone needing the app.

## [1.27.0] - 2026-10-17

- The poker tour says how to bring in a friend who can't see your table: Invite a player, on a table for people.
- The tour's amber borders belong to what they outline: one hides with its part of the window, and none draws over another window (they stayed where the poker host form had been after hosting).
- The poker tour's hosting page borders the host form's steps and Host table, whatever step the form is on.
- The tour's Settings page opens the Sharing and display tab, where the Battle.net group's invite is, before bordering it; the tour never borders something that isn't on screen.
- Invite a player to your poker table by name (the box on your table card, or `/wanted poker invite <name>`): your table's ad goes to them by whisper at every repeat, wherever they are, and their addon lists it and tells them in chat. A friend on another realm name, or without the Wanted app, never saw your table in Open tables before.
- The poker tour, the first time the Poker page opens and as `/wanted poker tour` (or `/wanted tour poker`): the Wanted table, hosting one (it waits for you to host a practice table), the table window with its action bar and log bordered, joining a table, gold and settlement.
- First steps, a tour of Wanted for a fresh install in place of the welcome note, and `/wanted tour` any time: eleven pages beside the window, each opening the real page behind it with the part it talks about bordered in amber (the setup card, the lights, Post bounty, your page's address, the group invite); Back, Next, Skip; it remembers the page it was closed on, closes itself in a fight and comes back after. New file: restart the client after updating.
- Safety, at the foot of the menu and as `/wanted safety`: Wanted takes online bullying seriously and no one should feel unsafe because of the addon; misuse, griefing or bullying gets you banned; what to do, and the website's Safety page to copy (wanteddeadordead.com/safety: what the addon shares and never does, and where to find help).
- The "Both sides, one layer" card says plainly what crosses the group (how many Wanted players are in a zone, by layer; never where anyone is), that layers are picked automatically with no choosing one, and that misuse, griefing or bullying gets you banned.
- The Website & app page scrolls: with the setup steps on top, the app card ran past the window.
- An app that quit says so (Wanted app 0.2.55 or newer), so after the next /reload the app light, the login reminder and the setup step say "not running" at once instead of three hours later.
- The setup line on the Dashboard uses short names (App running, In the group, Enemy plates), so none is cut off, and the siege toggle is no longer listed: it is a feature switch, not setup.

## [1.26.0] - 2026-10-17

- The group is described as what it is now, a data link and not a chat, on the Siege page, in Settings, in the setup checklist and in What's new; a hop with nobody to invite you no longer points at it (invites come from your own side).
- The Battle.net group is a data link between the two sides, not a chat: every two minutes your addon passes where your side's Wanted players are, by zone and layer, to the other side's addons through the group's members as hidden game data, and takes theirs (a bridge of your side passes them on to your channel), so both factions reckon the same fight layer and Hop takes everyone to the same place. Bounty warnings crossed the same way already.

## [1.25.2] - 2026-10-17

- The Battle.net group is described as it is: the place both sides share, where you say which layer the fight is on and the other side can come to it; nothing shows the layer there by itself yet.

## [1.25.1] - 2026-10-17

- The "Your version is outdated" notice was said again every time a player on a newer patch of the required version was heard; now once, and at each login while the client is behind.

## [1.25.0] - 2026-10-16

- Your setup, step by step: a line of five marks at the top of the Dashboard (addon up to date, the Wanted app running, in the Wanted Battle.net group, enemy nameplates on, the siege features), green or red, with what to do under each red one; the Website & app page has every step with its address to copy or a button to turn it on, and `/wanted setup` prints them.
- The Wanted Battle.net group's new invite (blizzard.com/invite/A33mYmik4b) in Settings, and why to join on the Siege page: Horde and Alliance can't talk in game, and the group is where both sides see which layer the fight is on. A hop with nobody to invite you says so too.

## [1.24.1] - 2026-10-16

- The What's new window for 1.24.0: siege nights wait behind Settings > Capture fronts (or `/wanted siege on`), and how to take a look before the first public night.

## [1.24.0] - 2026-10-16

- Siege nights ship switched off: capture fronts, the HUD and map pieces, rally leaders and layer hops wait for
  `/wanted siege on` (or Settings > Capture fronts) and a /reload, until their first public night makes them the
  default. Everything else below is live.

- The capture front's points on the map are the painted pieces from the site's war table: a wax seal on each Nexus, a
  tower or a crystal on each lane point in its holder's colour (a lost tower shows as the other side's), greyed when a
  Nexus falls. New files: restart the client after updating.
- Layers. WoW Forever runs each zone as several copies (layers), and only a group whose leader is on another layer
  can take you there. Wanted reads your layer from the creatures around you and stamps it on your capture-point
  presence, kills, deaths and sightings, so wanteddeadordead.com tells one layer's fight from another's. Each zone
  has one target layer, nobody's to pick: during a siege night, from an hour before the window, the layer the site
  picked for the siege (announced "The siege of Hillsbrad Foothills is on layer 3" when picked or switched, under
  Siege call); otherwise the zone's fight layer, as the site last said it or as your addon reckons it from the deaths
  and the Wanted players of your side heard on the channel in the last ten minutes, from five of them ("Big fight on
  layer 3" once in ten minutes when one appears in your zone, under the capture alerts). One line says where you
  stand, with a Hop button: the rally line in Nearby ("The fight is on layer 3, you're on 5"; a rally leader is told
  to "lead from layer 3"), the Hotspots page (each zone's layer on its row, and your own zone's line), the Siege
  page's Tonight card and the capture HUD during the siege. `/wanted shard` says yours, the target and the rally
  leader's.
- Layer hop: `/wanted hop` or the Hop button goes to the target layer only. It asks the Wanted player of your side
  heard latest on that layer in your zone for a group invite by addon whisper: their addon invites you (never while
  dead, in a fight, in an instance, in a full group, or in a raid they can't invite to; a refusal moves the ask to the
  next one; nobody there: "No one on layer 3 can invite you yet"), yours accepts the invite from that host alone,
  holds the group so the move sticks (twenty seconds, or until the game's own "refresh world" countdown runs out),
  then leaves it, unless you click Stay or `/wanted hop stay`, or the host leads the rally. The game's shard-transfer
  events say whether you moved (confirmed, or called off: it says so and leaves); without them, the creatures around
  you decide at fifteen seconds. One hop every ten minutes; not in a fight, while dead, in an instance or in a group
  (leave your group first). Hosting is on while you lead a group or the rally; Settings > Capture fronts > "Host
  layer hops" turns it on otherwise (off by default), and "Auto-accept my hops" (on) takes the invite by itself.

## [1.23.6] - 2026-10-16

- No more "Interface action failed because of an AddOn" in a fight: the Nearby window no longer asks the client how
  close an enemy is while you are in combat (the client refuses that call there); the last answer before the fight
  stands for telling stealth from walking away.

## [1.23.5] - 2026-10-16

- Sync across realm names no longer starves. Each minute one realm link per realm name gets the full list of what
  we hold (the others a one-part keepalive each minute), an origin's records are asked of one link at a time
  instead of every link answering the same request with the same records, and fills take at most 32 of the 40
  whisper parts a minute so the conversation always gets through. A client with five links to one realm spent most
  of its budget on duplicate answers and held back 6,700 fills in a day.
- The channel says again what each client holds every five minutes or so, so a player who logged in after your hello
  keeps catching up instead of waiting for someone's next login.
- Open bounties come first: a hello or have names the origins with an open bounty, and those chains are asked for
  before the week's kills.
- Poker tables are heard at once. An open table's ad goes ahead of everything but your own records, is repeated for
  a player who just said hello (a moment later, at most every 15 seconds), and one that arrives over a realm link is
  shared once on this realm name's channel, so both realm names see the table.
- Ten minutes into a session with no Wanted app detected, one line says what the app brings (your bounties and kills
  from wanteddeadordead.com in full at every login) and where to get it, once a day; the Website & app page puts the
  app's card first without the app, where the red light at the top opens it.

## [1.23.4] - 2026-10-16

- Everything the Wanted app carries says so when there is no app: saving a calling card, uploading your poster, the
  calendar's season tile and the hotspots' HOT marks now say it, as the challenges and Home already did, with where
  to get it and what to do (start it, then /reload).
- Opening or refreshing the world map in a fight no longer fills the chat with "The client blocked
  Button:SetPassThroughButtons()": Wanted's map markers no longer add a layer of their own to the map's layer table,
  which tainted the game's own markers.

## [1.23.3] - 2026-10-15

- Suggest a feature: `/wanted idea` (or Suggest a feature above Report a bug at the foot of the menu) sends your idea
  to the developers through the Wanted app, the way a bug report goes.

## [1.23.2] - 2026-10-15

- The count of players on the sync channel is no longer asked for during a fight, where the client blocks it
  ("The client blocked ListChannelByName()"); the request waits until the fight is over.

## [1.23.1] - 2026-10-14

- **Poker.** The host can kick a player: right-click their box. They stand up as if they had left, with their stack
  owed to them at a gold table, and their client says why.
- **Poker.** A split pot at a silver table divides in whole silver, the odd silver to the first winner left of
  the button; it used to hand each winner copper.

## [1.23.0] - 2026-10-14

- **Poker.** Bets stay off the pot. The pot's chips stand under its amount instead of beside it, and each bet label
  takes the spot by its seat that lands on nothing else: not the cards, the pot, another box or another bet. Tables
  of seven or eight seats get a taller felt. The hand number moves to the felt's bottom-right corner, with a lock
  beside it once the deal checks out (a red cross if it fails). Sit out gives way when a long gold amount brings the
  action buttons over it.
- **Poker.** Names at the table and in the hand log are in class colours, the computer players' too.
- **Poker.** The rebuy, let-in and raise boxes open on the amount as it is typed ("4s"), not on the coin icons, which they
  couldn't read back.
- **Poker.** The clock's warning tick comes at ten seconds, not five, and the clock turns red then.
- **Poker.** At a showdown the log names the hands that showed and lost, after the winner's.
- **Poker.** Close table waits for the hand under way: everyone is told in the status line, the log and a toast, nobody
  new sits down, and the host's button offers Keep open until the hand is over. A table with no hand in play closes
  at once, as before.
- **Poker.** A silver game (blinds in whole silver) has no copper at all: the host rounds every bet and raise up to
  the silver, the computer players bet in silver, buy-ins and rebuys must be whole silver (the forms round them up),
  and your presets, slider and typed amounts round up too. A gold game does the same to the gold.
- **Poker.** Ten painted felts from around Azeroth (Stormwind, Orgrimmar, Elwynn Forest, Durotar, Stranglethorn Vale,
  Winterspring, Tanaris, Undercity, Ironforge, Darnassus) under Felt in the table settings, beside the classic green.
  Stranglethorn Vale is the felt unless you choose another. A painted felt sits under the same dark glass as the
  seat boxes; Background brightness in the settings sets how much shows through, kept per felt.
- **Poker.** The window is 80 wider, so eight seats' bets have room; the pot's chips sit right under its amount; the
  "Next hand in" clock no longer hides behind Rebuy; the table-talk buttons are small and bordered; the your-turn
  sound plays once when the window opens itself.

## [1.22.0] - 2026-10-14

- **Poker.** Texas hold'em at the Wanted table, as a second addon folder in the same download (Wanted: Dead Man's
  Hand Poker, enabled by default, needing Wanted). Open it from the Poker page in the Wanted window or `/wanted poker`.
  - Cash games and tournaments, for chips, for gold, or for practice against computer players on play money. A
    four-step form walks the host through the table and explains it before it opens.
  - Every deal is shuffled from a secret each player's client makes, so nobody, the host included, can choose the
    deck, and every client checks the host's account of the hand afterwards.
  - Gold tables are cash on the table: a buy-in goes to the host first, by trade or by mail, and the host owes each
    player their stack when they leave. The Settlement list keeps every line, Pay fills the mail in at a mailbox, a
    trade of the right amount marks a line paid, and a debt left two days counts against the host's reputation. The
    open debts and the live table are mirrored to character macros so a crash loses nothing.
  - Tournaments with a blind clock, late entry, optional antes, places by the order out and prizes by place; a
    practice tournament against the bots plays to the end on its own.
  - At the table: card and chip stacks by denomination, sounds you can pick, bet presets, hotkeys, pre-actions, a
    strength line under your cards, the winning hand named, table talk, and a seat kept across a reload.
  - Tables keep running in dungeons and raids; a boss fight pauses the clocks until the game lets messages through
    again. `/wanted poker probe` says whether tables work where you stand.
- Hotspots: a zone known only from kills and deaths (one you haven't been to yourself) now opens on the map when you
  click it, instead of saying "No map for this zone yet". The records carried the map id all along; Hotspots didn't
  read it.
- The world map marks enemies named in PvP deaths in the last 30 minutes where the fight was, not only enemies a
  Wanted user saw: a zone known from other players' fights alone opened on an empty map. The marker's tooltip says
  who they killed there, or who killed them.
- Addons built on Wanted (the poker addon) can message the players at their table in dungeons and raids, where the
  game's chat lockdown is on; Wanted's own whispers still wait it out.
- The minimap button's seal sits where the button library puts it again. The hand-tuned offset from 1.18.3 was centred
  on one screen and off on others.

## [1.21.1] - 2026-10-13

- The addon names no individual: the author fields, the licence and the What's new signature now carry the project's
  name.

## [1.21.0] - 2026-10-11

- Tell us when a duel tip looks wrong: "Something not right?" under each tip on a fight card asks what's off (a few
  words, or none) and sends the tip to the developers, with the duel's classes, specs and your level.
- Report a bug can now send the report itself: Send to the developers asks what happened and sends it with Wanted's
  recent log (other players' names left out). It's the only way to report now: copying the report for GitHub is gone,
  and the window says when a report waits for the Wanted app and where to get it. The log it sends starts with a few
  lines about your game, settings and the app, then this session's problems (blocked actions and the like) if they've
  scrolled out of the recent lines.
- Neither goes straight away: the Wanted app (0.2.46 or newer) passes reports on the next time it syncs, after a
  /reload or logout. Up to 20 wait for it, each for 30 days.
- A report's log leaves out the names of players Wanted never stored as well, by where the log puts a name ("from",
  "killed by" and the like).
- Reinstalling the addon, moving to a new PC or losing your saved data no longer loses your new bounties, kills and
  claims. Wanted used to number your records from 1 again, the same ids as your old records already on the network,
  so the network kept the old ones and dropped the new. A fresh start now numbers them from the time, and other
  players' addons move on to the new numbers instead of waiting for the ones in between. Players who keep their
  saved data are not affected. If you play one character on two PCs, each with its own saved data, the records made
  on the PC that kept the old numbers reach only the players online at the time, and the website through that PC's
  Wanted app. A player who reinstalled within the last day may show as a new witness ("new to the network") on a
  claim, for players who only heard of them through others: a warning, not a reason to trust anyone more.
- Wanted no longer mistakes another player's message for its own just after you log in or /reload. Every copy of
  Wanted numbered its messages from 1 each session, so another player's first messages could look like yours
  coming back. Before your first record of the session, that could switch your identity to theirs and lose your
  record chain. Messages are now numbered from a different point each session, and a message is only treated as
  your own when it comes under your name.
- The calendar shows events from wanteddeadordead.com, such as the Forever Open tournament, in pink: its name on its
  day, and in the tooltip its time in your time zone, where it is and its web address. They're on Coming up too.
  Events come with the Wanted app (0.2.47 or newer) and are kept until 2 days after they end, so they stay when the
  app isn't running.

## [1.20.0] - 2026-10-11

- Your duels are kept: a Duels tab under Progress shows your record, how you do against each class and spec ("vs
  Frost Mage 3-9", most faced first), how you do as each of your own talent builds (a build keeps its row as you add points
  when you level, and a respec starts a new one; each is named by its points, "Combat Rogue (0/13/0)"). Click a matchup
  to see its duels: when, the result, how long and the opponent's level; click a build for its duels and See talent tree (hover one for where, and both sides' level, race and build). Fight
  reports from the Wanted app reach the game at a /reload: the Duels tab says when your last duel's report is due and
  gives a Reload button. Click a duel for its fight card: both sides' health through the fight, the control you
  suffered, every spell each of you used, and up to five tips, each with what to try next time (experimental: tell us about a wrong tip with /wanted bug).
  Tips know the matchup, Rogues first: what their Power Word: Shield absorbed, how much their Shadow Word: Pain did,
  and what to do about it. Fight cards need the Wanted app 0.2.42 or newer, the timeline and matchup tips 0.2.45:
  the Duels tab says when it's missing, too old or not running. Timeline lists the whole fight in order:
  every cast, hit, tick, miss, absorb, control, interrupt and heal of both sides, with the health each blow left
  (your newest 20 duels); hover a line for its spell's tooltip. See talent tree opens the game's
  talent frame on either side's build, and See gear lists what each of you wore, slot by slot, with your average item
  levels; a clear gear gap is called out at the top. Your opponent's talents are read by inspect when
  nobody else's inspect is waiting, so the inspect window and other addons aren't disturbed. An opponent who runs
  Wanted shows by name; anyone else as their spec and class. The Wanted app (0.2.42 or later) uploads them with your
  other data; they are never shared with other players.
- The Gear tab lists only the rank vendors' PvP gear again: profession trainers' and cooks' patterns and recipes
  ("Requires Leatherworking (75)") were read as ranked items; the ones already listed are cleared.
- A duel never counts as a kill, a death or a sighting. Even a duel to the death leaves no kill or death record, no
  "Killed by" warning and no lost kill streak.

## [1.19.4] - 2026-10-10

- No more "No player named ... is currently playing" lines after a /reload or login: the game answers Wanted's hidden
  whispers late, and Wanted now remembers who it whispered across a reload and hides those answers from the start.
- No more "No player named ... is currently playing" lines after a duel or fight. During the game's chat lockdown
  (encounters, PvP matches, some duels) Wanted can't hide that notice, so it sends no hidden whispers then: records
  for players on other realm names wait, and the links are greeted again once the lockdown lifts.
- Button and tab labels no longer creep upward each time you click them.

## [1.19.3] - 2026-10-09

- A record passed on by another player in the name of someone whose signing key you know counts only once its
  signature checks out. A confirmation, withdrawal, raise, payment, hunt, claim or bounty forged in their name (unsigned,
  or signed with another key) no longer confirms a claim, takes a bounty down, adds to it, pays it or appears on the
  board. Their records heard from them directly, brought by the desktop app, or held before you learned their key still
  count, as does everything from players with no key (1.18 and earlier, or never heard on the channel). One not checked
  yet decides nothing until it is; the bounty tooltip says "Not checked yet" or "Unsigned" where it says "Signed".
- For players on old versions: once others have learned your key, records made by a client of yours that can't sign
  (1.18 or earlier, or 1.19 in its first minutes before its key is made) count for them only when heard from you
  directly or brought by the desktop app. Update every PC you play on. Records you made before updating that reach a
  player only after they learned your key (they reinstalled, or were away for part of your history) don't count for
  them unless the desktop app brings them.
- A second PC without the desktop app keeps its own signing key: the app's list of your keys no longer drops it at
  every catch-up, so what that PC signs is checked and counts for app users too.

## [1.19.2] - 2026-10-09

- A sighting shared by another Wanted user can no longer put a player on your Kill on Sight or under a guild bounty
  by naming their guild: only the guild the game shows on the player counts, for alerts, posse calls and the guild
  a kill or death records. Shared guild, class, race and zone names lose escape codes and control characters before
  they reach a tooltip or the "Tell your party" line, and one sender's sightings add at most 40 players you've never
  seen a minute.
- A bounty typed by name on the board goes to the player the game named so here. A shared sighting can't rename a
  player the game has named, and a name other users gave several players is refused: target them to be sure.
- A record another player passed on under an id the origin's own record later needs no longer blocks it: the
  origin's own record (heard from them, signed with their key, or from the desktop app) takes its place, and
  records passed on far past where an origin's chain is known to reach aren't taken.
- Target names and guilds from records are shown as plain text on the board, in tooltips and in /wanted bounties
  (an escape code in one once drew as a link, a picture or a colour), and a record whose origin isn't a player's name
  is refused.
- Bounties long finished (expired three months ago, not owed, not yours) are dropped from the saved data with their
  raises, passes, hunts, claims, confirmations and payments, and one sender's new records are taken up to 3000 an
  hour, so the saved data can't be made to grow without bound.
- Raid ads planned further than a week ahead, long past or with an absurd time are dropped (they once filled the raid
  list for good, or caused a Lua error); a leader's ads take three places at most; when the list is full the raid
  furthest off makes room; and one player's passed-on copies of raids from other realms list three raids at most. A
  passed-on copy can still name anyone as a raid's leader: nothing in it says who passed it on. Still open.
- A record held as altered (a sighting with text where a number goes, say) no longer reaches the target's history:
  the target file once threw a Lua error opening it for 30 days.

## [1.19.1] - 2026-10-09

- No more Lua errors from Blizzard's achievement code (GetCategoryNumAchievements) after opening the Legacy Challenges
  window: once it had been opened, each player Wanted's PvP rank scout looked up made its hidden comparison panel throw
  an error.

## [1.19.0] - 2026-10-09

- Signed records: your bounties, raises, withdrawals, hunts, passes, claims, confirmations, payments, marks, links and
  bounty notices carry a signature made with your character's own key, so nobody can forge them in your name when they
  pass them on. One made in a fight is signed once the fight is over. New files: quit and restart the game after
  updating, a /reload isn't enough.
- Wanted checks other players' signatures, a little at a time and never in a fight: a bounty's details say Signed when
  its poster's or hunter's signature checks out. A record whose signature doesn't match its player's key is left out,
  and the bounty's details say how many were (Bad signature). Nothing else changes yet in how records count.
- Keys: with the desktop app installed your account's key comes from the app; without it, Wanted makes one from a few
  minutes of play. /wanted key shows yours, and /wanted key reset makes a new one if your saved data was copied.
- Settings, Display: Check signatures in the background (on). Off, only what a page shows or reads is checked.
- /wanted bug reports your key, the signing self-test and how many signatures were checked.

## [1.18.4] - 2026-10-08

- Guild Kill on Sight: the list a guildmate sends when you log in only changes the settings or approves names when
  an officer sent it, and changes dated in the future are refused.
- Guild Kill on Sight: in review mode only officers can take an approved name off the list, and editing an entry
  keeps who added it.
- Guild Kill on Sight: a long list (past about 70 names) reaches guildmates logging in again; they're sent only what
  changed since they last heard from an officer, and a member answering first no longer keeps an officer's settings
  and decisions from reaching them.
- Guild Kill on Sight: the rank choice for rank mode lists your guild's ranks even when the page opened before the
  game had loaded them.
- A sighting shared with a broken position or zone no longer causes Lua errors on the map, in Hotspots or in alerts:
  what doesn't make sense is left out.
- Posse calls from other players never pop up in a fight (a chat line instead), ask at most once every two minutes per
  caller, and keep their reason short; a call with no position on the map is a chat line.
- Live battle reports only switch off combat logging they switched on: once a raid logger (or /combatlog) switches
  it, it's left as it is in dungeons and raids.
- A duel partner or a mind-controlled player of your own faction is no longer listed, counted or alerted on as an
  enemy.
- The targeted sound plays once when several enemies target you at the same moment, not once for each.
- Enemy detection's once-a-second check rests in dungeons, raids and battlegrounds, where it could hit the game's
  hidden values.
- A death the game's death recap hasn't caught up with is no longer blamed on whoever had you targeted, and a recap
  from before a /reload no longer counts as the next death's.
- Fewer false stealth alarms: only a rogue, druid or mage seen fighting in the last half minute counts as stealthed
  when they vanish beside you, and a night elf is no longer guessed to have used Shadowmeld.
- Escape closes any Wanted dialog without answering it (only its own button says no), and closing the main window
  takes its dialog with it instead of leaving a dark layer behind. Hiding the interface (Alt+Z) leaves it up.
- A Wanted dialog that comes up while another is open waits its turn instead of replacing it, so no question is lost
  unanswered; it waits for a fight to end, and goes if the window it was for is closed.
- A raid's popup is no longer folded into the "more unlocks" summary when many popups come at once: it waits its turn.
- The What's new window is never taller than your screen: a long note scrolls inside it.
- The honor scout no longer closes an achievement comparison you (or another addon) opened while it waited for an
  answer.
- Skull-level enemies show as level ?? everywhere instead of "level -1", and are no longer saved with that level.
- Bug reports leave other players' names (the ones Wanted knows, and any Name-Realm), character ids and realm names out
  of the log lines they include; zones, races and spells stay.
- Less work in busy fights: the main window is no longer redrawn while it's closed.
- Long play sessions no longer slowly fill memory with every player seen: short-lived notes about them are let go.
- A shared record has to be the one its id names: a player can no longer pass off a record as someone else's, or
  send a broken one that stopped your sync with an error.
- Another player can no longer send a record that poses as one of your own sightings.
- Numbers in shared records are checked: a record with a negative, endless or made-up amount, or text where a time
  or place goes, is never counted, and amounts past what the game's money can hold (214,748g) can't be posted. A
  bounty for more than that from an older version still shows, at 214,748g.
- One player can no longer pause everyone's sharing by claiming a made-up newer version: an update is only
  required once three players report it, and only for a version a couple of releases ahead. A lock from such a claim
  lifts when you load this version.
- Only the poster can raise a bounty, and only the poster's own record of paying settles it: another player's raise
  or payment record no longer changes someone else's bounty.
- When a poster both confirms and disputes a claim, their latest decision stands on every client.
- A claim is owed the bounty as it stood at the kill: a raise made after the kill doesn't add to what the hunter is
  owed (Pay fills in that amount).
- A bounty is only ever owed once: once the poster confirms or pays a claim, no other claim on that bounty is owed.
  A claim nobody witnessed no longer beats a witnessed one with a later kill, and a kill from before the bounty was
  posted (or after it ended) wins nothing.
- Withdrawing a bounty no longer hides a claim on a kill made before the withdrawal: it still shows, with Confirm,
  Dispute and Pay.
- A death record only counts as the victim's own word when the game knows the victim by its maker's name (or the
  Wanted app vouched for the link), so nobody can pose as the victim to back up a claim.
- A guild bounty claim is only witnessed by someone who saw the victim in that guild, and a bounty no longer tells
  your client which guild its target is in, so a made-up bounty can't turn a kill into a guild bounty claim.
- Payments are checked: a mail only counts as a bounty payment when it goes from the bounty's poster to the hunter
  with at least what the claim is owed, never cash on delivery, and only for your own claim. A failed send no longer
  counts the next mail you send, and a send still counts when you close the mailbox while it's going out. A payment
  sent through another mail addon (TSM) is no longer recorded on the poster's side from the drop in their gold; the
  hunter's side records it when they receive it. A hunter's own record of being paid never decides which claim a
  bounty goes to.
- A request for records is answered for a few chains at a time, and only for chains you hold, so one player can't
  make everyone resend everything they have.
- Half-received sync messages are let go after 30 seconds, and one player can only have a few open at once.
- In a fight, one player flooding the sync channel can no longer push out everyone else's news waiting for the fight
  to end.
- Bounty notices sent to the other faction no longer reveal who posted the bounty. Notices received are capped per
  sender and per player each hour, so nobody can flood your price on your head, and the same bounty carried by old
  and new versions counts once, while two posted in the same second stay two. A notice for more than the game's
  money can hold is kept at 214,748g.
- One player can no longer push someone's record chain far ahead of their real records, which then looked forged to
  everyone: a skip over pruned records goes no further than the player's own sync says the chain reaches, or, before
  they've said, than two other players' do, and then only a little way at a time. A long stretch of pruned records the
  player's own sync accounts for is crossed at once.
- A whispered sync channel move can't walk players onto a made-up channel any more: it needs two players saying the
  same one, and whispers can take a player at most four channel moves past the last one the Wanted app gave (three
  players must agree past the first); that limit rises by one a day at most while three players agree on where the
  player is, so someone who missed a few moves catches up. The channel the Wanted app gives wins when
  its catch-up is newer than the whispered move.

## [1.18.3] - 2026-10-08

- The minimap button and the addon list show the wax seal, as on the website and CurseForge, centred in the minimap ring.
- Raid invites go through one queue: four while you're alone, then the group becomes a raid and the rest follow;
  invites out count against the room, anyone not in after a minute is invited once more, and "joined" or "didn't
  join" says how it went. Nobody already in your group is invited again, and members stop asking once they're in.
- Whispering "inv" before a planned raid starts signs you up and tells you when it starts; you're invited at the
  start. "inv pls" and "invite" work too, and a full raid whispers back that it's full.
- Your raid's card warns when you can't invite (in a group without lead or assist); invites wait until you can.
- Later raids can be set up to six days ahead, and Announce gives the day ("Thu at 23:00 server time").
- Raid names and places are held to 40 letters as you type, instead of being cut short after.
- A new start time brings the "starts soon" reminder and the join popup back at the new time.
- A raid can only be listed, changed or closed by its own leader: nobody else can post as them, close their raid or
  take it over, and a copy shared across realms or sent before an edit can't undo the edit.
- Guild only raids now show for your guildmates (they were dropped on the way in).
- A declined invite leaves the line at once; a player who couldn't be invited is let go after a few minutes; anyone
  who whispers "inv" while you can't invite is told why; players who signed up by whisper survive a /reload.
- Raid days ahead land on the hour you typed even across a clock change, and the day picker names days by the clock
  you're typing in.
- Your calling card's name fits its plate: full size while it fits between the ornaments, a little smaller past that,
  and a long name on two lines, so it no longer runs onto the plate's ends or gets cut off.

## [1.18.2] - 2026-10-08

- New things show as a blue count on the menu until you open the page that shows them: raids on Raids, other players'
  bounties on Bounties (the Board), zones that have become busy on Enemies (Hotspots), new achievements and medals on
  Progress (Challenges), and new calling-card pieces on You. Counts of things to do keep their colour.

## [1.18.1] - 2026-10-08

- Guild raids: tick Guild raid when you form one and it shows with your guild's name, like "The Duskwood Takeover
  with <Your Guild>", on the Raids page, Home, the popups and the Announce line.
- The raid form's Where box suggests zones as you type; click one or press Tab for the first.
- Interested and Going on planned raids: the leader sees how many of each, and who.
- When a raid you marked starts, a popup asks "has started the raid, join now?"; Join and the leader invites you. Never
  in a fight.
- Whisper sign-ups: the leader can whisper everyone going or interested, with a message they can change first.
- Edit your raid's name, place, time, size or level; everyone signed up gets a toast saying what changed, or that it
  was cancelled if you close it before it starts.
- Raids are saved: your raid, its sign-ups and the raids you marked come back after a reload or logout, and a planned
  raid stays on everyone's list while its leader is offline.
- Your raid, and the raids you're going to or interested in, show on the calendar.
- Guild only raids: only your guildmates with Wanted see them, Announce posts in guild chat, and only guildmates are
  invited. Open to everyone, on your raid's card, shows it to every Wanted player of your faction once the guild has
  filled what it will.
- Announce lets you pick where it goes: guild chat or any chat channel you're in. A guild only raid starts on guild
  chat, a public one on Looking for Group or General.
- Invite sign-ups on your raid's card sends a group invite to everyone going or interested, making the group a raid as
  they join.
- Form raid now: from 15 minutes before a planned raid (a toast tells you), start it early, with Send invites ticked to
  invite everyone signed up.
- Raid times: type the start in your own time or server time. Everyone sees it in their own time, with the server's
  beside it ("Thu 20:00 EDT (server 23:00)"), and Announce and whispers give it in server time, which every reader shares.
- See who's going: hover a raid on the Raids page for everyone going and interested (your Wanted asks its leader's),
  or hover your own raid's sign-ups.
- The Raids page explains how it works in seven numbered steps.
- Hotspots: enemies named in a PvP death count in that zone (unless seen somewhere since), so a zone with deaths no
  longer shows 0 enemies now and 0 in the hour.
- The header's App and WantedNet lights no longer overlap on development builds.

## [1.18.0] - 2026-10-07

- World PvP raids: a Raids page to form a raid, now or at a time, and join the ones other Wanted players of your
  faction are forming (across realm names). Join and the leader's Wanted invites you, making the group a raid before the
  sixth; sign up for a planned raid and you're reminded and invited when it starts. Announce posts it in Looking for
  Group or General for players without Wanted, and anyone who whispers the leader "inv" is invited.
- Announce shows the line and the channel it goes to first, in a box you can edit; Post sends it.
- A shorter menu: Home, Bounties (Board, Your bounties, Your hunts), Enemies (Hotspots, Enemies, Guild Kill on Sight,
  Activity), Raids, Progress (Challenges, Leaderboards, Calendar, Rank, Gear) and You (Calling card, Wanted poster,
  Website & app, Settings, Tools). Every /wanted command still opens its page. A menu entry's count adds up its tabs.
- You opens on your calling card as others see it, with how many pieces you've unlocked; your wanted poster is the
  next tab, a small one with your character and the price on your head.
- Home shows world PvP raids (yours, the one you joined, the ones forming: click to join) where this week's challenges
  were; those are on Progress.
- What's new: anyone who skipped 1.17.1 still gets its launch note, once.

## [1.17.1] - 2026-10-07

- What's new: after each update, a window with a note from me and a few lines on what changed, once per version, out
  of combat once the loading screen has gone. A first install gets a short welcome, then the app prompt. /wanted new
  shows it again.

## [1.16.0] - 2026-10-07

- Unlock toasts: when you earn an achievement or a weekly medal, reach a new badge tier or materials rank, or unlock
  new calling-card pieces, a toast shows the art and what it unlocked. Up to three at a time, never in a fight (they
  wait until it's over, and until the loading screen has gone), and a click opens your calling card. They show at your
  next login or /reload after the app syncs.

## [1.15.0] - 2026-10-07

- Your calling card in game: Your calling card in the menu (or /wanted card) shows your card, with your name and
  three stats, and lets you change it with the pieces you've unlocked (locked ones are marked; click a stat to change
  it). Save, and the Wanted app sends it to wanteddeadordead.com after your next /reload or logout. Try anything shows
  any combination of the 348 pieces. Needs the app 0.2.37 or later.
- Your emblem is now your calling card's: painted crest art for every badge challenge, zone and class. It shows on
  the death card of any Wanted player you kill. Until you pick one, it's the best emblem you've unlocked.
- New emblems for every achievement (Founding Hunter included), every weekly medal in bronze, silver and gold, and
  every playstyle badge. They show only when you pick them.
- The name sits in the middle of every plate, and on the light plates it's dark and easy to read.
- If one part of Wanted hits an error while loading, the rest still loads (an error had hidden the minimap button).

## [1.14.0] - 2026-10-06

- Cosmetics, picked on wanteddeadordead.com (member area, Characters) from what your badges and weekly medals unlock:
  - your emblem goes before what you say in other Wanted players' chat (Settings: Emblems in chat, on by default)
    and leads your badges in their tooltips
  - when you kill a Wanted player, their death card shows your calling card: your emblem, your frame's colour and
    your title
  - your wanted poster in game shows your frame (gold, silver, bronze, or Founding with its wax seal) and title
  Needs the app 0.2.36 or later.

## [1.13.0] - 2026-10-06

- Playstyle badges with art (Bully, Underdog, Lone Wolf, Duo, Gang, Serial, Camper, Field Medic) show with a player's
  other badges in tooltips, on the death card and on the Challenges card. They describe the season's play, so they
  come and go and are never announced. Needs the app 0.2.35 or later.

## [1.12.0] - 2026-10-06

- Badges with art: your achievements and weekly medals show as icons on the Challenges card, in player tooltips
  (behind the PvP rank tooltip switch) and on the death card, and a banner with the art when you earn a new one.
- The Challenges card shows your place on this week's boards (Top Killer, Defender, Weekly Challenger, Bounty Hunter).
  Needs the app 0.2.34 or later.

## [1.11.2] - 2026-10-05

- Your record no longer says you "mostly" paid (or that your kills "mostly" check out) when nothing is unpaid or
  disputed: it says every claim was paid, and that the stars rise with each one.

## [1.11.1] - 2026-10-05

- Fixed: Your bounty money left out payments that older versions recorded with only the hunter's first name.

## [1.11.0] - 2026-10-05

- Fixed: paying a bounty by Wanted's mail recorded only the hunter's first name, so the bounty still said you owed
  them. Payments made that way before now count too, on both sides.
- Your wanted poster is back at the foot of the menu.
- World PvP achievements from wanteddeadordead.com (with the app, 0.2.33 or later): yours on the Challenges week card,
  a player's in their tooltip (behind the PvP rank tooltip switch) and on the death card when there's room. They're
  earned once and kept for good, for fun: not a rank.

## [1.10.0] - 2026-10-05

- The menu is grouped as World PvP (the bounty pages, Hotspots, Enemies, Guild Kill on Sight, Leaderboards, Activity,
  Challenges), Battlegrounds and You. Arenas get a heading only if WoW Forever adds them.
- Rank & Gear, under Battlegrounds: your Blizzard PvP rank as the game tells it, the fourteen ranks with what each
  unlocks at the rank vendors, your points toward the next, this week's cap, Honor Points and your battleground
  Marks of Honor.
- Rank & Gear's Gear tab: the rank vendors' PvP gear for your class (Wanted remembers it when you open a rank vendor,
  every class's at once), what each piece costs in honor and Marks of Honor, the rank and level it needs, and what
  you're still missing. Click an item to chase it; chased items stay at the top.
- Wanted players share their Blizzard PvP rank: it rides along in the sync hello, once you have a rank in a running
  season, and other Wanted players keep it to show on you.
- Wanted has no ranks of its own any more: every rank it shows is Blizzard's PvP rank. Tooltips ("PvP rank"), the
  target label, nameplates, chat, Who, Nearby and the death card show the rank a player's Wanted addon reads from the
  game; Home's band shows yours, with the points to the next. Challenges stay, for fun: they make a weekly score
  (reset each Sunday) on a new "This week" card with your streak and points in all, and the challenge rank ladder,
  rank-up banner and the demo's made-up ranks are gone.
- Players' lifetime honorable kills, read from the game when you target or mouse over them (either side, Wanted or
  not; out of combat, a few seconds apart, never in the achievement window's way), and your own characters' rank,
  rank points, honor and kills, for wanteddeadordead.com's Blizzard PvP boards. Settings, "Read players' honorable
  kills" turns the reading off.
## [1.9.1] - 2026-10-05

- The WantedNet channel now always sits at the end of your chat channel list. It could take /1 and push General
  and Trade down a number.

## [1.9.0] - 2026-10-05

- Wanted reads no other player in any instance (dungeons and raids as well as battlegrounds): no enemy scanning,
  sightings, tooltip lines, nameplate ranks or "use my target" there. A party member mind-controlled by a dungeon boss
  is a hostile player whose identity the game keeps secret, which caused a Lua error.
- Paying a bounty is recorded however the mail goes out. A send another mail addon makes (TradeSkillMaster keeps its
  own copy of the game's send) counts when it takes the bounty from your gold soon after Pay, and a mail written by
  hand counts when it carries at least the bounty to the hunter. The hunter's side counts a hand-written mail from
  the poster too. Before, a payment sent this way still showed as owed.
- Killed by a hunter's or warlock's pet: the pet's owner now gets the death card, the death record and the loss
  against them, when the pet and its owner are in view. With the pet out of view, the one enemy who had you targeted
  is shown as "probably". Before, a pet's kill counted as no player's.
- A Calendar tab on Home (Home | Calendar along the top): Blizzard's PvP season and this week's rank cap as the game tells
  them, Wanted's season and its weekly resets, and the holidays in the game's calendar with the battleground
  weekends ("Call to Arms") marked, on a month grid with what's coming up beside it. Every holiday in the game's
  calendar shows (Hallow's End, the Stranglethorn Fishing Extravaganza and the rest), named on its first and last days
  like Blizzard's calendar, with what's running each day in a faint line and the game's times, dates and description
  when you hover a day. Battleground weekends start with launch: the beta's calendar lists ones that never happen.
  WoW Forever's own dates are on it too: the beta's last day (October 21) and launch day (November 4, 3 p.m. PST).
- The menu's "Your wanted poster" and "Report a bug" buttons are gone (the poster is on Your bounties, Report a bug
  in the title bar): the menu fits again.
- Tabs size themselves to their labels when one is too long (Settings' "Sharing and display"), the selected tab
  shows its whole outline, and borders stay at least one screen pixel wide at any UI scale, so none disappears.
- Wanted keeps Blizzard's PvP season as the game tells it (the season, its week, this week's highest rank and when it
  ends), for the Wanted app to pass to wanteddeadordead.com, so the site's seasons can follow the game's.

## [1.8.0] - 2026-10-04

- A death card when an enemy player kills you in the open world: who it was, your record against them, their rank,
  any bounty on them and whether they're an outlaw, with Kill on Sight, Post a bounty and Where they've been. When the
  game's death recap doesn't name the killer, the one enemy who had you targeted is shown as "probably". It goes when
  you're alive again or after two minutes, can be moved, and replaces the "Killed by" line. Settings, Alerts: "Show a
  card when a player kills you" (on).
- Put a whole guild on your own Kill on Sight: right-click an enemy, "Kill on Sight: all of <guild>". Every member
  alerts as Kill on Sight, and Enemies, Kill on Sight lists the members Wanted knows, including ones only other Wanted
  users have seen. The same menu takes the guild off again. (Your guild's shared list is separate, as before.)
- Bring your Kill on Sight over from Spy or True Spy: with either installed, the Enemies page shows "Import Kill on
  Sight" (or type /wanted importspy). Their lists come over with their reasons: Spy's for all your characters, True
  Spy's for every realm. Players Wanted hasn't seen yet go on Kill on Sight the first time it sees them, so that first
  sighting already alerts as Kill on Sight. True Spy names players by first name only on Forever: a first name comes
  over only when Wanted knows exactly one player by it, and the rest are counted, never guessed.
- Your bounties: once you've confirmed a claim, the death's page is still a click away ("Death page", beside Pay and
  after paying), so you can check it again.
- Confirming a bounty claim: the death page's address in the box was cut off after 48 letters, so the copied link
  didn't work; it's whole now. A claim on a guild bounty names the member who died ("Fresh Meat of <OLYMPUS>"), in
  the confirm and dispute boxes alike, instead of only the guild.
- Fewer "No player named ... is currently playing" lines in chat: the game can answer Wanted's hidden greetings to
  players on other realm names minutes late, after Wanted had stopped hiding the answer. It now hides them for 10
  minutes instead of 2.

## [1.7.2] - 2026-10-02

- Fixed a Lua error ("bad argument #1 to 'UnitIsPlayer'") when hovering some players: the game sometimes hides
  which unit a tooltip shows, and Wanted now skips its tooltip lines then instead of erroring.

## [1.7.1] - 2026-10-02

- The version book (which Wanted version each player runs, for wanteddeadordead.com) now notes players on released
  versions: their version carries the release tag's "v" (v1.7.0), which it used to turn away, so it only ever held
  development builds. Your own entry is under your full name.

## [1.7.0] - 2026-10-02

- Guild Kill on Sight: your guild's own Kill on Sight list, beside yours, on a new page under War. Right-click an
  enemy for Add to Guild Kill on Sight, or their whole guild; or add a guild by name on the page. Guild KoS targets
  alert and show like your own, marked Guild KoS. Officers switch it on and choose who may change the list: review
  (anyone adds, an officer approves or denies), rank (the chosen rank and above) or open (any member). Changes reach
  guildmates online at once over a hidden guild channel, and each one is checked against the sender's guild rank.
  With the Wanted app (0.2.30 or later) the list is also kept on wanteddeadordead.com, private to your guild, so
  members who were offline get every change at their next login.

## [1.6.1] - 2026-10-02

- Fixes "Division by zero" errors from LibSerialize for players who also run Deadly Boss Mods. DBM's newer copy of the
  library, which addons share, fails on WoW Forever whenever a message holds a 0, so Wanted's messages with one (the
  channel check at login among them) never went out. Wanted now uses its own copy, which no other addon replaces.

## [1.6.0] - 2026-10-02

- Wanted is for the PvP ruleset. On a Normal-ruleset character it now stays idle and says so: nothing is recorded,
  shown or shared there, and your PvP characters' data is left as it is. Which realms are which comes from
  wanteddeadordead.com through the Wanted app (0.2.29 or later); without the app, a realm with "PvE" in its name
  counts as Normal.
- Live sync across realm names for everyone, not only Battle.net friends: the Wanted app now brings the names of
  Wanted players on your side heard lately on other realm names (such as Classic Beta PvP and Classic Beta PvP 2),
  and Wanted greets a few of them by hidden whisper every five minutes until one answers. Once linked, bounties,
  claims, kills and payments cross between the two realms' channels as they happen, instead of waiting for the app's
  catch-up at your next login or /reload. /wanted bridge shows how many names came and how many realms are linked.
- No more "No player named ... is currently playing" lines when Wanted whispers someone who is offline: the game's
  notice can come half a minute late, and is now hidden for two minutes instead of thirty seconds.
- The challenge rank panel's footnote wraps inside the panel instead of running past its edge.

## [1.5.1] - 2026-10-02

- Home and Challenges: if you've already updated the Wanted app, they now say to type /reload to load your challenges
  (the game only reads what the app brings at login or /reload).
- The Nearby window's PvP line updates the moment your PvP flag changes, from the game's new PvP flag event.
- /wanted bug says why messages were dropped (for example the sighting budget in a busy zone), most first.
- The debug log notes a slow task at most once every ten minutes, with how often and how slow it was, instead of every
  time.

## [1.5.0] - 2026-10-01

- A new Home page, where the window now opens: your challenge rank and daily streak, today's challenge and hot zones
  (with how many enemies are there now), this week's three challenges, and a strip with your bounty money, enemies
  nearby, the busiest zone and the latest kill or sighting. Every card opens its page.
- A Challenges page: today's challenge and hot zones, this week's three, your recent completions, the rules, and the
  14-rank ladder with where you stand. Challenges and ranks come from wanteddeadordead.com through the Wanted app (0.2.27 or later);
  without the app both pages say what it adds, and everything else works as before.
- The menu is grouped: Bounties, War and You. The window remembers the page you were on.
- Today's hot zones are tagged HOT on the Hotspots page and in the map's enemy tooltips.
- A banner when the app brings news of a challenge you finished or a new challenge rank, once each.
- Other players' challenge ranks, from wanteddeadordead.com through the app: a line in their tooltip ("Wanted: Rank 7,
  Blood Guard" with the badge), over your target's frame, a small rank badge and number on nameplates, beside names in the Nearby window
  and the Who list, and, if you turn it on, [R7] in chat. Each has a switch under Settings, Ranks, where you can also
  place the nameplate rank (around the name or on the health bar, with offsets and size, badge and number each on or
  off) and the target frame label, and see the change at once. Works with ElvUI's and Plater's nameplates.

## [1.4.1] - 2026-10-01

- No more "No player named ... is currently playing" lines in chat. Wanted now hides the game's notice for every
  hidden message it sends, not only realm-link greetings, and stops messaging a player for ten minutes once the game
  says they are offline.

## [1.4.0] - 2026-10-01

- Update required: once players on 1.4.0 are around, older versions pause bounties, claims and sharing and say to
  update (the Nearby window, alerts, hotspots and the map keep working). Older versions moved to channels of their
  own after a takeover, which split the network into several channels; 1.4.0 ends that.
- One shared sync channel per side, with no password: WantedNetHorde or WantedNetAlliance. Wanted never picks a
  channel of its own any more. If someone takes the main channel over (a password, a ban, moderation), Wanted keeps
  syncing by whisper and with your guild, tries the main channel again every few minutes, and tells the Wanted app;
  wanteddeadordead.com then picks one new channel for everyone on that side, and points everyone back once the main
  channel is free.
- Players with the Wanted app pass the new channel on to the players they know by whisper, so players without the app
  follow too. A channel another player's addon made up is never followed.
- The channel Wanted moved to under 1.3.x is forgotten and left at the first login on 1.4.0.

## [1.3.4] - 2026-10-01

- No more party-invite sound when Wanted retries its sync channel: the game's password box that a refused join brings
  up is closed, and its sound is muted for a few seconds around Wanted's own joins and at login.
- After a channel takeover ends, everyone moves back to the main channel: every 15 minutes (out of fights and
  instances), Wanted quietly tries the main channel again, and once it's let in, it moves there and tells the
  players it knows. If the main channel is taken over again soon after, it waits longer before the next try.

## [1.3.3] - 2026-10-01

- Claims can no longer be made to look witnessed with forged records relayed by another player: a death counts as a
  witness only when it came straight from the player who recorded it, from the Wanted app's catch-up, or from you.
  The victim's own record of who killed them is the strongest witness. Altered records are kept but never used for
  claims, kills or the leaderboards; out-of-order records still show but never count as witnesses. /wanted bug counts
  both.
- The Wanted Battle.net community: join it with the invite link in Settings, Sharing and display (members can see
  each other's BattleTag). Other-faction Wanted players find each other there, and once you're Battle.net friends,
  your addons pass bounty notices to each other. Wanted also tries to reach members who aren't your friends; whether
  the game allows that is not known yet. `/wanted community` shows how many members it could and couldn't reach, or
  gives the invite link if you're not in it.
- Only players in WoW Forever carry notices: a friend on the other faction in another version of the game is no
  longer greeted.
- A friend on the other faction who logs back in is sent the notices they missed right away, instead of after the
  next hello. Nothing is sent to them while they're offline.
- Long bounty notice batches go across in parts and are put back together on arrival, so a whole backlog fits in one
  message. Clients before this version still get them ten at a time.
- When Wanted can't get into its sync channel (banned, moderated or a changed password), it now also shares with
  your guild through hidden guild messages, and hears guildmates who do the same. While the channel works, nothing
  goes to the guild.

## [1.3.2] - 2026-10-01

- Kills claim bounties you hadn't heard of yet: when a bounty reaches you after you killed its target (or a member of
  its guild), from other players, a resync or the Wanted app's catch-up, Wanted files your claim for your latest kill
  made while the bounty was open. A kill before it was posted, or after it expired or was withdrawn, doesn't count. No
  screenshot is taken for these, as the kill is already over.
- A claimed bounty is hard to miss: besides the chat line, a "BOUNTY COLLECTED" banner and the bounty alert sound say
  who you killed and for how much. It shows even with enemy alerts off; the sound follows your mute and sound settings.

## [1.3.1] - 2026-10-01

- Fewer "Interface action failed because of an AddOn" messages in fights with the Nearby window open, especially
  right after you kill your target: a row's health bar, class icon and mouse-over highlight no longer show or hide
  inside the row's click-to-target button in combat, which the game blocks. If it still happens, the problem
  line in /wanted bug now says what the Nearby window had just done and where in Wanted the blocked call came from.

## [1.3.0] - 2026-09-30

- Ready for battlegrounds: inside a battleground or arena, Wanted stays quiet. It doesn't list, count or alert on
  the enemy team, doesn't save sightings, and pauses sharing with other players (the game blocks addon messages
  there); sharing picks up again when you leave. Chat text the game hides from addons during a match is skipped
  instead of read, and a message the game refuses during a match waits and goes again later instead of being lost.
- Choose each alert's sound in Settings, Alerts: Wanted's own sound, none, one of the game's own sounds, or any sound
  added through a SharedMedia addon. Enemy, Kill on Sight and bounty, Stealth and Targeted each have their own.

## [1.2.25] - 2026-09-30

- Bounties asked for from Discord: post a bounty from wanteddeadordead.com's Discord bot, and the next time you log in
  (or /reload) on that character with the Wanted app running, Wanted asks you once whether to post it. Post it posts
  it the usual way; Discard drops it. Never in a fight or an instance, and not while an update is required. Needs the
  Wanted app 0.2.22.

## [1.2.24] - 2026-09-29

- The minimap button now uses LibDBIcon, like most addons, so minimap button collectors and UI packs
  (EllesmereUI's flyout, Button Collector and others) can gather, move and hide it. It keeps its place on the
  minimap. New files: quit and restart the game after updating, a /reload isn't enough.

## [1.2.23] - 2026-09-29

- Wanted now notices when someone changes its sync channel's password and moves everyone to a new channel.
  Before, it took its own turned-down password for the game's usual failed rejoin at login and kept trying the old
  channel forever, so on a realm where the channel was taken over, nobody could sync. Three wrong passwords within
  two minutes now count as a takeover.

## [1.2.22] - 2026-09-29

A security fix: update now.

- Security: a player name shared by another player can no longer add a line to the Nearby window's click-to-target
  macro. A modified copy of the addon could send a name with a line break and a /run command, which ran when you
  clicked that enemy's row. Names from other players now lose control characters and "|" before they're saved, and
  the macro cleans the name again, so a name saved by an older version can't do it either. Thanks to the reviewer who
  reported it.
- A crafted message whose parts don't fit its total is dropped instead of causing a Lua error.

## [1.2.21] - 2026-09-29

Kill streaks, and a lighter addon.

- Wanted notes your character's guild rank, and which of your guild's members hold an officer rank (officers only),
  for guild mode on wanteddeadordead.com's Discord bot: only a guild's officer can connect its Discord server, so an
  enemy can't make one that watches your members. The website uses it for that check alone and never shows it. It's
  a new file: quit and restart the game after updating, a /reload isn't enough.
- Wanted makes about a quarter of the garbage it did in a busy fight (measured: 16 MB a minute down to 4.5 MB with
  fifteen enemies around), so the game pauses less often to clean up: the Nearby window no longer describes every
  enemy from scratch several times a second, outlaws are worked out without a table per death, and walking the
  records no longer copies them.
- The addon's description now leads with the war: fronts, battles and victories on wanteddeadordead.com.
- Deaths in a dungeon's mine or cave (the Deadmines' mine, the Wailing Caverns) are recorded to about 3 yards instead
  of 35: there the game gives only the continent's map, so the position keeps an extra decimal.
- The app light no longer says "App not running" hours into a session while the app runs: the game reads the
  app's file only at login or /reload, and the addon now judges it against that moment.
- Saved data stays small: other players' kills, deaths and assists are kept 3 days (was 30 days), including the ones
  your own characters only saw; wanteddeadordead.com keeps them all. Your characters' own kills, deaths and assists
  stay, and so does everything bounties, claims and payments rest on. Players not seen for a month go too, unless you fought them, marked them or they have a bounty.
- Pruned records are no longer asked for again or taken back in when another player sends them, and the app's
  catch-up no longer brings in records only to have them pruned at the next login.
- Kill streak and multi-kill callouts: kills within 30 seconds of each other are a Double kill, Triple kill, Quad
  kill, then Rampage; kills without dying are a Killing spree at 3, Unstoppable at 5, Legendary at 8 and every 5
  from 10. Big text in the middle of the screen with a sound, both on by default (Settings, Kill streaks). A line
  to your party or guild is there to turn on; it's off by default and never goes to public chat.

## [1.2.20] - 2026-09-28

The wax seal.

- No more "You were made a moderator of the sync channel" in chat: the channel passes to whoever has been in it
  longest, so moderator and owner changes happen all the time. Kicks, bans, moderation and a changed password
  are still said.
- "Hunter" is now "bounty hunter" everywhere a player reads it, so it can't be mistaken for the class.
- The addon remembers which Wanted version each player's messages carried, so the website can count how many
  players run each version.
- The main window's title bar carries the wax seal, the website's new logo.
- After the poster picture is taken, its button becomes "Send it now (/reload)": the app can only send the picture
  once the game saves, which a /reload does.

## [1.2.19] - 2026-09-28

Only its own channel.

- Wanted's hidden sync messages could go to General instead of its own channel ("NOT_ALLOWED_IN_CHANNEL"): the
  game renumbers channels as they're left and joined, and Wanted kept the number it got when it joined. It now
  asks for its channel's number before every message, and never sends to a channel that isn't its own.
- /wanted who (development builds) tries a /who search and prints what the game returns: to chat (read back from
  the chat line), to the Who window (ui), or a second later from a timer (later).

## [1.2.18] - 2026-09-28

A channel nobody can keep.

- When someone takes over Wanted's sync channel (moderation on, a ban, a changed password), Wanted moves to a new
  channel with a random name and password and tells the players it knows. They follow once two of them say so,
  or at once through the Wanted app. Players who were away find the new channel at their next login.
- Upload your wanted poster: the poster's button photographs your character, and the Wanted app puts it on
  wanteddeadordead.com, on your poster, your page and your share picture. Take screenshot is gone: the site's
  poster is the one to share now.
- Opening the world map during a fight no longer shows "The client blocked Frame:SetPassThroughButtons()": the
  game's map code called a protected function on Wanted's enemy markers.
- Honorable kills without the killing blow are credited as assists again when the addon sees the death a few
  seconds after the game gives the credit, which it often does: it now waits up to ten seconds for the death.
- The name book keeps each player's guild and when it was seen, so wanteddeadordead.com credits combat-log
  kills to the right guild and follows a player who changes or leaves one.
- Players the desktop app saw only in the combat log, which gives first names, are looked up in the game at
  login and /reload, so their full name, class and sex reach wanteddeadordead.com.
- A real change of the sync channel's password is noticed after a login where the game didn't need one:
  the allowance for the game's own failed rejoin now lasts a few seconds instead of until the next notice.
- Asking the game for the channel's member count starts one chain of retries at a time, not one per trigger.

## [1.2.17] - 2026-09-28

No more error lines in General.

- No more "The number of messages that can be sent to this channel is limited" or "That operation is not
  permitted in this channel" in General: the game shows those for Wanted's own background messages, and Wanted
  now hides them and waits longer before trying again.
- While someone has moderation on in the sync channel, Wanted stops sending there (every message would be
  refused) and syncs by whisper until it's off.

## [1.2.16] - 2026-09-28

The count that answers.

- The channel's member count is asked for as /chatlist does, the only request the game answers from an addon,
  with the list's chat line hidden; asked again when the game's channel list isn't built yet, as right after a
  login or /reload, and once the list arrives.

## [1.2.15] - 2026-09-28

How many are on the net.

- The Tools page and /wanted sync say how many players are in the sync channel, from the game's channel list:
  every one of them runs Wanted. The app passes the count to wanteddeadordead.com.
- /wanted channels (development builds) shows how the game reports the channel's members.

- Logging in no longer says Wanted can't get into its sync channel: the game rejoins the channel without its
  password and asks for one, and that failed attempt was taken for a changed password.
- A player who answers a whispered greeting from this realm is heard, and a player on this realm is no longer
  remembered as a far one and greeted by whisper at every login.

## [1.2.14] - 2026-09-28

The right poster.

- Records now say whether a player is male or female, so wanteddeadordead.com can paint the right poster.

## [1.2.13] - 2026-09-28

A fix.

- Fixed an error ("bad argument #3 to '?'") when the game announced a sync channel change without naming who
  made it.

## [1.2.12] - 2026-09-28

Form a posse.

- Posses: "Form a posse" on an outlaw or a bountied player (their menu in the Nearby window) sends where they
  are to your faction's Wanted players. Everyone in that zone is asked to join; whoever joins whispers you and
  is invited to your group. The call carries the target's position every half minute while you can see them,
  for ten minutes.
- Kill and death records now carry the zone's map id, so wanteddeadordead.com names the zone the same whatever
  language your client runs in.

## [1.2.11] - 2026-09-28

Outlaws.

- Outlaws: a player who makes four kills within twenty minutes, each backed by someone else's record, is Wanted
  with no gold behind it, and stays so until a week passes without a kill. Ranks by the week's kills: Wanted,
  Notorious, Menace, Public Enemy, Dead or... Dead. The Nearby window shows the rank, an OUTLAW alert warns
  when one turns up, and Call for help names them. The same rule runs on wanteddeadordead.com.

## [1.2.10] - 2026-09-27

The sync channel looks after itself.

- Whoever has been in the sync channel longest becomes its owner, and an owner can kick, ban or lock it. Wanted
  now says in chat who did what, rejoins after a kick, and when it's locked out keeps syncing by whisper with
  the players it last heard there while it tries the channel again every five minutes.

## [1.2.9] - 2026-09-27

Saved data stays a month deep.

- Saved data stays a sensible size: kills, deaths and assists older than 30 days are dropped when Wanted loads
  (bounties and everything about them are kept, and so is any kill a claim rests on). wanteddeadordead.com keeps
  the full history. Catch-ups over the channel know where a pruned history starts, so nobody keeps asking for
  records that are gone.

## [1.2.8] - 2026-09-27

A quieter chat window.

- The sync channel no longer shows up in a chat window: joining it by hand (the /join tip) listed it there, and
  the game then showed its every join, leave and owner change in your chat. Wanted takes it back out and hides
  those notices.

## [1.2.7] - 2026-09-27

Log in already caught up.

- With the Wanted desktop app, you log in already caught up: the app fetches everything your side recorded while
  you were away from wanteddeadordead.com, and Wanted takes it in in the background after the loading screen
  (never during a fight). The other side's bounties on your side's players come with it. Needs app 0.2.3 or
  newer and one full game restart.

## [1.2.6] - 2026-09-27

Sync ready for a much bigger network, and no more repeated names in the Nearby window.

- Sync keeps working as the network grows: the hello a client sends when it logs in now lists only the players
  active in the last week (at most 150), not everyone it has ever heard from. Past about 1,000 players the old
  hello no longer fit the game's send limit, and new logins would have stopped syncing.
- Fixed the Nearby window listing an enemy several times when they turned up during a fight: each refresh in
  combat wrote them into another empty row.
- A copy of Wanted downloaded straight from GitHub no longer acts as a development build (debug log and test
  commands). Only builds marked "-dev" do.

## [1.2.5] - 2026-09-27

No more blocked actions in fights.

- Fixed "Interface action failed because of an AddOn" in fights with the Nearby window open: showing an
  enemy's health bar is blocked in combat on this client, so the bars now fade in and out instead.

## [1.2.4] - 2026-09-27

Full names on live battle reports, and a lot faster with a lot of saved data.

- Much faster with a lot of saved data: walking one kind of record (raises, claims, payments) no longer walks
  every record, and the open-bounty list and the minimap count are only worked out again when a bounty record
  arrives. With 2,300 records, the Board page's refresh went from about 4 ms to under 0.1 ms in testing.
- Released builds no longer write the addon's debug log to the game's Logs\General.log file.
- A name book: Wanted remembers the full names of the players it sees, on both sides, so the desktop app can
  put "First Last" on the deaths it reads from the combat log (which only has first names).

## [1.2.3] - 2026-09-27

Dungeons and speed.

- The Nearby window closes in dungeons and raids, where there's no world PvP, and opens again when you leave if
  it was open. Battlegrounds and arenas keep it.
- The main window refreshes several times faster with a lot of saved data. The menu's badges (actions waiting,
  hunts, busy hotspots) scanned every record on every refresh; now at most one is worked out again per refresh,
  and each at most every 5 seconds. Opening the window also refreshed it twice.
- The minimap button's count of actions waiting on you is only worked out again when a bounty record arrives,
  not on every death and sighting in a busy fight.
- Fixed a Lua error in dungeons ("attempt to compare a secret string value") from the Nearby window's health
  bars: the game keeps unit ids secret there.

## [1.2.2] - 2026-09-27

Harder to fake a bounty claim.

- Before you confirm a bounty claim, Wanted warns you when nobody else recorded the death, or when its only
  witnesses are new to the network or only ever back up that hunter. The confirm dialog also gives the address
  of the death's page on the website, with every record of it from both factions, including who the victim's
  own record says killed them.

## [1.2.1] - 2026-09-27

Reminders when the desktop app isn't set up, or isn't running.

- Without the Wanted desktop app set up on this computer, a popup at login or /reload offers it, with the address
  to copy. "Don't remind me" stops it; the Website & app page can turn it back on.
- When the app is set up but hasn't run for a few hours, the popup asks whether it's running, and the app light
  turns amber: "App not running". (Needs app 0.2.1, which says when it last ran.)

## [1.2.0] - 2026-09-27

Battle reports fill in during the fight, your nemesis on the Enemies page, and clearer signs of what's running.

- A note across the top of the window: Wanted is under heavy development through the WoW Forever beta, so
  expect frequent updates, and possible issues while we work through the game's changes.
- The top of the window shows two lights: the Wanted app (or "Get the app", which opens the Website & app page)
  and WantedNet, the in-game channel. It no longer counts other players.
- When a newer Wanted is out, the addon says your version is outdated and gives the CurseForge link, at each
  login until you update, not only the first time it notices.
- Live battle reports: Wanted keeps the game's combat log on in the open world, so the desktop app can post
  deaths to the website within about five minutes (the game writes the log that often) instead of after a
  /reload. On by default; the switch is on the Website & app page. Logging you turned on yourself
  is never turned off, and it's off in instances.
- Your nemesis, across the top of the Enemies page: who has killed you most, who you've killed most, and who
  you've fought most, from your own wins and losses. Click one for the enemy's menu.

## [1.1.3] - 2026-09-27

Who killed you now counts, and the addon tells you about the website and the app.

- When you die, your death record names who killed you (from the game's death recap), so their kill counts on
  the website even if they don't run Wanted. Kills by players in your group, which the addon already recorded,
  count for them on the website too. The game doesn't let addons see who killed anyone else.
- A Website & app page: what the site and the desktop app are for, whether the app is set up on this computer
  and up to date, and the addresses to copy (the site, the app download, and your own player page).
- When a new version of the Wanted desktop app is out, the addon says so in chat at login (the app tells it).
- A crowd of enemies coming into view no longer redraws the Nearby window once for each of them, and the
  minimap button no longer recounts your bounties every 10 seconds.
- Catch-ups for other players go out a batch at a time instead of all at once, which caused a brief hitch every
  minute or so with a player on another realm.
- Reading a zone's map for named areas on a zone change happens in a quiet moment.
- Enemy players who die near you are recorded even if the addon never had them on a nameplate or target: the
  game's death event and their race say which side they're on.

## [1.1.2] - 2026-09-26

No more lag in big fights, and both sides' deaths count.

- Fixed heavy lag in big fights (a raid on Undercity froze the game). The Nearby window redrew itself and the
  alerts looked up every enemy each time any enemy changed target, hundreds of times a second in a raid. The
  window now redraws at most four times a second, and alerts only look at the events that can raise one.
- In a fight the addon only records. Your kills, deaths and sightings are still noted, and sightings are still
  shared, but everything else (sending your records, catch-ups, taking in other players' records) waits until
  a few seconds after combat ends, then catches up a few milliseconds a frame.
- Looking up who has a bounty on them no longer reads through every saved record each time.
- Deaths on your own side are recorded too, yours included, when an enemy player was in view: dying to a mob
  isn't world PvP. Your record of a death confirms the enemy's kill, the same way theirs confirms yours, so
  both sides' kills can be confirmed.

## [1.1.1] - 2026-09-26

Sharing keeps up in big fights now, and links confirm in play.

- Your new records now go out together up to 8 seconds after they're made, instead of one message each. A busy
  fight used to hit the send limit and hold records back until the next resync.
- Links and assists are now shared as they happen, like kills. Before, they waited for a resync, and
  a link only confirms when another player receives it straight from you.
- A catch-up copy sent by the record's own author now counts as received straight from them.
- Sync messages wait in a queue and go out at the game's own pace (a burst, then one part every few seconds),
  so the game no longer refuses them in busy moments. Your new records go first and catch-ups go last. A part
  the game does refuse is sent again by itself, not the whole message from the start.
- Records that arrived ahead of a missing one now join their chain once it turns up. Before, the addon kept
  asking other players for records it already had, every minute. Saved chains stuck this way are fixed at login.
- More enemy sightings are shared in big fights (the limit was hit over and over during a raid on Undercity).
- Only a released version tells other players to update. A development build no longer tells anyone to update,
  pauses anyone's sharing, or ignores records from older versions.
- The Hotspots menu item shows how many zones have enemies right now, like the Enemies count.

## [1.1.0] - 2026-09-26

The Wanted desktop app is out: <https://wanteddeadordead.com/app>. It keeps every addon's saved data safe
between sessions and puts your records on the website's world PvP leaderboards. The addon works exactly the
same without it.

- With the app, every character links itself at login. `/wanted link <code>` is still there if one doesn't.
- Kill and death records now note each side's class, race, level and faction, and your kills note how many
  were in your group, for the website's breakdowns by class, race and level and its solo boards.
- Honorable kills you helped with but didn't land are recorded as assists. WoW Forever doesn't name the
  victim, so the addon matches the HK to the enemy death it just saw.
- `/wanted status` says whether the game or the desktop app loaded your saved data.
- Records passed on by another player no longer keep that player's flags (altered, broken chain); each client
  checks every record itself.

## [1.0.1] - 2026-09-25

- A realm link ends as soon as the other player logs off, instead of whispering to them for a while (and
  their "No player named ... is currently playing" is hidden). A quiet link now times out after 3 minutes.

## [1.0.0] - 2026-09-25

The first stable release, for WoW Forever (client 1.60.x). Everything from the betas, plus:

- The BETA label and beta welcome are gone. Report a bug stays in the title bar (or /wanted bug).

What Wanted: Dead or... Dead does, in short:

- A bounty board for enemy players and whole guilds: post, raise, hunt, claim by killing, witnessed by other
  players' clients, confirmed by the poster and paid by mail, with kill-proof screenshots.
- Reputation from the record: hunter levels and ratings, posters' payment records, leaderboards.
- Your wanted poster, with the price the other faction has put on your head.
- Enemy awareness: the Nearby window, Kill on Sight and Ignore lists, alerts, a stealth alarm, the TARGETED
  warning, hotspots, map markers, Call for help that says where you are, quiet mode, and emote buttons.
- Shared player to player with no server: on each realm's channel, across realms by hidden whispers, and
  bounty notices across factions through Battle.net friends.

## [0.1.0-beta.8] - 2026-09-25

- Shared sightings of wanted players. Seeing someone with an open bounty shares where and when (at most every
  5 minutes per target), and it syncs like everything else: to players who were offline and across realms. So
  every hunter's file on a target has everyone's sightings, from before they took the bounty too. Kill on
  Sight sightings stay private.
- A bounty carries what its poster knew about the target (class, race, level, guild, where and when last seen),
  so hunters who never saw them, on another realm or offline at the time, still know who and where to look.
- A realm link no longer loses the other side's first request when it arrives ahead of their hello.
## [0.1.0-beta.7] - 2026-09-25

- Sync across realms. WoW Forever's one world has several realm names (e.g. Classic Beta PvP and Classic Beta
  PvP 2), and a chat channel belongs to one, so players on different realm names never heard each other.
  Wanted now links them by hidden addon whispers, found through Battle.net friends, anyone who greets you, and
  links remembered from before. Bounties, hunts, kills, claims and payments cross; enemy sightings stay local.
  /wanted bridge lists the links.
- Players catching up now also get bounty notices and kill proofs, which the catch-up used to leave out.
## [0.1.0-beta.6] - 2026-09-25

- No more "Please enter a password for 'WantedNetHorde'" box at login: Wanted answers it for its own channel.
- Posting a bounty no longer counts as seeing the target, so "last seen" stays when they were really last seen.
## [0.1.0-beta.5] - 2026-09-25

- Emote buttons in the Nearby window: your favourites along the bottom (LOL, Flex, Doom, Rude, Train, Violin,
  Bye to start) and a ... button with all 46, grouped (taunts, after a kill, losing, mid-fight). They emote at
  your target and work mid-fight. Pick favourites, or turn them off, in Settings > Emotes.
- The Nearby window says "in sight" only for enemies on your screen (the ones you can click), and "nearby"
  for those out of view but seen within the last minute.
- Sort the bounty board: highest amount, newest, name, the zone they were last seen in, or who was seen most
  recently. Bounties waiting on you stay on top.
- The wanted poster's name and reward are lettered in a western wood-type font (Rye), and the reward reads
  like a poster ("5,000 GOLD"). Long names shrink to fit.

## [0.1.0-beta.4] - 2026-09-25

- The stealth alarm works again for the enemy you have targeted. The game no longer tells addons about Stealth
  or Vanish at all, so Wanted spots the moment instead: your target disappears and is dropped while within 28
  yards and alive. (Turning the camera keeps your target; walking out of view happens much further away.)
  Rogues show STEALTH, druids PROWL, mages INVISIBILITY, night elves SHADOWMELD; a Hearthstone or teleport
  finishing, or a loading screen, doesn't count.

## [0.1.0-beta.3] - 2026-09-25

- Your wanted poster (in the main menu, or /wanted poster): your character on a painted
  poster with the price on your head, every bounty the other faction has posted on you, paid or not. Take
  screenshot saves it for sharing; Set amount shows any reward you like, allegedly.
- Bounty notices across factions: Battle.net friends on the other faction who also run Wanted pass on the
  bounties each side posts on the other, as hidden game data, never chat. You get an alert when a price is
  put on your head. /wanted bridge shows who is carrying them; Settings > Sharing turns it off.
- New logo and icon: a bounty notice pinned by a jewelled dagger (addon list, minimap button, options).

## [0.1.0-beta.2] - 2026-09-25

- Quiet mode (Settings > Alerts > Only when I can be attacked): alerts, the TARGETED warning and the Nearby
  window stay silent until you can be attacked (PvP flagged, not in a sanctuary); getting flagged with enemies
  around opens the window. Off by default; after your first run-in with enemies a one-time tip offers it.
- The Nearby window hides itself after 5 minutes with no enemies (Settings > Nearby window: never, 2, 5 or 10 min).
- The TARGETED warning grows to fit everyone targeting you and fades out below the last name, instead of the
  names spilling out of its box.
- Call for help says where you are in words: the area you're in ("Need help in Brill, Tirisfal Glades 61,52") or,
  between areas, the nearest one and which way ("Need help west of Razor Hill, Durotar 47,40").

## [0.1.0-beta.1] - 2026-09-25

First public beta, for WoW Forever (client 1.60.1).

- Bounty board: bounties on enemy players or whole guilds; raise, withdraw, pass; 24-hour hunts with Renew.
- Claims file themselves from your kills, witnessed by other players' clients; the earliest kill wins.
- Kill proof: a stamped screenshot of each bounty kill, taken after combat, for disputes.
- Payments by mail, recorded by both sides; unpaid claims go on the poster's record.
- Five-star ratings for hunters and posters, trust levels, and Your record with how to improve it.
- Leaderboards for hunters, posters and guilds.
- Your bounties for everything as a poster, Your hunts for everything as a hunter.
- The file on a target: last seen, usual zones, usual hours, every sighting and their deaths.
- Enemy detection: the Nearby window (in sight, shaded, gone), Last hour, Kill on Sight, Ignore, alerts and
  sounds, stealth alarm, TARGETED warning, your own PvP status, Call for help.
- Hotspots, with an alert when a zone fills up fast; enemy markers on the world map, merged when seen together.
- Peer-to-peer sync over a hidden channel: batched sightings, send limits, hash-chained records, and the newest
  version wins.
- Report a bug (/wanted bug), an Options > AddOns entry, the addon menu and a minimap button.
