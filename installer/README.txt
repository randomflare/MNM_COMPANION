MnM Companion 1.1.1
A second-monitor dashboard for Monsters & Memories: damage meter, spell, mez and charm
timers, named respawns, loot values, XP rates, auctions, alerts with sound and voice.

It only reads files the game writes and what's shown on your screen. It never touches
the game itself.


INSTALL (about a minute)
  1. Unzip the whole download (right-click > Extract All). Don't run it from inside the zip.
  2. Double-click Setup.cmd.
     If Windows shows "Windows protected your PC", click "More info" > "Run anyway".
     (The app isn't signed by a publisher, so Windows warns about it.)
  3. Answer the questions (press Enter for the usual choice):
       - import settings from an older copy, if you had one
       - desktop shortcut
       - start quietly with Windows
  4. The dashboard opens in its own window. Drag it to your second monitor.

  Installs for your Windows user only, in %LOCALAPPDATA%\Programs\MnM Companion.
  No administrator rights are needed. Needs Windows 10 or 11 and Microsoft Edge
  (built into Windows).


EVERYDAY USE
  Open:    Start menu > MnM Companion (or the desktop shortcut).
           Opening it again while it's running just brings the window back.
  Close:   Closing the window only hides the dashboard; the helper keeps running
           in the background. To stop everything: Settings tab > Quit companion,
           or Start menu > MnM Companion > Stop MnM Companion.
  Update:  When a new version is out, a banner on the dashboard offers "Update now":
           one click and it installs itself. Your settings are kept. (Or download
           the zip from github.com/randomflare/MNM_COMPANION/releases and run Setup.)
  Remove:  Windows Settings > Apps > Installed apps > MnM Companion > Uninstall.
           It offers to keep a backup of your settings in Documents.


FIRST-TIME SETUP (about 5 minutes)
  Your characters appear by themselves the first time you log in to them: the game
  writes a "ledger" file the companion reads. Class is picked up from the spells you
  buy and cast, or from your name frame (below).

  Most of what happens in combat only shows in the game's chat windows, so the
  companion reads those windows from the screen. Tell it where they are:

  1. In game, set your chat windows to not fade, with a dark background, and a
     font big enough to read comfortably. Show combat messages (yours and
     others'), spell messages, XP and loot. Two or three windows is normal.
  2. In the companion: Screen reader tab > Add region > Pick region, then drag a
     box around one chat window. Repeat for each window. Give each a name.
  3. Optional boxes that unlock more, named exactly like this:
       Target     around your target window: its health bar (for the DoT tracker)
       Mini Stats around a stats window with an XP bar (XP rate, kills to level)
       Party      around the group window: everyone's class, level and pets
       Player     around your own name frame: your class and level
  4. Tick "Reading enabled". Under "Live text", green lines are understood.

  Leave the game in borderless or windowed mode so its window can be read.
  The game has to be visible on screen; the companion window can be minimised.


WHAT'S WHERE
  Dashboard     Your character, session stats, damage meter (with each group
                member's class), you vs your class (Worth the Camp benchmarks),
                DoT, mez and charm timers, spells and buffs, events. Drag
                panels by their title to rearrange; click the arrow to fold.
  Spells        Every spell for your class from the wiki; recent class changes.
  Named         Named mobs and respawn timers. "Up" saves the real respawn time.
  Auctions      Live Tilustra (hiney.fun) and Trem (mnm-db.com) auctions, filters,
                watch lists with pings, steal alerts, price history.
  Alerts        Sound, voice and flash for every alert.
  Logs          Combat log files in the Worth the Camp format, ready to share.
  Overlay       (top right) a small always-on-top window for timers and loot.


IF SOMETHING ISN'T WORKING
  - The chips at the top show what's connected (helper, ledger, screen reader).
  - "screen" is red: open the Screen reader tab; the message says what failed.
  - No damage from a groupmate: their messages aren't shown in any chat window
    you've boxed. Check that window's filters in game.
  - Nothing at all: Start menu > Stop MnM Companion, then open it again.
  - Your data lives in %LOCALAPPDATA%\Programs\MnM Companion
    (profiles.json = settings, ocr.json = screen boxes, CombatLogs = logs).


CREDITS
  Spell data: monstersandmemories.wiki. Item data and icons: Worth the Camp
  (worththecamp.com; item data CC BY-SA 4.0 from the community wiki; icons are
  game art (c) Niche Worlds Cult). Item cards: mnmdrops.com. Auctions: hiney.fun
  (Tilustra) and mnm-db.com / LiveMNM (Trem). Prices: Boisteroux/mnm-tools (MIT).
  Fan-made; not affiliated with or endorsed by Niche Worlds Cult.
