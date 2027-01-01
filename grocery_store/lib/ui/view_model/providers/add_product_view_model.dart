import 'package:flutter/material.dart';
import 'package:grocery_store/core/errors/failure.dart';
import 'package:grocery_store/core/utils/product_image.dart';
import 'package:grocery_store/domain/entities/product.dart';
import 'package:grocery_store/domain/use_cases/product/create_product_use_cases.dart';
import 'package:grocery_store/domain/use_cases/product/update_products_use_cases.dart';
import 'package:image_picker/image_picker.dart';

/// State of the create / edit product form.
///
/// It lives for the whole session (it is shared by every opening of the
/// form), so [startEditing] must be called each time the form opens.
class AddProductViewModel extends ChangeNotifier {
  final CreateProductsUseCases createProductsUseCases;
  final UpdateProductsUseCases updateProductsUseCases;
  final ProductImagePicker _imagePicker;

  /// Firebase Auth UID of the logged-in user.
  final String userId;

  AddProductViewModel({
    required this.userId,
    required this.createProductsUseCases,
    required this.updateProductsUseCases,
    ProductImagePicker? imagePicker,
  }) : _imagePicker = imagePicker ?? ProductImagePicker();

  /// Image of the product being edited: an internet URL, an inline thumbnail
  /// or (legacy) a local path. Empty = no image.
  String _image = '';
  bool _processingImage = false;

  String get image => _image;
  bool get isProcessingImage => _processingImage;

  /// Resets the form state when it opens: the image of [product] when
  /// editing, none when creating. Does not notify (called from initState).
  void startEditing(Product? product) {
    _image = product?.image ?? '';
    _processingImage = false;
  }

  /// Sets an internet image. Returns an error message if the URL is invalid.
  String? setImageUrl(String url) {
    final error = ProductImageRef.validateUrl(url);
    if (error != null) return error;
    _image = url.trim();
    notifyListeners();
    return null;
  }

  /// Takes / picks a photo and stores it as a small thumbnail. Returns an
  /// error message if it could not be processed; `null` on success or when
  /// the user cancels.
  Future<String?> pickImage(ImageSource source) async {
    if (_processingImage) return null;
    _processingImage = true;
    notifyListeners();
    try {
      final thumbnail = await _imagePicker.pick(source);
      if (thumbnail != null) _image = thumbnail;
      return null;
    } on ProductImageException catch (e) {
      return e.message;
    } catch (e) {
      debugPrint('Error picking image: $e');
      return 'No se pudo obtener la imagen.';
    } finally {
      _processingImage = false;
      notifyListeners();
    }
  }

  void removeImage() {
    _image = '';
    notifyListeners();
  }

  /// Creates the product. Returns the [Failure] if it could not be saved.
  Future<Failure?> createProduct(Product product) async {
    final result =
        await createProductsUseCases.call(product.copyWith(userId: userId));
    return result.fold(
      onSuccess: (_) => null,
      onError: (failure) {
        debugPrint('Error creating product: ${failure.message}');
        return failure;
      },
    );
  }

  /// Updates the product. Returns the [Failure] if it could not be saved.
  Future<Failure?> updateProduct(Product product) async {
    final result =
        await updateProductsUseCases.call(product.copyWith(userId: userId));
    return result.fold(
      onSuccess: (_) => null,
      onError: (failure) {
        debugPrint('Error updating product: ${failure.message}');
        return failure;
      },
    );
  }

  void clearData() {
    _image = '';
    _processingImage = false;
    notifyListeners();
  }
}
