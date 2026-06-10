import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../models/product.dart';
import '../../services/auth_storage.dart';
import '../../services/http_service.dart';

import '../../data/datasources/auth/auth_remote_datasource.dart';
import '../../data/datasources/product/product_remote_datasource.dart';
import '../../data/datasources/product_category/product_category_remote_datasource.dart';
import '../../data/datasources/sale/sale_remote_datasource.dart';
import '../../data/repositories/auth/auth_repository_impl.dart';
import '../../data/repositories/product/product_repository_impl.dart';
import '../../data/repositories/product_category/product_category_repository_impl.dart';
import '../../data/repositories/sale/sale_repository_impl.dart';
import '../../domain/repositories/auth_repository.dart';
import '../../domain/repositories/product_repository.dart';
import '../../domain/repositories/product_category_repository.dart';
import '../../domain/repositories/sale_repository.dart';
import 'auth/auth_notifier.dart';
import 'auth/auth_state.dart';
import 'product/product_notifier.dart';
import 'product/product_state.dart';
import 'product_category/product_category_notifier.dart';
import 'product_category/product_category_state.dart';
import 'sale/sale_notifier.dart';
import 'sale/sale_state.dart';
import '../../core/security/token_manager.dart';
import '../../domain/usecases/product_category/create_category.dart';
import '../../domain/usecases/product_category/delete_category.dart';
import '../../domain/usecases/product_category/get_categories.dart';
import '../../domain/usecases/product_category/update_category.dart';
import 'offline/offline_providers.dart';

// ── Shared app providers (centralized to remove duplication) ───────────────

class ThemeModeNotifier extends Notifier<ThemeMode> {
  @override
  ThemeMode build() => ThemeMode.system;

  void toggleTheme() {
    state = state == ThemeMode.dark ? ThemeMode.light : ThemeMode.dark;
  }
}

final themeProvider = NotifierProvider<ThemeModeNotifier, ThemeMode>(
  ThemeModeNotifier.new,
);

class CartNotifier extends Notifier<List<Product>> {
  @override
  List<Product> build() => [];

  void addToCart(Product product) {
    final existingIndex = state.indexWhere((p) => p.id == product.id);
    if (existingIndex != -1) {
      final updated = List<Product>.from(state);
      updated[existingIndex] = updated[existingIndex].copyWithQuantity(
        updated[existingIndex].quantity + 1,
      );
      state = updated;
    } else {
      state = [...state, product.copyWithQuantity(1)];
    }
  }

  void removeFromCart(int index) {
    final updated = List<Product>.from(state);
    updated.removeAt(index);
    state = updated;
  }

  double get totalPrice =>
      state.fold(0.0, (sum, item) => sum + item.price * item.quantity);

  void clearCart() {
    state = [];
  }

  void increaseQuantity(int index) {
    final updated = List<Product>.from(state);
    updated[index] = updated[index].copyWithQuantity(
      updated[index].quantity + 1,
    );
    state = updated;
  }

  void decreaseQuantity(int index) {
    final updated = List<Product>.from(state);
    if (updated[index].quantity > 1) {
      updated[index] = updated[index].copyWithQuantity(
        updated[index].quantity - 1,
      );
    } else {
      updated.removeAt(index);
    }
    state = updated;
  }
}

final cartProvider = NotifierProvider<CartNotifier, List<Product>>(
  CartNotifier.new,
);

class SubscriptionState {
  final bool isLoading;
  final bool? isActive;
  final bool inGracePeriod;
  final DateTime? startDate;
  final DateTime? endDate;
  final int? daysLeft;
  final int? amount;
  final String? plan;
  final bool hasNetworkError;

  SubscriptionState({
    this.isLoading = false,
    this.isActive,
    this.inGracePeriod = false,
    this.startDate,
    this.endDate,
    this.daysLeft,
    this.amount,
    this.plan,
    this.hasNetworkError = false,
  });

  SubscriptionState copyWith({
    bool? isLoading,
    bool? isActive,
    bool? inGracePeriod,
    DateTime? startDate,
    DateTime? endDate,
    int? daysLeft,
    int? amount,
    String? plan,
    bool? hasNetworkError,
  }) {
    return SubscriptionState(
      isLoading: isLoading ?? this.isLoading,
      isActive: isActive ?? this.isActive,
      inGracePeriod: inGracePeriod ?? this.inGracePeriod,
      startDate: startDate ?? this.startDate,
      endDate: endDate ?? this.endDate,
      daysLeft: daysLeft ?? this.daysLeft,
      amount: amount ?? this.amount,
      plan: plan ?? this.plan,
      hasNetworkError: hasNetworkError ?? this.hasNetworkError,
    );
  }
}

class SubscriptionNotifier extends Notifier<SubscriptionState> {
  @override
  SubscriptionState build() => SubscriptionState();

  void setStatus(bool status) {
    state = state.copyWith(isActive: status);
  }

