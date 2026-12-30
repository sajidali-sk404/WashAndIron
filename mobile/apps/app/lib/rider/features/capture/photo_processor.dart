import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:image/image.dart' as img;

/// Upright, at most 1600 px on the long side, and without the camera's
/// metadata, which can hold a location.
Uint8List processPhoto(Uint8List source) {
  final decoded = img.decodeImage(source);
  if (decoded == null) throw const FormatException('not an image');
  var photo = img.bakeOrientation(decoded);
  final longest = max(photo.width, photo.height);
  if (longest > 1600) {
    photo = photo.width >= photo.height
        ? img.copyResize(photo, width: 1600)
        : img.copyResize(photo, height: 1600);
  }
  photo.exif = img.ExifData();
  return img.encodeJpg(photo, quality: 82);
}

Future<Uint8List> processPhotoInBackground(Uint8List source) =>
    compute(processPhoto, source);
