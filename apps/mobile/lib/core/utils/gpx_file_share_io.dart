import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

/// Exports a GPX 1.1 XML payload on native Android/iOS/Desktop:
/// - When [preferDirectDownload] is true, opens the native system "Save file"
///   picker (Downloads / Files) via [FilePicker.platform.saveFile], falling
///   back to the native Share sheet if unsupported or unavailable.
/// - For sharing (Strava / WhatsApp / Files), writes a real temp `.gpx` file
///   so Android FileProvider delivers a valid readable URI cleanly.
Future<bool> shareOrDownloadGpxFile({
  required String filename,
  required String xmlContent,
  String? subject,
  String? text,
  bool preferDirectDownload = false,
}) async {
  final bytes = Uint8List.fromList(utf8.encode(xmlContent));

  if (preferDirectDownload) {
    try {
      final savedUri = await FilePicker.saveFile(
        dialogTitle: subject ?? filename,
        fileName: filename,
        type: FileType.custom,
        allowedExtensions: const ['gpx'],
        bytes: bytes,
      );
      if (savedUri != null) {
        return true;
      }
      // User explicitly dismissed the save dialog — do not pop up a second sheet.
      return false;
    } catch (_) {
      // Fallback to native Share sheet below if SAF saveFile isn't available.
    }
  }

  try {
    final tempDir = await getTemporaryDirectory();
    final safeName = filename.replaceAll(RegExp(r'[^a-zA-Z0-9._-]'), '_');
    final file = File('${tempDir.path}/$safeName');
    file.writeAsBytesSync(bytes, flush: true);
    await SharePlus.instance.share(
      ShareParams(
        files: [XFile(file.path, name: safeName, mimeType: 'application/gpx+xml')],
        subject: subject ?? safeName,
        text: text,
      ),
    );
    return true;
  } catch (_) {
    return false;
  }
}
