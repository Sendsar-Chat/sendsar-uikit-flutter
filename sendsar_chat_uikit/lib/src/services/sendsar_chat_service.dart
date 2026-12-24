import 'dart:async';
import 'dart:typed_data';

import 'package:flutter/widgets.dart';
import 'package:sendsar_chat/sendsar_chat.dart';

import '../utils/room_thread_cache.dart';
import '../widgets/sendsar_chat_shell.dart';
import 'sendsar_session_service.dart';

class SendsarChatService extends ChangeNotifier {
  SendsarChatService(this._session) {
    _session.addListener(_onSessionChanged);
    _onSessionChanged();
  }

  final SendsarSessionService _session;
  SendsarClient? _boundClient;
  final List<VoidCallback> _unsubscribers = [];
  final Map<String, int> _unreadByRoom = {};
  bool _disposed = false;

  /// Key for the shell that [openDirectChat] opens on the next frame.
  final GlobalKey<SendsarChatShellState> directChatShellKey =
      GlobalKey<SendsarChatShellState>();

  /// Total unread messages across all rooms.
  int get unreadCount => _unreadByRoom.values.fold(0, (sum, n) => sum + n);

  /// Unread message count for a single room.
  int unreadCountForRoom(String roomId) => _unreadByRoom[roomId] ?? 0;

  /// Unmodifiable snapshot of unread counts keyed by room ID.
  Map<String, int> get unreadByRoom => Map.unmodifiable(_unreadByRoom);

  /// Re-fetches room unread counts from the server.
  Future<void> refreshUnreadCount() async {
    final client = _session.client;
    if (client == null || !_session.isReady) return;
    try {
      final res = await client.listRooms(const ListRoomsParams(limit: 50));
      if (_disposed || _boundClient != client) return;
      _unreadByRoom
        ..clear()
        ..addEntries(res.rooms.map((r) => MapEntry(r.id, r.unreadCount ?? 0)));
      _notify();
    } catch (_) {}
  }

  void _onSessionChanged() {
    if (_disposed) return;
    final client = _session.client;
    final selfUserId = _session.session?.chatUserId;
    if (!_session.isReady || client == null || selfUserId == null) {
      if (client == null && (_boundClient != null || _unreadByRoom.isNotEmpty)) {
        _unbindClient();
        _unreadByRoom.clear();
        _notify();
      }
      return;
    }
    if (client == _boundClient) return;
    _bindClient(client, selfUserId);
  }

  void _unbindClient() {
    for (final off in _unsubscribers) {
      off();
    }
    _unsubscribers.clear();
    _boundClient = null;
  }

  void _bindClient(SendsarClient client, String selfUserId) {
    _unbindClient();
    _boundClient = client;

    _unsubscribers.addAll([
      client.on<RoomUpdatedEvent>(SocketEvent.roomUpdated, (event) {
        if (_disposed) return;
        if (event.senderId == selfUserId) return;
        if (client.activeRoomId == event.roomId) return;
        _unreadByRoom[event.roomId] = (_unreadByRoom[event.roomId] ?? 0) + 1;
        _notify();
      }),
      client.on<RoomReadEvent>(SocketEvent.roomRead, (event) {
        if (_disposed || event.userId != selfUserId) return;
        if ((_unreadByRoom[event.roomId] ?? 0) == 0) return;
        _unreadByRoom[event.roomId] = 0;
        _notify();
      }),
      client.on<RoomHistoryClearedEvent>(
        SocketEvent.roomHistoryCleared,
        (event) {
          if (_disposed) return;
          if ((_unreadByRoom[event.roomId] ?? 0) == 0) return;
          _unreadByRoom[event.roomId] = 0;
          _notify();
        },
      ),
      client.on<List<RoomSummary>>(SendsarEventMap.roomsSynced, (rooms) {
        if (_disposed) return;
        for (final room in rooms) {
          _unreadByRoom[room.id] = room.unreadCount ?? 0;
        }
        _notify();
      }),
    ]);

    unawaited(refreshUnreadCount());
  }

  void _notify() {
    if (_disposed) return;
    notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    _session.removeListener(_onSessionChanged);
    _unbindClient();
    super.dispose();
  }

  SendsarClient requireClient() {
    final client = _session.client;
    if (client == null) {
      throw StateError('Sendsar client is not connected');
    }
    return client;
  }

  Future<RoomsResponse> listRooms([
    ListRoomsParams params = const ListRoomsParams(),
  ]) async {
    final result = await requireClient().listRooms(params);
    if (!_disposed) {
      for (final room in result.rooms) {
        _unreadByRoom[room.id] = room.unreadCount ?? 0;
      }
      _notify();
    }
    return result;
  }

  Future<RoomDetail> getRoom(String roomId) => requireClient().getRoom(roomId);

  Future<RoomDetail> addParticipant(String roomId, AddParticipantParams params) =>
      requireClient().addParticipant(roomId, params);

  Future<RoomDetail> removeParticipant(
    String roomId,
    String userId, [
    RemoveParticipantParams params = const RemoveParticipantParams(),
  ]) =>
      requireClient().removeParticipant(roomId, userId, params);

  Future<DeleteConversationResult> deleteConversation(String roomId) async {
    final result = await requireClient().deleteConversation(roomId);
    clearCachedRoomThread(roomId);
    if (_unreadByRoom.remove(roomId) != null) {
      _notify();
    }
    return result;
  }

  Future<ClearHistoryResult> clearHistory(
    String roomId, {
    String scope = 'me',
  }) async {
    final result = await requireClient().clearHistory(roomId, scope: scope);
    clearCachedRoomThread(roomId);
    if ((_unreadByRoom[roomId] ?? 0) != 0) {
      _unreadByRoom[roomId] = 0;
      _notify();
    }
    return result;
  }

