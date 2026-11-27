import 'package:clean_app/dependency_injection.dart';
import 'package:clean_app/core/result/result.dart';
import 'package:clean_app/features/auth/domain/usecases/auth_usecases.dart';
import 'package:clean_app/features/products/domain/model/enum/product_category.dart';
import 'package:clean_app/features/products/domain/model/product_model.dart';
import 'package:clean_app/features/products/domain/usecases/get_products_usecase.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

final authProvider = AsyncNotifierProvider<AuthNotifier, bool>(AuthNotifier.new);

class AuthNotifier extends AsyncNotifier<bool> {
  @override
  Future<bool> build() async {
    final result = await sl<CheckAuthUseCase>().call();
    return switch (result) {
      Success(data: final loggedIn) => loggedIn,
      Failed() => false,
    };
  }

  Future<String?> login(String username, String password) async {
    state = const AsyncLoading<bool>();
    final result = await sl<LoginUseCase>().call(username, password);
    switch (result) {
      case Success():
        state = const AsyncData<bool>(true);
        return null;
      case Failed(failure: final failure):
        state = AsyncError<bool>(failure.message, StackTrace.current);
        return failure.message;
    }
  }

  Future<void> logout() async {
    state = const AsyncLoading<bool>();
    await sl<LogoutUseCase>().call();
    state = const AsyncData<bool>(false);
  }
}

class ProductsViewState {
  final List<ProductModel> products;
  final ProductCategory? category;
  final bool isLoading;
  final bool isLoadingNext;
  final bool hasMore;
  final int skip;
  final int limit;
  final String? error;

  const ProductsViewState({
    this.products = const [],
    this.category,
    this.isLoading = true,
    this.isLoadingNext = false,
    this.hasMore = true,
    this.skip = 0,
    this.limit = 20,
    this.error,
  });

  ProductsViewState copyWith({
    List<ProductModel>? products,
    ProductCategory? category,
    bool clearCategory = false,
    bool? isLoading,
    bool? isLoadingNext,
    bool? hasMore,
    int? skip,
    int? limit,
    String? error,
    bool clearError = false,
  }) => ProductsViewState(
    products: products ?? this.products,
    category: clearCategory ? null : (category ?? this.category),
    isLoading: isLoading ?? this.isLoading,
    isLoadingNext: isLoadingNext ?? this.isLoadingNext,
    hasMore: hasMore ?? this.hasMore,
    skip: skip ?? this.skip,
    limit: limit ?? this.limit,
    error: clearError ? null : (error ?? this.error),
  );
}

final productsProvider = NotifierProvider<ProductsNotifier, ProductsViewState>(ProductsNotifier.new);

class ProductsNotifier extends Notifier<ProductsViewState> {
  @override
  ProductsViewState build() {
    Future.microtask(refresh);
    return const ProductsViewState();
  }

  Future<void> refresh() async {
    final category = state.category;
    state = state.copyWith(isLoading: true, clearError: true, products: const [], skip: 0);
    final result = await sl<GetProductsUsecase>().call(
      PaginatedProductsParams(category: category, limit: state.limit, skip: 0),
    );
    switch (result) {
      case Success(data: final data):
        state = state.copyWith(
          products: data.products,
          isLoading: false,
          hasMore: data.skip + data.products.length < data.total,
          skip: data.skip,
          clearError: true,
        );
      case Failed(failure: final failure):
        state = state.copyWith(isLoading: false, error: failure.message);
    }
  }

  Future<void> changeCategory(ProductCategory? category) async {
    state = state.copyWith(
      clearCategory: category == null,
      category: category,
      isLoading: true,
      clearError: true,
      products: const [],
      skip: 0,
    );
    final result = await sl<GetProductsUsecase>().call(
      PaginatedProductsParams(category: category, limit: state.limit, skip: 0),
    );
    switch (result) {
      case Success(data: final data):
        state = state.copyWith(
          products: data.products,
          isLoading: false,
          hasMore: data.skip + data.products.length < data.total,
          skip: data.skip,
          clearError: true,
        );
      case Failed(failure: final failure):
        state = state.copyWith(isLoading: false, error: failure.message);
    }
  }

  Future<void> loadNextPage() async {
    if (state.isLoading || state.isLoadingNext || !state.hasMore) return;
    state = state.copyWith(isLoadingNext: true, clearError: true);
    final nextSkip = state.skip + state.limit;
    final result = await sl<GetProductsUsecase>().call(
      PaginatedProductsParams(category: state.category, limit: state.limit, skip: nextSkip),
    );
    switch (result) {
      case Success(data: final data):
        final products = [...state.products, ...data.products];
        state = state.copyWith(
          products: products,
          isLoadingNext: false,
          hasMore: nextSkip + data.products.length < data.total,
          skip: nextSkip,
        );
      case Failed(failure: final failure):
        state = state.copyWith(isLoadingNext: false, error: failure.message);
    }
  }
}
