import 'dart:convert';

import 'data/mock_catalog.dart';

/// Mutable in-memory state behind the mock resolvers.
///
/// Everything a real backend would persist — cart contents, wishlist, compare
/// list, addresses, orders, the logged-in customer — lives here for the
/// lifetime of the process, so the app behaves consistently across screens.
/// State resets on app restart, which is what you want from a fixture.
class MockStore {
  MockStore._();

  static final MockStore instance = MockStore._();

  // ─── Session ──────────────────────────────────────────────────────────────

  /// Guest cart session token issued by `createCartToken`.
  String? guestSessionToken;

  /// When the mock flash sale event ends. Deliberately wall-clock based —
  /// unlike order timestamps, a countdown is only meaningful relative to
  /// "now" — but computed once so it stays stable within a session.
  late final String flashSaleEndsAt =
      DateTime.now().add(const Duration(hours: 6)).toUtc().toIso8601String();

  /// The signed-in customer, or null when browsing as a guest.
  MockCustomer? customer;

  bool get isLoggedIn => customer != null;

  // ─── Cart ─────────────────────────────────────────────────────────────────

  int cartId = 1001;
  final List<MockCartItem> cartItems = [];
  String? couponCode;
  double couponDiscount = 0;

  /// Flat 8% tax and a $9.90 shipping fee once anything ships.
  static const double taxRate = 0.08;
  static const double shippingFee = 9.90;

  double get subtotal =>
      cartItems.fold(0, (sum, item) => sum + item.price * item.quantity);

  bool get needsShipping => cartItems.any((item) => item.requiresShipping);

  double get shippingAmount {
    if (cartItems.isEmpty || !needsShipping) return 0;
    return selectedShippingRate?.price ?? shippingFee;
  }

  double get taxAmount => (subtotal - couponDiscount).clamp(0, double.infinity) * taxRate;

  double get grandTotal =>
      (subtotal - couponDiscount).clamp(0, double.infinity) +
      shippingAmount +
      taxAmount;

  int get itemsQty => cartItems.fold(0, (sum, item) => sum + item.quantity);

  int _nextCartItemId = 1;

  /// Adds a product, merging with an existing line when the variant, options
  /// and ship-from store match — the same product from two stores stays two
  /// separate lines.
  MockCartItem addToCart({
    required Map<String, dynamic> product,
    required int quantity,
    int? variantId,
    List<String> options = const [],
    double? priceOverride,
    int? inventorySourceId,
    String? inventorySourceName,
  }) {
    final resolvedPrice = priceOverride ??
        (((product['specialPrice'] as num?) ?? 0) > 0
            ? (product['specialPrice'] as num).toDouble()
            : (product['price'] as num).toDouble());

    final existing = cartItems.where((item) =>
        item.productId == (product['_id'] as int) &&
        item.variantId == variantId &&
        item.inventorySourceId == inventorySourceId &&
        item.options.join('|') == options.join('|'));

    if (existing.isNotEmpty) {
      existing.first.quantity += quantity;
      return existing.first;
    }

    final item = MockCartItem(
      id: _nextCartItemId++,
      productId: product['_id'] as int,
      variantId: variantId,
      name: product['name'] as String,
      sku: product['sku'] as String,
      type: product['type'] as String,
      urlKey: product['urlKey'] as String,
      imageUrl: product['baseImageUrl'] as String,
      price: resolvedPrice,
      quantity: quantity,
      options: options,
      inventorySourceId: inventorySourceId,
      inventorySourceName: inventorySourceName,
    );
    cartItems.add(item);
    return item;
  }

  void clearCart() {
    cartItems.clear();
    couponCode = null;
    couponDiscount = 0;
    selectedShippingRate = null;
    selectedPaymentMethod = null;
    checkoutBillingAddress = null;
    checkoutShippingAddress = null;
    cartId++;
  }

