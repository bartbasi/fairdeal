# Fair Deal Solitaire: Play Console answers

A checklist for Bart. Nothing here has been entered in Play Console. Play Console work waits for Play, Inc.'s DUNS number and Bart's go ahead. Every answer below comes from CLAUDE.md and the playbook (sections 4 and 8). Where Google's form words a question differently, answer by the intent and tell me so the file can be fixed.

Before each release, run scripts/check_apk.sh. It proves that the APK requests no permissions, which is what makes the answers below true.

## Data safety form

- [ ] Does the app collect or share any of the required user data types? **No.**
- [ ] Is all of the user data collected by your app encrypted in transit? Not applicable, because no data is collected.
- [ ] Do you provide a way for users to request that their data is deleted? Not applicable, because no data is collected. The game never sends its saved data anywhere. It is kept on the phone and goes when the app is uninstalled. The app turns off Android's cloud backup (`allowBackup=false`). Whether Android copies app data in a phone to phone transfer is Android's own doing and is not decided by the app: see "Open choices" in docs/release.md.
- [ ] Data types (location, personal info, financial info, health, messages, photos, audio, files, calendar, contacts, app activity, web browsing, app info and performance, device or other IDs): none collected, none shared. Leave every box empty.
- [ ] Privacy policy URL: https://bartbasi.github.io/fairdeal/privacy-policy/ (GitHub Pages, approved 2026-12-07). docs/store/privacy-policy.md is the text.

Why "No data collected" holds: the game has no network code and requests no permissions. The three outbound buttons (Buy me a coffee, which shows in four places, the Source code link in About, and Send feedback in About) only hand a fixed address to another app on the phone, and the game sends nothing itself. Send feedback gives the email app a draft that holds the app version, the phone model and the Android version. The player can edit it, and nothing is sent unless the player sends it. The privacy policy says so. Playbook section 8 says Data safety stays "No data collected".

## App content

- [ ] Ads: **No**, the app contains no ads.
- [ ] App access: **All functionality is available without any special access.** No login, no account.
- [ ] Target audience and content: **13 and over.** Not designed for children. This keeps Google's Families policy and its payment link rules out.
- [ ] Does the app appeal to children? No.
- [ ] News app: no.
- [ ] Government app: no.
- [ ] Financial features: none. No payments, wallet, loans or crypto.
- [ ] Health features: none.
- [ ] COVID-19 contact tracing or status: no.
- [ ] Advertising ID: the app does not use it. (The question needs a Yes or No. The answer is No, and no permission is declared.)
- [ ] Data deletion link and account deletion: not applicable, no accounts.

## Content rating questionnaire (IARC)

Category: choose the one for games (not a utility, social or news app).

- [ ] Violence: no.
- [ ] Fear or horror: no.
- [ ] Sexuality or nudity: no.
- [ ] Language: no.
- [ ] Controlled substances (drugs, alcohol, tobacco): no.
- [ ] Gambling or simulated gambling: **no.** The game has no Vegas scoring, no chips, no bets and no real money. Points are only a score. Hints cost points, never money.
- [ ] Digital purchases: no. There are none.
- [ ] User interaction (users can talk to each other, share content): no. There are no accounts and no leaderboards.
- [ ] Location sharing: no.
- [ ] Unrestricted internet access: no. The app never connects to the internet.
- [ ] Expected result: Everyone, and PEGI 3.

## Store settings

- [ ] Category: Games, then Card.
- [ ] Contact email (shown publicly): bartbasi@gmail.com.
- [ ] Website: https://github.com/bartbasi/fairdeal (public since 2026-12-07), or the game site https://bartbasi.github.io/fairdeal/. Bart decides.
- [ ] Free app, no in-app products. Note that Play does not let a free app become paid later.
- [ ] Countries: Bart's choice.
- [ ] Release: the first one is a production or closed testing release, Bart's choice. Raise the version code by 1 for every upload (docs/release.md).

## Permissions and declarations

- [ ] The release APK or bundle requests no permissions. scripts/check_apk.sh checks this on the debug build. Check the release build the same way when one exists.
- [ ] Target API level: the export uses the Godot default (36). Play requires API 37 from August 2027 (ARCH 8.1). Check the requirement again before each upload.
- [ ] Play App Signing: the local key becomes the upload key. Waits for Bart's go ahead.

## Known risk

The Buy me a coffee button. Google Play's payments policy only allows in-app donation links to tax exempt charities outside the US. Bart accepted this risk on 2026-10-17. The files are listed in listing.md.
