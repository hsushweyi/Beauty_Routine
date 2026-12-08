import '../models/product_model.dart';
import '../services/local_storage_service.dart';
import '../services/notification_service.dart';

/// FR-4.1 & FR-4.2: Offline-First Product Shelf နှင့် PAO Expiry Repository ဖြစ်သည်။
class ProductRepository {
  final LocalStorageService _storage;
  final NotificationService? _notifications;

  ProductRepository(this._storage, {NotificationService? notifications})
      : _notifications = notifications;

  Future<List<ProductModel>> getProducts({bool includeDeleted = false}) async {
    final all = await _storage.loadProducts();
    if (includeDeleted) return all;
    return all.where((p) => !p.isDeleted).toList();
  }

  Future<void> saveProduct(ProductModel product) async {
    final all = await _storage.loadProducts();
    final updated = product.copyWith(updatedAt: DateTime.now().toUtc());
    final index = all.indexWhere((p) => p.clientId == updated.clientId);
    if (index >= 0) {
      all[index] = updated;
    } else {
      all.add(updated);
    }
    await _storage.saveProducts(all);

    // FR-4.2: PAO သက်တမ်း ၁၄ ရက်အလို Notification သတ်မှတ်ပေးခြင်း
    if (!updated.isDeleted && _notifications != null) {
      await _notifications.scheduleProductExpiryAlert(updated);
    }
  }

  Future<void> deleteProduct(String clientId) async {
    final all = await _storage.loadProducts();
    final index = all.indexWhere((p) => p.clientId == clientId);
    if (index >= 0) {
      all[index] = all[index].copyWith(
        isDeleted: true,
        updatedAt: DateTime.now().toUtc(),
      );
      await _storage.saveProducts(all);
    }
  }
}
