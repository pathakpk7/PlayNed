import 'dart:async';
import 'dart:convert';
import 'package:hangman_reimagined/core/config/app_config.dart';
import 'package:web_socket_channel/web_socket_channel.dart';

class PerceptionWebSocketService {
  WebSocketChannel? _channel;
  StreamSubscription? _subscription;
  Timer? _pingTimer;

  bool get isConnected => _channel != null;

  void connect({
    required String roomCode,
    required String playerId,
    required void Function(Map<String, dynamic> event) onEvent,
    void Function()? onDisconnected,
  }) {
    disconnect();
    try {
      final uri = Uri.parse('${AppConfig.wsBaseUrl}/ws/${roomCode.toUpperCase().trim()}/$playerId');
      _channel = WebSocketChannel.connect(uri);
      _subscription = _channel!.stream.listen(
        (raw) {
          try {
            final parsed = jsonDecode(raw as String);
            if (parsed is Map<String, dynamic>) {
              onEvent(parsed);
            }
          } catch (_) {}
        },
        onDone: () {
          _stopPing();
          onDisconnected?.call();
        },
        onError: (_) {
          _stopPing();
          onDisconnected?.call();
        },
      );
      _pingTimer = Timer.periodic(const Duration(seconds: 25), (_) {
        send({'type': 'PING'});
      });
    } catch (_) {
      onDisconnected?.call();
    }
  }

  void send(Map<String, dynamic> payload) {
    try {
      _channel?.sink.add(jsonEncode(payload));
    } catch (_) {}
  }

  void setReady(bool isReady) => send({'type': 'perception.ready', 'is_ready': isReady});
  void updateSettings(Map<String, dynamic> settings) =>
      send({'type': 'perception.update_settings', 'settings': settings});
  void startGame() => send({'type': 'perception.start'});
  void submitAnswer(Map<String, dynamic> answer, {int? responseTimeMs}) => send({
        'type': 'perception.submit_answer',
        'answer': answer,
        if (responseTimeMs != null) 'response_time_ms': responseTimeMs,
      });
  void resolveTimeout() => send({'type': 'perception.resolve_timeout'});
  void nextRound() => send({'type': 'perception.next_round'});
  void leave() => send({'type': 'perception.leave'});

  void _stopPing() {
    _pingTimer?.cancel();
    _pingTimer = null;
  }

  void disconnect() {
    _stopPing();
    _subscription?.cancel();
    _subscription = null;
    try {
      _channel?.sink.close();
    } catch (_) {}
    _channel = null;
  }
}
