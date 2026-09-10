import 'dart:convert';

import 'package:flutter/foundation.dart';

import '../mock_link.dart';
import 'mock_catalog.dart';
import 'mock_inventory_sources.dart';

/// Decodes the `filter` variable, which the app sends as a JSON object of
/// string values, e.g. `{"category_id":"4","color":"1,2","price":"0,500"}`.
Map<String, String> _decodeFilter(dynamic raw) {
  if (raw == null) return const {};
  if (raw is Map) {
    return {for (final entry in raw.entries) '${entry.key}': '${entry.value}'};
  }
  final text = raw.toString();
  if (text.isEmpty) return const {};
  try {
    final decoded = jsonDecode(text);
    if (decoded is Map) {
      return {
        for (final entry in decoded.entries) '${entry.key}': '${entry.value}',
      };
    }
  } catch (_) {}
  return const {};
}

/// Applies a decoded filter map to the catalog.
///
/// Recognised keys follow the documented GraphQL `filter` contract — `type`,
/// `sku`, `category_id`, `price_from`, `price_to`, `new`, `featured`, and any
/// filterable attribute code:
/// https://api-docs.bagisto.com/api/graphql-api/shop/queries/get-products.html
List<Map<String, dynamic>> _applyFilter(
  List<Map<String, dynamic>> products,
  Map<String, String> filter,
) {
  var result = products;

  final categoryId = int.tryParse(filter['category_id'] ?? '');
  if (categoryId != null) {
    result = mockProductsForCategory(categoryId: categoryId);
  }

  final type = filter['type'];
  if (type != null && type.isNotEmpty) {
    result = result.where((p) => p['type'] == type).toList();
  }

  final sku = filter['sku'];
  if (sku != null && sku.isNotEmpty) {
    result = result.where((p) => p['sku'] == sku).toList();
  }

  if (filter['new'] == '1') {
    result = [...result]
      ..sort((a, b) => (b['_id'] as int).compareTo(a['_id'] as int));
    result = result.take(8).toList();
  }
  if (filter['featured'] == '1') {
    result = result
        .where((p) => ((p['reviewCount'] as int?) ?? 0) > 0)
        .toList();
  }

  // GraphQL takes separate price_from / price_to keys. The compound
  // `price=min,max` string is REST-only, but ProductListState.buildFilterString
  // still emits it, so accept both and warn — see the note in CLAUDE.md.
  var minPrice = double.tryParse(filter['price_from'] ?? '');
  var maxPrice = double.tryParse(filter['price_to'] ?? '');

  final compoundPrice = filter['price'];
  if (compoundPrice != null && compoundPrice.contains(',')) {
    debugPrint(
      '🧪 [Mock] filter used the REST-only compound "price=$compoundPrice"; '
      'the documented GraphQL form is price_from / price_to',
    );
    final parts = compoundPrice.split(',');
    minPrice ??= double.tryParse(parts.first);
    maxPrice ??= double.tryParse(parts.last);
  }

  if (minPrice != null || maxPrice != null) {
    final min = minPrice ?? 0;
    final max = maxPrice ?? double.infinity;
    result = result.where((p) {
      final special = (p['specialPrice'] as num?) ?? 0;
      final price = special > 0 ? special : (p['price'] as num);
      return price >= min && price <= max;
    }).toList();
  }

  // Attribute filters arrive as option-id lists, e.g. {"color": "1,2"}.
  for (final code in const ['color', 'size', 'brand']) {
    final raw = filter[code];
    if (raw == null || raw.isEmpty) continue;
    final wanted = raw.split(',').map((v) => v.trim()).toSet();
    result = result.where((p) {
      final value = p[code]?.toString();
      if (value == null) return false;
      // Match either the label ("Black") or its option id ("1").
      final optionId = _optionIdFor(code, value)?.toString();
      return wanted.contains(value) ||
          (optionId != null && wanted.contains(optionId));
    }).toList();
  }

  return result;
}

