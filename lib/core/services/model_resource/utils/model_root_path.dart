/// 解析模型资源的根目录：资源文件统一放在 `<根目录>/<资源子目录>` 下。
///
/// Windows 支持便携模式：可执行文件所在目录可写时直接使用该目录，资源随程序走；
/// 不可写（如安装在 Program Files）时回退文档目录。其他平台统一使用文档目录。
///
/// 平台事实由调用方探测后传入，使分支规则可脱离运行平台验证。
String resolveModelRootPath({
  required bool windows,
  required String executableDir,
  required bool executableWritable,
  required String documentsPath,
}) {
  if (windows && executableWritable) {
    return executableDir;
  }
  return documentsPath;
}
