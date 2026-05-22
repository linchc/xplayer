import 'package:flutter/material.dart';
import 'package:flutter/cupertino.dart';
import 'add_source_wizard.dart';
import 'source_browser_screen.dart';
import '../services/database_service.dart';
import '../models/media_source.dart';

class FilesScreen extends StatefulWidget {
  const FilesScreen({super.key});

  @override
  State<FilesScreen> createState() => _FilesScreenState();
}

class _FilesScreenState extends State<FilesScreen> {
  List<MediaSource> _sources = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _loadSources();
  }

  Future<void> _loadSources() async {
    setState(() => _loading = true);
    final sources = await DatabaseService().getSources();
    setState(() {
      _sources = sources;
      _loading = false;
    });
  }

  void _addSource() {
    Navigator.push(
      context,
      CupertinoPageRoute(builder: (_) => const AddSourceWizard()),
    ).then((val) {
      if (val == true) _loadSources();
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        title: const Text('影视来源'),
        backgroundColor: Colors.black,
        foregroundColor: Colors.white,
        actions: [
          IconButton(icon: const Icon(CupertinoIcons.plus_circle), onPressed: _addSource),
        ],
      ),
      body: _loading 
        ? const Center(child: CupertinoActivityIndicator())
        : ListView(
            padding: const EdgeInsets.all(16),
            children: [
              _buildSectionHeader('我的存储'),
              const SizedBox(height: 12),
              if (_sources.isEmpty)
                _buildEmptyState()
              else
                ..._sources.map((s) => _buildSourceTile(s)),
            ],
          ),
    );
  }

  Widget _buildSectionHeader(String title) {
    return Text(
      title.toUpperCase(),
      style: const TextStyle(color: Colors.white54, fontSize: 13, fontWeight: FontWeight.bold),
    );
  }

  Widget _buildSourceTile(MediaSource source) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.08),
        borderRadius: BorderRadius.circular(12),
      ),
      child: ListTile(
        leading: Icon(_getSourceIcon(source.type), color: CupertinoColors.activeBlue),
        title: Text(source.name, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w500)),
        subtitle: Text(source.address, style: const TextStyle(color: Colors.white30, fontSize: 12)),
        trailing: const Icon(CupertinoIcons.chevron_right, color: Colors.white24, size: 16),
        onTap: () {
          Navigator.push(
            context,
            CupertinoPageRoute(builder: (_) => SourceBrowserScreen(source: source)),
          );
        },
      ),
    );
  }

  Widget _buildEmptyState() {
    return Container(
      padding: const EdgeInsets.all(32),
      child: Column(
        children: [
          const Icon(CupertinoIcons.cloud_upload, size: 64, color: Colors.white10),
          const SizedBox(height: 16),
          const Text('尚未添加任何影视来源', style: TextStyle(color: Colors.white30)),
          const SizedBox(height: 24),
          CupertinoButton(
            onPressed: _addSource,
            child: const Text('立即添加'),
          ),
        ],
      ),
    );
  }

  IconData _getSourceIcon(SourceType type) {
    switch (type) {
      case SourceType.alist: return CupertinoIcons.cloud_fill;
      case SourceType.smb: return CupertinoIcons.desktopcomputer;
      case SourceType.webdav: return CupertinoIcons.globe;
      case SourceType.emby: return CupertinoIcons.play_circle_fill;
      case SourceType.local: return CupertinoIcons.device_phone_portrait;
      default: return CupertinoIcons.folder_fill;
    }
  }
}
