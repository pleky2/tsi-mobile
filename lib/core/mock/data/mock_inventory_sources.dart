/// Inventory sources ("stores") the mock shop can ship from.
///
/// Field names mirror Bagisto's core `InventorySource` entity (admin
/// Settings → Inventory Sources) so the generated api-contract shows the
/// backend team the exact shape the custom `productInventorySources`
/// extension must return. `status` follows Bagisto's `1` = active / `0` =
/// inactive convention; an inactive source must never be returned shop-side.
///
/// Stock is boolean per product/variant id: `_unavailableProductIds` lists
/// what a source can NOT fulfil, everything else is in stock. The t-shirt
/// (product 4) variants are ids 101–109 (S/M/L per colour, L = 103/106/109)
/// — Bekasi is out of every L while Bandung ONLY has L, so switching size
/// visibly flips the availability badges.
final List<Map<String, dynamic>> mockInventorySources = [
  {
    'id': 1,
    'code': 'jakarta-flagship',
    'name': 'Jakarta Flagship Store',
    'street': 'Jl. Jenderal Sudirman No. 52',
    'city': 'Jakarta',
    'state': 'JK',
    'country': 'ID',
    'postcode': '12190',
    'latitude': -6.2251,
    'longitude': 106.8097,
    'priority': 1,
    'status': 1,
    '_unavailableProductIds': <int>{},
  },
  {
    'id': 2,
    'code': 'bekasi',
    'name': 'Bekasi Store',
    'street': 'Ruko East Point Blok A2, Jl. Raya Mustikasari',
    'city': 'Bekasi',
    'state': 'JB',
    'country': 'ID',
    'postcode': '17111',
    'latitude': -6.2649,
    'longitude': 107.0129,
    'priority': 2,
    'status': 1,
    '_unavailableProductIds': <int>{3, 103, 106, 109},
  },
  {
    'id': 3,
    'code': 'bandung',
    'name': 'Bandung Store',
    'street': 'Jl. Braga No. 18',
    'city': 'Bandung',
    'state': 'JB',
    'country': 'ID',
    'postcode': '40111',
    'latitude': -6.9175,
    'longitude': 107.6098,
    'priority': 3,
    'status': 1,
    '_unavailableProductIds': <int>{2, 9, 10, 101, 102, 104, 105, 107, 108},
  },
  {
    'id': 4,
    'code': 'surabaya',
    'name': 'Surabaya Store',
    'street': 'Jl. Tunjungan No. 65',
    'city': 'Surabaya',
    'state': 'JI',
    'country': 'ID',
    'postcode': '60275',
    'latitude': -7.2575,
    'longitude': 112.7521,
    'priority': 4,
    'status': 0,
    '_unavailableProductIds': <int>{},
  },
];

/// Active sources in priority order — what the shop-side query returns.
List<Map<String, dynamic>> mockActiveInventorySources() =>
    mockInventorySources.where((source) => source['status'] == 1).toList()
      ..sort(
        (a, b) => (a['priority'] as int).compareTo(b['priority'] as int),
      );

Map<String, dynamic>? mockInventorySourceById(int? id) {
  if (id == null) return null;
  for (final source in mockInventorySources) {
    if (source['id'] == id) return source;
  }
  return null;
}

bool mockSourceHasStock(Map<String, dynamic> source, int productId) =>
    !(source['_unavailableProductIds'] as Set<int>).contains(productId);

/// Serializes a source the way `InventorySourceModel.fromJson` reads it,
/// with availability entries for each id in [productIds].
Map<String, dynamic> mockInventorySourceNode(
  Map<String, dynamic> source,
  List<int> productIds,
) =>
    {
      'id': source['id'],
      'code': source['code'],
      'name': source['name'],
      'street': source['street'],
      'city': source['city'],
      'state': source['state'],
      'country': source['country'],
      'postcode': source['postcode'],
      'latitude': source['latitude'],
      'longitude': source['longitude'],
      'priority': source['priority'],
      'status': source['status'],
      'availability': [
        for (final productId in productIds)
          {
            'productId': productId,
            'available': mockSourceHasStock(source, productId),
          },
      ],
    };
