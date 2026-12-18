import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'package:flutter/widgets.dart';
import 'package:path_provider/path_provider.dart';

class PreferencesService extends ChangeNotifier {
  bool _simpleMode = false;
  String _installId = '';

  bool get isSimpleMode => _simpleMode;

  /// Per-install random suffix so each phone pairs under a unique client name.
  String get installId => _installId;

  String get clientName =>
      _installId.isEmpty ? 'Sanketa' : 'Sanketa-$_installId';

  Future<void> load() async {
    try {
      final file = await _file();
      if (await file.exists()) {
        final json =
            jsonDecode(await file.readAsString()) as Map<String, dynamic>;
        _simpleMode = json['simpleMode'] as bool? ?? false;
        _installId = json['installId'] as String? ?? '';
      }
    } on Object {
      // Best-effort.
    }
    if (_installId.isEmpty) {
      _installId = _generateInstallId();
      _save();
    }
    notifyListeners();
  }

  void toggleSimpleMode() {
    _simpleMode = !_simpleMode;
    _save();
    notifyListeners();
  }

  static String _generateInstallId() {
    final r = Random.secure();
    return List.generate(6, (_) => r.nextInt(16).toRadixString(16)).join();
  }

  Future<void> _save() async {
    try {
      final file = await _file();
      await file.writeAsString(jsonEncode({
        'simpleMode': _simpleMode,
        'installId': _installId,
      }));
    } on Object {
      // Best-effort.
    }
  }

  Future<File> _file() async {
    final dir = await getApplicationSupportDirectory();
    return File('${dir.path}/preferences.json');
  }
}