int? _optionIdFor(String code, String label) {
  for (final attribute in mockFilterAttributes) {
    if (attribute['code'] != code) continue;
    final edges =
        (attribute['options'] as Map<String, dynamic>)['edges'] as List;
    for (final edge in edges) {
      final node = (edge as Map)['node'] as Map<String, dynamic>;
      if (node['adminName'] == label) return node['_id'] as int?;
    }
  }
  return null;
}

/// Paginates with the cursor scheme the app's `pageInfo` handling expects.
Map<String, dynamic> _paginate(
  List<Map<String, dynamic>> products, {
  int? first,
  String? after,
}) {
  final pageSize = first ?? products.length;
  final startIndex = after == null
      ? 0
      : (int.tryParse(after.replaceAll('cursor-', '')) ?? 0);
  final page = products.skip(startIndex).take(pageSize).toList();
  final endIndex = startIndex + page.length;

  return {
    'totalCount': products.length,
    'pageInfo': {
      'startCursor': 'cursor-$startIndex',
      'endCursor': 'cursor-$endIndex',
      'hasNextPage': endIndex < products.length,
      'hasPreviousPage': startIndex > 0,
    },
    'edges': [
      for (var i = 0; i < page.length; i++)
        {'cursor': 'cursor-${startIndex + i}', 'node': page[i]},
    ],
  };
}

/// Filter attributes offered on category pages.
final List<Map<String, dynamic>> mockFilterAttributes = [
  {
    'id': '/api/admin/attributes/23',
    '_id': 23,
    'code': 'color',
    'adminName': 'Color',
    'type': 'select',
    'swatchType': 'dropdown',
    'position': 1,
    'isFilterable': true,
    'isConfigurable': true,
    'translations': conn([
      {
        'id': '/api/admin/attribute-translations/23',
        'name': 'Color',
        'locale': 'en',
      },
    ]),
    'options': conn([
      {
        'id': '/api/admin/attribute-options/1',
        '_id': 1,
        'adminName': 'Black',
        'sortOrder': 1,
        'swatchValue': '#111111',
        'translation': {'label': 'Black'},
      },
      {
        'id': '/api/admin/attribute-options/2',
        '_id': 2,
        'adminName': 'Blue',
        'sortOrder': 2,
        'swatchValue': '#1D4ED8',
        'translation': {'label': 'Blue'},
      },
      {
        'id': '/api/admin/attribute-options/3',
        '_id': 3,
        'adminName': 'Olive',
        'sortOrder': 3,
        'swatchValue': '#4D7C0F',
        'translation': {'label': 'Olive'},
      },
    ]),
  },
  {
    'id': '/api/admin/attributes/24',
    '_id': 24,
    'code': 'size',
    'adminName': 'Size',
    'type': 'select',
    'position': 2,
    'isFilterable': true,
    'isConfigurable': true,
    'translations': conn([
      {
        'id': '/api/admin/attribute-translations/24',
        'name': 'Size',
        'locale': 'en',
      },
    ]),
    'options': conn([
      {
        'id': '/api/admin/attribute-options/6',
        '_id': 6,
        'adminName': 'S',
        'sortOrder': 1,
        'translation': {'label': 'S'},
      },
      {
        'id': '/api/admin/attribute-options/7',
        '_id': 7,
        'adminName': 'M',
        'sortOrder': 2,
        'translation': {'label': 'M'},
      },
      {
        'id': '/api/admin/attribute-options/8',
        '_id': 8,
        'adminName': 'L',
        'sortOrder': 3,
        'translation': {'label': 'L'},
      },
    ]),
  },
  {
    'id': '/api/admin/attributes/25',
    '_id': 25,
    'code': 'brand',
    'adminName': 'Brand',
    'type': 'select',
    'position': 3,
    'isFilterable': true,
    'isConfigurable': false,
    'translations': conn([
      {
        'id': '/api/admin/attribute-translations/25',
        'name': 'Brand',
        'locale': 'en',
      },
    ]),
    'options': conn([
      for (final entry in const [
        [30, 'Aurora'],
        [31, 'Nimbus'],
        [32, 'Vertex'],
        [33, 'Loomwork'],
        [34, 'Trailhead'],
        [35, 'Marlow'],
        [36, 'Hearth'],
        [37, 'Cloudline'],
        [38, 'Meridian'],
        [39, 'Solstice'],
      ])
        {
          'id': '/api/admin/attribute-options/${entry[0]}',
          '_id': entry[0],
          'adminName': entry[1],
          'sortOrder': entry[0],
          'translation': {'label': entry[1]},
        },
    ]),
  },
  {
    'id': '/api/admin/attributes/11',
    '_id': 11,
    'code': 'price',
    'adminName': 'Price',
    'type': 'price',
    'position': 4,
    'isFilterable': true,
    'isConfigurable': false,
    'minPrice': 24.0,
    'maxPrice': 449.0,
    'translations': conn([
      {
        'id': '/api/admin/attribute-translations/11',
        'name': 'Price',
        'locale': 'en',
      },
    ]),
    'options': conn(const []),
  },
];

