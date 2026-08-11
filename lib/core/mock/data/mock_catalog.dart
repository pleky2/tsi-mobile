/// Catalog fixtures: categories, products of every Bagisto product type, and
/// the lookup helpers the resolvers use.
///
/// Product nodes are plain maps shaped for `ProductModel.fromJson` and
/// `HomeProduct.fromJson` — every collection uses the Relay `edges/node` form
/// those parsers expect.
library;

import 'dart:convert';

/// Stable remote placeholder imagery, keyed by seed so a product keeps the
/// same picture between launches.
String mockImage(String seed, {int size = 800}) =>
    'https://picsum.photos/seed/$seed/$size/$size';

/// Formats a USD amount the way the Bagisto API returns `formattedPrice`.
String usd(num amount) {
  final fixed = amount.toStringAsFixed(2);
  final parts = fixed.split('.');
  final digits = parts[0];
  final buffer = StringBuffer();
  for (var i = 0; i < digits.length; i++) {
    if (i > 0 && (digits.length - i) % 3 == 0) buffer.write(',');
    buffer.write(digits[i]);
  }
  return '\$$buffer.${parts[1]}';
}

/// Wraps [nodes] as a Relay connection.
Map<String, dynamic> conn(List<Map<String, dynamic>> nodes) => {
      'totalCount': nodes.length,
      'pageInfo': {
        'startCursor': nodes.isEmpty ? null : 'cursor-0',
        'endCursor': 'cursor-${nodes.length}',
        'hasNextPage': false,
        'hasPreviousPage': false,
      },
      'edges': [
        for (var i = 0; i < nodes.length; i++)
          {'cursor': 'cursor-$i', 'node': nodes[i]},
      ],
    };

// ─── Categories ─────────────────────────────────────────────────────────────

/// One category, in the shape both `fromTreeJson` and `fromHomeCategoryJson`
/// accept.
Map<String, dynamic> _category({
  required int id,
  required String name,
  required String slug,
  required int position,
  String? imageSeed,
  List<Map<String, dynamic>> children = const [],
}) {
  return {
    'id': '/api/shop/categories/$id',
    '_id': id,
    'position': position,
    'status': '1',
    'logoPath': imageSeed == null ? null : 'storage/category/$id/logo.webp',
    'logoUrl': imageSeed == null ? null : mockImage(imageSeed, size: 300),
    'bannerUrl': imageSeed == null ? null : mockImage('$imageSeed-banner', size: 900),
    'translation': {
      'id': '/api/shop/category-translations/$id',
      '_id': id,
      'name': name,
      'slug': slug,
      'description': '<p>Browse our $name selection.</p>',
      'urlPath': slug,
      'metaTitle': name,
    },
    'children': conn(children),
  };
}

/// The category tree, root first. Root (`_id` 1) is filtered out of the home
/// carousel by `HomeRepository`.
final List<Map<String, dynamic>> mockCategoryTree = [
  _category(
    id: 2,
    name: "Men's Fashion",
    slug: 'mens-fashion',
    position: 1,
    imageSeed: 'tsi-cat-men',
    children: [
      _category(id: 7, name: 'T-Shirts', slug: 't-shirts', position: 1, imageSeed: 'tsi-cat-tshirts'),
      _category(id: 8, name: 'Shoes', slug: 'shoes', position: 2, imageSeed: 'tsi-cat-shoes'),
    ],
  ),
  _category(
    id: 3,
    name: "Women's Fashion",
    slug: 'womens-fashion',
    position: 2,
    imageSeed: 'tsi-cat-women',
    children: [
      _category(id: 9, name: 'Dresses', slug: 'dresses', position: 1, imageSeed: 'tsi-cat-dresses'),
      _category(id: 10, name: 'Bags', slug: 'bags', position: 2, imageSeed: 'tsi-cat-bags'),
    ],
  ),
  _category(
    id: 4,
    name: 'Electronics',
    slug: 'electronics',
    position: 3,
    imageSeed: 'tsi-cat-electronics',
    children: [
      _category(id: 11, name: 'Phones', slug: 'phones', position: 1, imageSeed: 'tsi-cat-phones'),
      _category(id: 12, name: 'Audio', slug: 'audio', position: 2, imageSeed: 'tsi-cat-audio'),
    ],
  ),
  _category(
    id: 5,
    name: 'Home & Living',
    slug: 'home-living',
    position: 4,
    imageSeed: 'tsi-cat-home',
  ),
  _category(
    id: 6,
    name: 'Accessories',
    slug: 'accessories',
    position: 5,
    imageSeed: 'tsi-cat-accessories',
  ),
];

