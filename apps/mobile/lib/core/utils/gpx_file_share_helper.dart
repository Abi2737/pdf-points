import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'gpx_file_share_stub.dart'
    if (dart.library.io) 'gpx_file_share_io.dart' as impl;

export 'gpx_file_share_stub.dart'
    if (dart.library.io) 'gpx_file_share_io.dart';

typedef GpxFileExporter = Future<bool> Function({
  required String filename,
  required String xmlContent,
  String? subject,
  String? text,
  bool preferDirectDownload,
});

/// Overridable GPX Share/Download exporter (uses native Android/iOS temp file
/// + SharePlus / FilePicker.saveFile in production, mockable in widget tests).
final gpxFileExporterProvider = Provider<GpxFileExporter>(
  (ref) => impl.shareOrDownloadGpxFile,
);