  /// Coupons the mock store honours.
  static const Map<String, double> coupons = {
    'WELCOME10': 0.10,
    'SAVE20': 0.20,
    'FREESHIP': 0.0,
  };

  /// Returns null when applied successfully, or an error message.
  String? applyCoupon(String code) {
    final normalized = code.trim().toUpperCase();
    if (!coupons.containsKey(normalized)) {
      return 'Coupon code "$code" is not valid.';
    }
    if (cartItems.isEmpty) {
      return 'Add something to your cart before applying a coupon.';
    }
    couponCode = normalized;
    couponDiscount = subtotal * coupons[normalized]!;
    return null;
  }

  void removeCoupon() {
    couponCode = null;
    couponDiscount = 0;
  }

  /// Serializes the cart the way `CartModel.fromJson` reads it.
  Map<String, dynamic> cartPayload({String message = 'Success'}) {
    return {
      // GraphQL `ID!` always serializes as a string, so emit one — a raw JSON
      // number here would let an `as int` cast pass in mock mode and throw
      // against a real server.
      'id': '${cartItems.isEmpty ? 0 : cartId}',
      'cartToken': guestSessionToken,
      'subtotal': subtotal,
      'formattedSubtotal': usd(subtotal),
      'itemsCount': cartItems.length,
      'itemsQty': itemsQty,
      'taxAmount': taxAmount,
      'formattedTaxAmount': usd(taxAmount),
      'shippingAmount': shippingAmount,
      'formattedShippingAmount': usd(shippingAmount),
      'grandTotal': grandTotal,
      'formattedGrandTotal': usd(grandTotal),
      'discountAmount': couponDiscount,
      'formattedDiscountAmount': usd(couponDiscount),
      'couponCode': couponCode,
      'items': {
        'edges': [
          for (final item in cartItems) {'node': item.toNode(cartId)},
        ],
      },
      'success': true,
      'message': message,
      'sessionToken': guestSessionToken,
      'isGuest': !isLoggedIn,
    };
  }

  // ─── Wishlist & compare ───────────────────────────────────────────────────

  /// Product ids on the wishlist, newest first.
  final List<int> wishlistProductIds = [];

  /// Product ids in the compare list.
  final List<int> compareProductIds = [];

  // ─── Addresses ────────────────────────────────────────────────────────────

  final List<MockAddress> addresses = [];
  int _nextAddressId = 1;

  MockAddress addAddress(MockAddress address) {
    final stored = address.copyWith(id: _nextAddressId++);
    if (stored.isDefault) {
      for (var i = 0; i < addresses.length; i++) {
        addresses[i] = addresses[i].copyWith(isDefault: false);
      }
    }
    addresses.add(stored);
    return stored;
  }

  // ─── Checkout ─────────────────────────────────────────────────────────────

  MockAddress? checkoutBillingAddress;
  MockAddress? checkoutShippingAddress;
  MockShippingRate? selectedShippingRate;
  MockPaymentMethod? selectedPaymentMethod;

  // ─── Orders ───────────────────────────────────────────────────────────────

  final List<MockOrder> orders = [];
  int _nextOrderId = 4210;

  /// Turns the current cart into an order and empties the cart.
  MockOrder placeOrder() {
    final order = MockOrder(
      id: _nextOrderId++,
      incrementId: '${_nextOrderId + 1000}',
      status: 'processing',
      statusLabel: 'Processing',
      createdAt: _stamp(),
      items: [
        for (final item in cartItems) item.copy(),
      ],
      subtotal: subtotal,
      discount: couponDiscount,
      shipping: shippingAmount,
      tax: taxAmount,
      grandTotal: grandTotal,
      couponCode: couponCode,
      billingAddress: checkoutBillingAddress ?? _fallbackAddress(),
      shippingAddress:
          checkoutShippingAddress ?? checkoutBillingAddress ?? _fallbackAddress(),
      shippingMethod: selectedShippingRate?.label ?? 'Flat Rate',
      paymentMethod: selectedPaymentMethod?.title ?? 'Cash On Delivery',
    );
    orders.insert(0, order);
    clearCart();
    return order;
  }

