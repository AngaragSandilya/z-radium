# Z-Radium

Long reads and deep watches, reel-style. Essays, features, guides, and their film
counterparts from chosen publications, one full-screen card at a time.

The project has two parts:

| Folder | What it is |
| --- | --- |
| `collector/` | A Python job that visits each publication every morning, finds new pieces, and publishes `feed.json`. |
| `app/` | The Android app, built with Flutter. It downloads `feed.json` and shows the feed. |
| `.github/workflows/collect.yml` | Runs the collector daily on GitHub Actions and publishes the feed on GitHub Pages. |

## 1. Publish the feed

1. Create a GitHub repository (private or public) and upload this folder to it.
2. In the repository, open **Settings › Pages** and set **Source** to **GitHub Actions**.
3. Optional, for the YouTube channels in the source list: create a YouTube Data API v3
   key in Google Cloud and add it under **Settings › Secrets and variables › Actions**
   as `YOUTUBE_API_KEY`. Without it those channels are skipped.
4. Open **Actions › Morning collection › Run workflow** to run it once now.
   After that it runs every day at 04:43 India time.

The feed is then at `https://<your-user>.github.io/<repository>/feed.json`.

## 2. Build the app

Requirements: Flutter 3.27 or newer, with the Android toolchain set up (`flutter doctor`).

```sh
cd app
./tool/setup_android.sh
flutter run --dart-define=FEED_URL=https://<your-user>.github.io/<repository>/feed.json
```

`setup_android.sh` generates the Android project, names the app, adds the internet
permission, and creates the launcher icon. On Windows, run the same steps by hand:

1. `flutter create . --platforms=android --org app.zradium --project-name z_radium`
2. In `android/app/src/main/AndroidManifest.xml`, add
   `<uses-permission android:name="android.permission.INTERNET"/>` inside `<manifest>`,
   and change `android:label="z_radium"` to `android:label="Z-Radium"`.
3. `flutter pub get`, then `dart run flutter_launcher_icons`.

To install it on your phone:

```sh
flutter build apk --release --dart-define=FEED_URL=https://<your-user>.github.io/<repository>/feed.json
```

The APK is in `build/app/outputs/flutter-apk/app-release.apk`. It is signed with the
debug key, which is fine for private use; set up a release key before publishing.

Check the code with `flutter analyze` and `flutter test`.

## Sources

Publications live in `collector/sources.yaml`. To add one, add an entry and commit; it
appears in the app after the next morning run. A source added in the app is kept on the
phone and marked “Added by you” until it is listed in `sources.yaml`.

New pieces are found the way a reader finds them: on the publication's homepage or
section page, set as `url`. No feeds, sitemaps, or site APIs are used. YouTube
channels are read through the YouTube Data API.

Closed publications have `status: archived`; each morning the collector pages back
through their "older posts" links and adds a few pieces to the Time Machine Feed.

## The collector

It browses like a person reading on a phone: it sends the headers of mobile Chrome,
arrives at articles from the site's own pages, and waits four to eleven seconds,
at random, between pages on the same site. It still follows each site's robots.txt
and reads only public pages. It stores headlines, deks, bylines, dates, the lead image
address with its credit exactly as printed, and the link; never article text.

Run it locally:

```sh
cd collector
pip install -r requirements.txt
python -m zradium_collector --per-source 2
python -m pytest
```

Run state is kept in `collector/data/state.json`, which the workflow commits after each run.

## Before a public release

Get publishers’ written permission for logos and images, set the contact details on the
For publishers page, and have the terms reviewed by a lawyer.
