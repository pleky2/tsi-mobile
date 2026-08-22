import '../mock_link.dart';
import '../mock_store.dart';
import 'mock_catalog.dart';

final _store = MockStore.instance;

/// Shipping rates offered at checkout. Free shipping kicks in over $200.
List<MockShippingRate> _shippingRates() {
  final freeThreshold = _store.subtotal >= 200;
  return [
    MockShippingRate(
      code: 'flatrate_flatrate',
      label: 'Flat Rate',
      methodTitle: 'Flat Rate — 3-5 business days',
      price: freeThreshold ? 0 : MockStore.shippingFee,
    ),
    const MockShippingRate(
      code: 'express_express',
      label: 'Express Delivery',
      methodTitle: 'Express — next business day',
      price: 24.90,
    ),
    const MockShippingRate(
      code: 'pickup_pickup',
      label: 'Store Pickup',
      methodTitle: 'Collect from the Jakarta store',
      price: 0,
    ),
  ];
}

const List<MockPaymentMethod> _paymentMethods = [
  MockPaymentMethod(
    method: 'cashondelivery',
    title: 'Cash On Delivery',
    description: 'Pay in cash when your order arrives.',
  ),
  MockPaymentMethod(
    method: 'banktransfer',
    title: 'Bank Transfer',
    description: 'Transfer to our account; we ship once it clears.',
  ),
  MockPaymentMethod(
    method: 'moneytransfer',
    title: 'Card / Money Transfer',
    description: 'Mock gateway — always approves.',
  ),
];

/// Reads the flat `billing*` / `shipping*` keys the checkout mutation sends.
MockAddress _addressFromCheckoutInput(
  Map<String, dynamic> input, {
  String prefix = 'billing',
}) {
  String read(String key, [String fallback = '']) =>
      input['$prefix${key[0].toUpperCase()}${key.substring(1)}']?.toString() ??
      input[key]?.toString() ??
      fallback;

  return MockAddress(
    id: 0,
    firstName: read('firstName', 'Guest'),
    lastName: read('lastName', 'Shopper'),
    email: read('email', 'guest@example.com'),
    companyName: read('companyName').isEmpty ? null : read('companyName'),
    address1: read('address', '123 Mock Street'),
    city: read('city', 'Jakarta'),
    state: read('state', 'JK'),
    country: read('country', 'ID'),
    postcode: read('postcode', '10110'),
    phone: read('phoneNumber').isNotEmpty ? read('phoneNumber') : read('phone', ''),
    // Indonesian extension fields (custom backend, not stock Bagisto).
    label: read('label').isEmpty ? null : read('label'),
    district: read('district').isEmpty ? null : read('district'),
    subDistrict: read('subDistrict').isEmpty ? null : read('subDistrict'),
  );
}

/// Serializes the cart totals the coupon mutations return.
Map<String, dynamic> _couponPayload({
  required bool success,
  required String message,
}) =>
    {
      'success': success,
      'message': message,
      'couponCode': _store.couponCode,
      'discountAmount': _store.couponDiscount,
      'formattedDiscountAmount': usd(_store.couponDiscount),
      'subtotal': _store.subtotal,
      'formattedSubtotal': usd(_store.subtotal),
      'taxAmount': _store.taxAmount,
      'formattedTaxAmount': usd(_store.taxAmount),
      'shippingAmount': _store.shippingAmount,
      'formattedShippingAmount': usd(_store.shippingAmount),
      'grandTotal': _store.grandTotal,
      'formattedGrandTotal': usd(_store.grandTotal),
    };

