import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:grocery_store/domain/entities/product.dart';
import 'package:grocery_store/core/resource/colors.dart';
import 'package:grocery_store/core/utils/extension.dart';
import 'package:grocery_store/ui/views/home/widgets/decimal_widget.dart';
import 'package:grocery_store/ui/widgets/final_text_form_field.dart';
import 'package:grocery_store/ui/widgets/general_button.dart';
import 'package:grocery_store/ui/widgets/general_textformfield.dart';
import 'package:grocery_store/ui/widgets/product_image_view.dart';
import 'package:grocery_store/core/utils/product_image.dart';
import 'package:grocery_store/ui/view_model/providers/add_product_view_model.dart';
import 'package:grocery_store/ui/view_model/providers/home_view_model.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';
import 'package:uuid/uuid.dart';

class AddProductPage extends StatefulWidget {
  final Product? product;
  const AddProductPage({super.key, this.product});

  @override
  State<AddProductPage> createState() => _AddProductPageState();
}

class _AddProductPageState extends State<AddProductPage> {
  final _formKey = GlobalKey<FormState>();
  final Uuid _uuid = const Uuid();

  // Controllers para capturar datos
  final TextEditingController _nameController = TextEditingController();
  final TextEditingController _descriptionController = TextEditingController();
  final TextEditingController _priceController = TextEditingController();
  final TextEditingController _stockQuantityController =
      TextEditingController();
  final TextEditingController _idStockController = TextEditingController();
  final TextEditingController _urlController = TextEditingController();

  late final TextEditingController nameEditController;
  late final TextEditingController descriptionEditController;
  late final TextEditingController priceEditController;
  late final TextEditingController _stockEditQuantityController;

  @override
  void initState() {
    super.initState();

    nameEditController = TextEditingController(text: widget.product?.name);
    descriptionEditController =
        TextEditingController(text: widget.product?.description);
    priceEditController =
        TextEditingController(text: widget.product?.price.toString());
    _stockEditQuantityController =
        TextEditingController(text: widget.product?.stockQuantity.toString());

    // The view model is shared by every opening of this form: start from the
    // product's current image when editing, or from none when creating.
    context.read<AddProductViewModel>().startEditing(widget.product);
  }

  @override
  void dispose() {
    _nameController.dispose();
    _descriptionController.dispose();
    _priceController.dispose();
    _stockQuantityController.dispose();
    _idStockController.dispose();
    super.dispose();
  }

  void _resetForm() {
    _formKey.currentState?.reset();
    _nameController.clear();
    _descriptionController.clear();
    _priceController.clear();
    _stockQuantityController.clear();
    _idStockController.clear();
  }

  Future<void> _createProduct({required Product product}) =>
      _save(product, isUpdate: false);

  Future<void> _updateProduct({required Product product}) =>
      _save(product, isUpdate: true);

