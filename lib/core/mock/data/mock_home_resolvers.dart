import 'dart:convert';

import '../mock_link.dart';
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
    name: 'New arrivals',
    sortOrder: 3,
    options: const {
      'filters': {'new': '1', 'sort': 'created_at-desc', 'limit': '8'},
    },
  ),
  _section(
    id: 4,
    type: 'product_carousel',
    name: 'Electronics',
    sortOrder: 4,
    options: const {
      // `category_id` is a documented filter key; there is no documented
      // "on sale" flag, so this carousel is category-driven instead.
      'filters': {'category_id': '4', 'sort': 'price-asc', 'limit': '8'},
    },
  ),
  _section(
    id: 5,
    type: 'product_carousel',
    name: 'Customer favourites',
    sortOrder: 5,
    options: const {
      'filters': {'featured': '1', 'sort': 'name-asc', 'limit': '8'},
    },
  ),
  _section(
    id: 6,
    type: 'static_content',
    name: 'Why shop with us',
    sortOrder: 6,
    options: const {
      'html': '<div class="tsi-usp">'
          '<h3>Why shop with us</h3>'
          '<ul>'
          '<li><strong>Free shipping</strong> on orders over \$75</li>'
          '<li><strong>30-day returns</strong>, no questions asked</li>'
          '<li><strong>2-year warranty</strong> on all electronics</li>'
          '</ul>'
          '</div>',
      'css': '.tsi-usp{padding:16px}'
          '.tsi-usp h3{font-size:18px;margin-bottom:8px}'
          '.tsi-usp li{margin-bottom:6px}',
    },
  ),
];

final Map<String, MockResolver> homeResolvers = {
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
