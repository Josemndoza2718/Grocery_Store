import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:grocery_store/core/utils/product_image.dart';
import 'package:grocery_store/domain/entities/cart.dart';
import 'package:grocery_store/domain/entities/product.dart';
import 'package:image/image.dart' as img;

Product _product(String image) => Product(
      id: 'p1',
      name: 'Harina',
      description: '',
      price: 1.5,
      image: image,
      idStock: 'H-1',
      stockQuantity: 10,
      quantityToBuy: 2,
    );

void main() {
  group('ProductImageRef', () {
    test('classifies URLs, inline thumbnails and legacy local paths', () {
      const url = 'https://example.com/harina.jpg';
      const inline = 'data:image/jpeg;base64,AAAA';
      const local = '/data/user/0/app/files/harina.jpg';

      expect(ProductImageRef.isRemote(url), isTrue);
      expect(ProductImageRef.isInline(inline), isTrue);
      expect(ProductImageRef.isLocalPath(local), isTrue);
      expect(ProductImageRef.isLocalPath(url), isFalse);
      expect(ProductImageRef.isLocalPath(inline), isFalse);
      expect(ProductImageRef.isLocalPath(''), isFalse);
    });

    test('decodes inline thumbnails and rejects broken ones', () {
      final bytes = [1, 2, 3, 4];
      final inline = 'data:image/jpeg;base64,${base64Encode(bytes)}';
      expect(ProductImageRef.inlineBytes(inline), bytes);
      expect(ProductImageRef.inlineBytes('data:image/jpeg;base64,***'), isNull);
      expect(ProductImageRef.inlineBytes('https://x.com/a.jpg'), isNull);
    });

    test('validates internet image URLs', () {
      expect(
          ProductImageRef.validateUrl(' https://example.com/a.png '), isNull);
      expect(ProductImageRef.validateUrl('http://example.com/a'), isNull);
      expect(ProductImageRef.validateUrl(''), isNotNull);
      expect(ProductImageRef.validateUrl('example.com/a.png'), isNotNull);
      expect(ProductImageRef.validateUrl('ftp://example.com/a.png'), isNotNull);
      expect(ProductImageRef.validateUrl('https://'), isNotNull);
    });
  });

  group('createThumbnail', () {
    test('resizes a big photo to 400 px and keeps it under the size limit', () {
      final photo = img.Image(width: 1600, height: 1200);
      // Noise so the JPEG is not trivially small.
      for (var y = 0; y < photo.height; y++) {
        for (var x = 0; x < photo.width; x++) {
          photo.setPixelRgb(x, y, (x * 7) % 256, (y * 13) % 256, (x * y) % 256);
        }
      }
      final thumbnail = createThumbnail(img.encodePng(photo));

      expect(thumbnail, isNotNull);
      expect(thumbnail!.length, lessThanOrEqualTo(ProductImagePicker.maxBytes));
      final decoded = img.decodeJpg(thumbnail)!;
      expect(decoded.width, ProductImagePicker.maxSide);
      expect(decoded.height, 300);
    });

    test('keeps small images at their size', () {
      final small = img.Image(width: 120, height: 200);
      final decoded = img.decodeJpg(createThumbnail(img.encodePng(small))!)!;
      expect(decoded.width, 120);
      expect(decoded.height, 200);
    });

    test('returns null for data that is not an image', () {
      expect(createThumbnail(utf8.encode('not an image')), isNull);
    });
  });

  group('inline thumbnails are not copied into carts', () {
    test('product keeps it, the cart copy drops it, URLs are kept', () {
      const inline = 'data:image/jpeg;base64,AAAA';
      const url = 'https://example.com/a.jpg';

      expect(_product(inline).toJson()['imageUrl'], inline);
      expect(
          _product(inline).toJson(includeInlineImage: false)['imageUrl'], '');

      final cart = Cart(
        id: 'c1',
        ownerId: 'cl1',
        products: [_product(inline), _product(url)],
      );
      final products = cart.toJson()['products'] as List;
      expect(products[0]['imageUrl'], '');
      expect(products[1]['imageUrl'], url);
    });
  });
}
