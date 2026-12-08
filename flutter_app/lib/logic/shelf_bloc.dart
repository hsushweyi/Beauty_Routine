import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../models/product_model.dart';
import '../repositories/product_repository.dart';

/// Product Shelf BLoC Events (FR-4.1, FR-4.2)။
abstract class ShelfEvent extends Equatable {
  const ShelfEvent();
  @override
  List<Object?> get props => [];
}

class LoadProductsEvent extends ShelfEvent {
  const LoadProductsEvent();
}

class SaveProductEvent extends ShelfEvent {
  final ProductModel product;
  const SaveProductEvent(this.product);
  @override
  List<Object?> get props => [product];
}

class DeleteProductEvent extends ShelfEvent {
  final String clientId;
  const DeleteProductEvent(this.clientId);
  @override
  List<Object?> get props => [clientId];
}

/// Product Shelf State ဖြစ်သည်။
class ShelfState extends Equatable {
  final bool isLoading;
  final List<ProductModel> products;

  const ShelfState({
    this.isLoading = false,
    this.products = const [],
  });

  List<ProductModel> get expiringOrExpiredProducts => products
      .where((p) => p.expiryStatus() != ExpiryStatus.active)
      .toList();

  ShelfState copyWith({
    bool? isLoading,
    List<ProductModel>? products,
  }) {
    return ShelfState(
      isLoading: isLoading ?? this.isLoading,
      products: products ?? this.products,
    );
  }

  @override
  List<Object?> get props => [isLoading, products];
}

/// FR-4.1 & FR-4.2: Product Shelf နှင့် PAO Expiry Tracker BLoC ဖြစ်သည်။
class ShelfBloc extends Bloc<ShelfEvent, ShelfState> {
  final ProductRepository _repository;

  ShelfBloc(this._repository) : super(const ShelfState()) {
    on<LoadProductsEvent>(_onLoad);
    on<SaveProductEvent>(_onSave);
    on<DeleteProductEvent>(_onDelete);
  }

  Future<void> _onLoad(LoadProductsEvent event, Emitter<ShelfState> emit) async {
    emit(state.copyWith(isLoading: true));
    final list = await _repository.getProducts();
    emit(state.copyWith(isLoading: false, products: list));
  }

  Future<void> _onSave(SaveProductEvent event, Emitter<ShelfState> emit) async {
    await _repository.saveProduct(event.product);
    final list = await _repository.getProducts();
    emit(state.copyWith(products: list));
  }

  Future<void> _onDelete(DeleteProductEvent event, Emitter<ShelfState> emit) async {
    await _repository.deleteProduct(event.clientId);
    final list = await _repository.getProducts();
    emit(state.copyWith(products: list));
  }
}