  Future<void> fetchStatus() async {
    state = state.copyWith(isLoading: true, hasNetworkError: false);

    // On utilise TokenManager qui est la source de vérité pour le JWT
    final token = await TokenManager.getAccessToken();
    if (token == null || token.isEmpty) {
      print('[DEBUG] SubscriptionNotifier: No access token found');
      state = state.copyWith(isLoading: false, isActive: null, hasNetworkError: false);
      return;
    }

    try {
      final response = await HttpService().get(
        '/subscription/status',
      );

      if (response.statusCode == 200 && response.data is Map<String, dynamic>) {
        final data = response.data as Map<String, dynamic>;
        final amountValue = data['amount'];
        int? parsedAmount;
        if (amountValue is int) {
          parsedAmount = amountValue;
        } else if (amountValue is String) {
          parsedAmount = int.tryParse(amountValue);
        }

        state = state.copyWith(
          isActive: data['isActive'] as bool?,
          inGracePeriod: data['inGracePeriod'] as bool? ?? false,
          daysLeft: data['daysLeft'] as int?,
          startDate: data['startDate'] != null
              ? DateTime.parse(data['startDate'] as String)
              : null,
          endDate: data['endDate'] != null
              ? DateTime.parse(data['endDate'] as String)
              : null,
          plan: data['plan'] as String?,
          amount: parsedAmount,
          isLoading: false,
          hasNetworkError: false,
        );
      } else {
        state = state.copyWith(
          isActive: false,
          isLoading: false,
          hasNetworkError: false,
        );
      }
    } catch (_) {
      state = state.copyWith(isLoading: false, hasNetworkError: true);
    }
  }
}

final subscriptionProvider =
    NotifierProvider<SubscriptionNotifier, SubscriptionState>(
      SubscriptionNotifier.new,
    );

// ── Infrastructure ────────────────────────────────────────────────────────────

final httpServiceProvider = Provider<HttpService>((ref) => HttpService());

// ── Datasources ───────────────────────────────────────────────────────────────

final authRemoteDataSourceProvider = Provider<AuthRemoteDataSource>(
  (ref) => AuthRemoteDataSource(ref.read(httpServiceProvider)),
);

final productRemoteDataSourceProvider = Provider<ProductRemoteDataSource>(
  (ref) => ProductRemoteDataSource(ref.read(httpServiceProvider)),
);

final productCategoryRemoteDataSourceProvider =
    Provider<ProductCategoryRemoteDataSource>(
      (ref) => ProductCategoryRemoteDataSource(ref.read(httpServiceProvider)),
    );

final saleRemoteDataSourceProvider = Provider<SaleRemoteDataSource>(
  (ref) => SaleRemoteDataSource(ref.read(httpServiceProvider)),
);

// ── Repositories ──────────────────────────────────────────────────────────────

final authRepositoryProvider = Provider<AuthRepository>(
  (ref) => AuthRepositoryImpl(ref.read(authRemoteDataSourceProvider)),
);

final productRepositoryProvider = Provider<ProductRepository>(
  (ref) => ProductRepositoryImpl(ref.read(productRemoteDataSourceProvider)),
);

final productCategoryRepositoryProvider = Provider<ProductCategoryRepository>(
  (ref) => ProductCategoryRepositoryImpl(
    ref.read(productCategoryRemoteDataSourceProvider),
  ),
);

final saleRepositoryProvider = Provider<SaleRepository>(
  (ref) => SaleRepositoryImpl(
    ref.read(saleRemoteDataSourceProvider),
    ref.read(appDatabaseProvider),
    ref.read(connectivityServiceProvider),
  ),
);

// ── Notifiers / State ─────────────────────────────────────────────────────────

final authProvider = StateNotifierProvider<AuthNotifier, AuthState>(
  (ref) => AuthNotifier(ref.read(authRepositoryProvider)),
);

final productProvider = StateNotifierProvider<ProductNotifier, ProductState>(
  (ref) => ProductNotifier(ref.read(productRepositoryProvider)),
);

final getCategoriesProvider = Provider<GetCategories>(
  (ref) => GetCategories(ref.read(productCategoryRepositoryProvider)),
);

final createCategoryProvider = Provider<CreateCategory>(
  (ref) => CreateCategory(ref.read(productCategoryRepositoryProvider)),
);

final updateCategoryProvider = Provider<UpdateCategory>(
  (ref) => UpdateCategory(ref.read(productCategoryRepositoryProvider)),
);

final deleteCategoryProvider = Provider<DeleteCategory>(
  (ref) => DeleteCategory(ref.read(productCategoryRepositoryProvider)),
);

final productCategoryProvider =
    StateNotifierProvider<ProductCategoryNotifier, ProductCategoryState>(
      (ref) => ProductCategoryNotifier(
        ref.read(getCategoriesProvider),
        ref.read(createCategoryProvider),
        ref.read(updateCategoryProvider),
        ref.read(deleteCategoryProvider),
      ),
    );

final saleProvider = StateNotifierProvider<SaleNotifier, SaleState>(
  (ref) => SaleNotifier(
    ref.read(saleRepositoryProvider),
    ref.read(syncServiceProvider),
  ),
);
