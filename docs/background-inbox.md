# Mobile background inbox fallback

**Android has no background fetch (owner decision, 2026-10-13).** The periodic WorkManager task was removed. On Android a notification while the app is in the background arrives only over the live socket (`notification:push`, handled in `NativeContentCoordinator._event`), so it depends on Android keeping the process and its connection alive, which it does for seconds only: see "Stay online in the background" below. At every start Android cancels the unique task `app.raft.raft_flutter.inbox_refresh` left by earlier builds (`BackgroundNotificationScheduler.cancelLegacyAndroidTask`), and a stale job that still fires does nothing.

## Android: stay online in the background

Settings → Notifications → "Stay online in the background" (Android only, off by default, stored on the device as `raft.stay-online.v1`). While it is on and an account is signed in, the foreground service `StayOnlineService` (type `specialUse`) keeps the process out of Android's freezer; the ordinary socket path above does the rest. Off, nothing here runs and the app behaves as it always did.

- **Who decides.** `StayOnline` (`lib/platform/stay_online.dart`) starts, updates and stops the service over `app.raft/stay-online`. It starts it only while the app is visible (Android refuses it otherwise) and again on every return to the app. It stops on switch off, sign-out and account deletion, and on "Turn off" in the notification, which also turns the switch off.
- **What the notification says.** Connected, Reconnecting, or Not connected (no server is open), from the client's real connection state, sent only when it changes. It is silent, in its own lowest-importance channel, and opens Raft when tapped. A link that dies without a close reads Connected until the socket's ping timeout notices.
- **Closing the app.** The Flutter engine normally dies with `MainActivity` (swiped from recents, Back). While the service runs, `RaftEngine` keeps it, and the next Activity takes it over. The engine and its own services hold only the application context; every channel that needs an Activity is registered per Activity and cleared in `MainActivity.cleanUpFlutterEngine`. When the service stops with no Activity left ("Turn off" after closing Raft), the engine ends itself 3 s later. A new bridge must pick one of the two places.
- **Process killed.** The service is `START_NOT_STICKY`: it does not come back without the app, and its notification goes with it. A restarted process would have no engine and no socket, so it could only show a state that is not true; starting the whole app headless from a restarted service is not reliable either, because Android may refuse a foreground service started from the background.
- **Battery optimization.** Stock Android does not need an exemption for the service. Makers' systems can: a Motorola XT2537-4 (Android 16, China) froze Raft 17 s after locking with the service running, and with the exemption it did not. While the switch is on and Raft is still optimized, the page offers the system battery settings as a fallback (`NativeBatteryBridge`, `lib/platform/battery_optimization.dart`); it does not use `REQUEST_IGNORE_BATTERY_OPTIMIZATIONS`, which Google Play restricts. While the switch is off, the page points at the switch.
- **Google Play** asks for a declaration of the `specialUse` type (its reason is the manifest's `PROPERTY_SPECIAL_USE_FGS_SUBTYPE`).
- **Not covered:** after a reboot or an app update Raft has to be opened once; only the open server's messages arrive, as with the app open; makers' own app managers can still stop the process. That Motorola force-stops an app swiped from recents (`com.motorola.deviceguard`), exempt or not, until the person sets it to run in the background (Phone manager › Tools › Background running); that setting alone also prevents the freeze. An app cannot read or open it, so after such a stop the page says what happened: `StayOnlineService.stoppedBySystem` reads Android's record of how the last process ended (Android 11+). "Got it" or the switch clears it; it returns only after another stop.

## Android: conversation bubbles

A message notification can also stand on the screen as Android's own conversation bubble; tapped, a small window shows that one conversation. Android decides whether an app may bubble, and by default it may not: the "Chat bubbles" row in Settings → Notifications opens the system page. Not allowed, the ordinary notification goes out exactly as it did. Before Android 11 and on low-memory phones there are no bubbles and no row. Android can also let the person pick conversations ("Selected conversations"): the others then alert as usual and carry Android's own bubble button in the shade.

- **What bubbles.** The alerts that come over the live socket for a DM, channel or thread (`NativeNotificationService.show` with a `sender`). Task comments and restored notifications do not. `NativeBubbleBridge` posts the notification under the same id, group and count as the plugin would, with the long-lived shortcut, `Person` and `BubbleMetadata` that Android asks for. Android limits how often an app in the background may publish shortcuts, so one is published again only when its name or picture changed. Signing out, an ended session and a change of workspace remove the bubbles with their notifications; the first two also remove the shortcuts.
- **One engine.** `BubbleActivity` is a `MainActivity` that takes the process's one engine over; a Raft window that lost the engine takes it back when the bubble closes. So there is one session, socket and store, and the bubble opens without starting a second app. The price: Raft itself, visible behind an open bubble (split screen), stands still until the bubble closes.
- **What it shows.** The desktop's one-conversation window (`ObjectWindowRoute`, `BubbleWindow`): no tabs and no Back of its own, and the header's buttons behind one menu (`bubbleHeaderMenu`), so the name has room. Going anywhere else opens the whole app. When the bubble closes, the coordinator goes back to where the person was, once the app has its own window size again. That place, not the bubble's conversation, is also what the next start opens (`NativeContentCoordinator.placeOf`).
- **Opening.** Until Flutter's first frame the bubble is a plain panel. On Android 12 and later `BubbleTheme` asks for no starting window, which would show the app icon, and the panel is Android's own. On Android 11 a bubble without one lets the home screen through, so there it starts as the theme's canvas. A bubble that starts Raft does not show the server list while its server opens (`inBubble`).
- **Files and photos.** The system's pickers open inside the bubble. The bubble stays open under them (`BubbleActivity.awaitsResult`), and messages that arrive meanwhile still notify.
- **Removing notifications.** Android removes a bubble together with its notification, or with the group's summary. The open bubble's notification therefore stays until the bubble closes, also while a bubble starts the app.
- **Pictures** are drawn on Android's canvas (`NativeBubbleArt`): Flutter cannot draw into an image while Raft has no window.
- **The process.** Bubbles do not keep it alive; staying online does. A bubble of a stopped process still opens.
- **No banner first.** In the background the count's quiet notification (`raft_unread_v1`) can come a second or two before the alert, under the same id. System UI then applies the alert's importance to the quiet one before it has the alert itself, and showed a banner for half a second. `NativeBubbleBridge` therefore removes a quiet notification before it posts the bubble's.

## iOS: periodic refresh

The rest of this page describes iOS BGAppRefresh and the shared polling code (also used by the desktop notifier).

iOS BGAppRefresh periodically fetches authenticated unread Activity and issues local notifications. Socket notifications remain the live path. This does not register FCM, APNs or UnifiedPush.

The shared code is in `apps/raft_flutter/lib/platform/background_inbox.dart` and `background_notifications.dart`. Enable System notifications for the current account/workspace. One periodic task has the identifier `app.raft.raft_flutter.inbox_refresh`; its input contains no credentials. Tokens remain in SecureSessionStore. A headless engine owns the rotating session only while the UI engine is absent. If the UI exists, the worker delegates to that engine's existing client. UI startup waits for a running headless session owner before reading credentials.

A wake fetches up to 100 latest unread conversations and delivers up to five latest-activity alerts. It does not mark messages read. Account/workspace changes, local opt-out, OS permission, server push preferences, mute/Done/follow projection and current channel/message authority fence delivery. Activation time prevents old-backlog notifications. A bounded persistent ledger and stable OS notification IDs deduplicate Socket and fetch delivery on iOS (Android keeps no ledger: it has no fetch to deduplicate against, and the in-process delivered set covers repeated socket events). Disabling notifications or logging out clears the selected background scope and cancels the job.

Desktop and mobile use the same notification copy. A channel alert is headed
`#channel` with `Sender: message preview` below it; a DM uses the latest
sender's display name, falling back to the conversation name. A thread uses
`#parent-channel · Thread` and the reply sender. Names come from the mounted
`/channels/inbox` projection, without extra directory queries. Missing names
use generic conversation labels, never raw IDs. Titles and bodies are bounded
without splitting Unicode surrogate pairs. Diagnostic notifications are
explicitly titled `Test notification`; the operating system's app identity
remains Raft.

For mentions-only server preferences, a notification requires the projected first personal-mention ID to identify the latest activity. Some current server projections omit that ID. Those ambiguous rows are skipped; this fallback does not claim complete mentions-only delivery.

iOS controls BGAppRefresh timing and may wake infrequently; the interval is not a promise of notification latency. (Earlier Android builds requested a 15-minute WorkManager interval with a network constraint.)

## Counts: app icon badge, notification shade, Activity badge

The in-app Activity badge and the shade follow the accepted Activity window (`SourceActivityUnreadStore`; the server's `totalUnreadCount`, the sum of each listed conversation's `unreadCount`: unread messages of channels, DMs and followed threads, muted and Done rows excluded), which live messages patch in place as on Web's Activity page. The app icon badge is the server's `/servers/unread-summary` Activity count summed over member servers not at level `none`, and nothing else, as Web's `notifications/badge.ts`: no live message adds to it. `AccountActivityUnread` re-reads the summary on arrivals, reads (this device or a `read_state:updated` frame), foreground, notification-level changes and a 30 s interval. `activity_attention.dart` holds the rule.

- **Shade:** one notification per conversation (Activity scope id; a thread is its own conversation), replaced in place by a later message. `NotificationReconciler` removes it as soon as the window shows the conversation read (here, on the Web or another device, mark all read) and removes everything when the total is 0. A conversation the bounded window does not list is left alone.
- **Android launcher badge** is derived from the notifications: each carries `number` = its Activity unread count, and a group summary per server is not counted by launchers. While the app is in the background, unread conversations without a notification get a quiet one (channel `raft_unread_v1`, no sound or pop-up), and what the server's summary counts beyond the listed conversations is one more quiet notification, so the launcher sum is the summary total whenever the listed rows do not exceed it. Mentions-only push mode, a muted server or disabled alerts leave those out; then the icon count is lower than the Activity badge by design.
- **iOS and macOS icon badge** is set explicitly to the summary total (`MacOSDockUnread`, via `app_badge_plus`; iOS needs the badge permission). Nothing can update it while the iOS process is suspended without APNs, which this client does not register for.
- Not covered: Windows removes no toast on read (no per-id removal in the native host) and has no taskbar badge; Linux has no badge.

## iOS setup

The checked-in iOS host was generated with Flutter 3.47.6. It targets iOS 14+, declares `fetch` and the exact permitted identifier, registers background plugins and restores launch handlers before app launch completes under UIScene. Keychain credentials use first-unlock, device-only accessibility; notifications request permission only after the user opts in. Use an HTTPS coordinator origin. Configure signing in Xcode on a Mac.

This is source integration, not an iOS release. Xcode compilation, iOS scheduling, locked-device credentials, OS notification delivery and cold notification navigation have not been verified on this Linux host. Existing native media features also require their own iOS platform acceptance.

## Verification boundary

Focused tests cover unread selection, old/read suppression, persistent deduplication, server/account/workspace boundaries, opt-out and Done races, denied context, retryable delivery, thread identity and cross-engine session ownership. Historical, before the Android worker was removed: actual Android cold-process delivery, a subsequent system-periodic deduplication check, OS notification click, opt-out and logout passed against commit c598e2c on 2026-10-08. See [source-bound native evidence](android-background-evidence.md). iOS native runtime and subsequent UI-source acceptance remain pending.

Sources: [Workmanager setup](https://docs.page/fluttercommunity/flutter_workmanager/quickstart), [Android periodic work](https://developer.android.com/develop/background-work/background-tasks/persistent/getting-started/define-work), and the pinned [Raft server routes](https://github.com/botiverse/raft-source/tree/26f77ef97c40d3d91aa2c5e42b0fd66b8bf39fe6/packages/server/src/routes).
