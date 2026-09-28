import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';

/// Opens web links outside the app. An interface so tests can use a fake.
abstract class LinkLauncher {
  /// Returns false when the link couldn't be opened.
  Future<bool> open(String url);
}

/// Opens https links in the browser; refuses every other scheme.
class UrlLinkLauncher implements LinkLauncher {
  const UrlLinkLauncher();

  @override
  Future<bool> open(String url) async {
    final uri = Uri.tryParse(url);
    if (uri == null || uri.scheme != 'https' || uri.host.isEmpty) return false;
    try {
      return await launchUrl(uri, mode: LaunchMode.externalApplication);
    } on Exception {
      return false;
    }
  }
}

/// Opens [url] with the provided [LinkLauncher]. If that fails, it shows the
/// URL in a snack bar so the learner can copy it.
Future<void> openLink(BuildContext context, String url) async {
  final messenger = ScaffoldMessenger.of(context);
  final opened = await context.read<LinkLauncher>().open(url);
  if (!opened) {
    messenger.showSnackBar(
      SnackBar(content: SelectableText("Couldn't open $url")),
    );
  }
}
