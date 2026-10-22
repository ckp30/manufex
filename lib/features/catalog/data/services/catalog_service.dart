import 'dart:async';

import 'package:manufex/core/error/exceptions.dart';
import 'package:manufex/core/supabase/supabase_config.dart';
import 'package:manufex/core/supabase/supabase_crud_sync.dart';
import 'package:manufex/features/catalog/data/datasources/catalog_product_local_service.dart';
import 'package:manufex/features/catalog/data/models/catalog_product_model.dart';
import 'package:manufex/features/catalog/domain/entities/catalog_product.dart';
import 'package:uuid/uuid.dart';

class CatalogService {
  CatalogService(
    this._products, {
    SupabaseCrudSync? sync,
    DateTime Function()? clock,
    Uuid? uuid,
  }) : _sync = sync,
       _clock = clock ?? DateTime.now,
       _uuid = uuid ?? const Uuid();

  final CatalogProductLocalService _products;
  final SupabaseCrudSync? _sync;
  final DateTime Function() _clock;
  final Uuid _uuid;

  List<CatalogProduct> list() {
    final products = _products.getAll().map((item) => item.toEntity()).toList();
    products.sort((a, b) => a.name.compareTo(b.name));
    return products;
  }

  /// Emits after a local save, delete, or sync write.
  Stream<void> get changes => _products.watch().map((_) {});

  /// A scan counts only when this barcode belongs to a registered product.
  bool isRegisteredBarcode(String barcode) {
    final match = _products.findByBarcode(barcode);
    return match != null && match.isRegistered;
  }

  /// Barcode stored for this product name, ignoring case and surrounding space.
  ///
  /// Returns null when nothing matches, or when two products share the name
  /// but store different barcodes.
  String? barcodeForName(String name) {
    final needle = name.trim().toLowerCase();
    if (needle.isEmpty) return null;
    String? barcode;
    for (final item in _products.getAll()) {
      if (item.name.trim().toLowerCase() != needle) continue;
      final code = item.barcode.trim();
      if (code.isEmpty) continue;
      if (barcode != null && barcode != code) return null;
      barcode = code;
    }
    return barcode;
  }

  Future<CatalogProduct> save({
    String? id,
    required String name,
    required String barcode,
    required bool isRegistered,
  }) async {
    final trimmedName = name.trim();
    final trimmedBarcode = barcode.trim();
    if (trimmedName.isEmpty) {
      throw const CacheException('Product name is required.');
    }
    if (trimmedBarcode.isEmpty) {
      throw const CacheException('Barcode is required.');
    }
    final existingBarcode = _products.findByBarcode(trimmedBarcode);
    if (existingBarcode != null && existingBarcode.id != id) {
      throw const CacheException('That barcode is already used.');
    }

    final now = _clock();
    final current = id == null ? null : _products.getById(id);
    final model = current == null
        ? CatalogProductModel(
            id: _uuid.v4(),
            name: trimmedName,
            barcode: trimmedBarcode,
            isRegistered: isRegistered,
            createdAt: now,
            updatedAt: now,
          )
        : current.copyWith(
            name: trimmedName,
            barcode: trimmedBarcode,
            isRegistered: isRegistered,
            updatedAt: now,
          );
    await _products.put(model);
    final sync = _sync;
    if (sync != null) unawaited(sync.sync());
    return model.toEntity();
  }

  Future<void> delete(String id) async {
    final sync = _sync;
    if (sync != null) {
      final result = await sync.deleteNow(SupabaseTables.catalogProducts, id);
      if (result == RemoteWrite.failed) {
        throw const CacheException('The server rejected this delete.');
      }
    }
    await _products.deleteById(id);
  }
}