  MockAddress _fallbackAddress() => MockAddress(
        id: 0,
        firstName: customer?.firstName ?? 'Guest',
        lastName: customer?.lastName ?? 'Shopper',
        email: customer?.email ?? 'guest@example.com',
        address1: 'Jl. Kebon Sirih No. 18',
        city: 'Jakarta Pusat',
        state: 'JK',
        district: 'Menteng',
        subDistrict: 'Gondangdia',
        country: 'ID',
        postcode: '10350',
        phone: '081100000000',
      );

  /// A deterministic timestamp — mock data must not depend on wall-clock time
  /// for its ordering to stay stable within a session.
  String _stamp() {
    _stampCounter++;
    final day = (28 - _stampCounter).clamp(1, 28).toString().padLeft(2, '0');
    return '2026-07-${day}T10:15:00+00:00';
  }

  int _stampCounter = 0;

  /// Resets everything. Used by logout so the next session starts clean.
  void resetSession() {
    customer = null;
    clearCart();
    wishlistProductIds.clear();
    compareProductIds.clear();
    addresses.clear();
    orders.clear();
    seeded = false;
  }

  /// Whether [seedCustomerData] has already run for this session.
  bool seeded = false;

  /// Gives a freshly logged-in customer a believable history.
  void seedCustomerData() {
    if (seeded) return;
    seeded = true;

    // Two Indonesian addresses: a default "Rumah" in Jakarta Selatan and a
    // "Kantor" in Bandung. Region names match mock_indonesia_regions.dart so
    // the edit form can restore every picker.
    addAddress(MockAddress(
      id: 0,
      firstName: customer?.firstName ?? 'Ony',
      lastName: customer?.lastName ?? 'Arianto',
      email: customer?.email ?? 'demo.user@example.com',
      label: 'Rumah',
      address1: 'Jl. Jenderal Sudirman No. 52, RT 03/RW 05',
      address2: 'Sebelah minimarket, pagar hitam',
      subDistrict: 'Senayan',
      district: 'Kebayoran Baru',
      city: 'Jakarta Selatan',
      state: 'JK',
      country: 'ID',
      postcode: '12190',
      phone: '081112345678',
      isDefault: true,
    ));
    addAddress(MockAddress(
      id: 0,
      firstName: customer?.firstName ?? 'Ony',
      lastName: customer?.lastName ?? 'Arianto',
      email: customer?.email ?? 'demo.user@example.com',
      companyName: 'Bintang Digital Asia',
      label: 'Kantor',
      address1: 'Jl. Ir. H. Juanda No. 95, Lantai 3',
      subDistrict: 'Dago',
      district: 'Coblong',
      city: 'Kota Bandung',
      state: 'JB',
      country: 'ID',
      postcode: '40135',
      phone: '082233445566',
    ));

    wishlistProductIds.addAll([10, 7, 1]);
    compareProductIds.addAll([1, 2]);

    // Two past orders so the account screens have content.
    final past = mockProductByNumericId(1)!;
    final past2 = mockProductByNumericId(9)!;
    orders.addAll([
      MockOrder(
        id: 4207,
        incrementId: '5207',
        status: 'completed',
        statusLabel: 'Completed',
        createdAt: '2026-06-18T14:02:00+00:00',
        items: [
          MockCartItem(
            id: 9001,
            productId: past['_id'] as int,
            name: past['name'] as String,
            sku: past['sku'] as String,
            type: 'simple',
            urlKey: past['urlKey'] as String,
            imageUrl: past['baseImageUrl'] as String,
            price: 149,
            quantity: 1,
          ),
        ],
        subtotal: 149,
        discount: 0,
        shipping: 9.90,
        tax: 11.92,
        grandTotal: 170.82,
        billingAddress: addresses.first,
        shippingAddress: addresses.first,
        shippingMethod: 'Flat Rate',
        paymentMethod: 'Cash On Delivery',
        hasInvoice: true,
        hasShipment: true,
      ),
      MockOrder(
        id: 4198,
        incrementId: '5198',
        status: 'canceled',
        statusLabel: 'Canceled',
        createdAt: '2026-05-02T09:41:00+00:00',
        items: [
          MockCartItem(
            id: 9002,
            productId: past2['_id'] as int,
            name: past2['name'] as String,
            sku: past2['sku'] as String,
            type: 'simple',
            urlKey: past2['urlKey'] as String,
            imageUrl: past2['baseImageUrl'] as String,
            price: 95,
            quantity: 2,
          ),
        ],
        subtotal: 190,
        discount: 19,
        shipping: 9.90,
        tax: 13.68,
        grandTotal: 194.58,
        couponCode: 'WELCOME10',
        billingAddress: addresses.first,
        shippingAddress: addresses.first,
        shippingMethod: 'Flat Rate',
        paymentMethod: 'Cash On Delivery',
      ),
    ]);
  }
}

