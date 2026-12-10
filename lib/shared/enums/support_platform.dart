import 'package:clipshare/shared/extensions/string_extension.dart';
import 'package:material_ui/material_ui.dart';
import 'package:simple_icons/simple_icons.dart';

enum SupportPlatForm {
  android,
  iOS,
  linux,
  macos,
  windows;

  @override
  String toString() {
    switch (this) {
      case .android:
        return 'Android';
      case .iOS:
        return 'iOS';
      case .linux:
        return 'Linux';
      case .macos:
        return 'macOS';
      case .windows:
        return 'Windows';
    }
  }

  IconData get icon {
    switch (this) {
      case .android:
        return SimpleIcons.android;
      case .iOS:
        return SimpleIcons.ios;
      case .linux:
        return SimpleIcons.linux;
      case .macos:
        return SimpleIcons.macos;
      case .windows:
        return Icons.laptop_windows_outlined;
    }
  }

  static SupportPlatForm getValue(String name) => SupportPlatForm.values.firstWhere(
    (e) => e.name.equalsIgnoreCase(name),
    orElse: () {
      throw "key '$name' unknown on SupportPlatForm";
    },
  );
}