  Future<void> _save(Product product, {required bool isUpdate}) async {
    if (!_formKey.currentState!.validate()) return;
    final provider = context.read<AddProductViewModel>();
    final failure = isUpdate
        ? await provider.updateProduct(product)
        : await provider.createProduct(product);
    if (!mounted) return;

    if (failure != null) {
      showDialog(
        context: context,
        builder: (ctx) => AlertDialog(
          title: Text(isUpdate ? 'Error al actualizar' : 'Error al crear'),
          content: Text(failure.message),
          actions: <Widget>[
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(),
              child: const Text('Ok'),
            ),
          ],
        ),
      );
      return;
    }
    _resetForm();
    provider.clearData();
    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      //backgroundColor: AppColors.white,
      appBar: AppBar(
        backgroundColor: AppColors.darkgreen,
        centerTitle: false,
        title: Text(
          widget.product != null
              ? "lbl_update_product".translate
              : "lbl_add_product".translate,
          style: Theme.of(context).textTheme.displaySmall,
        ),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: AppColors.white),
          onPressed: () {
            Navigator.pop(context);
          },
        ),
      ),
      body: GestureDetector(
        onTap: () => FocusScope.of(context).unfocus(),
        behavior: HitTestBehavior.opaque,
        child: SafeArea(child:
            Consumer<AddProductViewModel>(builder: (context, provider, _) {
          return Form(
            key: _formKey,
            child: Column(
              spacing: 16,
              children: [
                const SizedBox(height: 0),
                DefinitionImageWidget(
                    urlController: _urlController,
                    widget: widget,
                    provider: provider),
                //TODO: COMPONETIZAR ESTE WIDGET
                //TODO: A FUTURO SE DEBEN CAMBIAR LOS GENERALTEXTFORMFIELD POR UN FINALTEXTFORMFIELD
                Expanded(
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    decoration: const BoxDecoration(
                        color: AppColors.transparent,
                        borderRadius: BorderRadius.only(
                          topLeft: Radius.circular(20),
                          topRight: Radius.circular(20),
                        )),
                    child: Consumer<HomeViewModel>(
                        builder: (context, homeViewModel, _) {
                      return SingleChildScrollView(
                        child: Column(
                          spacing: 16,
                          mainAxisAlignment: MainAxisAlignment.start,
                          children: [
                            const SizedBox(height: 0),
                            GeneralTextformfield(
                              controller: widget.product == null
                                  ? _nameController
                                  : nameEditController,
                              labelText: 'lbl_name'.translate,
                              hintText: 'lbl_product_name'.translate,
                              validator: (value) {
                                if (value == null || value.isEmpty) {
                                  return 'lbl_product_name_required'.translate;
                                }
                                if (value.length < 3) {
                                  return 'lbl_product_name_>_3'.translate;
                                }
                                return null;
                              },
                            ),
                            GeneralTextformfield(
                              controller: widget.product == null
                                  ? _descriptionController
                                  : descriptionEditController,
                              labelText: 'lbl_product_description'.translate,
                              hintText: 'lbl_product_detail'.translate,
                              maxLines: 2,
                            ),
                            FinalTextFormField(
                              controller: widget.product == null
                                  ? _priceController
                                  : priceEditController,
                              labelText: 'lbl_product_price'.translate,
                              hintText: 'lbl_product_price'.translate,
                              keyboardType: TextInputType.number,
                              inputFormatters: [
                                DecimalInputFormatter(),
                              ],
                              validator: (value) {
                                final cleaned = value
                                    ?.replaceAll('.', '')
                                    .replaceAll(',', '.');
                                final price = double.tryParse(cleaned ?? '');
                                if (price == null || price <= 0) {
                                  return 'lbl_product_price_>_0'.translate;
                                }
                                return null;
                              },
                            ),
                            /* GeneralTextformfield(
                              controller: widget.product == null
                                  ? _priceController
                                  : priceEditController,
                              labelText: 'lbl_product_price'.translate,
                              hintText: 'lbl_product_price'.translate,
                              keyboardType: TextInputType.number,
                              inputFormatters: [
                                FilteringTextInputFormatter.allow(
                                    RegExp(r'^[0-9]*\.?[0-9]*$'))
                              ],
                              validator: (value) {
                                final price = double.tryParse(value ?? '');
                                if (price == null || price <= 0) {
                                  return 'lbl_product_price_>_0'.translate;
                                }
                                return null;
                              },
                            ), */
                            GeneralTextformfield(
                              controller: widget.product == null
                                  ? _stockQuantityController
                                  : _stockEditQuantityController,
                              labelText: 'lbl_quantity_in_stock'.translate,
                              hintText: 'lbl_quantity_example'.translate,
                              keyboardType: TextInputType.number,
                              inputFormatters: [
                                FilteringTextInputFormatter.digitsOnly
                              ],
                              validator: (value) {
                                final quantity = int.tryParse(value ?? '');
                                if (quantity == null || quantity < 0) {
                                  return 'lbl_quantity_>_0'.translate;
                                }
                                return null;
                              },
                            ),
                            const SizedBox(height: 0),
                            GeneralButton(
                              onTap: widget.product != null
                                  ? () async {
                                      final userId = provider.userId;
                                      final price = priceEditController.text
                                          .replaceAll('.', '')
                                          .replaceAll(',', '.');

                                      _updateProduct(
                                          product: Product(
                                        id: widget.product!.id,
                                        name: nameEditController.text,
                                        description:
                                            descriptionEditController.text,
                                        price: double.tryParse(price) ?? 0.0,
                                        image: provider.image,
                                        // Not editable in this form: keep
                                        // the current values.
                                        idStock: widget.product!.idStock,
                                        createdAt: widget.product!.createdAt,
                                        stockQuantity: int.tryParse(
                                                _stockEditQuantityController
                                                    .text) ??
                                            0,
                                        quantityToBuy: 0,
                                        userId: userId,
                                      ));
                                    }
                                  : () async {
                                      final userId = provider.userId;

                                      final price = _priceController.text
                                          .replaceAll('.', '')
                                          .replaceAll(',', '.');

                                      _createProduct(
                                          product: Product(
                                        id: _uuid.v4(),
                                        name: _nameController.text,
                                        description:
                                            _descriptionController.text,
                                        price: double.tryParse(price) ?? 0.0,
                                        image: provider.image,
                                        idStock: _idStockController.text,
                                        stockQuantity: int.tryParse(
                                                _stockQuantityController
                                                    .text) ??
                                            0,
                                        quantityToBuy: 0,
                                        userId: userId,
                                      ));
                                    },
                              child: Center(
                                child: Text(
                                  widget.product != null
                                      ? "lbl_update".translate
                                      : "lbl_save".translate,
                                  textAlign: TextAlign.center,
                                  style: const TextStyle(
                                    color: AppColors.white,
                                    fontSize: 16,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ),
                            )
                          ],
                        ),
                      );
                    }),
                  ),
                ),
              ],
            ),
          );
        })),
      ),
    );
  }
}

