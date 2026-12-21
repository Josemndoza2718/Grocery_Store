import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:image/image.dart' as img;
import 'package:image_picker/image_picker.dart';

/// What a product's `image` string points to.
///
/// - **Remote**: an `http(s)://` URL on the internet.
/// - **Inline**: a small JPEG thumbnail stored inside the product document
///   as a data URI (`data:image/jpeg;base64,...`). Used for photos taken with
///   the camera or picked from the gallery while Firebase Storage is not
///   available (it needs the Blaze plan).
/// - **Local**: legacy path to a file on the phone where it was taken (old
///   products). Only that phone can show it.
abstract final class ProductImageRef {
  static const String _inlinePrefix = 'data:image/';

  static bool isRemote(String image) =>
      image.startsWith('http://') || image.startsWith('https://');

  static bool isInline(String image) => image.startsWith(_inlinePrefix);

  static bool isLocalPath(String image) =>
      image.isNotEmpty && !isRemote(image) && !isInline(image);

  /// Bytes of an inline thumbnail, or `null` if [image] is not a valid one.
  static Uint8List? inlineBytes(String image) {
    if (!isInline(image)) return null;
    final comma = image.indexOf(',');
    if (comma < 0) return null;
    try {
      return base64Decode(image.substring(comma + 1));
    } on FormatException {
      return null;
    }
  }

  /// Validates an image URL typed by the user. Returns an error message, or
  /// `null` when it is valid.
  static String? validateUrl(String input) {
    final value = input.trim();
    if (value.isEmpty) return 'Escribe o pega la dirección de la imagen';
    final uri = Uri.tryParse(value);
    if (uri == null ||
        !(uri.scheme == 'http' || uri.scheme == 'https') ||
        uri.host.isEmpty) {
      return 'La dirección debe empezar por http:// o https://';
    }
    if (value.length > 2048) return 'La dirección es demasiado larga';
    return null;
  }
}

/// Thrown when a picked photo cannot be turned into a thumbnail.
class ProductImageException implements Exception {
  final String message;
  const ProductImageException(this.message);
  @override
  String toString() => message;
}

/// Picks a photo (camera or gallery) and turns it into a small JPEG
/// thumbnail stored as a data URI, so it can be saved in Firestore and seen
/// on every device.
class ProductImagePicker {
  /// Longest side of the thumbnail, in pixels.
  static const int maxSide = 400;

  /// Upper bound of the JPEG size (the data URI is ~33 % bigger). Keeps the
  /// product document far below Firestore's 1 MiB limit.
  static const int maxBytes = 80 * 1024;

  ProductImagePicker({ImagePicker? picker}) : _picker = picker ?? ImagePicker();

  final ImagePicker _picker;

  /// Returns the thumbnail data URI, or `null` if the user cancelled.
  Future<String?> pick(ImageSource source) async {
    final picked = await _picker.pickImage(
      source: source,
      // Let the platform downscale first: decoding a 12 MP photo in Dart is
      // slow and memory hungry.
      maxWidth: maxSide * 2,
      maxHeight: maxSide * 2,
      imageQuality: 90,
    );
    if (picked == null) return null;

    final bytes = await picked.readAsBytes();
    final jpeg = await compute(createThumbnail, bytes);
    if (jpeg == null) {
      throw const ProductImageException(
          'No se pudo procesar la imagen. Prueba con otra foto.');
    }
    return 'data:image/jpeg;base64,${base64Encode(jpeg)}';
  }
}

/// Resizes [bytes] to at most [ProductImagePicker.maxSide] px and encodes it
/// as JPEG under [ProductImagePicker.maxBytes], lowering the quality if
/// needed. Returns `null` if the image cannot be decoded or stays too big.
///
/// Top-level so it can run in a background isolate with `compute`.
Uint8List? createThumbnail(Uint8List bytes) {
  final decoded = img.decodeImage(bytes);
  if (decoded == null) return null;

  // Photos from the camera may carry an EXIF rotation instead of rotated
  // pixels: apply it so the thumbnail is upright everywhere.
  final upright = img.bakeOrientation(decoded);

  final longest =
      upright.width > upright.height ? upright.width : upright.height;
  final resized = longest <= ProductImagePicker.maxSide
      ? upright
      : img.copyResize(
          upright,
          width: upright.width >= upright.height
              ? ProductImagePicker.maxSide
              : null,
          height: upright.height > upright.width
              ? ProductImagePicker.maxSide
              : null,
          interpolation: img.Interpolation.average,
        );

  for (final quality in [75, 60, 45, 30]) {
    final jpeg = img.encodeJpg(resized, quality: quality);
    if (jpeg.length <= ProductImagePicker.maxBytes) return jpeg;
  }
  return null;
}
