import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:pos_app/models/product.dart';
import 'package:pos_app/presentation/providers/providers.dart';

void main() {
  test('CartNotifier merges identical products and updates total', () {
    final container = ProviderContainer();
    addTearDown(container.dispose);

    final product = Product(
      id: 'p-1',
      name: 'Produit test',
      price: 2500,
      stock: 10,
      isActive: true,
      companyId: 'company-1',
      createdAt: DateTime(2025, 1, 1),
    );

    container.read(cartProvider.notifier).addToCart(product);
    container.read(cartProvider.notifier).addToCart(product);

    final cartItems = container.read(cartProvider);
    expect(cartItems.length, 1);
    expect(cartItems.first.quantity, 2);
    expect(container.read(cartProvider.notifier).totalPrice, 5000);
  });
}
