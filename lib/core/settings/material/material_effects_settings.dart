/// 全局材质效果偏好，对应 UI 库 CMaterialConfig 的毛玻璃与渐变开关。
class MaterialEffectsSettings {
  /// 毛玻璃：玻璃卡片、面板与背景启用模糊；关闭后改用不透明纯色底。
  final bool useBlur;

  /// 渐变：背景光晕、品牌色与浮层面板使用渐变；关闭后改用纯色填充。
  final bool useGradient;

  const MaterialEffectsSettings({
    this.useBlur = true,
    this.useGradient = true,
  });
}
