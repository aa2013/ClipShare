/// 快捷栏条目预置色档。
///
/// 只存枚举名，渲染时映射到主题语义色，保证明暗主题下色块都可见。
enum QuickBarTone {
  brand,
  info,
  success,
  warning,
  danger;

  /// 解析存储的色档名，未知值返回 null。
  static QuickBarTone? parse(String? value) {
    if (value == null || value.isEmpty) {
      return null;
    }
    for (final tone in values) {
      if (tone.name == value) {
        return tone;
      }
    }
    return null;
  }
}
