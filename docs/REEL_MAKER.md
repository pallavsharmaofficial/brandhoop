# Reel Maker, trends and app updates

## Reel Maker (in the app)
Open it from **Account → Make a reel**, or from the owner tools. Pick a trend or a
format, choose 3–7 photos or clips from the gallery, type the phone name, price and
offer, and tap **Make the reel**.

- The reel is built on the phone (1080×1920, 30 fps, about 15–20 seconds). Nothing is uploaded and no login is needed.
- Every frame carries the faint Brandhoop logo (30% opacity, top left, clear of Instagram's buttons). It cannot be switched off from the app. The last card has the full logo, address and both phone numbers.
- Hindi text is drawn by the phone's own text engine, then laid over the pictures by FFmpeg, so the letters shape correctly.
- The finished video is shared through Android's share sheet (Instagram, WhatsApp, Save). The caption and hashtags are copied to the clipboard.
- The video has no music on purpose. Add a trending song **inside Instagram** (Add audio → Trending), at low volume. Business accounts can't use most commercial music, and Instagram doesn't expose its trending list to other apps.

### How the video is made (`lib/features/reels/`)
`reel_overlay.dart` draws one transparent picture per slide (text, price tag, watermark) and a closing card.
`reel_commands.dart` builds the FFmpeg commands: cover-crop each photo/clip to 1080×1920, slow zoom on photos, overlay, short fade-in, encode with the phone's H.264 chip (`h264_mediacodec`; falls back to `mpeg4`), then join without re-encoding.
`reel_maker.dart` runs them with `ffmpeg_kit_flutter_new_min` (smallest FFmpeg build, LGPL).
The commands are tested against a desktop FFmpeg in `test/reels_test.dart`. The phone's hardware encoder can only be exercised on a real phone.

## Trends board (the "AI" part)
The app reads `https://pallavsharmaofficial.github.io/brandhoop/live/trends.json` (falls back to the last copy it saw, then to the bundled `assets/live/trends.json`).

`tools/trends/refresh_trends.py` refreshes that file every Monday: it asks Claude (with live web search) what is working on Instagram Reels for a small-town phone shop, validates the answer strictly, and publishes it with the site. If anything is off it keeps the previous file.

**One-time setup to switch it on:** GitHub → repository Settings → Secrets and variables → Actions → New repository secret named `ANTHROPIC_API_KEY` (a key from console.anthropic.com). Cost is a few cents per week. Until then the starter list in `assets/live/trends.json` is shown.

What it can't do: Instagram has no public feed of trending Reels, and scraping it breaks their rules. The refresh uses web research about trends, not Instagram's private data.

## App updates
- `.github/workflows/pages.yml` builds the APK with a version number that goes up on every build and publishes `download/version.json` (version, size, SHA-256, notes) next to `download/brandhoop.apk`.
- The app checks that file when opened (at most every 6 hours) and when it comes back to the foreground. A newer version shows a card: one tap downloads it, checks the SHA-256 and hands it to Android's installer.
- Android always asks the person to confirm an install; an app cannot skip that. A phone also needs "Install unknown apps" allowed for Brandhoop once.
- **Force an update:** set `minVersionCode` in `assets/live/release.json` to a build number; phones below it get a full-screen "Update required". Edit `notes` for the text shown.
- **Owner panel:** owner tools → **App updates** shows the installed and newest versions and a "Check now" button.
- Phones that installed the very first version have no updater and must install the new APK by hand once.

### Keep the signing key
Android only installs an update signed with the same key as the installed app. The key is a debug keystore kept in the GitHub Actions cache; the weekly run keeps that cache alive. If it is ever lost, phones must uninstall and reinstall. For a permanent fix, create a release keystore and store it as repository secrets (docs/PLAY_SETUP.md).