/// Every category, flattened (root included) for the home carousel.
final List<Map<String, dynamic>> mockFlatCategories = () {
  final flat = <Map<String, dynamic>>[
    _category(id: 1, name: 'Root', slug: 'root', position: 0),
  ];
  void walk(List<Map<String, dynamic>> nodes) {
    for (final node in nodes) {
      flat.add(node);
      final edges = (node['children'] as Map<String, dynamic>)['edges'] as List;
      walk([
        for (final edge in edges) (edge as Map)['node'] as Map<String, dynamic>,
      ]);
    }
  }

  walk(mockCategoryTree);
  return flat;
}();

/// Looks up a category by slug across the whole tree.
Map<String, dynamic>? mockCategoryBySlug(String slug) {
  for (final category in mockFlatCategories) {
    final translation = category['translation'] as Map<String, dynamic>?;
    if (translation?['slug'] == slug) return category;
  }
  return null;
}

// ─── Products ───────────────────────────────────────────────────────────────

/// Builds a product node. Only the fields a given type needs are passed; the
/// parsers treat every collection as optional.
Map<String, dynamic> _product({
  required int id,
  required String sku,
  required String type,
  required String name,
  required String urlKey,
  required double price,
  double? specialPrice,
  double? minimumPrice,
  double? maximumPrice,
  required String imageSeed,
  int extraImages = 2,
  required List<int> categoryIds,
  String? shortDescription,
  String? description,
  int qty = 25,
  bool isSaleable = true,
  String? brand,
  String? color,
  String? size,
  List<Map<String, dynamic>> reviews = const [],
  List<Map<String, dynamic>> variants = const [],
  List<Map<String, dynamic>> superAttributes = const [],
  Object? superAttributeOptions,
  Object? combinations,
  List<Map<String, dynamic>> groupedProducts = const [],
  List<Map<String, dynamic>> bundleOptions = const [],
  List<Map<String, dynamic>> downloadableLinks = const [],
  List<Map<String, dynamic>> downloadableSamples = const [],
  List<Map<String, dynamic>> bookingProducts = const [],
  List<Map<String, dynamic>> customizableOptions = const [],
  List<int> relatedProductIds = const [],
}) {
  final images = [
    for (var i = 0; i < extraImages + 1; i++)
      {
        'id': '/api/shop/product-images/$id-$i',
        '_id': id * 100 + i,
        'type': 'image',
        'path': 'storage/product/$id/image-$i.webp',
        'publicPath': mockImage(i == 0 ? imageSeed : '$imageSeed-$i'),
        'position': '$i',
      },
  ];

  final ratings = reviews
      .map((r) => (r['rating'] as num?)?.toDouble() ?? 0)
      .where((r) => r > 0)
      .toList();
  final averageRating = ratings.isEmpty
      ? 0.0
      : ratings.reduce((a, b) => a + b) / ratings.length;

  return {
    'id': '/api/shop/products/$id',
    '_id': id,
    'sku': sku,
    'type': type,
    'name': name,
    'urlKey': urlKey,
    'qty': qty,
    'description': description ??
        '<p>$name — assembled from the mock catalog so the app has something '
            'real to render while the backend is being built.</p>'
            '<ul><li>Mock inventory: $qty units</li><li>SKU: $sku</li></ul>',
    'shortDescription':
        shortDescription ?? '$name, ready to ship from the mock warehouse.',
    'price': price,
    'formattedPrice': usd(price),
    // `null` — not 0 — when there is no discount, matching the documented
    // `specialPrice: Float` ("otherwise null"). A 0 here would read as "free".
    'specialPrice': specialPrice,
    'formattedSpecialPrice': specialPrice == null ? null : usd(specialPrice),
    'minimumPrice': minimumPrice ?? price,
    'formattedMinimumPrice': usd(minimumPrice ?? price),
    'maximumPrice': maximumPrice ?? price,
    'formattedMaximumPrice': usd(maximumPrice ?? price),
    'regularMinimumPrice': minimumPrice ?? price,
    'regularMaximumPrice': maximumPrice ?? price,
    'formattedRegularMinimumPrice': usd(minimumPrice ?? price),
    'formattedRegularMaximumPrice': usd(maximumPrice ?? price),
    'baseImageUrl': mockImage(imageSeed),
    'isSaleable': isSaleable,
    'guestCheckout': true,
    'color': color,
    'size': size,
    'brand': brand,
    'averageRating': averageRating,
    'reviewCount': reviews.length,
    'superAttributeOptions':
        superAttributeOptions == null ? null : jsonEncode(superAttributeOptions),
    'combinations': combinations == null ? null : jsonEncode(combinations),
    'images': conn(images),
    'reviews': conn(reviews),
    'categories': conn([
      for (final categoryId in categoryIds)
        {
          'id': '/api/shop/categories/$categoryId',
          '_id': categoryId,
          'translation': {
            'name': mockFlatCategories
                    .firstWhere(
                      (c) => c['_id'] == categoryId,
                      orElse: () => const {'translation': {'name': 'Catalog'}},
                    )['translation']
                    ?['name'] ??
                'Catalog',
          },
        },
    ]),
    'attributeValues': conn([
      if (brand != null)
        {
          'id': '/api/shop/attribute-values/$id-brand',
          'value': brand,
          'attribute': {'code': 'brand', 'adminName': 'Brand'},
        },
      if (color != null)
        {
          'id': '/api/shop/attribute-values/$id-color',
          'value': color,
          'attribute': {'code': 'color', 'adminName': 'Color'},
        },
      if (size != null)
        {
          'id': '/api/shop/attribute-values/$id-size',
          'value': size,
          'attribute': {'code': 'size', 'adminName': 'Size'},
        },
    ]),
    'superAttributes': conn(superAttributes),
    'variants': conn(variants),
    'groupedProducts': conn(groupedProducts),
    'bundleOptions': conn(bundleOptions),
    'downloadableLinks': conn(downloadableLinks),
    'downloadableSamples': conn(downloadableSamples),
    'bookingProducts': conn(bookingProducts),
    'customizableOptions': conn(customizableOptions),
    'relatedProductIds': relatedProductIds,
  };
}

