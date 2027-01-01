import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:grocery_store/core/errors/failure.dart';
import 'package:grocery_store/core/errors/result.dart';
import 'package:grocery_store/domain/entities/cart.dart';
import 'package:grocery_store/domain/entities/product.dart';
import 'package:grocery_store/domain/repositories/local/new/new_cart_repository.dart';
import 'package:grocery_store/domain/repositories/local/new/new_product_repository.dart';
import 'package:grocery_store/domain/use_cases/cart/new/new_create_cart_use_cases.dart';
import 'package:grocery_store/domain/use_cases/cart/new/new_delete_cart_use_cases.dart';
import 'package:grocery_store/domain/use_cases/cart/new/new_get_carts_use_cases.dart';
import 'package:grocery_store/domain/use_cases/cart/new/new_update_cart_use_cases.dart';
import 'package:grocery_store/domain/use_cases/product/get_products_use_cases.dart';
import 'package:grocery_store/domain/use_cases/product/update_products_use_cases.dart';
import 'package:grocery_store/domain/use_cases/sales/process_payment_use_case.dart';
import 'package:grocery_store/ui/view_model/providers/cart_view_model.dart';

const _delay = Duration(milliseconds: 20);

Future<void> _wait([Duration d = const Duration(milliseconds: 60)]) =>
    Future<void>.delayed(d);

Product _product(String id, {int qty = 1, int stock = 10}) => Product(
      id: id,
      name: 'Producto $id',
      description: '',
      price: 1,
      image: '',
      idStock: id,
      stockQuantity: stock,
      quantityToBuy: qty,
    );

/// Fresh copy, as Firestore would deliver it in each snapshot.
Cart _cart(String id, {int qty = 1, List<String> products = const ['p1']}) =>
    Cart(
      id: id,
      ownerId: 'client-$id',
      ownerCarName: 'Cliente $id',
      products: [for (final p in products) _product(p, qty: qty)],
    );

class FakeCartRepository implements NewCartRepository {
  final stream = StreamController<List<Cart>>.broadcast();
  final updates = <Cart>[];
  final deleted = <String>[];

  /// JSON of each saved cart (what would land in Firestore).
  List<Map<String, dynamic>> get savedJson =>
      updates.map((c) => c.toJson()).toList();

  @override
  Stream<List<Cart>> getAllCartsStream() => stream.stream;

  @override
  Future<Result<void>> updateCart(Cart cart) async {
    updates.add(Cart.fromJson(cart.toJson()));
    return const Success(null);
  }

  @override
  Future<Result<void>> deleteCart(String id) async {
    deleted.add(id);
    return const Success(null);
  }

  @override
  Future<Result<void>> createCart(Cart cart) async => const Success(null);
}

