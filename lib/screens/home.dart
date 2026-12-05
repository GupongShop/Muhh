import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:path/path.dart' as p;

import '../services/store.dart';
import '../widgets/dialogs.dart';
import '../widgets/glass.dart';
import 'project.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  List<Directory> _projects = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final l = await ProjectStore.list();
    if (!mounted) return;
    setState(() {
      _projects = l;
      _loading = false;
    });
  }

  void _snack(String m) => ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(m)));

  Future<void> _open(Directory d) async {
    await Navigator.push(context, MaterialPageRoute(builder: (_) => ProjectScreen(dir: d)));
    _load();
  }

  Future<void> _new() async {
    final nameC = TextEditingController();
    var t = ProjectTemplate.website;
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setS) => AlertDialog(
          backgroundColor: const Color(0xFF1A2145),
          title: const Text('Proyek baru'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              TextField(controller: nameC, autofocus: true, decoration: const InputDecoration(labelText: 'Nama proyek')),
              const SizedBox(height: 16),
              Wrap(
                spacing: 8,
                children: [
                  for (final x in ProjectTemplate.values)
                    ChoiceChip(label: Text(templateLabel(x)), selected: t == x, onSelected: (_) => setS(() => t = x)),
                ],
              ),
            ],
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Batal')),
            FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Buat')),
          ],
        ),
      ),
    );
    if (ok != true) return;
    final name = nameC.text.trim().isEmpty ? 'proyek-baru' : nameC.text;
    final dir = await ProjectStore.create(name, t);
    await _load();
    if (mounted) _open(dir);
  }

  Future<void> _importZip() async {
    try {
      final r = await FilePicker.platform.pickFiles(type: FileType.custom, allowedExtensions: ['zip'], withData: true);
      if (r == null || r.files.isEmpty) return;
      final f = r.files.single;
      final bytes = f.bytes ?? await File(f.path!).readAsBytes();
      final name = f.name.toLowerCase().endsWith('.zip') ? f.name.substring(0, f.name.length - 4) : f.name;
      final dir = await ProjectStore.importZip(bytes, name);
      await _load();
      _snack('Proyek diimpor: ${p.basename(dir.path)}');
    } catch (e) {
      _snack('Gagal impor ZIP: $e');
    }
  }

  Future<void> _export(Directory d) async {
    try {
      final bytes = ProjectStore.zipDir(d);
      final path = await FilePicker.platform.saveFile(
        dialogTitle: 'Simpan ZIP',
        fileName: '${p.basename(d.path)}.zip',
        bytes: bytes,
      );
      if (path != null) _snack('ZIP disimpan');
    } catch (e) {
      _snack('Gagal ekspor: $e');
    }
  }

  Future<void> _delete(Directory d) async {
    if (!await confirmDialog(context, 'Hapus proyek?', '${p.basename(d.path)} akan dihapus permanen.')) return;
    d.deleteSync(recursive: true);
    _load();
  }

  IconData _kindIcon(String k) {
    switch (k) {
      case 'Website':
        return Icons.language;
      case 'Node.js':
        return Icons.hub_outlined;
      case 'Python':
        return Icons.code;
      default:
        return Icons.javascript;
    }
  }

  @override
  Widget build(BuildContext context) {
    return LiquidBackground(
      child: Scaffold(
        backgroundColor: Colors.transparent,
        appBar: AppBar(
          backgroundColor: Colors.transparent,
          elevation: 0,
          scrolledUnderElevation: 0,
          title: const Text('CodeGlass', style: TextStyle(fontWeight: FontWeight.w800, letterSpacing: 0.5)),
          actions: [IconButton(tooltip: 'Impor ZIP', icon: const Icon(Icons.file_open_outlined), onPressed: _importZip)],
        ),
        floatingActionButton: FloatingActionButton.extended(
          onPressed: _new,
          icon: const Icon(Icons.add),
          label: const Text('Proyek Baru'),
        ),
        body: _loading
            ? const Center(child: CircularProgressIndicator())
            : _projects.isEmpty
                ? Center(
                    child: Padding(
                      padding: const EdgeInsets.all(24),
                      child: GlassCard(
                        child: Column(mainAxisSize: MainAxisSize.min, children: const [
                          Icon(Icons.auto_awesome, size: 40),
                          SizedBox(height: 12),
                          Text('Belum ada proyek', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
                          SizedBox(height: 6),
                          Text(
                            'Buat proyek baru (Website, Node.js, Python, JavaScript) atau impor proyek dari file ZIP.',
                            textAlign: TextAlign.center,
                          ),
                        ]),
                      ),
                    ),
                  )
                : ListView.separated(
                    padding: const EdgeInsets.fromLTRB(16, 8, 16, 96),
                    itemCount: _projects.length,
                    separatorBuilder: (_, __) => const SizedBox(height: 12),
                    itemBuilder: (_, i) {
                      final d = _projects[i];
                      final kind = ProjectStore.kindOf(d);
                      return GlassCard(
                        onTap: () => _open(d),
                        child: Row(children: [
                          Container(
                            width: 46,
                            height: 46,
                            decoration: BoxDecoration(color: Colors.white.withAlpha(30), shape: BoxShape.circle),
                            child: Icon(_kindIcon(kind)),
                          ),
                          const SizedBox(width: 14),
                          Expanded(
                            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                              Text(p.basename(d.path),
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
                              const SizedBox(height: 2),
                              Text('$kind · ${ProjectStore.fileCount(d)} file',
                                  style: const TextStyle(color: Colors.white60, fontSize: 12)),
                            ]),
                          ),
                          PopupMenuButton<String>(
                            onSelected: (v) {
                              if (v == 'zip') _export(d);
                              if (v == 'del') _delete(d);
                            },
                            itemBuilder: (_) => const [
                              PopupMenuItem(value: 'zip', child: Text('Ekspor ZIP')),
                              PopupMenuItem(value: 'del', child: Text('Hapus')),
                            ],
                          ),
                        ]),
                      );
                    },
                  ),
      ),
    );
  }
}
