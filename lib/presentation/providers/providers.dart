import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../services/http_service.dart';
import '../../core/offline/sync_manager.dart';
import '../../data/datasources/auth/auth_remote_datasource.dart';
import '../../data/datasources/local/offline_sale_datasource.dart';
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
import '../../domain/usecases/product_category/create_category.dart';
import '../../domain/usecases/product_category/delete_category.dart';
import '../../domain/usecases/product_category/get_categories.dart';
import '../../domain/usecases/product_category/update_category.dart';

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

final offlineSaleLocalDataSourceProvider = Provider<OfflineSaleLocalDataSource>(
  (ref) => OfflineSaleLocalDataSource(),
);

final syncManagerProvider = Provider<SyncManager>(
  (ref) => SyncManager(
    ref.read(offlineSaleLocalDataSourceProvider),
    ref.read(saleRemoteDataSourceProvider),
  ),
);

final saleRepositoryProvider = Provider<SaleRepository>(
  (ref) => SaleRepositoryImpl(
    ref.read(saleRemoteDataSourceProvider),
    ref.read(offlineSaleLocalDataSourceProvider),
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
    ref.read(syncManagerProvider),
  ),
);