/// A logged-in customer.
class MockCustomer {
  MockCustomer({
    required this.id,
    required this.firstName,
    required this.lastName,
    required this.email,
    this.phone,
    this.gender,
    this.dateOfBirth,
    required this.token,
  });

  final int id;
  String firstName;
  String lastName;
  String email;
  String? phone;
  String? gender;
  String? dateOfBirth;
  /// The Sanctum access token — the only value valid as `Authorization: Bearer`.
  final String token;

  /// The legacy `apiToken` field. Deliberately **different** from [token]:
  /// the API returns both, but only [token] authenticates. Keeping them
  /// distinct means any code that falls back to `apiToken` fails here instead
  /// of silently working in mock mode and returning `Unauthenticated` in
  /// production.
  String get apiToken => 'legacy-api-token-$id-not-a-bearer';

  String get name => '$firstName $lastName';
}

/// One cart line.
class MockCartItem {
  MockCartItem({
    required this.id,
    required this.productId,
    this.variantId,
    required this.name,
    required this.sku,
    required this.type,
    required this.urlKey,
    required this.imageUrl,
    required this.price,
    required this.quantity,
    this.options = const [],
    this.inventorySourceId,
    this.inventorySourceName,
  });

  final int id;
  final int productId;
  final int? variantId;
  final String name;
  final String sku;
  final String type;
  final String urlKey;
  final String imageUrl;
  final double price;
  int quantity;
  final List<String> options;

  /// The store this line ships from (custom extension; null for lines that
  /// never ship — virtual, downloadable, booking).
  final int? inventorySourceId;
  final String? inventorySourceName;

  double get total => price * quantity;

  /// Virtual, downloadable and booking lines skip shipping.
  bool get requiresShipping =>
      type != 'virtual' && type != 'downloadable' && type != 'booking';

  MockCartItem copy() => MockCartItem(
        id: id,
        productId: productId,
        variantId: variantId,
        name: name,
        sku: sku,
        type: type,
        urlKey: urlKey,
        imageUrl: imageUrl,
        price: price,
        quantity: quantity,
        options: options,
        inventorySourceId: inventorySourceId,
        inventorySourceName: inventorySourceName,
      );

  Map<String, dynamic> toNode(int cartId) => {
        // `ID!` — string, like every other node id. `cartId` stays an Int,
        // which is what the documented schema declares it as.
        'id': '$id',
        'cartId': cartId,
        'productId': variantId ?? productId,
        'name': name,
        'price': price,
        'formattedPrice': usd(price),
        'total': total,
        'formattedTotal': usd(total),
        'baseImage': jsonEncode({
          'small_image_url': imageUrl,
          'medium_image_url': imageUrl,
          'large_image_url': imageUrl,
          'original_image_url': imageUrl,
        }),
        'sku': sku,
        'quantity': quantity,
        'type': type,
        'productUrlKey': urlKey,
        'canChangeQty': type != 'downloadable' && type != 'booking',
        'options': options,
        'inventorySourceId': inventorySourceId,
        'inventorySourceName': inventorySourceName,
      };
}

