import 'package:injectable/injectable.dart';
import 'package:url_launcher/url_launcher.dart';

/// Opens web pages outside the app, keeping `url_launcher` behind one seam.
abstract interface class ExternalLinkLauncher {
  /// Opens [url] in a new browser tab on Web and in the default browser
  /// elsewhere. Returns `false` when nothing could handle it.
  Future<bool> open(Uri url);
}

@LazySingleton(as: ExternalLinkLauncher)
final class UrlLauncherExternalLinkLauncher implements ExternalLinkLauncher {
  const UrlLauncherExternalLinkLauncher();

  @override
  Future<bool> open(Uri url) => launchUrl(
    url,
    mode: LaunchMode.externalApplication,
    webOnlyWindowName: '_blank',
  );
}
