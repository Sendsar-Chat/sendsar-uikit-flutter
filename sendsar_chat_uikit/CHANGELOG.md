## 0.6.5

### Fixes
- Fixed 1:1 DM header title showing the same name on both devices: `resolveRoomLabel` now resolves the peer's display name from `users` before falling back to `room.name`, and `ensureDirectMessage` no longer writes `peerName` to the shared `rooms.name` field.

### Dependencies
- Updated `sendsar_chat` to `^0.7.1`.

## 0.6.2

### Features
- Live unread count tracking on `SendsarChatService` (`unreadCount`, `unreadCountForRoom`, `unreadByRoom`, `refreshUnreadCount`), automatically wired via `SendsarScope` (`ChangeNotifierProvider<SendsarChatService>`).
- **Clear history** in `SendsarRoomInfo` now supports **For me** (`scope: 'me'`) and **For everyone** (`scope: 'everyone'`) with realtime `SocketEvent.roomHistoryCleared` handling in `SendsarChatShell`.
- Added `SendsarConfig.debug` (default `false`) to toggle `[sendsar]` SDK debug logs via `SendsarClient.setDebug`.

### Fixes
- Re-provided `SendsarSessionService`, `SendsarChatService`, and `SendsarChatTheme` inside the mobile `SendsarRoomInfo` modal bottom sheet so it works when `SendsarScope` is mounted below `MaterialApp`.
- Invalidated the in-memory room thread cache and sidebar backfill on clear history / delete conversation so cleared messages disappear immediately without restarting the app.
- Fixed double-pop on mobile when deleting a conversation from `SendsarRoomInfo`.

### Dependencies
- Updated `sendsar_chat` to `^0.7.0` and `sendsar_call` to `^0.2.4` (removed `dependency_overrides`).

## 0.6.1

### Features
- Voice messages in the composer and thread (`SendsarVoiceMessage`).
- Location share UI (`SendsarLocationMap`) and location message parts.
- Direct open-chat helpers on `SendsarChatService`.
- Expanded reaction set on long-press.
- Forward flow improvements in the shell / message list.

### UX
- Safe-area handling in `SendsarChatShell`.
- Voice/video call header actions temporarily disabled (commented out) pending call UX polish.

### Dependencies
- Requires `sendsar_chat` `^0.6.3` (`createRoom`; override for `sendsar_call` compatibility).

## 0.6.0

### Breaking
- Aligns package version with `sendsar_chat` `^0.6.0`.

## 0.4.0

### Features
- **Pin and forward messages** (requires `sendsar_chat` ^0.3.0):
  - Long-press action sheet gains **Pin/Unpin** and **Forward** for any non-deleted message.
  - Forward opens a room-picker bottom sheet (rooms from `listRooms`, current room excluded).
  - Pinned messages show a pin icon beside the bubble; forwarded messages show a "Forwarded" label inside the bubble.
  - `SendsarChatService`: new `pinMessage`, `unpinMessage`, `getPinnedMessages`, `forwardMessage` wrappers.

## 0.3.0

### Features
- Voice/video calls — parity with sendsar-uikit-angular, built on `sendsar_chat` 0.2.0 + `sendsar_call` 0.2.0 (LiveKit):
  - `SendsarCallService` (registered by `SendsarScope`): call state, early-invite buffering, mic/camera/speaker toggles, live duration timer.
  - `SendsarCallOverlay`: incoming/outgoing ring, active call with remote video + local PiP (`VideoTrackRenderer`), minimized chip, controls, error text.
  - Synthesized call tones (ringback, ringtone, end beep) via `audioplayers` — no bundled assets.
  - `SendsarCallLogBubble` + call-log (`data-call`) rows in the message list with tap-to-redial; viewer-aware call previews in inbox/thread (`formatCallLogPreview`).
  - Shell header voice/video call buttons wired.
  - Mobile-first call UX: on narrow layouts the shell pushes `SendsarCallScreen` as a full-screen page (system back minimizes, never hangs up) and shows a Telegram-style `SendsarOngoingCallBar` while the call runs in the background; wide layouts keep the floating `SendsarCallOverlay` card.

### UX
- Conversation list stays fresh in realtime: rows use the latest `new-message` event (preview + timestamp, including call logs) when the server room list is stale, and the sidebar reloads after a call ends.

### Breaking
- Requires Dart `^3.6.0` / Flutter `>=3.27.0`; `sendsar_chat` `^0.2.0` and new `sendsar_call` `^0.2.0` dependencies.
- `messagePreview` gained an optional `selfUserId` named parameter (viewer-specific call previews).

## 0.2.1

### UX
- Message list caches threads in memory when switching conversations (no loading flash on revisit).
- Uses `createRoomSubscription` `nextCursor` — one history fetch per open (requires `sendsar_chat` ≥ 0.1.3).

## 0.2.0

### Features
- `SendsarChatTheme` light/dark tokens (follows `MaterialApp` brightness).
- Unread badges on conversation rows.
- `cached_network_image` for attachment previews.
- Noto animated emoji in message bubbles (`animatedEmoji` on `SendsarConfig`).
- Customization: `SendsarConversationListStyle`, `SendsarMessageListStyle`, `itemBuilder` / `conversationItemBuilder`, `bubbleBuilder` / `messageBubbleBuilder`.
- Mobile room details bottom sheet.

### UX
- Composer: bordered input box, toolbar row (emoji + attach + send aligned).
- Messages: Telegram-style long-press action sheet for react / edit / delete.
- Read receipts inside message bubbles; reaction pills only when reactions exist.

### Tests
- Utils tests for format time, room labels, emoji segments, Noto URLs.

## 0.1.0

- Initial release: `SendsarScope`, session/chat services, and chat shell widgets mirroring sendsar-uikit-angular.