/// A customer address, used for both the address book and checkout.
class MockAddress {
  MockAddress({
    required this.id,
    required this.firstName,
    required this.lastName,
    required this.email,
    this.companyName,
    required this.address1,
    this.address2,
    required this.city,
    required this.state,
    required this.country,
    required this.postcode,
    required this.phone,
    this.isDefault = false,
    this.label,
    this.district,
    this.subDistrict,
  });

  final int id;
  final String firstName;
  final String lastName;
  final String email;
  final String? companyName;
  final String address1;
  final String? address2;
  final String city;
  final String state;
  final String country;
  final String postcode;
  final String phone;
  final bool isDefault;

  /// Indonesian address extension: label ("Rumah"/"Kantor"/…), kecamatan,
  /// kelurahan. Provinsi/kota live in [state]/[city] like stock Bagisto.
  final String? label;
  final String? district;
  final String? subDistrict;

  String get name => '$firstName $lastName';

  MockAddress copyWith({int? id, bool? isDefault}) => MockAddress(
        id: id ?? this.id,
        firstName: firstName,
        lastName: lastName,
        email: email,
        companyName: companyName,
        address1: address1,
        address2: address2,
        city: city,
        state: state,
        country: country,
        postcode: postcode,
        phone: phone,
        isDefault: isDefault ?? this.isDefault,
        label: label,
        district: district,
        subDistrict: subDistrict,
      );

  Map<String, dynamic> toNode() => {
        'id': '/api/shop/customer-addresses/$id',
        '_id': id,
        'addressId': id,
        'firstName': firstName,
        'lastName': lastName,
        'name': name,
        'email': email,
        'companyName': companyName,
        'address': [address1, if (address2 != null) address2].join('\n'),
        'address1': [address1, if (address2 != null) address2],
        'city': city,
        'state': state,
        'country': country,
        'postcode': postcode,
        'phone': phone,
        'isDefault': isDefault,
        'defaultAddress': isDefault,
        'vatId': null,
        // Indonesian extension fields (custom backend, not stock Bagisto).
        'label': label,
        'district': district,
        'subDistrict': subDistrict,
      };
}

/// A shipping rate offered at checkout.
class MockShippingRate {
  const MockShippingRate({
    required this.code,
    required this.label,
    required this.methodTitle,
    required this.price,
  });

  final String code;
  final String label;
  final String methodTitle;
  final double price;
}

/// A payment method offered at checkout.
class MockPaymentMethod {
  const MockPaymentMethod({
    required this.method,
    required this.title,
    this.description,
  });

  final String method;
  final String title;
  final String? description;
}

/// A placed order.
class MockOrder {
  MockOrder({
    required this.id,
    required this.incrementId,
    required this.status,
    required this.statusLabel,
    required this.createdAt,
    required this.items,
    required this.subtotal,
    required this.discount,
    required this.shipping,
    required this.tax,
    required this.grandTotal,
    this.couponCode,
    required this.billingAddress,
    required this.shippingAddress,
    required this.shippingMethod,
    required this.paymentMethod,
    this.hasInvoice = false,
    this.hasShipment = false,
  });

  final int id;
  final String incrementId;
  final String status;
  final String statusLabel;
  final String createdAt;
  final List<MockCartItem> items;
  final double subtotal;
  final double discount;
  final double shipping;
  final double tax;
  final double grandTotal;
  final String? couponCode;
  final MockAddress billingAddress;
  final MockAddress shippingAddress;
  final String shippingMethod;
  final String paymentMethod;
  final bool hasInvoice;
  final bool hasShipment;

  int get totalQtyOrdered => items.fold(0, (sum, item) => sum + item.quantity);
}
