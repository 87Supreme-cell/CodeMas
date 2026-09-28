import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

/// An asset bundle holding exactly [files] (path to contents). Any other
/// path fails the way a missing bundled asset does, with a [FlutterError].
class MapBundle extends CachingAssetBundle {
  MapBundle(this.files);

  final Map<String, String> files;

  @override
  Future<ByteData> load(String key) async {
    final contents = files[key];
    if (contents == null) {
      throw FlutterError('Unable to load asset: "$key".');
    }
    return ByteData.sublistView(Uint8List.fromList(utf8.encode(contents)));
  }
}
