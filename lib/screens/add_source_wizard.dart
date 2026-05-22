import 'package:flutter/material.dart';
import 'package:flutter/cupertino.dart';
import 'package:dart_smb2/dart_smb2.dart';
import '../models/media_source.dart';
import '../services/database_service.dart';

class AddSourceWizard extends StatefulWidget {
  const AddSourceWizard({super.key});

  @override
  State<AddSourceWizard> createState() => _AddSourceWizardState();
}

class _AddSourceWizardState extends State<AddSourceWizard> {
  int _step = 0; // 0: Select Category, 1: Configure Type & Details
  SourceCategory? _selectedCategory;
  SourceType? _selectedType;

  final _nameCtrl = TextEditingController();
  final _addrCtrl = TextEditingController();
  final _userCtrl = TextEditingController();
  final _passCtrl = TextEditingController();
  final _shareCtrl = TextEditingController();
  final _mountCtrl = TextEditingController();

  List<String> _availableShares = [];
  bool _isScanning = false;

  Future<void> _scanSMB() async {
    if (_addrCtrl.text.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('请先填写服务器地址')));
      return;
    }

    setState(() {
      _isScanning = true;
      _availableShares = [];
    });

    try {
      final shares = await Smb2Pool.listSharesOn(
        host: _addrCtrl.text,
        user: _userCtrl.text.isEmpty ? null : _userCtrl.text,
        password: _passCtrl.text.isEmpty ? null : _passCtrl.text,
      );
      
      setState(() {
        // Filter out IPC$ and hidden shares
        _availableShares = shares
            .map((s) => s.name)
            .where((name) => !name.endsWith("\$") && name != "IPC")
            .toList();
            
        _isScanning = false;
        if (_availableShares.isNotEmpty) {
           _shareCtrl.text = _availableShares.first;
        }
      });
    } catch (e) {
      setState(() => _isScanning = false);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('扫描失败: $e'), backgroundColor: Colors.red));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        title: Text(_step == 0 ? '添加影视来源' : _getStepTitle()),
        backgroundColor: Colors.black,
        foregroundColor: Colors.white,
        leading: _step > 0 
          ? IconButton(icon: const Icon(CupertinoIcons.back), onPressed: () => setState(() => _step = 0))
          : null,
      ),
      body: _step == 0 ? _buildCategorySelection() : _buildConfiguration(),
    );
  }

  String _getStepTitle() {
    switch (_selectedCategory) {
      case SourceCategory.local: return '本地文件';
      case SourceCategory.network: return '网络存储';
      case SourceCategory.cloud: return '云盘存储';
      case SourceCategory.server: return '媒体服务器';
      default: return '配置来源';
    }
  }

  Widget _buildCategorySelection() {
    return ListView(
      padding: const EdgeInsets.all(24),
      children: [
        const Text('选择添加方式', style: TextStyle(color: Colors.white54, fontSize: 13)),
        const SizedBox(height: 16),
        _categoryTile(SourceCategory.local, '本地文件', '手机、电视本地或外接存储', CupertinoIcons.device_phone_portrait, Colors.blue),
        const SizedBox(height: 12),
        _categoryTile(SourceCategory.network, '网络存储', 'SMB, NFS, WebDAV (NAS 共享)', CupertinoIcons.desktopcomputer, Colors.green),
        const SizedBox(height: 12),
        _categoryTile(SourceCategory.cloud, '云盘存储', '115, 百度, 阿里, 夸克 (通过 Alist)', CupertinoIcons.cloud_fill, Colors.cyan),
        const SizedBox(height: 12),
        _categoryTile(SourceCategory.server, '媒体服务器', 'Emby, Jellyfin, Plex', CupertinoIcons.play_circle_fill, Colors.orange),
      ],
    );
  }

  Widget _categoryTile(SourceCategory cat, String title, String sub, IconData icon, Color color) {
    return Container(
      decoration: BoxDecoration(color: Colors.white.withOpacity(0.08), borderRadius: BorderRadius.circular(12)),
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
        leading: Icon(icon, color: color, size: 28),
        title: Text(title, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
        subtitle: Text(sub, style: const TextStyle(color: Colors.white30, fontSize: 12)),
        trailing: const Icon(CupertinoIcons.chevron_right, color: Colors.white24, size: 16),
        onTap: () {
          setState(() {
            _selectedCategory = cat;
            _step = 1;
            if (cat == SourceCategory.local) _selectedType = SourceType.local;
            if (cat == SourceCategory.network) _selectedType = SourceType.smb;
            if (cat == SourceCategory.cloud) _selectedType = SourceType.alist;
            if (cat == SourceCategory.server) _selectedType = SourceType.emby;
          });
        },
      ),
    );
  }

  Widget _buildConfiguration() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (_selectedCategory == SourceCategory.network) ...[
            const Text('协议类型', style: TextStyle(color: Colors.white54, fontSize: 13)),
            const SizedBox(height: 12),
            _buildTypeSwitcher([SourceType.smb, SourceType.webdav, SourceType.nfs]),
            const SizedBox(height: 24),
          ],
          if (_selectedCategory == SourceCategory.server) ...[
            const Text('服务器类型', style: TextStyle(color: Colors.white54, fontSize: 13)),
            const SizedBox(height: 12),
            _buildTypeSwitcher([SourceType.emby, SourceType.jellyfin, SourceType.plex]),
            const SizedBox(height: 24),
          ],
          
          _iosField(_nameCtrl, '显示名称', '例如: ${_selectedCategory == SourceCategory.cloud ? "我的115网盘" : "我的电影库"}'),
          const SizedBox(height: 16),
          _iosField(_addrCtrl, _getAddressLabel(), _getAddressHint()),
          const SizedBox(height: 16),
          
          if (_selectedType != SourceType.local && _selectedType != SourceType.nfs) ...[
            _iosField(_userCtrl, '用户名', 'Username'),
            const SizedBox(height: 16),
            _iosField(_passCtrl, '密码', 'Password', obscure: true),
          ],

          if (_selectedType == SourceType.smb) ...[
            const SizedBox(height: 16),
            const Text('共享设置', style: TextStyle(color: Colors.white54, fontSize: 13)),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(child: _iosField(_shareCtrl, '共享名称', '选择或填写', readOnly: _availableShares.isNotEmpty)),
                const SizedBox(width: 8),
                Padding(
                  padding: const EdgeInsets.only(top: 20),
                  child: _isScanning 
                    ? const CupertinoActivityIndicator()
                    : CupertinoButton(
                        padding: const EdgeInsets.symmetric(horizontal: 16),
                        color: CupertinoColors.activeBlue.withOpacity(0.1),
                        onPressed: _scanSMB,
                        child: const Text('扫描', style: TextStyle(color: CupertinoColors.activeBlue, fontSize: 14)),
                      ),
                ),
              ],
            ),
            if (_availableShares.isNotEmpty) ...[
              const SizedBox(height: 8),
              Container(
                decoration: BoxDecoration(color: Colors.white10, borderRadius: BorderRadius.circular(10)),
                child: Column(
                  children: _availableShares.map((s) => ListTile(
                    title: Text(s, style: const TextStyle(color: Colors.white, fontSize: 14)),
                    trailing: _shareCtrl.text == s ? const Icon(CupertinoIcons.check_mark, size: 16, color: CupertinoColors.activeBlue) : null,
                    onTap: () => setState(() => _shareCtrl.text = s),
                  )).toList(),
                ),
              ),
            ],
          ],
          
          if (_selectedType == SourceType.nfs || _selectedType == SourceType.local) ...[
             const SizedBox(height: 16),
             _iosField(_mountCtrl, '文件夹路径', '例如: /volume1/video'),
          ],

          const SizedBox(height: 48),
          SizedBox(
            width: double.infinity,
            height: 50,
            child: CupertinoButton.filled(
              onPressed: _handleSave,
              child: const Text('连接并保存', style: TextStyle(fontWeight: FontWeight.bold)),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTypeSwitcher(List<SourceType> types) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(color: Colors.white10, borderRadius: BorderRadius.circular(10)),
      child: Row(
        children: types.map((t) {
          bool active = _selectedType == t;
          return Expanded(
            child: GestureDetector(
              onTap: () => setState(() {
                _selectedType = t;
                _availableShares = [];
              }),
              child: Container(
                padding: const EdgeInsets.symmetric(vertical: 8),
                decoration: BoxDecoration(
                  color: active ? Colors.white24 : Colors.transparent,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Center(
                  child: Text(
                    t.name.toUpperCase(), 
                    style: TextStyle(color: active ? Colors.white : Colors.white54, fontSize: 12, fontWeight: FontWeight.bold)
                  ),
                ),
              ),
            ),
          );
        }).toList(),
      ),
    );
  }

  String _getAddressLabel() {
    switch (_selectedType) {
      case SourceType.local: return '根目录';
      case SourceType.alist: return 'Alist API 地址';
      case SourceType.nfs: return 'NFS 服务器地址';
      default: return '服务器 IP 地址';
    }
  }

  String _getAddressHint() {
    switch (_selectedType) {
      case SourceType.local: return '/';
      case SourceType.alist: return '192.168.3.104:5244';
      default: return '例如: 192.168.3.xxx';
    }
  }

  Widget _iosField(TextEditingController ctrl, String label, String hint, {bool obscure = false, bool readOnly = false}) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(left: 4, bottom: 8),
          child: Text(label, style: const TextStyle(color: Colors.white70, fontSize: 13)),
        ),
        CupertinoTextField(
          controller: ctrl,
          obscureText: obscure,
          readOnly: readOnly,
          placeholder: hint,
          padding: const EdgeInsets.all(16),
          style: TextStyle(color: readOnly ? Colors.white54 : Colors.white),
          placeholderStyle: const TextStyle(color: Colors.white30),
          decoration: BoxDecoration(
            color: Colors.white.withOpacity(0.08),
            borderRadius: BorderRadius.circular(10),
          ),
        ),
      ],
    );
  }

  Future<void> _handleSave() async {
    if (_nameCtrl.text.isEmpty || _addrCtrl.text.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('请填写名称和地址')));
      return;
    }

    final source = MediaSource(
      name: _nameCtrl.text,
      category: _selectedCategory!,
      type: _selectedType!,
      address: _addrCtrl.text,
      username: _userCtrl.text,
      password: _passCtrl.text,
      shareName: _shareCtrl.text,
      mountPath: _mountCtrl.text,
    );

    await DatabaseService().insertSource(source);
    if (mounted) Navigator.pop(context, true);
  }
}
