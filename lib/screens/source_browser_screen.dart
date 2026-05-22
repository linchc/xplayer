import 'dart:io';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter/cupertino.dart';
import 'package:webdav_client/webdav_client.dart' as webdav;
import 'package:dart_smb2/dart_smb2.dart';
import '../models/media_source.dart';
import 'player_screen.dart';

class SourceBrowserScreen extends StatefulWidget {
  final MediaSource source;
  const SourceBrowserScreen({super.key, required this.source});

  @override
  State<SourceBrowserScreen> createState() => _SourceBrowserScreenState();
}

class _SourceBrowserScreenState extends State<SourceBrowserScreen> {
  List<BrowserItem> _items = [];
  String _currentPath = "";
  bool _loading = true;

  Smb2Pool? _smbPool;

  @override
  void initState() {
    super.initState();
    _currentPath = "/";
    _loadItems();
  }

  @override
  void dispose() {
    _smbPool?.disconnect();
    super.dispose();
  }

  Future<void> _loadItems() async {
    setState(() => _loading = true);
    try {
      List<BrowserItem> results = [];
      
      switch (widget.source.type) {
        case SourceType.local:
          results = await _listLocal(_currentPath);
          break;
        case SourceType.webdav:
        case SourceType.alist:
          results = await _listWebDAV(_currentPath);
          break;
        case SourceType.smb:
          results = await _listSMB(_currentPath);
          break;
        case SourceType.emby:
        case SourceType.jellyfin:
          results = await _listEmbyLike(_currentPath);
          break;
        default:
          throw UnimplementedError("此协议尚在开发中");
      }
      
      setState(() {
        _items = results;
        _loading = false;
      });
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('连接失败: $e'), backgroundColor: Colors.red));
        setState(() => _loading = false);
      }
    }
  }

  Future<List<BrowserItem>> _listLocal(String path) async {
    final dir = Directory(path);
    if (!await dir.exists()) return [];
    final List<FileSystemEntity> entities = await dir.list().toList();
    return entities.map((e) {
      bool isDir = e is Directory;
      return BrowserItem(
        name: e.path.split('/').last,
        path: e.path,
        isDir: isDir,
        size: isDir ? 0 : 0,
      );
    }).toList();
  }

  Future<List<BrowserItem>> _listWebDAV(String path) async {
    final client = webdav.newClient(
      widget.source.address.startsWith("http") ? widget.source.address : "http://${widget.source.address}",
      user: widget.source.username ?? "",
      password: widget.source.password ?? "",
    );
    final files = await client.readDir(path);
    return files.map((f) => BrowserItem(
      name: f.name ?? "",
      path: f.path ?? "",
      isDir: f.isDir ?? false,
      size: f.size ?? 0,
    )).toList();
  }

  Future<List<BrowserItem>> _listSMB(String path) async {
    print("SMB: Attempting connection to ${widget.source.address}, share: ${widget.source.shareName}, user: ${widget.source.username}");
    if (_smbPool == null) {
      try {
        _smbPool = await Smb2Pool.connect(
          host: widget.source.address,
          share: widget.source.shareName ?? "",
          user: widget.source.username,
          password: widget.source.password,
        );
        print("SMB: Connection successful");
      } catch (e) {
        print("SMB: Connection error: $e");
        rethrow;
      }
    }
    
    String smbPath = path == "/" ? "" : path;
    if (smbPath.startsWith("/")) smbPath = smbPath.substring(1);

    final entries = await _smbPool!.listDirectory(smbPath);
    return entries.map((e) => BrowserItem(
      name: e.name,
      path: "/$smbPath${smbPath.isEmpty ? "" : "/"}${e.name}",
      isDir: e.isDirectory,
      size: e.size,
    )).toList();
  }

  Future<List<BrowserItem>> _listEmbyLike(String path) async {
    // Placeholder for Emby/Jellyfin API integration
    // We will use 'dio' to call Emby's /Items API
    return [
      BrowserItem(name: "Emby 演示内容 (开发中)", path: "/", isDir: false, size: 0),
    ];
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        title: Text(widget.source.name),
        backgroundColor: Colors.black,
        foregroundColor: Colors.white,
        leading: _currentPath != "/" ? IconButton(
          icon: const Icon(CupertinoIcons.chevron_back),
          onPressed: () {
            setState(() {
              final parts = _currentPath.split('/');
              if (parts.isNotEmpty) parts.removeLast();
              _currentPath = parts.join('/');
              if (_currentPath.isEmpty) _currentPath = "/";
            });
            _loadItems();
          },
        ) : null,
      ),
      body: _loading 
        ? const Center(child: CupertinoActivityIndicator())
        : ListView.builder(
            itemCount: _items.length,
            itemBuilder: (ctx, i) {
              final item = _items[i];
              return ListTile(
                leading: Icon(
                  item.isDir ? CupertinoIcons.folder_fill : CupertinoIcons.play_circle_fill,
                  color: item.isDir ? Colors.amber : CupertinoColors.activeBlue,
                ),
                title: Text(item.name, style: const TextStyle(color: Colors.white)),
                subtitle: Text(item.isDir ? '文件夹' : '${(item.size/1024/1024).toStringAsFixed(1)} MB', style: const TextStyle(color: Colors.white30)),
                onTap: () {
                  if (item.isDir) {
                    setState(() => _currentPath = item.path);
                    _loadItems();
                  } else {
                    _play(item);
                  }
                },
              );
            },
          ),
    );
  }

  void _play(BrowserItem item) {
    String playUrl = "";
    Map<String, String> headers = {};

    if (widget.source.type == SourceType.webdav || widget.source.type == SourceType.alist) {
       final uri = Uri.parse(widget.source.address).replace(path: '${Uri.parse(widget.source.address).path}${item.path}');
       playUrl = uri.toString();
       headers = {'Authorization': 'Basic ${base64.encode(utf8.encode('${widget.source.username}:${widget.source.password}'))}'};
    } else if (widget.source.type == SourceType.smb) {
       playUrl = "smb://${widget.source.username}:${widget.source.password}@${widget.source.address}/${widget.source.shareName}${item.path}";
    } else if (widget.source.type == SourceType.local) {
       playUrl = item.path;
    }

    Navigator.push(
      context,
      CupertinoPageRoute(
        builder: (_) => PlayerScreen(
          url: playUrl,
          title: item.name,
          headers: headers,
        ),
      ),
    );
  }
}

class BrowserItem {
  final String name;
  final String path;
  final bool isDir;
  final int size;
  BrowserItem({required this.name, required this.path, required this.isDir, required this.size});
}
