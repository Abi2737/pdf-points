import 'dart:convert';
import 'dart:typed_data';

import 'package:share_plus/share_plus.dart';

import 'gpx_platform_helper.dart';

/// Exports a GPX 1.1 XML payload on Web (direct browser download or Web Share).
Future<bool> shareOrDownloadGpxFile({
  required String filename,
  required String xmlContent,
  String? subject,
  String? text,
  bool preferDirectDownload = false,
}) async {
  if (preferDirectDownload) {
    if (downloadGpxInBrowser(filename: filename, xmlContent: xmlContent)) {
      return true;
    }
  }
  try {
    await SharePlus.instance.share(
      ShareParams(
        files: [
          XFile.fromData(
            Uint8List.fromList(utf8.encode(xmlContent)),
            name: filename,
            mimeType: 'application/gpx+xml',
          ),
        ],
        subject: subject ?? filename,
        text: text,
      ),
    );
    return true;
  } catch (_) {
    return downloadGpxInBrowser(filename: filename, xmlContent: xmlContent);
  }
}
