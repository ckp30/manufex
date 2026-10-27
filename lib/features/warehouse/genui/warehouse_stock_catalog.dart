import 'package:flutter/material.dart';
import 'package:genui/genui.dart';
import 'package:json_schema_builder/json_schema_builder.dart';
import 'package:manufex/features/warehouse/data/services/warehouse_stock_service.dart';
import 'package:manufex/features/warehouse/presentation/warehouse_item_explanation.dart';

Catalog warehouseStockCatalog(WarehouseStockService stock) {
  return BasicCatalogItems.asNoAssetCatalog().copyWith(
    newItems: [_warehouseStock(stock)],
  );
}

CatalogItem _warehouseStock(WarehouseStockService stock) {
  return CatalogItem(
    name: 'WarehouseStock',
    dataSchema: S.object(
      description: 'Reads warehouse boxes by id. The app states the stock, the box count, and the quantity inside each box. Do not calculate those numbers.',
      properties: {
        'query': S.string(
          description: 'The item name copied from the user search.',
        ),
        'boxIds': S.list(
          description: 'Box ids that hold the item, copied from the lookup. The app reads each id.',
          items: S.string(description: 'One warehouse box id.'),
        ),
      },
      required: ['query', 'boxIds'],
    ),
    widgetBuilder: (itemContext) {
      final data = itemContext.data;
      if (data is! Map) return const SizedBox.shrink();
      final query = _text(data['query']).trim();
      if (query.isEmpty) return const SizedBox.shrink();
      return WarehouseItemExplanation(
        items: stock.explain(query, boxIds: _ids(data['boxIds'])),
      );
    },
  );
}

String _text(Object? value) {
  if (value is String) return value;
  if (value is num) return value.toString();
  return '';
}

List<String> _ids(Object? value) {
  if (value is List) {
    return [
      for (final item in value)
        if (_text(item).trim().isNotEmpty) _text(item).trim(),
    ];
  }
  if (value is String && value.trim().isNotEmpty) {
    return [
      for (final part in value.split(','))
        if (part.trim().isNotEmpty) part.trim(),
    ];
  }
  return const [];
}