Map<String, dynamic> _review({
  required int id,
  required double rating,
  required String name,
  required String title,
  required String comment,
  String createdAt = '2026-05-14T09:21:00+00:00',
}) =>
    {
      'id': '/api/shop/product-reviews/$id',
      '_id': id,
      'rating': rating,
      'name': name,
      'title': title,
      'comment': comment,
      'createdAt': createdAt,
      'status': 'approved',
    };

// ── Configurable product wiring ──
// Option ids are shared between `superAttributeOptions` and `combinations`;
// the detail bloc matches selections against combinations by option id.

const int _colorAttributeId = 23;
const int _sizeAttributeId = 24;

const Map<String, int> _colorOptionIds = {'Black': 1, 'Blue': 2, 'Olive': 3};
const Map<String, int> _sizeOptionIds = {'S': 6, 'M': 7, 'L': 8};

final List<Map<String, dynamic>> _tshirtVariants = () {
  final variants = <Map<String, dynamic>>[];
  var variantId = 101;
  for (final color in _colorOptionIds.keys) {
    for (final sizeLabel in _sizeOptionIds.keys) {
      variants.add({
        'id': '/api/shop/products/$variantId',
        '_id': variantId,
        'sku': 'TSHIRT-${color.toUpperCase()}-$sizeLabel',
        'name': 'Everyday Cotton T-Shirt — $color / $sizeLabel',
        'price': 29.0,
        'formattedPrice': usd(29),
        'specialPrice': sizeLabel == 'L' ? 24.0 : null,
        'formattedSpecialPrice': sizeLabel == 'L' ? usd(24) : null,
        'baseImageUrl': mockImage('tsi-tshirt-${color.toLowerCase()}'),
        'isSaleable': '1',
        'attributeValues': conn([
          {
            'id': '/api/shop/attribute-values/$variantId-color',
            'value': color,
            'attribute': {'code': 'color', 'adminName': 'Color'},
          },
          {
            'id': '/api/shop/attribute-values/$variantId-size',
            'value': sizeLabel,
            'attribute': {'code': 'size', 'adminName': 'Size'},
          },
        ]),
      });
      variantId++;
    }
  }
  return variants;
}();

