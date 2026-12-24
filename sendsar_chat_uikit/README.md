# sendsar_chat_uikit

Ready-to-use chat UI for Flutter — built on [`sendsar_chat`](https://pub.dev/packages/sendsar_chat), with voice/video calls via [`sendsar_call`](https://pub.dev/packages/sendsar_call) (LiveKit).

## Install

```yaml
dependencies:
  sendsar_chat_uikit: ^0.6.2
  sendsar_chat: ^0.7.0
```

## Quick start

```dart
import 'package:sendsar_chat_uikit/sendsar_chat_uikit.dart';

SendsarScope(
  config: SendsarConfig(
    fetchSession: () => myBackend.fetchChatSession(),
    debug: false, // set to true to print [sendsar] SDK logs
  ),
  child: SendsarChatShell(
    users: [
      UserDirectoryEntry(id: 'usr_1', displayName: 'Alice'),
    ],
  ),
)
```

Register theme extensions on `MaterialApp` for light/dark support:

```dart
extensions: const [SendsarChatTheme.light],  // or .dark in darkTheme
```

## Unread count

`SendsarChatService` (provided by `SendsarScope`) tracks unread messages in real
time across all rooms (`roomUpdated`, `roomRead`, `roomHistoryCleared`, and
reconnect `roomsSynced`):

```dart
final unreadCount = context.watch<SendsarChatService>().unreadCount;

Badge.count(
  count: unreadCount,
  isLabelVisible: unreadCount > 0,
  child: const Icon(Icons.chat_bubble_outline),
)
```

Also available on `SendsarChatService`:
- `unreadCountForRoom(roomId)` — unread count for a single room
- `unreadByRoom` — unmodifiable `Map<String, int>` of counts per room
- `refreshUnreadCount()` — re-fetch unread counts from the server

## Message actions

The message list ships with a Telegram-style long-press action sheet: quick
emoji reactions, **Pin/Unpin** and **Forward** (any non-deleted message,
with a built-in room picker), and **Edit** / **Delete** for your own messages.
Pinned messages show a pin icon; forwarded messages show a "Forwarded from …" label.

Conversation list and room info expose **Leave group** / **Delete chat** and **Clear
history** (**For me** or **For everyone**, backed by SDK `deleteConversation` /
`clearHistory` with realtime `roomHistoryCleared` sync). Group membership changes
appear as centered system lines; the member list refreshes live.

## Calls

`SendsarChatShell` ships with voice/video calling out of the box: header call
buttons, an in-app call overlay (incoming/outgoing ring, active call video,
minimized chip), call tones, and tappable call-log bubbles for redial.

- State lives in `SendsarCallService` (provided by `SendsarScope`) — use it
  directly if you build custom UI: `startAudioCall`, `startVideoCall`,
  `accept`, `decline`, `hangUp`, `toggleMicrophone`, `toggleCamera`,
  `toggleSpeaker`, plus `callState`, `durationLabel`, and video tracks.
- **Permissions**: calls capture mic/camera. Add `NSMicrophoneUsageDescription`
  / `NSCameraUsageDescription` (iOS) and `RECORD_AUDIO` / `CAMERA` (Android);
  browsers prompt automatically on web.

## Exports

| Category | Symbols |
|----------|---------|
| Setup | `SendsarScope`, `SendsarConfig`, `SendsarSessionService`, `SendsarChatService` |
| Shell | `SendsarChatShell`, `SendsarChatShellState` |
| Widgets | `SendsarConversationList`, `SendsarMessageList`, `SendsarComposer`, `SendsarRoomInfo` |
| Calls | `SendsarCallService`, `SendsarCallOverlay`, `SendsarCallLogBubble`, call tones |
| Theme | `SendsarChatTheme`, `SendsarThemeOverride`, `SendsarConversationListStyle`, `SendsarMessageListStyle` |
| Utils | `resolveRoomLabel`, `formatRelativeTime`, `ComposerTypingController`, … |

## Docs

Full guide, sample app, and BFF setup: [github.com/Sendsar-Chat/sendsar-uikit-flutter](https://github.com/Sendsar-Chat/sendsar-uikit-flutter)

## License

MIT
