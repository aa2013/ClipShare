class StorageItem implements Comparable<StorageItem> {
  /// 存储路径，明文形式（相对存储客户端的 baseDir，无开头的 `/`），
  /// 可直接回灌给 list/downloadFile/readFileBytes 等方法。
  final String path;
  final String name;
  final bool isDir;
  final List<StorageItem> children;

  const StorageItem({
    required this.path,
    required this.name,
    required this.isDir,
    required this.children,
  });

  @override
  int compareTo(StorageItem other) {
    if (isDir && !other.isDir) {
      return -1;
    } else if (!isDir && other.isDir) {
      return 1;
    } else {
      return name.toLowerCase().compareTo(other.name.toLowerCase());
    }
  }
}
