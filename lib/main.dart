import 'package:flutter/material.dart';
import 'package:webview_flutter/webview_flutter.dart';

import 'screens/home.dart';
import 'services/engine.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  Engine.instance.init(); // controller dibuat sinkron; HTML dimuat di latar belakang
  runApp(const CodeGlassApp());
}

class CodeGlassApp extends StatelessWidget {
  const CodeGlassApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'CodeGlass',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        brightness: Brightness.dark,
        useMaterial3: true,
        colorSchemeSeed: const Color(0xFF6C8CFF),
        scaffoldBackgroundColor: const Color(0xFF0B1020),
      ),
      // WebView 1x1 piksel yang menjadi "mesin" cek syntax & runner JS/Python.
      builder: (context, child) => Stack(
        fit: StackFit.expand,
        children: [
          child ?? const SizedBox.shrink(),
          Positioned(
            right: 0,
            bottom: 0,
            width: 1,
            height: 1,
            child: WebViewWidget(controller: Engine.instance.controller),
          ),
        ],
      ),
      home: const HomeScreen(),
    );
  }
}
