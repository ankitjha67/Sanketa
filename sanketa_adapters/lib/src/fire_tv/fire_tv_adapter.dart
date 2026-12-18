/// Amazon Fire TV adapter — dual-protocol: ATVRS + Amazon proprietary.
///
/// Fire TV runs Fire OS (a fork of Android). Most models expose ATVRS (Android
/// TV Remote Service) on port 6466/6467, but some require Amazon's proprietary
/// HTTPS protocol on port 8080 with a PIN shown on the TV. This adapter tries
/// ATVRS first, falls back to the proprietary protocol automatically.
library;

import 'dart:async';

import 'package:sanketa_core/sanketa_core.dart';

import '../android_tv/android_tv_adapter.dart';
import '../android_tv/atv_channel.dart';
import 'fire_tv_remote_protocol.dart';

enum _FireTvMode { atvrs, proprietary, unknown }

class FireTvAdapter extends ControlAdapter {
  FireTvAdapter({
    required AtvChannel channel,
    required this.host,
    this.clientName = 'Sanketa',
    this.persistedToken,
  }) : _inner = AndroidTvAdapter(channel: channel);

  final AndroidTvAdapter _inner;
  final String host;
  final String clientName;

  /// Token from a previous proprietary pairing, persisted by the session manager.
  String? persistedToken;

  _FireTvMode _mode = _FireTvMode.unknown;
  FireTvRemoteProtocol? _proprietary;

  FireTvRemoteProtocol get _prop => _proprietary ??= FireTvRemoteProtocol(
        host: host,
        clientName: clientName,
        clientToken: persistedToken,
      );

  /// Expose the current client token so the session manager can persist it.
  String? get proprietaryToken => _proprietary?.clientToken ?? persistedToken;

  @override
  String get id => 'fire_tv';

  @override
  BrandFamily get brandFamily => BrandFamily.fireTv;

  @override
  Transport get transport => Transport.network;

  @override
  DiscoveryHints get discoveryHints => const DiscoveryHints(
        mdnsServiceTypes: ['_amzn-wplay._tcp', '_androidtvremote2._tcp'],
        probePorts: [6466, 6467, 8080],
      );

  @override
  CapabilityMap capabilities() {
    if (_mode == _FireTvMode.proprietary) {
      return CapabilityMap(
        keys: {..._propActionMap.keys, ..._mediaKeyMap.keys},
        textMode: TextInjectionMode.bulk,
        wake: true,
        volumeReadback: false,
        appLaunch: true,
        inputList: false,
        stateReadback: false,
      );
    }
    final base = _inner.capabilities();
    return CapabilityMap(
      keys: {...base.keys, Key.menu},
      textMode: base.textMode,
      wake: false,
      volumeReadback: base.volumeReadback,
      appLaunch: true,
      inputList: false,
      stateReadback: base.stateReadback,
    );
  }

  @override
  Future<PairingResult> pair(PairingContext context) async {
    if (_mode != _FireTvMode.proprietary) {
      try {
        final result = await _inner.pair(context);
        if (result.isPaired) {
          _mode = _FireTvMode.atvrs;
          return result;
        }
      } on Object { /* fall through */ }
    }

    _mode = _FireTvMode.proprietary;
    try {
      if (!await _prop.isReachable()) {
        return const PairingResult.failed(
            'Fire TV not reachable on ATVRS (6466) or Amazon protocol (8080)');
      }

      context.notify?.call('Starting Fire TV pairing…');
      final started = await _prop.startPairing();
      if (!started) {
        return const PairingResult.failed(
            'Fire TV rejected the pairing request');
      }

      context.notify?.call('Enter the PIN shown on your Fire TV');
      final pin = await context.requestPin?.call();
      if (pin == null || pin.isEmpty) {
        return const PairingResult.failed('No PIN entered');
      }

      final token = await _prop.confirmPin(pin);
      if (token == null) {
        return const PairingResult.failed(
            'Wrong PIN or pairing timed out. Try again.');
      }

      persistedToken = token;
      return PairingResult.paired('fire_tv_prop:$token');
    } on Object catch (e) {
      return PairingResult.failed('$e');
    }
  }

  @override
  Future<void> connect() async {
    if (_mode == _FireTvMode.proprietary) {
      if (_prop.isPaired) return;
      if (persistedToken != null) return;
      throw StateError('Not paired — run pair() first');
    }

    try {
      await _inner.connect();
      _mode = _FireTvMode.atvrs;
    } on Object {
      if (await _prop.isReachable()) {
        _mode = _FireTvMode.proprietary;
      } else {
        rethrow;
      }
    }
  }

  @override
  Future<void> disconnect() async {
    if (_mode == _FireTvMode.proprietary) {
      _prop.close();
      _proprietary = null;
    } else {
      await _inner.disconnect();
    }
  }

  @override
  Future<bool> heartbeat() async {
    if (_mode == _FireTvMode.proprietary) return _prop.heartbeat();
    return _inner.heartbeat();
  }

