import 'dart:convert';
import 'dart:io';

import 'package:bagisto_flutter/core/mock/data/mock_account_resolvers.dart';
import 'package:bagisto_flutter/core/mock/data/mock_auth_resolvers.dart';
import 'package:bagisto_flutter/core/mock/data/mock_cart_resolvers.dart';
import 'package:bagisto_flutter/core/mock/data/mock_catalog.dart';
import 'package:bagisto_flutter/core/mock/data/mock_catalog_resolvers.dart';
import 'package:bagisto_flutter/core/mock/data/mock_checkout_resolvers.dart';
import 'package:bagisto_flutter/core/mock/data/mock_home_resolvers.dart';
import 'package:bagisto_flutter/core/mock/data/mock_store_config_resolvers.dart';
import 'package:bagisto_flutter/core/mock/mock_link.dart';
import 'package:bagisto_flutter/core/mock/mock_store.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Generates `api-contract/*.json` — the request/response contract the backend
/// has to satisfy for this app.
///
/// The contract is generated rather than hand-written so it cannot drift: the
/// GraphQL documents in `lib/core/graphql/` supply each operation's text and
/// variable signature, and the mock resolvers — which the app's own parsers are
/// already verified against — supply the response examples.
///
/// Regenerate with:
///
/// ```sh
/// fvm flutter test test/api_contract_generator_test.dart
/// ```
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUp(() => SharedPreferences.setMockInitialValues({}));

  test('generate api-contract/*.json', () async {
    final documents = _parseGraphQLSources();
    final outputDir = Directory('api-contract')..createSync(recursive: true);

    final domains =
        <
          String,
          ({
            String title,
            String description,
            Map<String, MockResolver> resolvers,
          })
        >{
          'store-config': (
            title: 'Store configuration',
            description:
                'Channel bootstrap, supported locales and currencies, and the '
                'country/state lists used by address forms.',
            resolvers: storeConfigResolvers,
          ),
          'home': (
            title: 'Homepage layout',
            description:
                'Theme customizations that define the homepage sections. '
                '`options` is a JSON-encoded string on the translation node.',
            resolvers: homeResolvers,
          ),
          'catalog': (
            title: 'Catalog',
            description:
                'Categories, product listing/search/filtering, product detail for '
                'every product type, related products, filter attributes and '
                'booking slots.',
            resolvers: catalogResolvers,
          ),
          'cart': (
            title: 'Cart',
            description:
                'Guest cart tokens and every add-to-cart variant, plus quantity '
                'updates, removal, coupons and guest→customer cart merge.',
            resolvers: cartResolvers,
          ),
          'auth': (
            title: 'Authentication',
            description:
                'Customer login, registration, password reset and logout.',
            resolvers: authResolvers,
          ),
          'checkout': (
            title: 'Checkout',
            description:
                'Checkout addresses, shipping rates, payment methods, coupons and '
                'order placement.',
            resolvers: checkoutResolvers,
          ),
          'account': (
            title: 'Customer account',
            description:
                'Profile, address book, orders, invoices, shipments, wishlist, '
                'compare list, reviews, downloadable products and CMS pages.',
            resolvers: accountResolvers,
          ),
        };

    final index = <Map<String, dynamic>>[];
    var operationCount = 0;

    for (final entry in domains.entries) {
      final operations = <Map<String, dynamic>>[];

      for (final name in entry.value.resolvers.keys.toList()..sort()) {
        final document = documents[name];
        final variables = _exampleVariables[name] ?? const <String, dynamic>{};

        // Each example runs against the same freshly seeded state, so the
        // responses are reproducible and independent of ordering.
        _seedState();

        Object? response;
        String? error;
        try {
          response = await entry.value.resolvers[name]!(
            MockRequest(
              operationName: name,
              variables: variables,
              authorization: 'Bearer ${MockStore.instance.customer?.token}',
            ),
          );
        } catch (e) {
          error = '$e';
        }

        operations.add({
          'operation': name,
          'type': document?.type ?? 'unknown',
          'source': document?.source,
          'variables': document?.variables ?? const [],
          'usesFragments': document?.fragments ?? const [],
          'request': {'operationName': name, 'variables': variables},
          if (response != null) 'response': {'data': response},
          if (error != null) 'errorExample': {'message': error},
          if (document != null) 'document': document.text,
        });

        operationCount++;
        index.add({
          'operation': name,
          'type': document?.type ?? 'unknown',
          'domain': entry.key,
          'file': '${entry.key}.json',
        });
      }

      _writeJson(File('${outputDir.path}/${entry.key}.json'), {
        'domain': entry.key,
        'title': entry.value.title,
        'description': entry.value.description,
        'operationCount': operations.length,
        'operations': operations,
      });
    }

    _writeJson(File('${outputDir.path}/fragments.json'), {
      'description':
          'Fragments referenced by the operation documents. A backend response '
          'must satisfy the fields these select wherever they are spread.',
      'fragments': _fragments,
    });

    index.sort(
      (a, b) => (a['operation'] as String).compareTo(b['operation'] as String),
    );
    _writeJson(File('${outputDir.path}/index.json'), {
      'name': 'tsi-mobile storefront API contract',
      'description':
          'Every GraphQL operation this app issues, with the exact request '
          'variables it sends and a representative response it can parse. '
          'Generated from the app\'s GraphQL documents and mock resolvers by '
          'test/api_contract_generator_test.dart — do not edit by hand.',
      'documentation': {
        'introduction':
            'https://api-docs.bagisto.com/api/graphql-api/introduction.html',
        'identifiers':
            'https://api-docs.bagisto.com/api/graphql-api/identifiers.html',
        'products':
            'https://api-docs.bagisto.com/api/graphql-api/shop/queries/get-products.html',
        'note':
            'Structure and conventions below were checked against the official '
            'Bagisto GraphQL documentation. Example values are fixtures.',
      },
      'transport': {
        'protocol': 'GraphQL over HTTP POST',
        'endpoint':
            'Shop API: /api/graphql (admin: /api/admin/graphql, playground: /api/graphiql). '
            'Configured as bagistoEndpoint in lib/core/constants/api_constants.dart',
        'headers': {
          'Content-Type': 'application/json',
          'X-STOREFRONT-KEY': 'storefront key, sent on every request',
          'X-CHANNEL': 'channel code, e.g. "default"',
          'X-LOCALE': 'selected locale code, e.g. "en" (omitted until chosen)',
          'X-CURRENCY':
              'selected currency code, e.g. "USD" (omitted until chosen)',
          'Authorization':
              'Bearer <token>. Guest requests carry the cart session token from '
              'createCartToken; signed-in requests carry the customer access token.',
        },
      },
      'productListing': {
        'sortKeys': {
          'documented': ['TITLE', 'PRICE', 'CREATED_AT', 'UPDATED_AT'],
          'default': 'TITLE',
          'appAlsoSends': ['NEWEST', 'BEST_SELLING'],
          'warning':
              'NEWEST and BEST_SELLING are not in the documented ProductSortKeys '
              'enum. The app sends them today (HomeRepository.fetchProducts and '
              'the sort mapping in home_bloc.dart); a compliant server would '
              'reject them.',
        },
        'filterKeys': {
          'documented': [
            'type',
            'sku',
            'category_id',
            'price_from',
            'price_to',
            'new',
            'featured',
            '<attribute_code>',
          ],
          'warning':
              'Price must use separate price_from / price_to keys. The compound '
              '"price=min,max" string is REST-only, but '
              'ProductListState.buildFilterString still emits it.',
        },
      },
      'conventions': {
        'pagination':
            'Relay-style cursor connections: { totalCount, pageInfo { hasNextPage, endCursor, ... }, edges [ { cursor, node } ] }.',
        'identifiers':
            'Objects expose both an IRI `id` (ID!, e.g. "/api/shop/products/1") and a numeric '
            '`_id` (Int). Queries and mutations accept either form. Bagisto\'s rule: display and '
            'store `_id`, pass `id` back to the API. Never hand-build IRIs. '
            'https://api-docs.bagisto.com/api/graphql-api/identifiers.html',
        'money':
            'Every amount is sent as a number plus a preformatted string (price / formattedPrice). '
            'The app prefers the formatted string for display.',
        'specialPrice':
            'A specialPrice of 0 or null means "no discount" — the app treats 0 as absent.',
        'booleans':
            'Some fields arrive as "1"/"0" strings (status, isVerified, isSaleable); the app parses both forms.',
        'jsonScalars':
            'superAttributeOptions, combinations, themeCustomization options and cart item baseImage are JSON-encoded strings.',
      },
      'operationCount': operationCount,
      'domains': [
        for (final entry in domains.entries)
          {
            'domain': entry.key,
            'title': entry.value.title,
            'file': '${entry.key}.json',
            'operationCount': entry.value.resolvers.length,
          },
      ],
      'operations': index,
    });

    // Sanity: the contract must cover every operation the app can issue.
    expect(operationCount, mockResolvers.length);
    expect(File('${outputDir.path}/index.json').existsSync(), isTrue);
  });
}

