import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:sendsar_chat/sendsar_chat.dart';

import '../config/sendsar_config.dart';

class SendsarSessionService extends ChangeNotifier {
  SendsarSessionService(this._config) {
    _manager = createSessionManager(
      CreateSessionManagerOptions(
        fetchSession: _config.fetchSession,
        refreshBeforeExpiryMs:
            _config.refreshBeforeExpiryMs ?? defaultRefreshBeforeExpiryMs,
        onStateChange: _onStateChange,
      ),
    );
    _state = _manager.getState();
  }

  final SendsarConfig _config;
  late final SessionManager _manager;
  late SessionManagerState _state;
  bool _callsEnabled = false;
  CallType _defaultCallType = 'audio';
  int _maxCallParticipants = 8;
  int _ringTimeoutSeconds = 45;
  String? _settingsLoadedForToken;
  bool _disposed = false;

  SessionManagerState get state => _state;
  SendsarClient? get client => _state.client;
  SessionResponse? get session => _state.session;
  bool get isReady => _state.status == 'ready';

  /// Whether voice/video calls are enabled for this tenant (`calls.enabled`
  /// from `GET /v1/tenant/settings`).
  bool get callsEnabled => _callsEnabled;

  /// Tenant's preferred default call type (`calls.defaultType`: `'audio'` or
  /// `'video'` from `GET /v1/tenant/settings`).
  CallType get defaultCallType => _defaultCallType;

  /// Maximum participants allowed in a call (`calls.maxParticipants` from
  /// `GET /v1/tenant/settings`, 2–32).
  int get maxCallParticipants => _maxCallParticipants;

  /// Seconds a call can ring before timing out (`calls.ringTimeoutSeconds`
  /// from `GET /v1/tenant/settings`, 15–120).
  int get ringTimeoutSeconds => _ringTimeoutSeconds;

  Future<void> start() => _manager.start();
  Future<void> stop() => _manager.stop();
  Future<void> restart() => _manager.restart();

  /// Fetches tenant settings (`GET /v1/tenant/settings`) and updates
  /// [callsEnabled]. Safe to call whenever the session is ready.
  Future<void> refreshTenantSettings() async {
    final current = _state.session;
    if (_disposed || current == null) return;
    final apiUrl = normalizeApiUrl(current.apiUrl);
    if (apiUrl.isEmpty || current.token.isEmpty) return;

    try {
      final response = await http.get(
        Uri.parse('$apiUrl/tenant/settings'),
        headers: {
          'Accept': 'application/json',
          'Authorization': 'Bearer ${current.token}',
        },
      );
      if (_disposed || response.statusCode < 200 || response.statusCode >= 300) {
        return;
      }
      final decoded = jsonDecode(response.body);
      if (decoded is! Map<String, dynamic>) return;
      final calls = decoded['calls'];
      if (calls is! Map<String, dynamic>) return;
      final enabled = calls['enabled'] == true;
      final rawType = (calls['defaultType'] as String?)?.trim().toLowerCase();
      final nextDefaultType =
          rawType == 'audio' || rawType == 'video' ? rawType! : _defaultCallType;
      final rawMax = calls['maxParticipants'];
      final nextMaxParticipants =
          rawMax is num && rawMax.toInt() >= 2 ? rawMax.toInt() : _maxCallParticipants;
      final rawRingTimeout = calls['ringTimeoutSeconds'];
      final nextRingTimeout = rawRingTimeout is num && rawRingTimeout.toInt() >= 15
          ? rawRingTimeout.toInt()
          : _ringTimeoutSeconds;
      if (_callsEnabled != enabled ||
          _defaultCallType != nextDefaultType ||
          _maxCallParticipants != nextMaxParticipants ||
          _ringTimeoutSeconds != nextRingTimeout) {
        _callsEnabled = enabled;
        _defaultCallType = nextDefaultType;
        _maxCallParticipants = nextMaxParticipants;
        _ringTimeoutSeconds = nextRingTimeout;
        notifyListeners();
      }
    } catch (_) {
      // Keep current callsEnabled value on transient network errors.
    }
  }

  @override
  void dispose() {
    _disposed = true;
    _manager.stop();
    super.dispose();
  }

  void _onStateChange(SessionManagerState next) {
    next.client?.setDebug(_config.debug);
    _state = next;
    if (_disposed) return;

    final nextSession = next.session;
    if (next.status == 'ready' && nextSession != null) {
      if (_settingsLoadedForToken != nextSession.token) {
        _settingsLoadedForToken = nextSession.token;
        unawaited(refreshTenantSettings());
      }
    } else if (nextSession == null) {
      _settingsLoadedForToken = null;
      _callsEnabled = false;
      _defaultCallType = 'audio';
      _maxCallParticipants = 8;
      _ringTimeoutSeconds = 45;
    }

    notifyListeners();
  }
}