  Future<MessagesResponse> getMessages(
    String roomId, [
    ListMessagesParams params = const ListMessagesParams(),
  ]) =>
      requireClient().getMessages(roomId, params);

  Future<Message> sendMessage(String roomId, SendMessageParams params) =>
      requireClient().sendMessage(roomId, params);

  Future<Message> updateMessage(
    String roomId,
    String messageId,
    UpdateMessageParams params,
  ) =>
      requireClient().updateMessage(roomId, messageId, params);

  Future<Message> deleteMessage(String roomId, String messageId) =>
      requireClient().deleteMessage(roomId, messageId);

  Future<Message> toggleReaction(
    String roomId,
    String messageId,
    ToggleReactionParams params,
  ) =>
      requireClient().toggleReaction(roomId, messageId, params);

  Future<Message> pinMessage(String roomId, String messageId) =>
      requireClient().pinMessage(roomId, messageId);

  Future<Message> unpinMessage(String roomId, String messageId) =>
      requireClient().unpinMessage(roomId, messageId);

  Future<List<Message>> getPinnedMessages(String roomId) =>
      requireClient().getPinnedMessages(roomId);

  Future<List<Message>> forwardMessage(
    String roomId,
    String messageId,
    List<String> targetRoomIds,
  ) =>
      requireClient().forwardMessage(
        roomId,
        messageId,
        ForwardMessageParams(targetRoomIds: targetRoomIds),
      );

  Future<UploadFileResult> uploadFile(
    String roomId, {
    required List<int> bytes,
    required String filename,
    required String mediaType,
  }) =>
      requireClient().uploadFile(
        UploadFileParams(
          bytes: Uint8List.fromList(bytes),
          filename: filename,
          mediaType: mediaType,
          roomId: roomId,
        ),
      );

  /// Upload a file and send it as a message. Optional [text] is a caption
  /// attached in the same message (parity with Angular UI Kit).
  Future<Message> sendFileMessage(
    String roomId, {
    required List<int> bytes,
    required String filename,
    required String mediaType,
    String? text,
    String? clientMessageId,
    String? parentMessageId,
    String? senderId,
  }) async {
    final caption = text?.trim();
    if (caption == null || caption.isEmpty) {
      return requireClient().sendFileMessage(
        roomId,
        bytes: Uint8List.fromList(bytes),
        filename: filename,
        mediaType: mediaType,
        clientMessageId: clientMessageId,
        parentMessageId: parentMessageId,
        senderId: senderId,
      );
    }

    final uploaded = await uploadFile(
      roomId,
      bytes: bytes,
      filename: filename,
      mediaType: mediaType,
    );
    return sendMessage(
      roomId,
      SendMessageParams(
        senderId: senderId,
        clientMessageId: clientMessageId,
        parentMessageId: parentMessageId,
        parts: [
          MessagePart(
            type: 'file',
            uploadId: uploaded.uploadId,
            mediaType: uploaded.mediaType,
            filename: uploaded.filename,
          ),
          MessagePart(type: 'text', text: caption),
        ],
      ),
    );
  }

  /// Find or create a direct room between the signed-in user and [peerId].
  ///
  /// [selfId] defaults to the connected session user. Throws when that user
  /// is [peerId]. Opens the room in [directChatShellKey] on the next frame.
  Future<RoomDetail> openDirectChat({
    required String peerId,
    String? peerName,
    String? selfId,
  }) async {
    final id = (selfId ?? _session.session?.chatUserId)?.trim() ?? '';
    if (id.isEmpty) {
      throw StateError('Sendsar client is not connected');
    }
    if (id == peerId) {
      throw StateError('Cannot open a direct chat with yourself');
    }
    final room = await ensureDirectMessage(
      selfId: id,
      peerId: peerId,
      peerName: peerName,
    );
    final title = peerName;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      directChatShellKey.currentState?.openRoom(room.id, title: title);
    });
    return room;
  }

  /// Find the direct room for [selfId] and [peerId], or create it.
  ///
  /// Uses [SendsarClient.createRoom] with a stable sorted `externalId`
  /// (`dm:<a>:<b>`). Peers must already exist (minted or upserted).
  Future<RoomDetail> ensureDirectMessage({
    required String selfId,
    required String peerId,
    String? peerName,
    String customType = 'demo_dm',
    String appCode = 'demo',
  }) {
    final ids = [selfId, peerId]..sort();
    return requireClient().createRoom(
      CreateRoomParams(
        externalId: 'dm:${ids[0]}:${ids[1]}',
        customType: customType,
        name: peerName,
        participants: [
          CreateRoomParticipant(id: selfId, appCode: appCode),
          CreateRoomParticipant(
            id: peerId,
            appCode: appCode,
            username: peerName,
          ),
        ],
      ),
    );
  }

  /// Create a named group that includes [selfId] and [memberIds].
  ///
  /// Uses [SendsarClient.createRoom]. Every participant must already exist.
  Future<RoomDetail> ensureGroup({
    required String selfId,
    required String name,
    required List<String> memberIds,
    Map<String, String> displayNames = const {},
    String customType = 'demo_group',
    String appCode = 'demo',
  }) {
    final ids = <String>{selfId, ...memberIds}.toList();
    return requireClient().createRoom(
      CreateRoomParams(
        name: name,
        customType: customType,
        participants: [
          for (final id in ids)
            CreateRoomParticipant(
              id: id,
              appCode: appCode,
              username: displayNames[id],
            ),
        ],
      ),
    );
  }
}