final Map<String, Map<String, int>> _tshirtCombinations = () {
  final combos = <String, Map<String, int>>{};
  var variantId = 101;
  for (final color in _colorOptionIds.keys) {
    for (final sizeLabel in _sizeOptionIds.keys) {
      combos['$variantId'] = {
        'color': _colorOptionIds[color]!,
        'size': _sizeOptionIds[sizeLabel]!,
      };
      variantId++;
    }
  }
  return combos;
}();

final List<Map<String, dynamic>> _tshirtSuperAttributeOptions = [
  {
    'id': _colorAttributeId,
    'code': 'color',
    'label': 'Color',
    'options': [
      for (final entry in _colorOptionIds.entries)
        {'id': entry.value, 'label': entry.key},
    ],
  },
  {
    'id': _sizeAttributeId,
    'code': 'size',
    'label': 'Size',
    'options': [
      for (final entry in _sizeOptionIds.entries)
        {'id': entry.value, 'label': entry.key},
    ],
  },
];

final List<Map<String, dynamic>> _tshirtSuperAttributes = [
  {
    'id': '/api/shop/attributes/$_colorAttributeId',
    '_id': _colorAttributeId,
    'code': 'color',
    'adminName': 'Color',
    'options': conn([
      for (final entry in _colorOptionIds.entries)
        {
          'id': '/api/shop/attribute-options/${entry.value}',
          '_id': entry.value,
          'adminName': entry.key,
          'swatchValue': null,
          'translation': {'label': entry.key},
        },
    ]),
  },
  {
    'id': '/api/shop/attributes/$_sizeAttributeId',
    '_id': _sizeAttributeId,
    'code': 'size',
    'adminName': 'Size',
    'options': conn([
      for (final entry in _sizeOptionIds.entries)
        {
          'id': '/api/shop/attribute-options/${entry.value}',
          '_id': entry.value,
          'adminName': entry.key,
          'translation': {'label': entry.key},
        },
    ]),
  },
];

