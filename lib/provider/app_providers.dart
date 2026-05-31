import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../models/product.dart';
import '../services/http_service.dart';
import '../services/auth_storage.dart';

// --- THEME PROVIDER ---
class ThemeModeNotifier extends Notifier<ThemeMode> {
  @override
  ThemeMode build() => ThemeMode.system;

  void toggleTheme() {
    state = state == ThemeMode.dark ? ThemeMode.light : ThemeMode.dark;
  }
}
final themeProvider = NotifierProvider<ThemeModeNotifier, ThemeMode>(ThemeModeNotifier.new);

// --- CART PROVIDER ---
class CartNotifier extends Notifier<List<Product>> {
  @override
  List<Product> build() => [];

  void addToCart(Product product) {
    final existingIndex = state.indexWhere((p) => p.id == product.id);
    if (existingIndex != -1) {
      final updated = List<Product>.from(state);
      updated[existingIndex] = updated[existingIndex].copyWithQuantity(updated[existingIndex].quantity + 1);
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

  double get totalPrice {
    return state.fold(0, (sum, item) => sum + item.price * item.quantity);
  }

  void clearCart() {
    state = [];
  }

  void increaseQuantity(int index) {
    final updated = List<Product>.from(state);
    updated[index] = updated[index].copyWithQuantity(updated[index].quantity + 1);
    state = updated;
  }

  void decreaseQuantity(int index) {
    final updated = List<Product>.from(state);
    if (updated[index].quantity > 1) {
      updated[index] = updated[index].copyWithQuantity(updated[index].quantity - 1);
    } else {
      updated.removeAt(index);
    }
    state = updated;
  }
}
final cartProvider = NotifierProvider<CartNotifier, List<Product>>(CartNotifier.new);

// --- SUBSCRIPTION PROVIDER ---
class SubscriptionState {
  final bool isLoading;
  final bool? isActive;
  final bool inGracePeriod;
  final DateTime? startDate;
  final DateTime? endDate;
  final int? daysLeft;
  final int? amount;
  final String? plan;
  /// true si la dernière tentative s'est soldée par une erreur réseau
  /// (backend inaccessible, timeout, etc.) — distinct d'un abonnement expiré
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
    print('[DEBUG] SubscriptionNotifier.fetchStatus: Called');
    state = state.copyWith(isLoading: true, hasNetworkError: false);
    print('[DEBUG] SubscriptionNotifier.fetchStatus: Set state to isLoading=true');
    
    final token = await AuthStorage.getToken();
    print('[DEBUG] SubscriptionNotifier.fetchStatus: Retrieved token from AuthStorage (empty=${token == null || token.isEmpty})');

    if (token == null || token.isEmpty) {
      print('[DEBUG] SubscriptionNotifier.fetchStatus: Token is empty, setting isActive=false, isLoading=false');
      // Pas de token = utilisateur non authentifié → abonnement inconnu
      state = state.copyWith(isLoading: false, hasNetworkError: false);
      return;
    }

    try {
      print('[DEBUG] SubscriptionNotifier.fetchStatus: Calling HttpService().getWithCache');
      final response = await HttpService().getWithCache(
        '/subscription/status',
        cacheDuration: const Duration(minutes: 10),
      );
      print('[DEBUG] SubscriptionNotifier.fetchStatus: Response status=${response.statusCode}, data type=${response.data?.runtimeType}');

      if (response.statusCode == 200 && response.data is Map<String, dynamic>) {
        final data = response.data as Map<String, dynamic>;
        print('[DEBUG] SubscriptionNotifier.fetchStatus: Parsing response data: $data');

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
          startDate: data['startDate'] != null ? DateTime.parse(data['startDate'] as String) : null,
          endDate: data['endDate'] != null ? DateTime.parse(data['endDate'] as String) : null,
          plan: data['plan'] as String?,
          amount: parsedAmount,
          isLoading: false,
          hasNetworkError: false,
        );
        print('[DEBUG] SubscriptionNotifier.fetchStatus: Success state update completed. isActive=${state.isActive}');
      } else {
        // Réponse serveur non-200 : abonnement considéré inactif (serveur a répondu)
        print('[DEBUG] SubscriptionNotifier.fetchStatus: Response code not 200 or data not Map. Code=${response.statusCode}');
        state = state.copyWith(isActive: false, isLoading: false, hasNetworkError: false);
      }
    } catch (e) {
      // Erreur réseau / backend inaccessible → on ne sait pas si l'abonnement est expiré
      // isActive reste null (inconnu), on signale juste l'erreur réseau
      print('[DEBUG] SubscriptionNotifier.fetchStatus: Network error caught: $e');
      state = state.copyWith(isLoading: false, hasNetworkError: true);
    }
  }
}
final subscriptionProvider = NotifierProvider<SubscriptionNotifier, SubscriptionState>(SubscriptionNotifier.new);
