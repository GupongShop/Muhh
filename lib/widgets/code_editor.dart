import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../models.dart';

// ---------------- Syntax highlight ----------------
class Highlighter {
  static const _cComment = Color(0xFF7C8AA5);
  static const _cString = Color(0xFF8BE9A8);
  static const _cKeyword = Color(0xFFC792EA);
  static const _cNumber = Color(0xFFF78C6C);
  static const _cFunc = Color(0xFF82AAFF);
  static const _cTag = Color(0xFF7FDBFF);
  static const _cAttr = Color(0xFFFFCB6B);

  static const _dq = r'"(?:[^"\\]|\\.)*"?';
  static const _sq = r"'(?:[^'\\]|\\.)*'?";
  static const _bt = r'`(?:[^`\\]|\\.)*`?';

  static const _kwJs =
      'var|let|const|function|return|if|else|for|while|do|switch|case|break|continue|new|class|extends|'
      'import|export|from|default|async|await|try|catch|finally|throw|typeof|instanceof|in|of|this|super|'
      'null|undefined|true|false|yield|delete|void';
  static const _kwPy =
      'def|class|return|if|elif|else|for|while|break|continue|import|from|as|try|except|finally|raise|with|'
      'lambda|pass|yield|global|nonlocal|assert|del|in|is|not|and|or|None|True|False|async|await|self';

  static final Map<Lang, RegExp?> _cache = {};

  static RegExp? _re(Lang l) => _cache.putIfAbsent(l, () => _build(l));

  static RegExp? _build(Lang l) {
    switch (l) {
      case Lang.js:
        return RegExp(r'(?<c>//.*|/\*.*?\*/)|(?<s>' +
            _dq + '|' + _sq + '|' + _bt +
            r')|(?<k>\b(?:' + _kwJs +
            r')\b)|(?<n>\b\d+(?:\.\d+)?\b)|(?<f>\b[A-Za-z_$][\w$]*(?=\())');
      case Lang.py:
        return RegExp(r'(?<c>#.*)|(?<s>' +
            _dq + '|' + _sq +
            r')|(?<k>\b(?:' + _kwPy +
            r')\b)|(?<n>\b\d+(?:\.\d+)?\b)|(?<f>\b[A-Za-z_]\w*(?=\())');
      case Lang.html:
        return RegExp(r'''(?<c><!--.*?-->?)|(?<t></?[A-Za-z][\w:-]*|/?>)|(?<s>=\s*(?:"[^"]*"?|'[^']*'?))|(?<a>\b[\w:-]+(?=\s*=))''');
      case Lang.css:
        return RegExp(r'''(?<c>/\*.*?\*/)|(?<s>"[^"]*"?|'[^']*'?)|(?<n>#[0-9a-fA-F]{3,8}\b|\b\d+(?:\.\d+)?(?:px|em|rem|%|vh|vw|s|ms|deg)?)|(?<a>[\w-]+(?=\s*:))|(?<t>[.#][\w-]+)''');
      case Lang.json:
        return RegExp(r'(?<a>"(?:[^"\\]|\\.)*"(?=\s*:))|(?<s>"(?:[^"\\]|\\.)*")|(?<n>-?\b\d+(?:\.\d+)?(?:[eE][+-]?\d+)?\b)|(?<k>\b(?:true|false|null)\b)');
      default:
        return null;
    }
  }

  static Color? _color(String g) {
    switch (g) {
      case 'c':
        return _cComment;
      case 's':
        return _cString;
      case 'k':
        return _cKeyword;
      case 'n':
        return _cNumber;
      case 'f':
        return _cFunc;
      case 't':
        return _cTag;
      case 'a':
        return _cAttr;
    }
    return null;
  }

  static List<TextSpan> line(String text, Lang lang) {
    final re = _re(lang);
    if (re == null || text.isEmpty) return [TextSpan(text: text)];
    final out = <TextSpan>[];
    var last = 0;
    for (final m in re.allMatches(text)) {
      if (m.end == m.start) continue;
      if (m.start > last) out.add(TextSpan(text: text.substring(last, m.start)));
      Color? col;
      for (final g in m.groupNames) {
        if (m.namedGroup(g) != null) {
          col = _color(g);
          break;
        }
      }
      out.add(TextSpan(text: m[0]!, style: col == null ? null : TextStyle(color: col)));
      last = m.end;
    }
    if (last < text.length) out.add(TextSpan(text: text.substring(last)));
    return out;
  }
}

class CodeController extends TextEditingController {
  Lang lang;
  Set<int> errorLines = {};