/// The whole mock catalog, in listing order.
final List<Map<String, dynamic>> mockProducts = [
  _product(
    id: 1,
    sku: 'AUR-HP-01',
    type: 'simple',
    name: 'Aurora Wireless Headphones',
    urlKey: 'aurora-wireless-headphones',
    price: 199,
    specialPrice: 149,
    imageSeed: 'tsi-headphones',
    categoryIds: [4, 12],
    brand: 'Aurora',
    color: 'Black',
    shortDescription: 'Over-ear ANC headphones with 40-hour battery life.',
    reviews: [
      _review(
        id: 1,
        rating: 5,
        name: 'Dita R.',
        title: 'Worth every cent',
        comment: 'Noise cancelling is superb on flights.',
      ),
      _review(
        id: 2,
        rating: 4,
        name: 'Ben S.',
        title: 'Great, slightly heavy',
        comment: 'Sound is excellent, wish it were lighter.',
      ),
    ],
    relatedProductIds: [2, 3, 12],
  ),
  _product(
    id: 2,
    sku: 'NIM-SP-02',
    type: 'simple',
    name: 'Nimbus Bluetooth Speaker',
    urlKey: 'nimbus-bluetooth-speaker',
    price: 89,
    imageSeed: 'tsi-speaker',
    categoryIds: [4, 12],
    brand: 'Nimbus',
    color: 'Olive',
    shortDescription: 'Pocket speaker, IPX7 waterproof, 18-hour playback.',
    reviews: [
      _review(
        id: 3,
        rating: 4,
        name: 'Maya K.',
        title: 'Loud for its size',
        comment: 'Took it camping, survived the rain.',
      ),
    ],
    relatedProductIds: [1, 3],
  ),
  _product(
    id: 3,
    sku: 'VTX-CAM-03',
    type: 'simple',
    name: 'Vertex 4K Action Camera',
    urlKey: 'vertex-4k-action-camera',
    price: 349,
    specialPrice: 299,
    imageSeed: 'tsi-camera',
    categoryIds: [4],
    brand: 'Vertex',
    shortDescription: '4K60 action camera with in-body stabilisation.',
    reviews: [
      _review(
        id: 4,
        rating: 5,
        name: 'Rio A.',
        title: 'Stabilisation is unreal',
        comment: 'Handheld footage looks gimbal-smooth.',
      ),
    ],
    relatedProductIds: [1, 12],
  ),
  _product(
    id: 4,
    sku: 'TSHIRT-CONF',
    type: 'configurable',
    name: 'Everyday Cotton T-Shirt',
    urlKey: 'everyday-cotton-t-shirt',
    price: 29,
    minimumPrice: 24,
    maximumPrice: 29,
    imageSeed: 'tsi-tshirt',
    categoryIds: [2, 7],
    brand: 'Loomwork',
    shortDescription: 'Heavyweight organic cotton tee. Pick a colour and size.',
    variants: _tshirtVariants,
    superAttributes: _tshirtSuperAttributes,
    superAttributeOptions: _tshirtSuperAttributeOptions,
    combinations: _tshirtCombinations,
    reviews: [
      _review(
        id: 5,
        rating: 5,
        name: 'Tom H.',
        title: 'Bought three',
        comment: 'Holds shape after many washes.',
      ),
      _review(
        id: 6,
        rating: 3,
        name: 'Ana P.',
        title: 'Runs small',
        comment: 'Size up if you are between sizes.',
      ),
    ],
    relatedProductIds: [5, 6],
  ),
  _product(
    id: 5,
    sku: 'TRL-SHOE-05',
    type: 'simple',
    name: 'Trailhead Running Shoes',
    urlKey: 'trailhead-running-shoes',
    price: 129,
    specialPrice: 99,
    imageSeed: 'tsi-shoes',
    categoryIds: [2, 8],
    brand: 'Trailhead',
    color: 'Blue',
    size: 'M',
    shortDescription: 'Trail runners with a rock plate and grippy outsole.',
    reviews: [
      _review(
        id: 7,
        rating: 4,
        name: 'Nadia F.',
        title: 'Solid grip',
        comment: 'Confident on wet rock.',
      ),
    ],
    relatedProductIds: [4, 16],
  ),
  _product(
    id: 6,
    sku: 'LIN-DRS-06',
    type: 'simple',
    name: 'Linen Summer Dress',
    urlKey: 'linen-summer-dress',
    price: 79,
    imageSeed: 'tsi-dress',
    categoryIds: [3, 9],
    brand: 'Marlow',
    color: 'Olive',
    shortDescription: 'Breathable European linen, side pockets.',
    relatedProductIds: [7, 16],
  ),
  _product(
    id: 7,
    sku: 'MRL-TOTE-07',
    type: 'simple',
    name: 'Marlow Leather Tote',
    urlKey: 'marlow-leather-tote',
    price: 189,
    imageSeed: 'tsi-tote',
    categoryIds: [3, 10],
    brand: 'Marlow',
    color: 'Black',
    shortDescription: 'Full-grain leather tote that fits a 16" laptop.',
    reviews: [
      _review(
        id: 8,
        rating: 5,
        name: 'Grace L.',
        title: 'Ages beautifully',
        comment: 'Leather has developed a lovely patina.',
      ),
    ],
    relatedProductIds: [6, 10],
  ),
  _product(
    id: 8,
    sku: 'CPR-KTL-08',
    type: 'simple',
    name: 'Copper Pour-Over Kettle',
    urlKey: 'copper-pour-over-kettle',
    price: 64,
    imageSeed: 'tsi-kettle',
    categoryIds: [5],
    brand: 'Hearth',
    shortDescription: 'Gooseneck spout for a controlled pour.',
    relatedProductIds: [9, 11],
  ),
  _product(
    id: 9,
    sku: 'CLD-DUV-09',
    type: 'simple',
    name: 'Cloudline Duvet Set',
    urlKey: 'cloudline-duvet-set',
    price: 119,
    specialPrice: 95,
    imageSeed: 'tsi-duvet',
    categoryIds: [5],
    brand: 'Cloudline',
    shortDescription: 'Brushed cotton duvet cover with two pillowcases.',
    relatedProductIds: [8],
  ),
  _product(
    id: 10,
    sku: 'MRD-WCH-10',
    type: 'simple',
    name: 'Meridian Titanium Watch',
    urlKey: 'meridian-titanium-watch',
    price: 429,
    imageSeed: 'tsi-watch',
    categoryIds: [6],
    brand: 'Meridian',
    shortDescription: 'Sapphire crystal, titanium case, 10 ATM.',
    reviews: [
      _review(
        id: 9,
        rating: 5,
        name: 'Sam W.',
        title: 'Lightweight',
        comment: 'Barely notice it on the wrist.',
      ),
    ],
    relatedProductIds: [16, 7],
  ),
  _product(
    id: 11,
    sku: 'HOK-GRP-11',
    type: 'grouped',
    name: 'Home Office Starter Kit',
    urlKey: 'home-office-starter-kit',
    price: 253,
    minimumPrice: 253,
    imageSeed: 'tsi-office',
    categoryIds: [5],
    shortDescription: 'Three desk essentials, bought together.',
    groupedProducts: [
      {
        'id': '/api/shop/grouped-products/1',
        '_id': 1,
        'qty': 1,
        'sortOrder': 1,
        'associatedProduct': _product(
          id: 8,
          sku: 'CPR-KTL-08',
          type: 'simple',
          name: 'Copper Pour-Over Kettle',
          urlKey: 'copper-pour-over-kettle',
          price: 64,
          imageSeed: 'tsi-kettle',
          categoryIds: [5],
          extraImages: 0,
        ),
      },
      {
        'id': '/api/shop/grouped-products/2',
        '_id': 2,
        'qty': 1,
        'sortOrder': 2,
        'associatedProduct': _product(
          id: 2,
          sku: 'NIM-SP-02',
          type: 'simple',
          name: 'Nimbus Bluetooth Speaker',
          urlKey: 'nimbus-bluetooth-speaker',
          price: 89,
          imageSeed: 'tsi-speaker',
          categoryIds: [4],
          extraImages: 0,
        ),
      },
      {
        'id': '/api/shop/grouped-products/3',
        '_id': 3,
        'qty': 2,
        'sortOrder': 3,
        'associatedProduct': _product(
          id: 16,
          sku: 'SOL-SUN-16',
          type: 'simple',
          name: 'Solstice Sunglasses',
          urlKey: 'solstice-sunglasses',
          price: 149,
          imageSeed: 'tsi-sunglasses',
          categoryIds: [6],
          extraImages: 0,
        ),
      },
    ],
  ),
  _product(
    id: 12,
    sku: 'CRT-BDL-12',
    type: 'bundle',
    name: "Creator's Camera Bundle",
    urlKey: 'creators-camera-bundle',
    price: 449,
    minimumPrice: 449,
    maximumPrice: 638,
    imageSeed: 'tsi-bundle',
    categoryIds: [4],
    shortDescription: 'Camera body plus the accessories worth having.',
    bundleOptions: [
      {
        'id': '/api/shop/bundle-options/1',
        '_id': 1,
        'type': 'radio',
        'isRequired': true,
        'sortOrder': 1,
        'translation': {'label': 'Camera body'},
        'bundleOptionProducts': conn([
          {
            'id': '/api/shop/bundle-option-products/1',
            '_id': 1,
            'qty': 1,
            'isDefault': true,
            'isUserDefined': false,
            'sortOrder': 1,
            'product': _product(
              id: 3,
              sku: 'VTX-CAM-03',
              type: 'simple',
              name: 'Vertex 4K Action Camera',
              urlKey: 'vertex-4k-action-camera',
              price: 349,
              imageSeed: 'tsi-camera',
              categoryIds: [4],
              extraImages: 0,
            ),
          },
        ]),
      },
      {
        'id': '/api/shop/bundle-options/2',
        '_id': 2,
        'type': 'checkbox',
        'isRequired': false,
        'sortOrder': 2,
        'translation': {'label': 'Add-ons'},
        'bundleOptionProducts': conn([
          {
            'id': '/api/shop/bundle-option-products/2',
            '_id': 2,
            'qty': 1,
            'isDefault': true,
            'isUserDefined': true,
            'sortOrder': 1,
            'product': _product(
              id: 2,
              sku: 'NIM-SP-02',
              type: 'simple',
              name: 'Nimbus Bluetooth Speaker',
              urlKey: 'nimbus-bluetooth-speaker',
              price: 89,
              imageSeed: 'tsi-speaker',
              categoryIds: [4],
              extraImages: 0,
            ),
          },
          {
            'id': '/api/shop/bundle-option-products/3',
            '_id': 3,
            'qty': 1,
            'isDefault': false,
            'isUserDefined': true,
            'sortOrder': 2,
            'product': _product(
              id: 1,
              sku: 'AUR-HP-01',
              type: 'simple',
              name: 'Aurora Wireless Headphones',
              urlKey: 'aurora-wireless-headphones',
              price: 199,
              imageSeed: 'tsi-headphones',
              categoryIds: [4],
              extraImages: 0,
            ),
          },
        ]),
      },
    ],
  ),
  _product(
    id: 13,
    sku: 'PRE-DWN-13',
    type: 'downloadable',
    name: 'Lightroom Preset Pack — Coastal',
    urlKey: 'lightroom-preset-pack-coastal',
    price: 24,
    imageSeed: 'tsi-presets',
    categoryIds: [4],
    qty: 0,
    shortDescription: '24 presets tuned for coastal light.',
    downloadableLinks: [
      {
        'id': '/api/shop/downloadable-links/1',
        '_id': 1,
        'type': 'file',
        'price': 0,
        'formattedPrice': usd(0),
        'downloads': 5,
        'sortOrder': 1,
        'fileUrl': 'https://example.com/mock/coastal-presets.zip',
        'sampleFileUrl': 'https://example.com/mock/coastal-sample.zip',
        'translation': {'title': 'Coastal preset pack (.zip)'},
      },
      {
        'id': '/api/shop/downloadable-links/2',
        '_id': 2,
        'type': 'file',
        'price': 8,
        'formattedPrice': usd(8),
        'downloads': 5,
        'sortOrder': 2,
        'fileUrl': 'https://example.com/mock/coastal-bonus.zip',
        'translation': {'title': 'Bonus: night presets (+\$8.00)'},
      },
    ],
    downloadableSamples: [
      {
        'id': '/api/shop/downloadable-samples/1',
        '_id': 1,
        'type': 'file',
        'fileUrl': 'https://example.com/mock/sample-preview.jpg',
        'sortOrder': 1,
        'translation': {'title': 'Preview image'},
      },
    ],
  ),
  _product(
    id: 14,
    sku: 'WAR-VRT-14',
    type: 'virtual',
    name: 'Extended Warranty — 2 Years',
    urlKey: 'extended-warranty-2-years',
    price: 39,
    imageSeed: 'tsi-warranty',
    categoryIds: [4],
    qty: 0,
    shortDescription: 'Two extra years of cover on any electronics purchase.',
  ),
  _product(
    id: 15,
    sku: 'STU-BOK-15',
    type: 'booking',
    name: 'Studio Photography Session',
    urlKey: 'studio-photography-session',
    price: 180,
    imageSeed: 'tsi-studio',
    categoryIds: [6],
    qty: 0,
    shortDescription: 'Two-hour studio session with a photographer.',
    bookingProducts: [
      {
        'id': '/api/shop/booking-products/1',
        '_id': 1,
        'type': 'default',
        'qty': 8,
        'location': 'Jakarta Studio, Level 3',
        'showLocation': true,
        'availableEveryWeek': true,
        'availableFrom': '2026-08-01 09:00:00',
        'availableTo': '2026-12-31 18:00:00',
      },
    ],
  ),
  _product(
    id: 16,
    sku: 'SOL-SUN-16',
    type: 'simple',
    name: 'Solstice Sunglasses',
    urlKey: 'solstice-sunglasses',
    price: 149,
    imageSeed: 'tsi-sunglasses',
    categoryIds: [6],
    brand: 'Solstice',
    color: 'Black',
    shortDescription: 'Polarised lenses, bio-acetate frame.',
    customizableOptions: [
      {
        'id': '/api/shop/customizable-options/1',
        '_id': 1,
        'type': 'text',
        'isRequired': false,
        'maxCharacters': 12,
        'sortOrder': 1,
        'translation': {'label': 'Engraving (optional)'},
        'customizableOptionPrices': conn([
          {
            'id': '/api/shop/customizable-option-prices/1',
            '_id': 1,
            'label': 'Engraving',
            'price': 12,
            'formattedPrice': usd(12),
            'sortOrder': 1,
          },
        ]),
      },
      {
        'id': '/api/shop/customizable-options/2',
        '_id': 2,
        'type': 'select',
        'isRequired': true,
        'sortOrder': 2,
        'translation': {'label': 'Lens tint'},
        'customizableOptionPrices': conn([
          {
            'id': '/api/shop/customizable-option-prices/2',
            '_id': 2,
            'label': 'Classic grey',
            'price': 0,
            'formattedPrice': usd(0),
            'sortOrder': 1,
          },
          {
            'id': '/api/shop/customizable-option-prices/3',
            '_id': 3,
            'label': 'Amber',
            'price': 15,
            'formattedPrice': usd(15),
            'sortOrder': 2,
          },
        ]),
      },
    ],
    relatedProductIds: [10, 5],
  ),
];