  @override
  Future<CommandResult> sendKey(Key key,
      {PressType press = PressType.tap}) async {
    if (_mode == _FireTvMode.proprietary) {
      return _sendPropKey(key, press);
    }
    return _inner.sendKey(key, press: press);
  }

  Future<CommandResult> _sendPropKey(Key key, PressType press) async {
    // Media keys go through /v1/media
    final mediaAction = _mediaKeyMap[key];
    if (mediaAction != null) {
      final ok = await _prop.sendMedia(
        mediaAction.action,
        direction: mediaAction.direction,
      );
      return ok
          ? const CommandResult.success()
          : const CommandResult.failure('Fire TV did not accept the command');
    }

    // Navigation keys go through /v1/FireTV?action=
    final action = _propActionMap[key];
    if (action == null) {
      return CommandResult.failure(
          'key not supported on Fire TV: ${key.name}');
    }

    bool ok;
    switch (press) {
      case PressType.tap:
        ok = await _prop.sendAction(action);
      case PressType.holdStart:
        ok = await _prop.sendAction(action, keyDown: true);
      case PressType.holdEnd:
        ok = await _prop.sendAction(action, keyDown: false);
    }
    return ok
        ? const CommandResult.success()
        : const CommandResult.failure('Fire TV did not accept the command');
  }

  @override
  Future<CommandResult> sendText(TextOp op) async {
    if (_mode == _FireTvMode.proprietary) {
      switch (op.kind) {
        case TextOpKind.insert:
          if (op.text == null) {
            return const CommandResult.failure('No text to send');
          }
          final ok = await _prop.sendText(op.text!);
          return ok
              ? const CommandResult.success()
              : const CommandResult.failure('Text input failed');
        case TextOpKind.delete:
          bool ok = true;
          for (var i = 0; i < op.count && ok; i++) {
            ok = await _prop.sendAction(FireTvActions.backspace);
          }
          return ok
              ? const CommandResult.success()
              : const CommandResult.failure('Backspace failed');
        case TextOpKind.clear:
          return const CommandResult.failure(
              'Clear not supported — use delete');
        case TextOpKind.submit:
          return sendKey(Key.ok);
      }
    }
    return _inner.sendText(op);
  }

  @override
  Future<CommandResult> launchApp(AppRef app) async {
    if (_mode == _FireTvMode.proprietary) {
      final ok = await _prop.launchApp(app.id);
      return ok
          ? const CommandResult.success()
          : const CommandResult.failure('App launch failed');
    }
    return _inner.launchApp(app);
  }

  @override
  Future<CommandResult> setInput(InputRef input) async {
    if (_mode == _FireTvMode.proprietary) {
      return const CommandResult.failure('Input switching not supported');
    }
    return _inner.setInput(input);
  }

  @override
  Future<CommandResult> power({required bool on}) async {
    if (_mode == _FireTvMode.proprietary) {
      if (on) {
        await _prop.wake();
        return const CommandResult.success();
      }
      return sendKey(Key.power);
    }
    return _inner.power(on: on);
  }

  @override
  Stream<StateDelta> readState() {
    if (_mode == _FireTvMode.proprietary) {
      return const Stream<StateDelta>.empty();
    }
    return _inner.readState();
  }

  @override
  Future<int?> getVolume() =>
      _mode == _FireTvMode.proprietary ? Future.value(null) : _inner.getVolume();

  @override
  Future<bool?> getMuted() =>
      _mode == _FireTvMode.proprietary ? Future.value(null) : _inner.getMuted();

  @override
  Future<PowerState?> getPowerState() => _mode == _FireTvMode.proprietary
      ? Future.value(null)
      : _inner.getPowerState();

  @override
  Future<AppRef?> getCurrentApp() => _mode == _FireTvMode.proprietary
      ? Future.value(null)
      : _inner.getCurrentApp();

  /// Navigation/system key → proprietary action string.
  static const Map<Key, String> _propActionMap = {
    Key.up: FireTvActions.up,
    Key.down: FireTvActions.down,
    Key.left: FireTvActions.left,
    Key.right: FireTvActions.right,
    Key.ok: FireTvActions.select,
    Key.back: FireTvActions.back,
    Key.home: FireTvActions.home,
    Key.menu: FireTvActions.menu,
    Key.power: FireTvActions.power,
    Key.powerOn: FireTvActions.power,
    Key.powerOff: FireTvActions.sleep,
    Key.volumeUp: FireTvActions.volumeUp,
    Key.volumeDown: FireTvActions.volumeDown,
    Key.mute: FireTvActions.mute,
    Key.channelUp: FireTvActions.epg, // no discrete ch+/- — open EPG
  };

  /// Media keys that route through /v1/media.
  static const Map<Key, _MediaAction> _mediaKeyMap = {
    Key.play: _MediaAction(FireTvActions.play),
    Key.pause: _MediaAction(FireTvActions.play),
    Key.playPause: _MediaAction(FireTvActions.play),
    Key.rewind: _MediaAction('scan', direction: 'back'),
    Key.fastForward: _MediaAction('scan', direction: 'forward'),
  };
}

class _MediaAction {
  const _MediaAction(this.action, {this.direction});
  final String action;
  final String? direction;
}