  CodeController({String? text, this.lang = Lang.text}) : super(text: text);

  void setErrorLines(Set<int> s) {
    errorLines = s;
    notifyListeners();
  }

  @override
  TextSpan buildTextSpan({required BuildContext context, TextStyle? style, required bool withComposing}) {
    final lines = text.split('\n');
    final spans = <InlineSpan>[];
    for (var i = 0; i < lines.length; i++) {
      final ls = Highlighter.line(lines[i], lang);
      if (errorLines.contains(i + 1)) {
        spans.add(TextSpan(children: ls, style: const TextStyle(backgroundColor: Color(0x44FF4D4D))));
      } else {
        spans.addAll(ls);
      }
      if (i < lines.length - 1) spans.add(const TextSpan(text: '\n'));
    }
    return TextSpan(style: style, children: spans);
  }
}

// ---------------- Editor ----------------
class CodeEditor extends StatefulWidget {
  static const double fontSize = 13.5;
  static const double heightFactor = 1.55;
  static const double lineH = fontSize * heightFactor;

  final CodeController controller;
  final ScrollController vScroll;
  final ValueChanged<String> onChanged;

  const CodeEditor({super.key, required this.controller, required this.vScroll, required this.onChanged});

  @override
  State<CodeEditor> createState() => _CodeEditorState();
}

class _CodeEditorState extends State<CodeEditor> {
  final ScrollController _h = ScrollController();
  double _cw = 8;

  @override
  void initState() {
    super.initState();
    final tp = TextPainter(
      text: const TextSpan(text: 'MMMMMMMMMM', style: TextStyle(fontFamily: 'monospace', fontSize: CodeEditor.fontSize)),
      textDirection: TextDirection.ltr,
    )..layout();
    _cw = tp.width / 10;
  }

  @override
  void dispose() {
    _h.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    const strut = StrutStyle(
      fontFamily: 'monospace',
      fontSize: CodeEditor.fontSize,
      height: CodeEditor.heightFactor,
      forceStrutHeight: true,
    );
    return LayoutBuilder(builder: (context, cons) {
      return AnimatedBuilder(
        animation: widget.controller,
        builder: (context, _) {
          final lines = widget.controller.text.split('\n');
          var maxLen = 0;
          for (final l in lines) {
            if (l.length > maxLen) maxLen = l.length;
          }
          final digits = math.max(lines.length.toString().length, 2);
          final gutterW = digits * _cw + 24;
          final contentW = math.max(cons.maxWidth - gutterW, maxLen * _cw + 56);
          final err = widget.controller.errorLines;
          final nums = TextSpan(children: [
            for (var i = 1; i <= lines.length; i++)
              TextSpan(
                text: i == lines.length ? '$i' : '$i\n',
                style: err.contains(i) ? const TextStyle(color: Color(0xFFFF6B6B), fontWeight: FontWeight.bold) : null,
              ),
          ]);
          return SingleChildScrollView(
            controller: widget.vScroll,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: gutterW,
                  padding: const EdgeInsets.only(top: 12, right: 10, left: 4),
                  child: Text.rich(
                    nums,
                    textAlign: TextAlign.right,
                    strutStyle: strut,
                    style: TextStyle(
                      fontFamily: 'monospace',
                      fontSize: CodeEditor.fontSize,
                      height: CodeEditor.heightFactor,
                      color: Colors.white.withAlpha(90),
                    ),
                  ),
                ),
                Expanded(
                  child: SingleChildScrollView(
                    controller: _h,
                    scrollDirection: Axis.horizontal,
                    child: SizedBox(
                      width: contentW,
                      child: TextField(
                        controller: widget.controller,
                        onChanged: widget.onChanged,
                        maxLines: null,
                        keyboardType: TextInputType.multiline,
                        enableSuggestions: false,
                        autocorrect: false,
                        smartDashesType: SmartDashesType.disabled,
                        smartQuotesType: SmartQuotesType.disabled,
                        cursorColor: Colors.cyanAccent,
                        strutStyle: strut,
                        style: const TextStyle(
                          fontFamily: 'monospace',
                          fontSize: CodeEditor.fontSize,
                          height: CodeEditor.heightFactor,
                          color: Color(0xFFE6EAF5),
                        ),
                        decoration: InputDecoration(
                          border: InputBorder.none,
                          enabledBorder: InputBorder.none,
                          focusedBorder: InputBorder.none,
                          isCollapsed: true,
                          contentPadding: EdgeInsets.only(top: 12, right: 24, bottom: cons.maxHeight * 0.6),
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          );
        },
      );
    });
  }
}