// ─── Lookups ────────────────────────────────────────────────────────────────

Map<String, dynamic>? mockProductByUrlKey(String? urlKey) {
  if (urlKey == null || urlKey.isEmpty) return null;
  for (final product in mockProducts) {
    if (product['urlKey'] == urlKey) return product;
  }
  return null;
}

Map<String, dynamic>? mockProductByNumericId(int? id) {
  if (id == null) return null;
  for (final product in mockProducts) {
    if (product['_id'] == id) return product;
  }
  // Configurable variants are addressable too.
  for (final variant in _tshirtVariants) {
    if (variant['_id'] == id) return variant;
  }
  return null;
}

/// Products in a category, matched by numeric id or slug.
List<Map<String, dynamic>> mockProductsForCategory({int? categoryId, String? slug}) {
  final resolvedId = categoryId ??
      (slug == null ? null : mockCategoryBySlug(slug)?['_id'] as int?);
  if (resolvedId == null || resolvedId == 1) return mockProducts;

  // Include children so a parent category shows its subcategories' products.
  final ids = <int>{resolvedId};
  for (final category in mockFlatCategories) {
    if (category['_id'] != resolvedId) continue;
    final edges = (category['children'] as Map<String, dynamic>)['edges'] as List;
    for (final edge in edges) {
      ids.add(((edge as Map)['node'] as Map<String, dynamic>)['_id'] as int);
    }
  }

  return mockProducts
      .where((product) => (product['categories'] as Map<String, dynamic>)['edges']
          .any((edge) => ids.contains((edge['node'] as Map)['_id'])))
      .toList();
}

