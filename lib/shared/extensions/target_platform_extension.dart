import 'package:clipshare/shared/enums/support_platform.dart';
import 'package:flutter/foundation.dart';

extension TargetPlatformExt on TargetPlatform {
  SupportPlatForm? toSupportPlatform(){
    switch(this){
      case TargetPlatform.android:
        return .android;
      case TargetPlatform.iOS:
        return .iOS;
      case TargetPlatform.linux:
        return .linux;
      case TargetPlatform.macOS:
        return .macos;
      case TargetPlatform.windows:
        return .windows;
      default:
        return null;
    }
  }
}