void _writeJson(File file, Object contents) {
  file.writeAsStringSync(
    '${const JsonEncoder.withIndent('  ').convert(contents)}\n',
  );
}

/// Puts the store into a known state so every example response is meaningful:
/// a signed-in customer with seeded history, one cart line, and a chosen
/// shipping/payment method.
void _seedState() {
  final store = MockStore.instance;
  store.resetSession();

  authResolvers['loginCustomer']!(
    const MockRequest(
      operationName: 'loginCustomer',
      variables: {
        'input': {
          'email': 'demo.user@example.com',
          'password': 'ExamplePass123!',
        },
      },
    ),
  );

  store.guestSessionToken = 'mock-guest-session-token';

  final product = mockProductByNumericId(1);
  if (product != null) {
    store.addToCart(product: product, quantity: 1);
  }

  store.checkoutBillingAddress = store.addresses.isNotEmpty
      ? store.addresses.first
      : null;
  store.checkoutShippingAddress = store.checkoutBillingAddress;
}

/// ── GraphQL source parsing ────────────────────────────────────────────────

class _Document {
  _Document({
    required this.type,
    required this.text,
    required this.variables,
    required this.fragments,
    required this.source,
  });

  final String type;
  final String text;
  final List<Map<String, dynamic>> variables;
  final List<String> fragments;
  final String source;
}

