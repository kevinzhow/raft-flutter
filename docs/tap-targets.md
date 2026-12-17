# Tap targets

Scope: every container that renders a message (or a list of messages) and every
element Web makes interactive inside it, compared with Web `v1.21.2-source.1`
(`packages/web/src`, read only).

Bug class (Kevin, 2026-10-12: "in Activity, clicking Cindy's reply card below a
message does nothing"): a tap whose handler runs, writes its target, and the
container never renders it. In the reported case the "N replies" card called
`openThread`, the location gained `?thread=c1:parent`, `w.threadParent` loaded,
and no column showed it.

## Root cause of the reported case

`workspace_view.dart` decided the thread side panel with
`route == 'chat' && location.thread != null`, and the profile side panel with
`route == 'chat' || 'home'`. The Activity / Search master-detail preview
(`route == 'activity'` / `'search'`, content slot `open=channel:X`) is a message
timeline too, but it was never given a thread or profile column. Web
`RightPanel` (`MainLayout.tsx` 1340-1391) hosts both in column 4 beside a
channel / DM detail on `/activity` and `/search` (a thread detail is column 3
itself and gets no second thread; the profile still opens in column 4).

So on Activity and Search previews, desktop (1280) and foldable (816), these
were silent no-ops: inline thread card, replies badge, hover "Reply in
thread", sender avatar, `@mention` (profile panel), in both channel previews
and thread previews.

Fix: `DesktopNavigationPolicy.sidePanels` (one table: which route hosts which
location-driven panel) feeds both the slot computation and Escape
(`workspace_view.dart`), and the thread / profile column are now rendered on
the content routes.

## Mechanism

1. One table decides hosting. `DesktopNavigationPolicy.sidePanels(route, wide,
   location, target)` is the only place that says which routes render
   `?thread=` / `?profile=`. Escape closes column 4 (profile, then thread)
   before the column-3 detail (Web order).
2. Hosts must state their handlers. `RaftChatView` (`onTask`, `onViewBilling`),
   `ConversationPanel` (`onMessageTask`, `onViewBilling`,
   `onOpenChannelSettings`), `SourceTaskSurface` / `WorkspaceTaskHost`
   (`onTask`, `onViewBilling`) keep
   optional parameters (previews and unit tests build bare timelines), but
   `test/tap_target_registry_test.dart` fails when any call in `lib/` omits one.
   `null` is an explicit decision and always renders the affordance inert or
   hidden, never dead: a task chip without `onTask` is painted disabled (it used
   to open the thread, a wrong target), the plan / archived banners drop their
   link (they used to run `() {}`).
3. A registry lists every container. `lib/data/tap_target_registry.dart` names
   each `lib/` file that builds `RaftChatView`, `RaftMessageTile`,
   `RaftInlineThreadSurface`, `RaftThreadRepliesBadge`, `RaftConversationCard`
   or `RaftSearchResultSurface` and the test that taps it. A new file that builds
   one without being listed fails the static test.
4. A matrix test taps. `test/tap_target_matrix_test.dart` mounts the real
   `WorkspaceView` for each host in the registry, taps each element and asserts
   a visible effect (panel on screen with the location slot, location change,
   task slot, request, dialog route). A tap that changes nothing fails, and a
   location slot (`?thread=`, `?profile=`) with no panel on screen fails in
   every cell regardless of the expected effect. Known gaps are asserted as
   no-ops so fixing one fails its cell and forces this page to be updated.

Run: `tool/flutter test test/tap_target_matrix_test.dart test/tap_target_registry_test.dart`.
After editing the registry: `UPDATE_TAP_DOCS=1 tool/flutter test
test/tap_target_registry_test.dart` regenerates the block below.

### Component wiring

Record each entry point that changes the action handler, placement or return
behavior. Identify the actual control, the typed target, the host that
receives the action, the visible result and what close or Back restores.
Include permission and unavailable states. An avatar can belong to its row's
action, open a separate profile, or be display only. Its semantics should match.

A shared widget displays the affordance and emits the action. The app adapter
supplies the action handler and the host displays its result. If a surface
borrows a discussion controller for data, identify the owner of navigation
separately. Layout width decides placement and input mode decides gestures.

In the mounted test, enter through the real route and operate the actual
control. Assert the destination and exact identity on screen. For an in-place
action, assert the intended target and observable update. Exercise close or
Back and check any retained selection, content and focus named in the contract.
Use the existing navigation and close registries when they already cover a
part of the contract. Platform-specific gestures and system handoffs use the
existing native verification path.

### Apps navigation

The desktop rail Apps button and the phone server popover Apps cell visit
`RaftRoute.apps` in the current server. The phone cell closes the popover
before pushing the Apps page. Back returns to the source route and restores
focus to the server tab on the phone. Desktop Forward reopens the Apps page.
The bell's permission-update action opens this route with
`permission_updates=1` and shows the first pending installed app's review.
The review dot follows the current server's pending admin review state.
The Installed card's Review permissions button opens the same detail dialog
for that app. Closing the dialog returns to Installed. Approving the update
refreshes both the bell count and the Apps dot, and removes the button when
the app has no pending permissions. View profile closes the installed app
dialog and opens the bot's profile in the workspace. Closing the profile
returns to Apps. Guests keep their own link-preview choices in Settings → Apps.
`mobile_server_tab_test.dart`, `apps_permission_notice_test.dart` and
`apps_route_links_test.dart` exercise the mounted entry points.

In Login with Raft, the App details card opens the app homepage in the
system browser when the lookup provides an HTTP(S) homepage. Consent stays
open on the same account or server selection when the person returns.
`human_login_account_mode_test.dart` exercises the homepage action and
checks that it sends no install or authorization request.

### Task conversation details

The task header opens Following agents from its button. Task actions carries
the entry when the header runs out of space. Selecting a follower opens their profile inside the
task dialog. Closing that profile, pressing Escape, or using system Back
returns to the same task. Inline task detail uses the workspace profile host.

On the Tasks route, a desktop task opens with its properties pinned above the
conversation. Expand widens the task column while keeping the list, reading
position, and draft. Activate the control again or press Escape in the detail
column to restore the previous width. On a compact Tasks page the properties
scroll with the discussion. Once they scroll away, the bar's summary opens them
in a panel without moving the discussion. System Back dismisses that panel first.

On touch, the Tasks head routes taps near the assigned-person badge to the
Assignee picker. Visible neighbouring controls retain priority. Dismiss the
picker to return to the same task, then use Back or close to return to the list.

Activity and Search task pages keep their details toggle. It opens the
properties panel on compact pages and collapses or restores the pinned
properties in a wide detail slot. The task's Back or close control returns to
the originating surface. Legacy tasks and tasks without loaded properties have
no details toggle.

### Compact Artifact comment composer

The compact comment box houses Add image, Save draft and Send. Add image opens
the image picker and returns to the same composer with the words intact and
the selected image shown. Save draft stores the comment privately in the
current Artifact review. Send posts to the current Artifact discussion and
shows the comment there. The comment capability gates the box, and Save draft
requires a loaded review. Closing the comments returns to the Viewer.
The Viewer More menu offers **Comment on this file** when the displayed file
can be commented on. It opens the same composer and names the file. Send and
Save draft apply to that file. Back returns to More. Opening **Comments**
opens the whole-Artifact composer.

### Search rows

The Search everywhere row sends the current query from scoped Search to the
workspace's Search tab. The scoped page's Back control restores its source
conversation. The Artifact result row sends its validated target and summary
to the existing viewer. The viewer's Close control returns to Search with the
result still present. Search only renders Artifact rows when the app is
enabled and the result belongs to the current search authority.

The Channel filter opens the channel combobox beside its trigger through
`RaftPopoverAnchor`. Choosing a channel applies the Search filter and closes the
popup. Escape and outside taps dismiss it with the query and results still visible.

### Adding a container

1. Build it, passing every handler it has (`null` where it has none).
2. Add a `TapContainer` (and a `TapHost` when it is a new mounted shape, plus
   its setup in `mount()` of the matrix test).
3. Regenerate this page. A container with no honest tap test is not accepted.

## Before / after

Before the fix, the matrix failed 20 cells, all in the Activity and Search
previews: `inlineThreadCard`, `repliesBadge`, `toolbarReply`, `avatar`,
`mention` on `activity-1280`, `activity-816`, `search-1280`, `search-816` (the
reply entry points) and `avatar` / `mention` on `activity-thread-1280` and
`activity-thread-816` (profile). The Chat hosts (1280, 390, thread panel)
passed: they were the only hosts with column 4.

## Sweep: container x element, Flutter vs Web

Status: OK = same as Web; FIXED = dead or wrong before this change; GAP = Web
has it and Flutter does not (recorded, not fixed here); SAME = Web behaves the
same way (including "inert").

| Container | Element | Flutter | Web | Status |
|---|---|---|---|---|
| Chat main (desktop, phone) | Inline thread card, replies badge | Thread panel (column 4 / folded overlay / phone page) | `closeProfile`, `openThread` | OK (matrix) |
| Chat main | Hover toolbar: reply, react, save | Thread panel, picker, save request (pointer only; hidden on touch) | same | OK (matrix, `chat_message_affordances_test`) |
| Chat main | Avatar, `@mention` | Profile panel; the hover card heading is wired to `openProfile(agent, activity)` | `openProfile` | OK (matrix) |
| Chat main | Sender name | Inserts `@name` into the composer | same | OK (`chat_message_affordances_test`) |
| Chat main | `#channel` link | Opens the channel | `nav.toChannel` | OK (matrix) |
| Chat main | Message / thread link, permalink chip, quoted card | `jumpToMessage` / `openThreadIdentity` (leaves Activity / Search, as Web) | `toMessage` + `openThread` | OK (`message_presentation_test`, `quoted_message_preview_test`) |
| Joined channel timeline | Verified whole-message quote chip | Reveals the original in the selected channel. An unavailable target keeps the conversation open and shows a toast. | `jumpToQuotedMessage` | `mounted_message_navigation_test` |
| Chat main | Inline `#N` task reference | Task slot (`?task=`) | `onOpenTaskRef` -> task modal | FIXED (was a read-only dialog with "Open message") |
| Chat main and agent Activity | `#channel:#N` and `dm:@peer:#N` | Resolves the task number in the named conversation, closes the profile, and opens the task slot. A legacy task closes the thread and opens in its conversation's Tasks tab. Back from the legacy task returns to that Tasks tab. | `openTaskByChannelNumber` | Covered by `use_ref_navigation_message_reference_patterns_test` and `agent_activity_task_open_test`. |
| Chat main | Linked task chip | Task slot | task modal | OK (matrix); FIXED for hosts without a task slot (opened the thread, wrong target; now painted disabled) |
| Chat main | Reaction chip | Toggles the reaction | same | OK (matrix) |
| Chat main | Attachment chip | Preview dialog / lightbox | same | OK (matrix) |
| Chat main | Plan / archived / joint-locked banner links | Billing page / channel settings | same | FIXED where the host passed nothing (task discussion: `() {}`); hidden now |
| Channel settings | Return to Channel beside unfinished uploads | Dismisses Settings through the unsaved changes prompt when needed and reveals the existing conversation | `ChannelSettings.guardedClose` | `channel_settings_uploads_test` |
| Channel members | Add member as a guest | Opens Connect your servers and its new server step | same | Back from the new server step returns to the connection choices. A completed connection closes the dialog. |
| External invite dialog | Connect your servers in a public channel | Opens the connection dialog with the privacy consequence or permission notice | same | Back returns to the email draft and restores focus to the link. Successful connection closes both dialogs. |
| External invite action card | Invite people, Connect servers or Decline | Opens the appropriate dialog or declines the card in place | same | Closing a dialog returns to the card. The card is marked handled after a successful invite or connection. |
| Chat main, touch | Tap on the row body | Nothing (SelectionArea owns the tap) | Opens the thread (`handleMobileTap`) | GAP (see below) |
| Thread panel (chat route) | Avatar, `@mention` | Profile panel | `openProfile(..., "thread")` | OK (matrix) |
| Thread panel | Reply actions, badge, inline card | Absent | `hideThreadActions` | SAME |
| Resolved ordinary thread panel | Quote a reply or the displayed parent | Inserts an authoring chip into the thread draft and focuses its reply field | `quoteSelectedText` | `message_menu_v124_test` |
| Ordinary thread in a joined public or private channel | Verified received quote chip | Reveals the displayed root or a reply while keeping the thread open. A rejected context keeps the visible replies in place and shows an unavailable toast. | `useThreadLocalQuoteJump` / `jumpToQuotedMessage` | `thread_received_quote_test` |
| Activity channel / DM preview, desktop 1280 and foldable 816 | Inline thread card, replies badge, toolbar reply | `?thread=` written, nothing shown | Thread in column 4 | FIXED |
| Activity channel / DM preview | Avatar, `@mention` | `?profile=` written, nothing shown | Profile in column 4 | FIXED |
| Activity channel / DM preview | `#channel`, task chip, `#N`, reaction, attachment | As Chat main | same | OK (matrix) |
| Activity thread preview (thread is column 3) | Avatar, `@mention` | `?profile=` written, nothing shown | Profile in column 4 | FIXED |
| Search channel / DM preview | all of the above | same as Activity channel preview | same | FIXED / OK (matrix) |
| Search thread preview | Avatar, `@mention` | same as Activity thread preview | same | FIXED (same code path, matrix covers Activity) |
| Activity Artifact on the first All page | Swipe or menu Done, then toast Undo | Hide the row immediately. Undo waits for Done and refreshes the current inbox without restoring old unread counts. Dismissing the toast keeps Done. | `ActivityUndo.done` | `activity_object_undo_test`, `activity_list_more_w24_test` |
| Activity list rows | Row, same-row double click, done, menu | Preview / canonical / done / menu | `handleActivate` | OK (`activity_*` tests) |
| Search result rows | Row, double click | Preview / chat | `handleMessageResultClick` | OK (`desktop_preview_single_location_test`, matrix setup) |
| Saved rows | Row, bookmark button, context menu | Opens the message (thread rows via `canonicalTarget`), removes, menu | `openSavedEntry`, `unsave` | OK (matrix) |
| Docked Tasks / Files headers | Expand / Restore, More actions, drag grip | Expand the column and show neighboring sections as headers. Restore or Escape recovers the saved layout. Move left / right and dropping the grip save the new dock. | `ChannelSideArea`, `ChannelSideStore.moveSection` | `channel_side_drag_test.dart` |
| Task discussion (modal / page) | Avatar, `@mention` | Profile panel on the route under the modal | profile panel mounts under the modal (`closeTaskModal` not called) | SAME |
| Task discussion | Inline `#N` | Swaps the task through the host | swaps the modal's task | FIXED (was a dialog) |
| Task discussion | Billing banner link | Billing page | `nav.toSettings("billing")` | FIXED (was `() {}`) |
| Public server (read-only) | Replies badge | Read-only thread panel | `onOpenThread` -> `openPublicThread` | OK (`public_server_view_test`) |
| Public server | `#channel` link | Selects the public channel | `selectPublicChannel` | OK |
| Public server | Avatar, name, `@mention`, thread / message / task refs, reactions | Inert | inert (`readOnlyProjection`) | SAME |
| Forward composer preview | Content, "View all" | Expands in place | same (source label inert without `onOpenSource`) | OK |
| Forwarded bundle in a message | Source label | Opens the original message, thread or task reply when its public source is readable | Opens readable message and thread sources | FIXED (forwarded source navigation tests) |
| Agent profile, activity tab | `#channel` / thread / `dm:` tokens | Plain text | RefText chips navigate | GAP (missing element, not a dead tap) |
| Appearance sample, exported image | all | Inert | n/a | SAME (inert by design) |
| Phone pages | Thread, profile | Pages over the chat (`chat-390` host) | mobile detail routes | OK (matrix) |

Counts: 34 rows. FIXED 11 (every Activity and Search preview
reply entry point and profile entry point, the inline `#N` reference, the task
chip fallback, the dead banner links, and the task discussion's `#N` and billing
link, and forwarded sources); GAP 2 (touch row tap and agent activity ref
chips). The rest are OK or SAME.

## Left unfixed

* Touch row tap. Web opens the thread when a message row is tapped on a device
  without hover. Flutter's message text sits in a `SelectionArea`; its tap
  recognizer is deeper than the row's, wins the arena, and a row-level `onTap`
  only fires on the margins. The cell is a `knownGap` (asserts no change). Needs
  a design decision (selection vs tap) and device proof (AGENTS.md: device fixes
  need device proof); phone routing is also being changed on
  `cindy/fold-routing`.
* Agent activity reference chips are still absent from Flutter.

## Generated matrix

<!-- tap-matrix:start -->
| Element | chat-1280 | chat-390 | chat-thread-1280 | activity-1280 | activity-816 | activity-thread-1280 | activity-thread-816 | search-1280 | search-816 |
|---|---|---|---|---|---|---|---|---|---|
| Inline thread card ("N replies") | thread panel | thread panel | - | thread panel | thread panel | - | - | thread panel | thread panel |
| Thread replies badge | thread panel | thread panel | - | thread panel | thread panel | - | - | thread panel | thread panel |
| Hover toolbar: Reply in thread (pointer) | thread panel | - | - | thread panel | - | - | - | thread panel | - |
| Row body tap (touch) | - | GAP: no-op | - | - | GAP: no-op | - | - | - | GAP: no-op |
| Sender avatar | profile panel | profile panel | profile panel | profile panel | profile panel | profile panel | profile panel | profile panel | profile panel |
| @mention link | profile panel | profile panel | profile panel | profile panel | profile panel | profile panel | profile panel | profile panel | profile panel |
| #channel link | opens channel | opens channel | - | opens channel | opens channel | - | - | opens channel | opens channel |
| Inline #N task reference | task slot | task slot | - | task slot | task slot | - | - | task slot | task slot |
| Linked task chip | task slot | task slot | - | task slot | task slot | - | - | task slot | task slot |
| Reaction chip | request | request | - | request | request | - | - | request | request |
| Attachment chip | dialog | dialog | - | dialog | dialog | - | - | dialog | dialog |

| Host | Surface | Width |
|---|---|---|
| `chat-1280` | Chat, desktop 1280 | 1280 |
| `chat-390` | Chat, phone 390 | 390 |
| `chat-thread-1280` | Chat thread panel, desktop 1280 | 1280 |
| `activity-1280` | Activity channel preview, desktop 1280 | 1280 |
| `activity-816` | Activity channel preview, foldable 816 (touch) | 816 |
| `activity-thread-1280` | Activity thread preview, desktop 1280 | 1280 |
| `activity-thread-816` | Activity thread preview, foldable 816 (touch) | 816 |
| `search-1280` | Search channel preview, desktop 1280 | 1280 |
| `search-816` | Search channel preview, foldable 816 (touch) | 816 |

| In-place opener | Width | Opens | Address | Web |
|---|---|---|---|---|
| Activity Artifact object row (`activity-artifact-row`) | 1280 | beside | `?artifact=` | ArtifactContentSlot beside the list (useThreadsInboxOpen.ts:117) |
| Search app hit (Artifacts group) (`search-artifact-hit`) | 1280 | beside | `?artifact=` | Beside the results (useSearchResultActions.ts:429) |
| Quick switcher Artifact hit (`quick-switcher-artifact-hit`) | 1280 | beside | `?artifact=` | Search page beside its results (useSearchResultActions.ts:395-427) |
| Message Artifact card, channel chat (`message-artifact-card`) | 1280 | beside | - | Beside the conversation (openArtifactInPlace.ts:26-33) |
| Artifact link in the message text, channel chat (`message-artifact-chip`) | 1280 | beside | - | Beside the conversation (openArtifactOnPlainClick) |
| Message Artifact card, thread Activity opened (`thread-artifact-card`) | 1280 | beside | `?artifact=` | The shell's column beside the main area (ShellArtifactHost.tsx) |

| Container | File | Builds | Taps asserted in |
|---|---|---|---|
| message-timeline | `lib/features/chat_view.dart` | RaftMessageTile, RaftInlineThreadSurface, RaftThreadRepliesBadge | tap_target_matrix_test.dart (every host) |
| message-timeline-preview | `lib/features/chat_timeline_semantics.dart` | RaftMessageTile | chat_timeline_reuse_test.dart (touch row link opens its confirmation) |
| workspace-hosts | `lib/features/workspace_view.dart` | RaftChatView | tap_target_matrix_test.dart (thread panel, Activity / Search detail) |
| channel-panel | `lib/features/conversation_panel.dart` | RaftChatView | tap_target_matrix_test.dart (chat, Activity, Search hosts) |
| task-discussion | `lib/features/task_surface.dart` | RaftChatView | task_discussion_navigation_test.dart (mounted profiles and links) |
| workspace-tab-hosts | `lib/workspace/workspace_content_host.dart` | RaftChatView | workspace_real_hosts_test.dart (tab conversations open tasks as tabs and billing in settings) |
| public-server | `lib/features/public_server_view.dart` | RaftMessageTile, RaftThreadRepliesBadge | public_server_view_test.dart (reply badge opens the thread) |
| activity-saved-rows | `lib/features/saved_page_rows.dart` | RaftConversationCard | tap_target_matrix_test.dart (Saved rows); saved_page_w24_test.dart |
| search-rows | `lib/features/search_entity_row.dart` | RaftSearchResultSurface | desktop_preview_single_location_test.dart |
| search-everywhere | `lib/features/search_sections.dart` | RaftSearchResultSurface | channel_search_keep_test.dart |
| search-artifact-rows | `lib/features/search_app_results.dart` | RaftSearchResultSurface | search_app_groups_test.dart |
| image-export | `lib/features/message_image_export.dart` | RaftMessageTile | inert by design: off-screen render for the exported image |
| appearance-sample | `lib/features/appearance_section.dart` | RaftMessageTile | inert by design: static sample row in Appearance settings |
<!-- tap-matrix:end -->