final Map<String, MockResolver> checkoutResolvers = {
  'collectionGetCheckoutAddresses': (request) {
    final addresses = [
      if (_store.checkoutBillingAddress != null) _store.checkoutBillingAddress!,
      ..._store.addresses,
    ];
    return {
      'collectionGetCheckoutAddresses': {
        'edges': [
          for (final address in addresses)
            {
              'node': {
                ...address.toNode(),
                'addressType': 'billing',
                'address': address.address1,
                'useForShipping': true,
              },
            },
        ],
      },
    };
  },

  'CheckoutShippingRates': (request) => {
        'collectionShippingRates': [
          for (final rate in _shippingRates())
            {
              'id': rate.code,
              'code': rate.code,
              'label': rate.label,
              'method': rate.code,
              'methodTitle': rate.methodTitle,
              'description': rate.methodTitle,
              'price': rate.price,
              'formattedPrice': usd(rate.price),
              'basePrice': rate.price,
              'baseFormattedPrice': usd(rate.price),
              'carrier': rate.code.split('_').first,
              'carrierTitle': rate.label,
            },
        ],
      },

  'CheckoutPaymentMethods': (request) => {
        'collectionPaymentMethods': [
          for (final method in _paymentMethods)
            {
              'id': method.method,
              'method': method.method,
              'title': method.title,
              'description': method.description,
              'icon': null,
              'isAllowed': true,
            },
        ],
      },

  'createCheckoutAddress': (request) {
    final input = request.variables['input'] as Map<String, dynamic>? ?? const {};
    final billing = _addressFromCheckoutInput(input);
    _store.checkoutBillingAddress = billing;

    final useForShipping = input['useForShipping'] as bool? ?? true;
    _store.checkoutShippingAddress = useForShipping
        ? billing
        : _addressFromCheckoutInput(input, prefix: 'shipping');

    return {
      'createCheckoutAddress': {
        'checkoutAddress': {
          'success': true,
          'message': 'Address saved',
          'id': '${_store.cartId}',
          'cartToken': _store.guestSessionToken,
        },
      },
    };
  },

  'createCheckoutShippingMethod': (request) {
    final method = request.variable<String>('shippingMethod') ??
        (request.variables['input'] as Map?)?['shippingMethod']?.toString();
    _store.selectedShippingRate = _shippingRates().firstWhere(
      (rate) => rate.code == method,
      orElse: () => _shippingRates().first,
    );

    return {
      'createCheckoutShippingMethod': {
        'checkoutShippingMethod': {
          'success': true,
          'id': '${_store.cartId}',
          'message': 'Shipping method saved',
        },
      },
    };
  },

  'createCheckoutPaymentMethod': (request) {
    final method = request.variable<String>('paymentMethod') ??
        (request.variables['input'] as Map?)?['method']?.toString();
    _store.selectedPaymentMethod = _paymentMethods.firstWhere(
      (payment) => payment.method == method,
      orElse: () => _paymentMethods.first,
    );

    return {
      'createCheckoutPaymentMethod': {
        'checkoutPaymentMethod': {
          'success': true,
          'message': 'Payment method saved',
          'paymentGatewayUrl': null,
          'paymentData': null,
        },
      },
    };
  },

  'createCheckoutOrder': (request) {
    if (_store.cartItems.isEmpty) {
      throw StateError('Your cart is empty.');
    }
    final order = _store.placeOrder();
    return {
      'createCheckoutOrder': {
        // Action-result object: no order number here. It is read back via
        // checkoutOrderIncrementId below.
        'checkoutOrder': {
          'id': '${order.id}',
          'orderId': '${order.id}',
          'success': true,
          'message': 'Order placed successfully',
        },
      },
    };
  },

  // Thank-you page reads the order number back off the persisted order.
  // Customer-scoped: guests get an error here, matching the real API.
  'checkoutOrderIncrementId': (request) {
    final id = request.intVariable('id');
    final order = _store.orders.firstWhere(
      (o) => o.id == id,
      orElse: () => _store.orders.isEmpty
          ? throw StateError('No mock order with id $id')
          : _store.orders.first,
    );
    return {
      'customerOrder': {
        'id': '/api/shop/customer-orders/${order.id}',
        '_id': order.id,
        'incrementId': order.incrementId,
      },
    };
  },

  'createApplyCoupon': (request) {
    final code = request.variable<String>('couponCode') ??
        (request.variables['input'] as Map?)?['couponCode']?.toString() ??
        '';
    final error = _store.applyCoupon(code);
    if (error != null) {
      return {
        'createApplyCoupon': {
          'applyCoupon': _couponPayload(success: false, message: error),
        },
      };
    }
    return {
      'createApplyCoupon': {
        'applyCoupon':
            _couponPayload(success: true, message: 'Coupon applied'),
      },
    };
  },

  'createRemoveCoupon': (request) {
    _store.removeCoupon();
    return {
      'createRemoveCoupon': {
        'removeCoupon':
            _couponPayload(success: true, message: 'Coupon removed'),
      },
    };
  },
};
