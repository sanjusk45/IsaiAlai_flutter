import 'dart:convert';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/foundation.dart';

/// A picked file as a URI the app can display or play: `file://` on
/// Android/iOS, `blob:` on web (valid until the tab is closed).
class PickedMedia {
  final String uri;
  final String name;
  final double sizeMb;
  const PickedMedia(this.uri, this.name, this.sizeMb);
}

Future<PickedMedia?> pickMedia({required FileType type, String mime = 'application/octet-stream'}) async {
  try {
    final file = await FilePicker.pickFile(type: type);
    if (file == null) return null;
    final bytes = file.lengthSync() ?? await file.length() ?? 0;
    final sizeMb = bytes / (1024 * 1024);
    final scheme = file.uri.scheme;
    if (scheme == 'file' || scheme == 'blob' || scheme == 'http' || scheme == 'https' || scheme == 'data') {
      return PickedMedia(file.uri.toString(), file.name, sizeMb);
    }
    // e.g. Android content:// URIs: inline the bytes so they stay readable.
    final data = await file.readAsBytes();
    return PickedMedia('data:$mime;base64,${base64Encode(data)}', file.name, sizeMb);
  } catch (e) {
    debugPrint('File pick failed: $e');
    return null;
  }
}

Future<PickedMedia?> pickImage() => pickMedia(type: FileType.image, mime: 'image/jpeg');
Future<PickedMedia?> pickAudio() => pickMedia(type: FileType.audio, mime: 'audio/mpeg');