/// Booking slots for the booking product, generated for whatever date is asked.
List<Map<String, dynamic>> _bookingSlotsFor(String? date) {
  final day = date ?? '2026-08-12';
  const windows = [
    ['09:00', '11:00'],
    ['11:30', '13:30'],
    ['14:00', '16:00'],
    ['16:30', '18:30'],
  ];
  return [
    for (var i = 0; i < windows.length; i++)
      {
        'id': '$day-$i',
        '_id': i + 1,
        'from': '$day ${windows[i][0]}:00',
        'to': '$day ${windows[i][1]}:00',
        'fromFormatted': windows[i][0],
        'toFormatted': windows[i][1],
        'label': '${windows[i][0]} – ${windows[i][1]}',
        'isAvailable': i != 2,
        'qty': i == 2 ? 0 : 3,
        'price': 180.0,
        'formattedPrice': usd(180),
      },
  ];
}

final Map<String, MockResolver> catalogResolvers = {
  'treeCategories': (request) {
    final parentId = request.intVariable('parentId');
    if (parentId == null || parentId == 1) {
      return {'treeCategories': mockCategoryTree};
    }
    final parent = mockFlatCategories.firstWhere(
      (c) => c['_id'] == parentId,
      orElse: () => const {},
    );
    if (parent.isEmpty) return {'treeCategories': const []};
    final edges = (parent['children'] as Map<String, dynamic>)['edges'] as List;
    return {
      'treeCategories': [for (final edge in edges) (edge as Map)['node']],
    };
  },
  'Categories': (request) => {'categories': conn(mockFlatCategories)},
  // Slug resolution walks this paged list; the mock serves it in one page.
  'CategoriesPage': (request) => {'categories': conn(mockFlatCategories)},
  // ⚠️ Custom extension (mock-first, see api-contract/): resolve a category
  // by its translated slug; null — not an error — when nothing matches.
  'CategoryBySlug': (request) {
    final slug = request.variable<String>('slug');
    final match = mockFlatCategories.firstWhere(
      (c) => (c['translation'] as Map<String, dynamic>?)?['slug'] == slug,
      orElse: () => const {},
    );
    return {'categoryBySlug': match.isEmpty ? null : match};
  },

  'GetProducts': (request) {
    final filter = _decodeFilter(request.variables['filter']);
    var products = _applyFilter(mockProducts, filter);

    final query = request.variable<String>('query');
    if (query != null && query.trim().isNotEmpty) {
      products = mockSearchProducts(query);
    }

    products = mockSortProducts(
      products,
      request.variable<String>('sortKey'),
      request.variable<bool>('reverse') ?? false,
    );

    return {
      'products': _paginate(
        products,
        first: request.variable<int>('first'),
        after: request.variable<String>('after'),
      ),
    };
  },

  // `getFilterProducts` reuses the lowercase operation name.
  'getProducts': (request) {
    final filter = _decodeFilter(request.variables['filter']);
    final products = mockSortProducts(
      _applyFilter(mockProducts, filter),
      request.variable<String>('sortKey'),
      request.variable<bool>('reverse') ?? false,
    );

    return {
      'products': _paginate(
        products,
        first: request.variable<int>('first'),
        after: request.variable<String>('after'),
      ),
    };
  },

  'GetProductByUrlKey': (request) {
    final product = mockProductByUrlKey(request.variable<String>('urlKey'));
    if (product == null) {
      throw StateError(
        'No mock product for urlKey "${request.variables['urlKey']}"',
      );
    }
    return {'product': product};
  },

  // Shared operation name: the by-url-key and by-id detail queries both use it.
  'GetProductById': (request) {
    final product =
        mockProductByUrlKey(request.variable<String>('urlKey')) ??
        mockProductByNumericId(request.intVariable('id'));
    if (product == null) {
      throw StateError('No mock product for ${request.variables}');
    }
    return {'product': product};
  },

  // Custom extension: the stores ("Choose Store") a product can ship from.
  // Availability covers the product itself plus each configurable variant.
  'ProductInventorySources': (request) {
    final product = mockProductByNumericId(request.intVariable('productId'));
    if (product == null) {
      throw StateError(
        'No mock product with id ${request.variables['productId']}',
      );
    }

    final familyIds = <int>[product['_id'] as int];
    final variants = product['variants'];
    if (variants is Map) {
      final edges = variants['edges'] as List<dynamic>? ?? const [];
      for (final edge in edges) {
        final variantId = (edge as Map)['node']?['_id'];
        if (variantId is int) familyIds.add(variantId);
      }
    }

    return {
      'productInventorySources': [
        for (final source in mockActiveInventorySources())
          mockInventorySourceNode(source, familyIds),
      ],
    };
  },

  'GetRelatedProducts': (request) {
    final product = mockProductByUrlKey(request.variable<String>('urlKey'));
    if (product == null) return {'product': null};
    return {
      'product': {
        'id': product['id'],
        'sku': product['sku'],
        'relatedProducts': conn(mockRelatedProducts(product)),
      },
    };
  },

  'CategoryAttributeFilter': (request) => {
    'categoryAttributeFilters': conn(mockFilterAttributes),
  },

  'FetchAttribute': (request) {
    final id = request.intVariable('id');
    final attribute = mockFilterAttributes.firstWhere(
      (a) => a['_id'] == id,
      orElse: () => mockFilterAttributes.first,
    );
    return {'attribute': attribute};
  },

  // ── Booking ──
  'GetBookingProductTypeByUrlKey': (request) {
    final product = mockProductByUrlKey(request.variable<String>('urlKey'));
    return {
      'product': {
        'id': product?['id'],
        'bookingProducts': product?['bookingProducts'] ?? conn(const []),
      },
    };
  },
  'GetBookingProductTypeById': (request) {
    final product = mockProductByNumericId(request.intVariable('id'));
    return {
      'product': {
        'id': product?['id'],
        'bookingProducts': product?['bookingProducts'] ?? conn(const []),
      },
    };
  },
  'GetBookingProductByUrlKeyForType': (request) {
    final product = mockProductByUrlKey(request.variable<String>('urlKey'));
    if (product == null) {
      throw StateError('No mock booking product for ${request.variables}');
    }
    return {'product': product};
  },
  'GetBookingProductByIdForType': (request) {
    final product = mockProductByNumericId(request.intVariable('id'));
    if (product == null) {
      throw StateError('No mock booking product for ${request.variables}');
    }
    return {'product': product};
  },
  'GetBookingSlots': (request) => {
    'bookingSlots': _bookingSlotsFor(request.variable<String>('date')),
  },
  'GetBookingSlotsSummary': (request) => {
    'bookingSlots': _bookingSlotsFor(request.variable<String>('date')),
  },
};
