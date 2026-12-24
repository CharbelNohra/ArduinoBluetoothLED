import 'dart:async';
import 'dart:convert';

import '../../core/connection/device_link.dart';

enum LedState { on, off }

/// The Arduino received nothing we sent, or its reply never arrived.
class NoReplyException implements Exception {
  const NoReplyException();
}

/// Speaks the Arduino sketch's protocol over an open connection.
///
/// Commands are single characters with no line ending. The sketch answers each
/// one with `LED_ON` or `LED_OFF`.
class LedDevice {
  LedDevice(this._connection) {
    // Replies can arrive in pieces, so bytes are joined until the line ends.
    const LineSplitter()
        .bind(latin1.decoder.bind(_connection.incoming))
        .listen(_onLine, onError: (_) => _onEnded(), onDone: _onEnded);
  }

  static const replyTimeout = Duration(seconds: 2);

  final DeviceConnection _connection;

  // Synchronous, so a report is delivered before its command completes.
  final _reports = StreamController<LedState>(sync: true);

  _PendingCommand? _pending;
  bool _ended = false;

  /// Every state the Arduino reports, including replies that arrive too late
  /// for their command. Listen once. Ends when the connection does.
  Stream<LedState> get reports => _reports.stream;

  Future<void> turnOn() => _request('1', expected: LedState.on);

  Future<void> turnOff() => _request('0', expected: LedState.off);

  /// Asks for the current state without changing it.
  Future<void> requestState() => _request('S');

  Future<void> close() => _connection.close();

  /// Sends [command] and completes when its reply arrives.
  ///
  /// Throws [NoReplyException] after [replyTimeout], or a [LinkException] if
  /// the connection is lost. Only one command may wait at a time, because
  /// replies do not say which command they answer.
  Future<void> _request(String command, {LedState? expected}) async {
    if (_ended) throw const LinkException(LinkFailure.connectionLost);
    if (_pending != null) throw StateError('A command is already waiting');

    final pending = _pending = _PendingCommand(expected);
    try {
      await _connection
          .send(latin1.encode(command))
          .then((_) => pending.reply.future)
          .timeout(replyTimeout);
    } on TimeoutException {
      throw const NoReplyException();
    } finally {
      _pending = null;
    }
  }

  void _onLine(String line) {
    final state = switch (line) {
      'LED_ON' => LedState.on,
      'LED_OFF' => LedState.off,
      _ => null,
    };
    if (state == null || _ended) return;
    _reports.add(state);

    // A different state is a late reply to an earlier command, so keep waiting.
    final pending = _pending;
    if (pending == null || pending.reply.isCompleted) return;
    if (pending.expected == null || pending.expected == state) {
      pending.reply.complete();
    }
  }

  void _onEnded() {
    if (_ended) return;
    _ended = true;
    final reply = _pending?.reply;
    if (reply != null && !reply.isCompleted) {
      reply.completeError(const LinkException(LinkFailure.connectionLost));
    }
    unawaited(_reports.close());
  }
}

class _PendingCommand {
  _PendingCommand(this.expected) {
    // The connection can end before anything waits for the reply.
    reply.future.ignore();
  }

  /// The state that answers this command, or null if either one does.
  final LedState? expected;
  final reply = Completer<void>();
}