/// Free-text search across name, sku, brand and short description.
List<Map<String, dynamic>> mockSearchProducts(String? term) {
  final needle = term?.trim().toLowerCase() ?? '';
  if (needle.isEmpty) return mockProducts;
  return mockProducts.where((product) {
    final haystack = [
      product['name'],
      product['sku'],
      product['brand'],
      product['shortDescription'],
    ].whereType<String>().join(' ').toLowerCase();
    return haystack.contains(needle);
  }).toList();
}

/// Resolves the `relatedProductIds` marker into full product nodes.
List<Map<String, dynamic>> mockRelatedProducts(Map<String, dynamic> product) {
  final ids = (product['relatedProductIds'] as List?)?.cast<int>() ?? const [];
  return [
    for (final id in ids)
      if (mockProductByNumericId(id) != null) mockProductByNumericId(id)!,
  ];
}

/// Documented `ProductSortKeys` values, per
/// https://api-docs.bagisto.com/api/graphql-api/shop/queries/get-products.html
/// (default `TITLE`).
const Set<String> documentedProductSortKeys = {
  'TITLE',
  'PRICE',
  'CREATED_AT',
  'UPDATED_AT',
};

/// Sorts a product list the way the `sortKey`/`reverse` variables ask.
///
/// `NEWEST` and `BEST_SELLING` are **not** in the documented enum but are what
/// the app currently sends (see `HomeRepository.fetchProducts` and the sort
/// mapping in `home_bloc.dart`), so they are tolerated here as aliases. A real
/// Bagisto server would reject them — see the note in CLAUDE.md.
List<Map<String, dynamic>> mockSortProducts(
  List<Map<String, dynamic>> products,
  String? sortKey,
  bool reverse,
) {
  final sorted = [...products];
  switch ((sortKey ?? 'TITLE').toUpperCase()) {
    case 'PRICE':
      sorted.sort((a, b) => (a['price'] as num).compareTo(b['price'] as num));
      break;
    case 'CREATED_AT':
    case 'UPDATED_AT':
    case 'NEWEST': // undocumented alias the app sends
      sorted.sort((a, b) => (b['_id'] as int).compareTo(a['_id'] as int));
      break;
    case 'BEST_SELLING': // undocumented alias the app sends
      sorted.sort((a, b) => ((b['reviewCount'] as int?) ?? 0)
          .compareTo((a['reviewCount'] as int?) ?? 0));
      break;
    case 'TITLE':
    default:
      sorted.sort(
        (a, b) => (a['name'] as String).compareTo(b['name'] as String),
      );
      break;
  }
  if (reverse) return sorted.reversed.toList();
  return sorted;
}