final Map<String, String> _fragments = {};

/// Extracts every named operation and fragment from `lib/core/graphql/`.
Map<String, _Document> _parseGraphQLSources() {
  final documents = <String, _Document>{};

  for (final file in Directory(
    'lib/core/graphql',
  ).listSync().whereType<File>().where((f) => f.path.endsWith('.dart'))) {
    // Dart escapes interpolation in non-raw strings; restore plain GraphQL.
    final source = file.readAsStringSync().replaceAll(r'\$', r'$');
    final relative = file.path.replaceAll('\\', '/');

    for (final match in RegExp(
      r'\bfragment\s+([A-Za-z_][A-Za-z0-9_]*)\s+on\s+([A-Za-z_][A-Za-z0-9_]*)\s*\{',
    ).allMatches(source)) {
      final body = _matchBraces(source, match.end - 1);
      if (body != null) {
        _fragments[match.group(1)!] = _dedent(
          'fragment ${match.group(1)} on ${match.group(2)} $body',
        );
      }
    }

    for (final match in RegExp(
      r'\b(query|mutation)\s+([A-Za-z_][A-Za-z0-9_]*)\s*(\([^)]*\))?\s*\{',
    ).allMatches(source)) {
      final type = match.group(1)!;
      final name = match.group(2)!;
      final signature = match.group(3) ?? '';
      final body = _matchBraces(source, match.end - 1);
      if (body == null) continue;

      final text = _dedent('$type $name$signature $body');

      documents[name] = _Document(
        type: type,
        text: text,
        variables: _parseVariables(signature),
        fragments: RegExp(
          r'\.\.\.\s*([A-Za-z_][A-Za-z0-9_]*)',
        ).allMatches(text).map((m) => m.group(1)!).toSet().toList()..sort(),
        source: relative,
      );
    }
  }

  return documents;
}

/// Returns the `{...}` block starting at [start], or null if unbalanced.
String? _matchBraces(String source, int start) {
  var depth = 0;
  for (var i = start; i < source.length; i++) {
    if (source[i] == '{') depth++;
    if (source[i] == '}') {
      depth--;
      if (depth == 0) return source.substring(start, i + 1);
    }
  }
  return null;
}

/// Turns `($first: Int, $id: ID!)` into structured variable definitions.
List<Map<String, dynamic>> _parseVariables(String signature) {
  final inner = signature.replaceAll(RegExp(r'^\(|\)$'), '').trim();
  if (inner.isEmpty) return const [];

  return [
    for (final part in inner.split(','))
      if (part.trim().isNotEmpty)
        () {
          final pieces = part.trim().split(':');
          final name = pieces.first.trim().replaceFirst(r'$', '');
          final type = pieces.length > 1 ? pieces[1].trim() : 'Unknown';
          return {'name': name, 'type': type, 'required': type.endsWith('!')};
        }(),
  ];
}

