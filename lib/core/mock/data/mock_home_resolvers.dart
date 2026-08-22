import 'dart:convert';

import '../mock_link.dart';
import '../mock_store.dart';
import 'mock_catalog.dart';

/// Builds one `themeCustomizations` node.
///
/// `options` is returned as a JSON string, matching what Bagisto sends for the
/// translation's `options` scalar; `ThemeCustomization.fromJson` decodes it.
Map<String, dynamic> _section({
  required int id,
  required String type,
  required String name,
  required int sortOrder,
  required Map<String, dynamic> options,
}) {
  return {
    'id': '/api/shop/theme-customizations/$id',
    '_id': id,
    'type': type,
    'name': name,
    'status': true,
    'sortOrder': sortOrder,
    'translations': {
      'edges': [
        {
          'node': {
            'id': '/api/shop/theme-customization-translations/$id',
            'themeCustomizationId': '$id',
            'locale': 'en',
            'options': jsonEncode(options),
          },
        },
      ],
    },
  };
}

/// The homepage layout: a banner carousel, the category circles, then four
/// product carousels driven by catalog filters.
final List<Map<String, dynamic>> mockThemeCustomizations = [
  _section(
    id: 1,
    type: 'image_carousel',
    name: 'Hero banners',
    sortOrder: 1,
    options: {
      'images': [
        {
          'image': mockImage('tsi-banner-sale', size: 1200),
          'link': 'electronics',
          'title': 'Mid-season sale — up to 30% off electronics',
        },
        {
          'image': mockImage('tsi-banner-new', size: 1200),
          'link': 'mens-fashion',
          'title': 'New arrivals in menswear',
        },
        {
          'image': mockImage('tsi-banner-home', size: 1200),
          'link': 'home-living',
          'title': 'Everything for the home',
        },
      ],
    },
  ),
  _section(
    id: 2,
    type: 'category_carousel',
    name: 'Shop by category',
    sortOrder: 2,
    options: const {'filters': {}},
  ),
  _section(
    id: 3,
    type: 'product_carousel',
    name: 'New Arrivals',
    sortOrder: 3,
    options: const {
      'filters': {'new': '1', 'sort': 'created_at-desc', 'limit': '8'},
    },
  ),
  _section(
    id: 4,
    type: 'product_carousel',
    name: 'Best Sellers',
    sortOrder: 4,
    // `best_selling-desc` maps to the BEST_SELLING sortKey — an
    // undocumented alias the app already sends (see CLAUDE.md); the mock
    // ranks by review count.
    options: const {
      'filters': {'sort': 'best_selling-desc', 'limit': '8'},
    },
  ),
];

final Map<String, MockResolver> homeResolvers = {
  // Custom extension: the single active flash sale event (or null when none
  // is running). Products are every fixture carrying a `specialPrice` — the
  // sale price IS the standard special price, so cards, product detail and
  // cart all agree.
  'FlashSale': (request) {
    final products = mockProducts
        .where((p) => (p['specialPrice'] as num?) != null)
        .toList();
    return {
      'flashSale': {
        'id': '/api/shop/flash-sales/1',
        'title': 'Flash Sale',
        'banner': 'https://picsum.photos/seed/tsi-flash-sale/1200/500',
        'endsAt': MockStore.instance.flashSaleEndsAt,
        'products': products,
      },
    };
  },

  'themeCustomization': (request) {
    final first = request.variable<int>('first') ?? mockThemeCustomizations.length;
    final nodes = mockThemeCustomizations.take(first).toList();
    return {
      'themeCustomizations': {
        'edges': [
          for (final node in nodes) {'node': node},
        ],
      },
    };
  },
};
