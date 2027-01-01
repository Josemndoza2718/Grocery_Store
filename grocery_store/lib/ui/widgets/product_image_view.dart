import 'dart:io';
import 'dart:typed_data';

import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:grocery_store/core/resource/images.dart';
import 'package:grocery_store/core/utils/product_image.dart';

/// Shows a product image whatever it is: an internet URL (cached on the
/// device, works offline after the first load), an inline thumbnail stored
/// in Firestore, or a legacy local file path (only visible on the phone that
/// took it). Falls back to the "image not found" picture.
class ProductImageView extends StatefulWidget {
  const ProductImageView({
    super.key,
    required this.image,
    this.fit = BoxFit.cover,
    this.width,
    this.height,
  });

  final String image;
  final BoxFit fit;
  final double? width;
  final double? height;

  @override
  State<ProductImageView> createState() => _ProductImageViewState();
}

class _ProductImageViewState extends State<ProductImageView> {
  /// Decoded inline thumbnail. Kept between rebuilds so Flutter's image
  /// cache reuses the decoded picture instead of decoding it every frame.
  Uint8List? _inlineBytes;

  @override
  void initState() {
    super.initState();
    _decode();
  }

  @override
  void didUpdateWidget(covariant ProductImageView oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!identical(oldWidget.image, widget.image) &&
        oldWidget.image != widget.image) {
      _decode();
    }
  }

  void _decode() => _inlineBytes = ProductImageRef.inlineBytes(widget.image);

  Widget _placeholder() => Image.asset(
        AppImages.imageNotFound,
        fit: widget.fit,
        width: widget.width,
        height: widget.height,
      );

  @override
  Widget build(BuildContext context) {
    final image = widget.image;

    if (ProductImageRef.isRemote(image)) {
      return CachedNetworkImage(
        imageUrl: image,
        fit: widget.fit,
        width: widget.width,
        height: widget.height,
        placeholder: (_, __) =>
            const Center(child: CircularProgressIndicator(strokeWidth: 2)),
        errorWidget: (_, __, ___) => _placeholder(),
      );
    }

    final bytes = _inlineBytes;
    if (bytes != null) {
      return Image.memory(
        bytes,
        fit: widget.fit,
        width: widget.width,
        height: widget.height,
        gaplessPlayback: true,
        errorBuilder: (_, __, ___) => _placeholder(),
      );
    }

    if (ProductImageRef.isLocalPath(image)) {
      return Image.file(
        File(image),
        fit: widget.fit,
        width: widget.width,
        height: widget.height,
        errorBuilder: (_, __, ___) => _placeholder(),
      );
    }

    return _placeholder();
  }
}
