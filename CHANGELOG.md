# Changelog

## 1.9.0
- Weapon procs panel on the Dashboard: how often each person's weapon or proc buff goes off (Vampirism, Sanctified Weapon, Soul Reverberation, Celestial Vitality…).
- For each proc it shows the count this session, procs per minute of combat, procs per 100 melee hits, and the average damage or healing. Switch between "Everyone" and "Just me".
- Class spells and abilities (and anything someone is seen casting) aren't counted. Misread names are merged into the right proc.

## 1.8.1
- Damage meter: a groupmate's spells no longer show up as their own rows when the reader garbles the apostrophe ("Yestov•s Greater Flash of Lightning" now counts for Yestov).
- Lines whose start was cut off at the window edge ("warden with their offhand for 28…") are no longer counted as a source called "warden".
- The cut-off end of a spell name ("…ctified Weapon") goes to the person who casts it.
- Damage taken: garbled verbs no longer split the tank into extra rows ("hitsJuggernuat", "bio Juggernuat").
- Unknown names under 1% of the damage are hidden from the meter.
- Replaying today's 19,756-line combat log: all the stray rows are gone except two tiny ones, now hidden.

## 1.8.0
- Smart rest timer: the Character panel counts down until your health and mana are back to the level you pull at, using your measured regen per tick (e.g. "2:14 until ready to pull · waiting on mana 80%").
- Set the levels per character under the bars ("Ready to pull at HP 90% · mana 80%"). Set mana to 0 to only wait on health.
- "Ready to pull" chime when you get there after a fight. An optional 10-second warning is in the alert settings.

## 1.7.0
- Group health watch: the helper now reads the health and mana bars in your party window. The Group panel shows each member's health and mana.
- Alert when a groupmate drops to 35% health, and when your healer (cleric, druid, shaman) falls to 15% mana.
- Threat watch: alert when a mob turns from someone else to you (not for tanks), and when a mob leaves the tank for another groupmate.
- Restart the helper after updating to turn on the party bar reading.

## 1.6.0
- Session recap: XP and levels gained, kills, named killed, coin and loot value (with per-hour rates), best loot, your DPS against a typical player of your class, deaths (yours and your group's), who broke your mezzes, and buff uptime.
- A **Recap** button on the Session panel opens it. Recaps are saved by date when you press Reset, switch character or close the app.
- Past sessions are listed on the Log tab. "Download page" saves a recap as a web page you can send to friends.
- Counts your deaths and party members' deaths from chat.

## 1.5.0
- Camp panel on the dashboard: how long you've camped, named and placeholder kills, where the spawn window is, and what the camp earns (loot value, coin and XP per hour).
- Learns each named's placeholder pattern: how many placeholders died before it popped (e.g. "3, 5, 2, avg 3.3"), and shows where you are in the current cycle.
- Shows the named's best known drops with their chances.
- Starts by itself when you kill a named or one of an armed camp's placeholders; "End camp" posts a summary to Events.

## 1.4.0
- Buff uptime panel on the dashboard: during each fight it shows, live, how much of the fight each of your buffs and songs has been up, then the last fight and your average over the last 10.
- After a fight where something was up less than 90% of the time, the Events list says which (e.g. "Overture of Speed 41%").
- New alert: a buff someone else gave you dropped mid-fight.

## 1.3.0
- Regen tick bar: a slim bar under Health fills up to your next regen tick, like EverQuest's. The app learns the tick timing from your Mini Stats window (about every 6 seconds) and stays in sync with each tick it sees.
- Health, mana and endurance show how much each tick gives (e.g. "+5/tick"), and "full in" now counts the ticks left.
- Big jumps from heals and potions are ignored, so they don't throw off the per-tick numbers.
- The version button at the top right shows your version straight away.

## 1.2.4
- Fixed: mez timers could run far too long (e.g. 52 seconds for the 18-second Somniferous Serenade). A wrong fade match had taught the app a bad duration, which it then kept. Learned durations now have to be close to the spell's real duration, use the middle of the last few, and bad ones are cleared.

## 1.2.3
- Version button at the top right: shows your version, click it to check for updates. It turns gold and says "Update to …" when a new version is out.
- The app now checks for updates every hour (was every 6 hours).

## 1.2.2
- Fixed: the app could think you were still in an old zone (e.g. Night Harbor while in Glass Flats). It now reads your zone from Player.log properly, and no longer takes it from groupmates' events.
- Map: mobs the atlas doesn't list are matched to the named they're placeholders for, or roughly to the area of similar mobs.
- Map: right-click where you are to tell the app; mobs it couldn't place get marked there and remembered.
- Map: Find me now says why when it can't place you yet, and the side panel lists the mobs that aren't on the map.

## 1.2.1
- Targeting a named whose timer is still running ends the timer: it's up. The time since the kill becomes its respawn time, and the app keeps the shortest time seen, so the timer gets more accurate every camp.

## 1.2.0
- New Map tab: every zone's map from MnM Atlas (mnmatlas.com) with named mobs, camps, vendors, trainers and more; search, floors, zoom and drag.
- "Where am I": the app guesses your position from what you target and fight (a named or NPC pins you closely, a camp mob to its camp) and draws a circle on the map.
- Learns as you play: mobs you meet while the app knows where you are become your own map markers.
- Mini map on the dashboard and in the overlay that follows you.
- Click any named (Named tab, timers, overlay, map) to see its loot with drop chances, item stats, how each item ranks for you, and what you've looted from it yourself.

## 1.1.1
- First update delivered through the app's own Update now button.
- From the next update on, the app confirms each update with a message and an entry in Events.

## 1.1.0
- Updates itself: a banner offers "Update now" when a new version is out; settings are kept.
- Charm timers (Siren's Compulsion and other charms) in Crowd control, with "about to wear off" and "charm broke" alerts.
- Overlay: named timer buttons (Up, restart, dismiss) and a clickable Loot list with item cards.
- Auctions page rebuilt: filter sidebar, sort by any column, watch list on top, price history on its own page.
- Item pictures: icons (Worth the Camp) and in-game item cards (mnmdrops.com).
- Party window reading: each group member's class, level and pet; pets count for their owner.
- Dashboard panels can be dragged, folded and arranged in 2–4 columns; new look.
- Keeps working while minimised.

## 1.0.0
- First installable version.
