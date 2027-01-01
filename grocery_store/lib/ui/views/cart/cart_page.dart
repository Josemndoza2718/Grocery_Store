// ignore_for_file: must_be_immutable

import 'package:flutter/material.dart';
import 'package:grocery_store/core/resource/colors.dart';
import 'package:grocery_store/domain/entities/store.dart';
import 'package:grocery_store/ui/views/cart/widgets/shop_list_widget.dart';
import 'package:grocery_store/ui/view_model/providers/cart_view_model.dart';
import 'package:grocery_store/ui/view_model/providers/home_view_model.dart';
import 'package:grocery_store/ui/widgets/FloatingMessage.dart';
import 'package:provider/provider.dart';

class CartPage extends StatelessWidget {
  const CartPage({super.key});

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Consumer<CartViewModel>(builder: (context, provider, _) {
        return Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12.0),
          child: Column(
            spacing: 16,
            children: [
              const SizedBox(height: 10),
              // ignore: unnecessary_null_comparison
              if (provider.visibleCarts.isNotEmpty)
                ShopListWidget(
                  listCarts: provider.visibleCarts.reversed.toList(),
                  // Live catalog: carts take the product images from it.
                  listProducts: context.watch<HomeViewModel>().listProducts,
                  expandedCartIds: provider.expandedCartIds,
                  moneyConversion: context.watch<Store>().exchangeRate,
                  onTapPanel: (cartId) => provider.toggleCartPanel(cartId),
                  onRemoveCart: (index) => provider.deletedCart(index),
                  onAddProduct: (value, cartId) =>
                      provider.addQuantityProduct(value, cartId),
                  onRemoveProduct: (value, cartId) =>
                      provider.removeQuantityProduct(value, cartId),
                  onSetQuantityProduct: (id, value) =>
                      provider.onSetQuantityProduct(id, value),
                  onChanged: (value, productId, cartId) =>
                      provider.updateQuantityManually(value, productId, cartId),
                  onDeleteProduct: (cartId, productId) {
                    provider.updateProductCart(cartId, productId.toString());
                    showFloatingMessage(
                        context: context,
                        message: "Product deleted to cart",
                        color: AppColors.red);
                  },
                  onSetPayProduct: (p0, p1) => provider.onSetPayProduct(p0, p1),
                  onPaymentCart: (cartId) {
                    // Preparar los productos del carrito para checkout
                    provider.prepareCartForCheckout(cartId);
                    provider.getSubTotal(cartId);
                  },
                ),
              const SizedBox(height: 80),
            ],
          ),
        );
      }),
    );
  }
}
