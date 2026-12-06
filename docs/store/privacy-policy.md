# Fair Deal Solitaire Privacy Policy

First draft for Bart to edit. It follows the playbook's privacy policy template. Do not publish it until Bart has read it and said yes. The draft notes at the bottom are not part of the policy.

Public address of this policy: PLACEHOLDER. Not set. Hosting it (for example GitHub Pages) needs Bart's go ahead first.

Effective date: PLACEHOLDER (the day the first version goes on Google Play)

Fair Deal Solitaire is a solitaire game collection for Android made by Play, Inc. It has four games: Klondike, Spider, FreeCell and TriPeaks. This policy explains what Fair Deal Solitaire does with your information. The short version: nothing. Fair Deal Solitaire collects no data at all.

## What Fair Deal Solitaire collects

Nothing. Fair Deal Solitaire has no accounts, no ads, no analytics and no tracking. It does not collect, store, share or sell any personal information, and it does not know who you are.

## What stays on your phone

Fair Deal Solitaire saves a few things so you can pick up where you left off:

- Your settings, such as the card style, the table, the card back, the card size and the sound.
- Your statistics for each game: how many games you played and won, your streaks, your best scores, times and move counts, and how many hints and undos you used.
- Your daily deal results and your daily streak.
- The game you have in progress, with its moves, so you can undo and carry on after you leave the app.
- Where you are in each list of winnable deals, so a new deal is one you have not played lately. Where a game has levels, this also holds the level you chose for it (Any, Easier or Harder).

These are kept in the app's own private storage on your phone. Fair Deal Solitaire never sends them anywhere, and Play, Inc. cannot see them. The app turns off Android's cloud backup for its data. If you set up a new phone from this one, any copying of app data is done by Android under your phone's own settings, not by Fair Deal Solitaire. Uninstalling Fair Deal Solitaire deletes the saved data on that phone. You can also clear it at any time in your phone's settings, under Apps, Fair Deal Solitaire, Storage, Clear data.

The game uses your phone's date to choose the daily deal. It does not send the date anywhere.

## Internet and permissions

Fair Deal Solitaire works fully offline. It never connects to the internet, and it asks for no Android permissions.

Three buttons hand something to another app on your phone. The game itself sends nothing.

- **Buy me a coffee** (on the front door, in About, in Pause, and on the play screen during a game when there is room for it) opens buymeacoffee.com/playinc in your phone's browser. Anything you do there is between you and Buy Me a Coffee, and their privacy policy applies.
- **Source code** (in About) opens the source code page on GitHub, github.com/bartbasi/fairdeal, in your browser. Anything you do there is between you and GitHub, and their privacy policy applies.
- **Send feedback** (in About) opens your own email app with a new message to bartbasi@gmail.com. The draft names the app's version, your phone's model and its Android version, so problems can be looked into. You can change or delete any of it, and nothing is sent unless you choose to send it. Your email app and your email provider handle the message under their own policies.

Each of these opens a fixed address chosen by us. The game adds nothing to the address of Buy me a coffee or the source code page.

## Google Play

If you install Fair Deal Solitaire from Google Play, Google may collect information about the download and your device under Google's own privacy policy. Play, Inc. does not receive any personal information from this.

## Children

Fair Deal Solitaire collects no personal information from anyone, including children. The game is meant for ages 13 and over.

## Changes to this policy

If this policy ever changes, the new version will be posted at this address with a new effective date. If Fair Deal Solitaire ever starts collecting any data, this policy will say so before that version is released.

## Contact

Questions about this policy can be sent to Play, Inc. at bartbasi@gmail.com.

---

Draft notes for Bart (delete before publishing):

1. The three outbound buttons are named as CLAUDE.md names them, and the places match the code on 2026-12-03: Buy me a coffee in src/ui/front_door.gd, about_screen.gd, pause_panel.gd and play_hud.gd (the play screen one shows only where there is spare room, so the text says "when there is room for it"); Source code and Send feedback in About (src/ui/about_screen.gd, links.gd). Check the wording once more against the finished screens on the phone.
2. "Saved things" follows ARCH 7.1 (settings.json, progress.json, game.json). If a save file ever holds anything new, add it here before release. Added 2026-12-03 after the security review (L3): the place in each list of winnable deals (a position for each mode, and for each level in a mode with levels) and the level choice for each mode, both in progress.json (src/save/progress.gd). The list place was already saved before levels and was not named. None of it is personal, and the app never sends it. The line is worded so it stays true if Bart's verdict on the levels takes levels away from some modes or all of them. If levels are dropped everywhere, delete the sentence that starts "Where a game has levels".
3. The playbook template says they "never leave your device". That is not safe to say: the manifest turns off cloud backup (`allowBackup=false`), but Android's own phone to phone transfer may still copy app data, and the app does not control that. The text now says only what the app does: it never sends the saves, and Play, Inc. cannot see them. The one sentence about a new phone is deliberately general. The exact Android behavior is a question for Bart, listed in docs/release.md under Open choices. The same line is in the playbook template (16.4), so other Play, Inc. apps may want the same change.
4. The date line is there because the daily deal reads the phone's date. It is true, and it is better said than hidden.
5. The "Source code" button points to github.com/bartbasi/fairdeal, which does not exist until hard stop D.
6. "Ages 13 and over" matches the store target audience in the playbook. Content rating stays Everyone.
