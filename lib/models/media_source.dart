enum SourceCategory {
  local,
  network,
  cloud,
  server,
}

enum SourceType {
  local,
  smb,
  nfs,
  webdav,
  alist,    // For 115, Baidu, etc.
  emby,
  jellyfin,
  plex,
}

class MediaSource {
  final int? id;
  final String name;
  final SourceCategory category;
  final SourceType type;
  final String address;
  final String? username;
  final String? password;
  final String? shareName; // For SMB
  final String? mountPath; // For Local/NFS export
  final String? extraConfig;

  MediaSource({
    this.id,
    required this.name,
    required this.category,
    required this.type,
    required this.address,
    this.username,
    this.password,
    this.shareName,
    this.mountPath,
    this.extraConfig,
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'name': name,
      'category': category.index,
      'type': type.index,
      'address': address,
      'username': username,
      'password': password,
      'share_name': shareName,
      'mount_path': mountPath,
      'extra_config': extraConfig,
    };
  }

  factory MediaSource.fromMap(Map<String, dynamic> map) {
    return MediaSource(
      id: map['id'],
      name: map['name'],
      category: SourceCategory.values[map['category']],
      type: SourceType.values[map['type']],
      address: map['address'],
      username: map['username'],
      password: map['password'],
      shareName: map['share_name'],
      mountPath: map['mount_path'],
      extraConfig: map['extra_config'],
    );
  }
}