class DefinitionImageWidget extends StatelessWidget {
  final TextEditingController _urlController;
  final AddProductPage widget;
  final AddProductViewModel provider;

  const DefinitionImageWidget({
    super.key,
    required TextEditingController urlController,
    required this.widget,
    required this.provider,
  }) : _urlController = urlController;

  Future<void> _pick(BuildContext context, ImageSource source) async {
    final error = await provider.pickImage(source);
    if (error != null && context.mounted) {
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(error)));
    }
  }

  void _askUrl(BuildContext context) {
    _urlController.text =
        ProductImageRef.isRemote(provider.image) ? provider.image : '';
    String? error;
    showDialog(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (dialogContext, setDialogState) => AlertDialog(
          title: const Text('Imagen de internet'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Pega la dirección (URL) de una imagen publicada en internet.',
              ),
              const SizedBox(height: 12),
              TextField(
                controller: _urlController,
                keyboardType: TextInputType.url,
                autocorrect: false,
                decoration: InputDecoration(
                  hintText: 'https://...',
                  errorText: error,
                  errorMaxLines: 2,
                  border: const OutlineInputBorder(),
                ),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(),
              child: const Text('Cancelar'),
            ),
            FilledButton(
              onPressed: () {
                final message = provider.setImageUrl(_urlController.text);
                if (message != null) {
                  setDialogState(() => error = message);
                  return;
                }
                Navigator.of(dialogContext).pop();
              },
              child: const Text('Usar imagen'),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final image = provider.image;
    final hasImage = image.isNotEmpty;

    return Container(
      height: 200,
      padding: const EdgeInsets.symmetric(horizontal: 8),
      margin: const EdgeInsets.symmetric(horizontal: 24),
      child: Row(
        spacing: 8,
        children: [
          Column(
            mainAxisAlignment: MainAxisAlignment.center,
            spacing: 8,
            children: [
              ButtonSearchImage(
                label: "lbl_gallery".translate,
                icon: Icons.image,
                onTap: () => _pick(context, ImageSource.gallery),
              ),
              ButtonSearchImage(
                label: "lbl_internet_image".translate,
                icon: Icons.link,
                onTap: () => _askUrl(context),
              ),
              ButtonSearchImage(
                label: "lbl_photo".translate,
                icon: Icons.camera_alt,
                onTap: () => _pick(context, ImageSource.camera),
              ),
            ],
          ),
          Expanded(
            child: Container(
              padding: const EdgeInsets.all(8),
              margin: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: AppColors.lightwhite,
                borderRadius: BorderRadius.circular(10),
              ),
              child: provider.isProcessingImage
                  ? const Center(child: CircularProgressIndicator())
                  : hasImage
                      ? Stack(
                          fit: StackFit.expand,
                          children: [
                            ProductImageView(image: image, fit: BoxFit.contain),
                            if (ProductImageRef.isLocalPath(image))
                              const Align(
                                alignment: Alignment.bottomCenter,
                                child: _LocalImageWarning(),
                              ),
                            Align(
                              alignment: Alignment.topRight,
                              child: IconButton.filledTonal(
                                tooltip: 'Quitar imagen',
                                icon: const Icon(Icons.close, size: 18),
                                onPressed: provider.removeImage,
                              ),
                            ),
                          ],
                        )
                      : Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          spacing: 16,
                          children: [
                            const Icon(
                              Icons.image_not_supported,
                              size: 60,
                              color: AppColors.darkgreen,
                            ),
                            Text(
                              "lbl_no_image_selected".translate,
                              style: const TextStyle(color: AppColors.black),
                            ),
                          ],
                        ),
            ),
          )
        ],
      ),
    );
  }
}

/// Old products may point to a photo stored only on the phone that took it.
class _LocalImageWarning extends StatelessWidget {
  const _LocalImageWarning();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
      decoration: BoxDecoration(
        color: Colors.black54,
        borderRadius: BorderRadius.circular(6),
      ),
      child: const Text(
        'Solo visible en este teléfono: vuelve a elegirla para compartirla',
        textAlign: TextAlign.center,
        style: TextStyle(color: Colors.white, fontSize: 11),
      ),
    );
  }
}

class ButtonSearchImage extends StatelessWidget {
  final Function onTap;
  final String label;
  final IconData icon;

  const ButtonSearchImage({
    super.key,
    required this.onTap,
    required this.label,
    required this.icon,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () => onTap(),
      child: Container(
        height: 60,
        width: 60,
        decoration: BoxDecoration(
          color: AppColors.darkgreen,
          borderRadius: BorderRadius.circular(10),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              icon,
              color: AppColors.lightwhite,
              size: 40,
            ),
            /* Text(
              label,
              style: const TextStyle(
                  color: AppColors.lightwhite, fontWeight: FontWeight.bold),
            ), */
          ],
        ),
      ),
    );
  }
}
