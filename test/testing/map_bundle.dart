import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

const String _assetManifest = 'AssetManifest.bin';

/// An asset bundle holding exactly [files] (path to contents), plus an asset
/// manifest listing them. Any other path fails the way a missing bundled
/// asset does, with a [FlutterError].
class MapBundle extends CachingAssetBundle {
  MapBundle(this.files);

  final Map<String, String> files;

  /// Every path passed to [loadString], in order, including repeats.
  final List<String> requested = [];

  @override
  Future<String> loadString(String key, {bool cache = true}) {
    requested.add(key);
    return super.loadString(key, cache: cache);
  }

  @override
  Future<ByteData> load(String key) async {
    if (key == _assetManifest) {
      return const StandardMessageCodec().encodeMessage({
        for (final path in files.keys) path: <Object?>[],
      })!;
    }
    final contents = files[key];
    if (contents == null) {
      throw FlutterError('Unable to load asset: "$key".');
    }
    return ByteData.sublistView(Uint8List.fromList(utf8.encode(contents)));
  }
}