class FakeProductRepository implements NewProductRepository {
  @override
  Future<Result<List<Product>>> getProducts() async => const Success([]);

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class FakePaymentRepository implements PaymentRepository {
  Failure? failWith;
  final paid = <String>[];

  @override
  Future<Result<void>> processPayment(Cart cart, Cart sale) async {
    if (failWith != null) return Error(failWith!);
    paid.add(cart.id);
    return const Success(null);
  }
}

CartViewModel _newViewModel(
    FakeCartRepository carts, FakePaymentRepository payments) {
  final products = FakeProductRepository();
  return CartViewModel(
    userId: 'u1',
    userName: 'Ana',
    getProductsUseCases: NewGetProductsUseCases(products),
    getCartsUseCases: NewGetCartsUseCases(repository: carts),
    createCartUseCases: NewCreateCartUseCases(repository: carts),
    deleteCartUseCases: NewDeleteCartUseCases(repository: carts),
    updateCartUseCases: NewUpdateCartUseCases(repository: carts),
    updateProductsUseCases: UpdateProductsUseCases(products),
    processPaymentUseCase: ProcessPaymentUseCase(payments),
    saveDelay: _delay,
  );
}

void main() {
  late FakeCartRepository carts;
  late FakePaymentRepository payments;
  late CartViewModel vm;

  setUp(() {
    carts = FakeCartRepository();
    payments = FakePaymentRepository();
    vm = _newViewModel(carts, payments);
  });

  tearDown(() => vm.dispose());

  int qtyOf(String cartId, [String productId = 'p1']) => vm.listCarts
      .firstWhere((c) => c.id == cartId)
      .products
      .firstWhere((p) => p.id == productId)
      .quantityToBuy;

  group('panels', () {
    test('an expanded panel stays open when Firestore sends an update',
        () async {
      carts.stream.add([_cart('a'), _cart('b')]);
      await _wait(Duration.zero);

      vm.toggleCartPanel('b');
      expect(vm.isCartExpanded('b'), isTrue);

      carts.stream.add([_cart('a'), _cart('b', qty: 3)]);
      await _wait(Duration.zero);
      expect(vm.isCartExpanded('b'), isTrue);
      expect(vm.isCartExpanded('a'), isFalse);
    });

    test('panels follow the cart id, not the position in the list', () async {
      carts.stream.add([_cart('a'), _cart('b')]);
      await _wait(Duration.zero);
      vm.toggleCartPanel('b');

      // A new cart appears before the others.
      carts.stream.add([_cart('new'), _cart('a'), _cart('b')]);
      await _wait(Duration.zero);
      expect(vm.isCartExpanded('b'), isTrue);
      expect(vm.isCartExpanded('new'), isFalse);
    });

    test('the panel of a removed cart is forgotten', () async {
      carts.stream.add([_cart('a')]);
      await _wait(Duration.zero);
      vm.toggleCartPanel('a');
      carts.stream.add([]);
      await _wait(Duration.zero);
      expect(vm.expandedCartIds, isEmpty);
    });
  });

  group('debounced saves', () {
    test('editing two carts quickly saves both', () async {
      carts.stream.add([_cart('a'), _cart('b')]);
      await _wait(Duration.zero);

      vm.addQuantityProduct('p1', 'a');
      vm.addQuantityProduct('p1', 'b');
      await _wait();

      expect(carts.updates.map((c) => c.id).toSet(), {'a', 'b'});
      final savedA = carts.updates.firstWhere((c) => c.id == 'a');
      expect(savedA.products.single.quantityToBuy, 2);
    });

    test('several edits of one cart produce a single save with the last value',
        () async {
      carts.stream.add([_cart('a')]);
      await _wait(Duration.zero);

      vm.addQuantityProduct('p1', 'a');
      vm.addQuantityProduct('p1', 'a');
      vm.addQuantityProduct('p1', 'a');
      await _wait();

      expect(carts.updates, hasLength(1));
      expect(carts.updates.single.products.single.quantityToBuy, 4);
    });

    test('an incoming update does not wipe an unsaved local edit', () async {
      carts.stream.add([_cart('a')]);
      await _wait(Duration.zero);

      vm.addQuantityProduct('p1', 'a'); // 2, not saved yet
      carts.stream.add([_cart('a', qty: 1)]); // stale copy from Firestore
      await _wait(Duration.zero);
      expect(qtyOf('a'), 2);

      await _wait();
      expect(carts.updates.single.products.single.quantityToBuy, 2);

      // Once saved, Firestore's copy is used again.
      carts.stream.add([_cart('a', qty: 5)]);
      await _wait(Duration.zero);
      expect(qtyOf('a'), 5);
    });

    test('adding a product keeps a pending quantity change', () async {
      carts.stream.add([_cart('a')]);
      await _wait(Duration.zero);

      vm.addQuantityProduct('p1', 'a'); // pending: p1 = 2
      final added = await vm.updateCart(
        cartId: 'a',
        ownerId: 'client-a',
        ownerCarName: 'Cliente a',
        products: _product('p2'),
      );
      expect(added, isTrue);

      // Saved once, right away, with both the new product and the pending
      // quantity; the old debounced save does not fire afterwards and
      // overwrite it without the new product.
      await _wait();
      expect(carts.updates, hasLength(1));
      final saved = carts.updates.single;
      expect(saved.products.map((p) => p.id), ['p1', 'p2']);
      expect(saved.products.first.quantityToBuy, 2);
      expect(vm.listCarts.single.products.map((p) => p.id), ['p1', 'p2']);
    });
  });

  group('deleted and paid carts are not brought back', () {
    test('deleting right after an edit cancels the pending save', () async {
      carts.stream.add([_cart('a')]);
      await _wait(Duration.zero);

      vm.addQuantityProduct('p1', 'a');
      await vm.deletedCart('a');
      await _wait();

      expect(carts.deleted, ['a']);
      expect(carts.updates, isEmpty);
    });

    test('paying right after an edit charges the edit and does not re-save',
        () async {
      carts.stream.add([_cart('a')]);
      await _wait(Duration.zero);

      vm.addQuantityProduct('p1', 'a');
      final failure = await vm.markCartAsPaid('a');
      await _wait();

      expect(failure, isNull);
      expect(payments.paid, ['a']);
      expect(carts.updates, isEmpty);
    });

    test('a failed payment keeps the edit and saves it later', () async {
      payments.failWith = const StockFailure(message: 'sin stock');
      carts.stream.add([_cart('a')]);
      await _wait(Duration.zero);

      vm.addQuantityProduct('p1', 'a');
      final failure = await vm.markCartAsPaid('a');
      await _wait();

      expect(failure, isA<StockFailure>());
      expect(carts.updates.single.products.single.quantityToBuy, 2);
    });

    test('a cart deleted on another device drops its pending save', () async {
      carts.stream.add([_cart('a')]);
      await _wait(Duration.zero);

      vm.addQuantityProduct('p1', 'a');
      carts.stream.add([]); // deleted elsewhere
      await _wait();

      expect(carts.updates, isEmpty);
    });
  });

  test('async work finishing after the session closed does not crash',
      () async {
    // The constructor starts loading products; dispose before it finishes.
    vm.dispose();
    await _wait(Duration.zero);
    vm = _newViewModel(carts, payments);
  });

  test('pending edits are saved when the session ends', () async {
    carts.stream.add([_cart('a')]);
    await _wait(Duration.zero);

    vm.addQuantityProduct('p1', 'a');
    vm.dispose();
    await _wait(Duration.zero);
    expect(carts.updates.single.products.single.quantityToBuy, 2);

    // tearDown disposes the view model: give it a fresh one.
    vm = _newViewModel(carts, payments);
  });
}
