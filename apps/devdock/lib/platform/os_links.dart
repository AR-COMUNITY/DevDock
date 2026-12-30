import 'package:flutter/services.dart';
import 'package:url_launcher/url_launcher.dart';

/// Opens [link] in the browser of the device. False when there is none.
Future<bool> openInBrowser(Uri link) async {
  try {
    return await launchUrl(link, mode: LaunchMode.externalApplication);
  } on PlatformException {
    return false;
  }
}
