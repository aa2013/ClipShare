
import 'package:desktop_drop/desktop_drop.dart';

class DropItemFileUri extends DropItem {
  final String uri;
  final String fileName;
  final int size;

  DropItemFileUri(
    this.uri,
    this.fileName,
    this.size, {
    super.bytes,
    super.lastModified,
    super.extraAppleBookmark,
  }) : super(
          uri,
          mimeType: 'uri',
          name: fileName,
          length: size,
        );

  @override
  Future<int> length() {
    return Future.value(size);
  }

  @override
  String get name => fileName;
}

class MyDropItem {
  final DropItem value;

  MyDropItem(this.value);

  @override
  int get hashCode => value.path.hashCode;

  @override
  bool operator ==(Object other) {
    return identical(this, other) || other is MyDropItem && runtimeType == other.runtimeType && value.path == other.value.path;
  }
}