/// Strips the leading indentation the Dart string literals carry.
///
/// The first line is excluded from the measurement: it is the reconstructed
/// signature and always starts at column zero, which would otherwise pin the
/// common indent to zero and leave the body indented by its literal depth.
String _dedent(String text) {
  final lines = text.split('\n');
  if (lines.length < 2) return text.trim();

  final indents = lines
      .skip(1)
      .where((line) => line.trim().isNotEmpty)
      .map((line) => line.length - line.trimLeft().length);
  final minIndent = indents.isEmpty
      ? 0
      : indents.reduce((a, b) => a < b ? a : b);

  return [
    lines.first.trim(),
    ...lines
        .skip(1)
        .map(
          (line) => line.length >= minIndent
              ? line.substring(minIndent)
              : line.trim(),
        ),
  ].join('\n').trimRight();
}

/// ── Example variables ─────────────────────────────────────────────────────

const Map<String, Map<String, dynamic>> _exampleVariables = {
  // Store config
  'getChannelByID': {'id': '1'},
  'countries': {'first': 260},
  'countryStates': {'countryId': 2, 'first': 200},
  'indonesiaRegions': {'level': 'CITY', 'parentId': 31},
  'countryStatesByCode': {'countryCode': 'ID'},

  // Home
  'themeCustomization': {'first': 50},

  // Catalog
  'treeCategories': {'parentId': 1},
  'CategoryBySlug': {'slug': 'mens-fashion'},
  'GetProducts': {'first': 4, 'sortKey': 'NEWEST', 'reverse': true},
  'getProducts': {'filter': '{"category_id":"4"}', 'first': 4},
  'GetProductByUrlKey': {'urlKey': 'everyday-cotton-t-shirt'},
  'GetProductById': {'id': '/api/shop/products/1'},
  'GetRelatedProducts': {'urlKey': 'aurora-wireless-headphones', 'first': 4},
  'CategoryAttributeFilter': {'categorySlug': 'electronics', 'first': 50},
  'FetchAttribute': {'id': '/api/admin/attributes/23'},
  'GetBookingProductTypeByUrlKey': {'urlKey': 'studio-photography-session'},
  'GetBookingProductTypeById': {'id': '/api/shop/products/15'},
  'GetBookingProductByUrlKeyForType': {'urlKey': 'studio-photography-session'},
  'GetBookingProductByIdForType': {'id': '/api/shop/products/15'},
  'GetBookingSlots': {'id': 1, 'date': '2026-08-12'},
  'GetBookingSlotsSummary': {'id': 1, 'date': '2026-08-12'},
  'ProductInventorySources': {'productId': 4},

  // Cart
  'AddSimpleProductToCart': {
    'productId': 1,
    'quantity': 2,
    'inventorySourceId': 1,
  },
  'AddConfigurableProductToCart': {
    'productId': 4,
    'quantity': 1,
    'selectedConfigurableOption': 103,
    'superAttribute': [
      {'color': 1},
      {'size': 8},
    ],
    'inventorySourceId': 1,
  },
  'AddDownloadableProductToCart': {
    'productId': 13,
    'quantity': 1,
    'links': [1],
  },
  'AddGroupedProductToCart': {
    'productId': 11,
    'quantity': 1,
    'groupedQty': '{"8":1,"2":1}',
    'inventorySourceId': 1,
  },
  'AddBundleProductToCart': {
    'productId': 12,
    'quantity': 1,
    'bundleOptions': '{"1":[1]}',
    'bundleOptionQty': '{"1":1}',
    'inventorySourceId': 1,
  },
  'AddBookingProductToCart': {
    'productId': 15,
    'quantity': 1,
    'booking': '{"type":"default","date":"2026-08-12","slot":"1"}',
    'specialNote': 'Please prepare the white backdrop.',
  },
  'UpdateCartItem': {'cartItemId': 1, 'quantity': 3},
  'RemoveCartItem': {'cartItemId': 1},
  'ApplyCoupon': {'couponCode': 'WELCOME10'},
  'createMergeCart': {'cartId': 1001},

  // Auth
  'loginCustomer': {
    'input': {
      'email': 'demo.user@example.com',
      'password': 'ExamplePass123!',
      'deviceToken': '<fcm-device-token>',
    },
  },
  'registerCustomer': {
    'input': {
      'firstName': 'New',
      'lastName': 'Shopper',
      'email': 'new.shopper@example.com',
      'password': 'ExamplePass123!',
      'confirmPassword': 'ExamplePass123!',
      'status': true,
      // Unverified on purpose: the server emails a verification link and
      // withholds `token` until it is opened.
      'isVerified': false,
      'isSuspended': false,
      'subscribedToNewsLetter': true,
      'customerGroupId': '2',
      'channelId': '1',
    },
  },
  'customerSocialLogin': {
    'input': {
      'email': 'demo.google.user@gmail.com',
      'firstName': 'Demo',
      'lastName': 'Google User',
      'signUpType': 'google',
      'providerUserId': 'google-uid-1001',
      'idToken': '<google-id-token>',
      'deviceToken': '<fcm-device-token>',
    },
  },
  'forgotPassword': {'email': 'demo.user@example.com'},
  'createLogout': {
    'input': {'deviceToken': '<fcm-device-token>'},
  },

  // Checkout
  'createCheckoutAddress': {
    'input': {
      'billingFirstName': 'Ony',
      'billingLastName': 'Arianto',
      'billingEmail': 'demo.user@example.com',
      'billingCompanyName': '',
      'billingAddress': 'Jl. Jenderal Sudirman No. 52, RT 03/RW 05',
      'billingCity': 'Jakarta Selatan',
      'billingCountry': 'ID',
      'billingState': 'JK',
      'billingPostcode': '12190',
      'billingPhoneNumber': '081112345678',
      'useForShipping': true,
      // Indonesian extension (custom backend fields)
      'billingLabel': 'Rumah',
      'billingDistrict': 'Kebayoran Baru',
      'billingSubDistrict': 'Senayan',
    },
  },
  'createCheckoutShippingMethod': {
    'input': {'shippingMethod': 'flatrate_flatrate'},
  },
  'createCheckoutPaymentMethod': {
    'input': {'paymentMethod': 'cashondelivery'},
  },
  'createApplyCoupon': {
    'input': {'couponCode': 'WELCOME10'},
  },
  'createRemoveCoupon': {'input': <String, dynamic>{}},

  // Account
  'getCustomerAddresses': {'first': 10},
  'createAddUpdateCustomerAddress': {
    'input': {
      'firstName': 'Ony',
      'lastName': 'Arianto',
      'email': 'demo.user@example.com',
      'phone': '081112345678',
      'address1': 'Jl. Jenderal Sudirman No. 52, RT 03/RW 05',
      'address2': 'Sebelah minimarket, pagar hitam',
      'city': 'Jakarta Selatan',
      'state': 'JK',
      'country': 'ID',
      'postcode': '12190',
      'defaultAddress': true,
      // Indonesian extension (custom backend fields)
      'label': 'Rumah',
      'district': 'Kebayoran Baru',
      'subDistrict': 'Senayan',
    },
  },
  'setDefaultAddress': {
    'input': {'addressId': 2, 'defaultAddress': true},
  },
  'deleteCustomerAddress': {
    'input': {'id': 2},
  },
  'createCustomerProfileUpdate': {
    'input': {
      'firstName': 'Ony',
      'lastName': 'Arianto',
      'phone': '+62 811 1234 5678',
      'gender': 'Male',
      'dateOfBirth': '1992-04-17',
      'subscribedToNewsLetter': true,
    },
  },
  'createCustomerProfileDelete': {
    'input': {'password': 'ExamplePass123!'},
  },
  'GetAllWishlists': {'first': 20},
  'CreateWishlist': {
    'input': {'productId': 5},
  },
  'DeleteWishlist': {
    'input': {'id': 10},
  },
  'MoveWishlistToCart': {
    'input': {'id': 10},
  },
  'GetCompareItems': {'first': 20},
  'CreateCompareItem': {
    'input': {'productId': 3},
  },
  'DeleteCompareItem': {'id': '/api/shop/compare-items/1'},
  'getCustomerOrders': {'first': 20, 'status': null},
  'getCustomerOrder': {'id': '/api/shop/customer-orders/4207'},
  'createReorderOrder': {
    'input': {'orderId': 4207},
  },
  'getCustomerInvoices': {'first': 20, 'orderId': 4207},
  'getCustomerInvoice': {'id': '/api/shop/customer-invoices/4207'},
  'getOrderShipments': {'orderId': 4207},
  'getOrderShipment': {'id': 4207},
  'productReviews': {'first': 10, 'productId': 1},
  'getCustomerReviews': {'first': 10},
  'createProductReview': {
    'input': {
      'productId': 1,
      'title': 'Excellent noise cancelling',
      'comment': 'Used them on a long flight and barely heard the engines.',
      'rating': 5,
      'name': 'Ony Arianto',
      'email': 'demo.user@example.com',
    },
  },
  'getCustomerDownloadableProducts': {'first': 10},
  'createContactUs': {
    'input': {
      'name': 'Ony Arianto',
      'email': 'demo.user@example.com',
      'contactNumber': '+62 811 1234 5678',
      'subject': 'Delivery question',
      'description': 'Can I change the delivery address on order 5207?',
    },
  },
};
