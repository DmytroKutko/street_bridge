# Street Bridge — Analytics Events

Product analytics use **Firebase Analytics (GA4)**. Events are typed methods in `lib/features/<feature>/analytics/<feature>_analytics.dart`; only `lib/core/analytics/` knows about Firebase.

## Event table

| Event | Parameters | When it is logged | Source |
| --- | --- | --- | --- |
| `app_open` | – | App start with a working Firebase setup | `lib/bootstrap.dart` |
| `screen_view` | `screen_name`: `splash`, `main_menu`, `game_rules`, `game_table`, `match_history`, `account`, `nickname` | The visible route changes (modals are not screens) | `ScreenViewTracker` |
| `guest_session_started` | – | A guest session is ready; once per guest and app run | `AuthAnalytics` |
| `sign_up` | `method`: `password`, `google`, `apple`, `other` | A registered profile exists, i.e. the nickname was accepted | `AuthAnalytics` |
| `login` | `method` (same values) | Sign-in to an account that is already registered | `AuthAnalytics` |
| `table_created` | – | The server created the table | `LobbyAnalytics` |
| `table_joined` | – | The player took a seat by accepting an invite (the only way to join) | `LobbyAnalytics` |
| `invite_sent` | – | The server accepted the host's invite | `LobbyAnalytics` |
| `invite_answered` | `answer`: `accepted`, `declined` | The invitee answered; an expired or cancelled invite logs nothing | `LobbyAnalytics` |
| `bot_added` | `bot_count`: bots at the table after adding | The server seated the bot | `LobbyAnalytics` |
| `match_started` | `player_count` (with bots), `bot_count` | A match starts while the player is at the table (first match or Play Again) | `GameAnalytics` |
| `match_finished` | `player_count`, `bot_count`, `round_count`, `result`: `won`, `lost` (`lost` = the player is among the match losers) | A running match reaches its end | `GameAnalytics` |
| `match_aborted` | `reason`: `user_decision`, `player_left`, `host_left`, `host_closed`, `host_disconnected`, `disconnect_timeout`, `other` | A running match stops early, or the player leaves it | `GameAnalytics` |
| `language_changed` | `app_language`: `en`, `uk` (GA4 takes a plain `language` as the browser language) | A new language was saved in Options | `SettingsAnalytics` |

GA4 adds its own events (`first_open`, `session_start`, `user_engagement`, and one `page_view` per page load on Web).

**Reading match events:** every human player reports the match for themselves, so one match with three people gives three `match_started`. A player whose app was closed or offline at the end sends no end event, so started and ended counts do not have to match.

## No double logging

* Actions are logged after the server confirmed them, inside `droppable()` / `sequential()` handlers, never from `build()`.
* `GameAnalytics` remembers the last started and the last ended match in memory: the same transition may arrive as an HTTP reply, a Realtime event and a resync snapshot.
* Reopening a table with a running match is not a new start, and opening a match that is already over is not a finish.
* `ScreenViewTracker` compares route patterns, so rebuilds, refreshes and redirects to the same screen log nothing.

## Privacy

* Never send an email, nickname, Firebase UID, table / match / invite ID, invite code or cards. IDs passed to an analytics class only detect repeats. Analytics user ID and user properties are not used.
* Parameters are enums and small counts. Unknown server values become `other`.
* Web uses hash URLs with the table ID (`/#/table/<tableId>`), so `page_location` is fixed to the page address without the route.
* The Android advertising ID, ad personalization and Google signals are off.

## Which builds send data

`.env.dev` and `.env.prod` use the **same Firebase project** (and Android builds share one application ID), so development traffic is kept out by not sending it (`AnalyticsMode`):

| Build | Mode |
| --- | --- |
| `prod` flavor, `--release` (GitHub Pages, stable APK, `test-build` APK) | Collected |
| `dev` flavor, and any debug or `--profile` build | Nothing is sent |
| Any build with `--dart-define=ANALYTICS_DEBUG=true` | Collected with `debug_mode`, visible in DebugView |
| Linux, missing Firebase config, failed Firebase initialization | No-op service |

* Native collection is off in `AndroidManifest.xml` and `Info.plist` until `FirebaseAnalyticsService` turns it on. The SDK remembers the choice, so a dev build installed over a prod one turns it off again.
* The `test-build` APK runs against prod, so its testers count as prod users; tell them apart by app version.
* On Web the SDK fetches the measurement ID by itself: no extra config value or CI secret is needed.
* Debug events still reach the shared property. To keep them out of standard reports, activate the **Developer traffic** data filter in GA4 (Admin → Data filters).
* Errors (ad blockers, missing plugin) are swallowed and logged at debug level.

## Checking delivery

```bash
flutter run --profile -d chrome --web-port 7360 -t lib/main_dev.dart --dart-define-from-file=.env.dev --dart-define=ANALYTICS_DEBUG=true
```

Open Firebase console → Analytics → DebugView, or filter the browser's network requests by `g/collect`: `en` is the event name, `ep.*` / `epn.*` are the parameters. On Android also run `adb shell setprop debug.firebase.analytics.app io.github.dkutko.streetbridge`. See smoke case `SMK-38`.

Custom parameters appear in GA4 reports only after they are registered as custom dimensions or metrics in the console.

## Adding an event

1. Add a method to the feature's `*_analytics.dart` (`@lazySingleton`, depends on `AnalyticsService`): `snake_case` name, at most 40 characters, no `firebase_` / `google_` / `ga_` prefix.
2. Call it from the BLoC after the action succeeded.
3. Assert it with `RecordingAnalyticsService` (`test/helpers/`) and update the table above.
