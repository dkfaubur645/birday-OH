# Birday for OpenHarmony

A port of [Birday](https://github.com/m-i-n-a-r/birday), m-i-n-a-r's open-source Android app to remember birthdays and other yearly events, to OpenHarmony and Oniro. It is written in ArkTS with ArkUI (state management V2) and runs on API 23.

| Android original | This port |
|---|---|
| <img src="screenshots/android-original.jpg" width="270" alt="Birday on Android"> | <img src="screenshots/port.jpg" width="270" alt="The port on an Oniro phone"> |

<img src="screenshots/home.jpg" width="200" alt="Events grouped by month"> <img src="screenshots/details.jpg" width="200" alt="Event details"> <img src="screenshots/favorites.jpg" width="200" alt="Favorites with the countdown"> <img src="screenshots/statistics.jpg" width="200" alt="Statistics">

<img src="screenshots/overview.jpg" width="200" alt="Yearly overview"> <img src="screenshots/settings.jpg" width="200" alt="Settings"> <img src="screenshots/about.jpg" width="200" alt="About"> <img src="screenshots/dark.jpg" width="200" alt="Dark mode">

## What it does

The port follows Birday 5.0.0 (commit `7b7f8df`):

- the Home list of every event, grouped by the month of its next occurrence, with the next event on a card above it, a search bar and the event-type selector;
- inserting and editing an event in a bottom sheet: type, first and last name, date, and whether the year counts;
- the details of an event: its dates, the days left, the next age, the zodiac and Chinese signs, with edit, delete, share and notes;
- favorites with their countdown, the quick-glance row of the next ten days, the statistics sheet (average age, oldest and youngest, most common age range, month, day of the week and signs) and the yearly overview with the event days marked;
- notifications on the day of each event and additional ones days before, planned ahead as system calendar reminders;
- backup and restore of the events through the system's document picker and share panel, and the original's CSV and JSON import and export;
- importing birthdays and anniversaries from contacts picked in the system's contact picker;
- the Settings page in the original's sections (event reminder, app behaviour, customisation, import and export, troubleshooting), the Experimental page (days-lived milestones, unbirthdays, alphabetical order, delete all), the About page and the welcome intro;
- light and dark themes, following the system or set in Settings, with the original's aqua accent;
- unit tests for the event store, the import and export formats and the reminder plan.

## What differs from the original

Left out because OpenHarmony has no counterpart, or it was out of the port's scope:

- the quick apps launcher (it opens Android messaging apps by their package names), the Play Store rating prompt and the automatic Google cloud backup;
- automatic import from the contacts on launch: a normal OpenHarmony app may not read the contacts by itself, so import goes through the system contact picker from Settings;
- the selectable accent colours, the Amoled black theme and the wallpaper-derived Material You palette: the port keeps the original's aqua accent and the platform's dark surfaces;
- the shimmer on the cards, the animated icons and their loop switch, and the edge blur: the port uses the platform's own components, symbol icons and bottom bar;
- for later: home-screen widgets, a picture for each event (the default avatar is shown), import from and export to the calendar, alternative calendars, and the translations: the port is in English.

Known rough edges:

- the welcome intro is not shown on first launch; it opens from About > Show the intro;
- OpenHarmony keeps at most 30 reminders an app, so only the nearest notifications are scheduled; the plan is renewed when the app starts and whenever the events or the settings change;
- a backup is the events as JSON rather than the original's database file, so a backup made by the Android app cannot be restored (its CSV and JSON exports can be imported);
- the layouts follow the original's but use the platform's components, so spacing and sizes differ in places.

## Build and install

You need the OpenHarmony SDK (API 23), the OpenHarmony command-line tools, and the [`oniro-app`](https://www.npmjs.com/package/@oniroproject/oniro-app) CLI.

```sh
oniro-app build          # builds a signed HAP under entry/build/default/outputs/default/
oniro-app app install    # installs it on the connected device or emulator
oniro-app app launch
```

The repository carries no signing material. Before the first build, run `oniro-app sign --bootstrap` to generate development keys; it fills `signingConfigs` in `build-profile.json5` and writes the keys to `signatures/` (git-ignored). Keep that local change to `build-profile.json5` out of commits.

The unit tests are under `entry/src/ohosTest`.

## Releasing

Releases go to the [Oniro App Store](https://store.iparo.app) from GitHub Actions ([`.github/workflows/oniro-store.yml`](.github/workflows/oniro-store.yml)). The shared [`oniro-app-store-actions`](https://github.com/eclipse-oniro4openharmony/oniro-app-store-actions) workflow builds the HAP from the tagged commit, attaches it to a GitHub release and registers it with the store, which marks it *Built from source*. No secrets are stored in the repository.

1. Raise `versionCode` (and `versionName`) in `AppScope/app.json5`; the store accepts only a higher `versionCode` than the last published one.
2. Commit and push to `main`.
3. Tag and push: `git tag v1.0.1 && git push origin v1.0.1`.

CI signs with the SDK's development key. The first release creates the store listing, owned by the GitHub account that pushed the tag, which must have signed in to the store once.

## How it was made

The port was produced by an automated app factory, in a single run of its port loop: it reads the Android source and records the app on an emulator, writes a specification (`.factory/appspec.json`), has coding agents implement it, and checks the result on a device against the original's recorded behaviour and screenshots. The commit history is a single commit of the finished port. No code was written by hand.

## Licence and credits

Birday is by [m-i-n-a-r](https://github.com/m-i-n-a-r) and its contributors, licensed under the GNU General Public License v3.0. This port is a derivative work under the same licence; see [LICENSE](LICENSE). The launcher icon is the original's.
