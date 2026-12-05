import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:webview_flutter/webview_flutter.dart';

typedef EngineEvent = void Function(Map<String, dynamic> m);

/// WebView tersembunyi yang dipakai untuk mengecek syntax & menjalankan JS / Python.
class Engine {
  Engine._();
  static final Engine instance = Engine._();

  late final WebViewController controller;
  final ValueNotifier<String> pyState = ValueNotifier<String>('idle'); // idle | loading | ready | error
  final Completer<void> _ready = Completer<void>();
  final Map<int, Completer<Map<String, dynamic>>> _pending = {};
  final Map<int, EngineEvent> _events = {};
  int _seq = 0;
  bool _inited = false;
  bool _warm = false;

  Future<void> init() async {
    if (_inited) return;
    _inited = true;
    controller = WebViewController()
      ..setJavaScriptMode(JavaScriptMode.unrestricted)
      ..addJavaScriptChannel('Engine', onMessageReceived: (m) => _onMessage(m.message))
      ..setNavigationDelegate(NavigationDelegate(onPageFinished: (_) {
        if (!_ready.isCompleted) _ready.complete();
      }));
    final html = await rootBundle.loadString('assets/engine.html');
    await controller.loadHtmlString(html, baseUrl: 'https://codeglass.local/');
  }

  void _onMessage(String raw) {
    Map<String, dynamic> m;
    try {
      m = jsonDecode(raw) as Map<String, dynamic>;
    } catch (_) {
      return;
    }
    final id = (m['id'] as num?)?.toInt() ?? 0;
    final type = m['type'];
    if (type == 'status') {
      pyState.value = (m['py'] ?? 'idle').toString();
      return;
    }
    if (type == 'result') {
      final c = _pending[id];
      if (c != null && !c.isCompleted) c.complete(m);
      return;
    }
    _events[id]?.call(m);
  }

  Future<Map<String, dynamic>> _call(
    String fn,
    String code, {
    EngineEvent? onEvent,
    Duration timeout = const Duration(seconds: 15),
  }) async {
    await _ready.future;
    final id = ++_seq;
    final c = Completer<Map<String, dynamic>>();
    _pending[id] = c;
    if (onEvent != null) _events[id] = onEvent;
    try {
      await controller.runJavaScript('$fn($id,${jsonEncode(code)});');
      return await c.future.timeout(timeout);
    } on TimeoutException {
      return {'type': 'result', 'ok': false, 'unavailable': true, 'message': 'Waktu habis'};
    } finally {
      _pending.remove(id);
      _events.remove(id);
    }
  }

  Future<Map<String, dynamic>> checkJs(String code) => _call('checkJS', code);

  Future<Map<String, dynamic>> checkPy(String code) =>
      _call('checkPy', code, timeout: const Duration(seconds: 30));

  Future<Map<String, dynamic>> runJs(String code, EngineEvent onEvent) =>
      _call('runJS', code, onEvent: onEvent, timeout: const Duration(minutes: 5));

  Future<Map<String, dynamic>> runPy(String code, EngineEvent onEvent) =>
      _call('runPy', code, onEvent: onEvent, timeout: const Duration(minutes: 10));

  /// Mulai memuat Pyodide di latar belakang (butuh internet, sekali saja).
  void warmUpPy() {
    if (_warm && pyState.value != 'error') return;
    _warm = true;
    _ready.future.then((_) => controller.runJavaScript('warmPy();'));
  }
}
