import '../mock_link.dart';
import '../mock_store.dart';
import 'mock_catalog.dart';
import 'mock_store_config_resolvers.dart';

final _store = MockStore.instance;

/// Ensures a customer exists before serving account data. The account screens
/// are only reachable while signed in, but a deep link can beat the auth state.
MockCustomer _requireCustomer() {
  final customer = _store.customer;
  if (customer == null) {
    throw StateError('You need to be signed in to view this.');
  }
  return customer;
}

/// The product summary embedded in wishlist and compare nodes.
Map<String, dynamic> _productSummary(int productId) {
  final product = mockProductByNumericId(productId);
  if (product == null) {
    return {'id': '/api/shop/products/$productId', '_id': productId};
  }
  return {
    'id': product['id'],
    '_id': product['_id'],
    'name': product['name'],
    'sku': product['sku'],
    'type': product['type'],
    'description': product['shortDescription'],
    'price': product['price'],
    'formattedPrice': product['formattedPrice'],
    'specialPrice': product['specialPrice'],
    'formattedSpecialPrice': product['formattedSpecialPrice'],
    'baseImageUrl': product['baseImageUrl'],
    'urlKey': product['urlKey'],
    'images': product['images'],
  };
}

Map<String, dynamic> _orderNode(MockOrder order) => {
      'id': '/api/shop/customer-orders/${order.id}',
      '_id': order.id,
      'incrementId': order.incrementId,
      'status': order.status,
      'statusLabel': order.statusLabel,
      'channelName': 'Default',
      'customerEmail': order.billingAddress.email,
      'customerFirstName': order.billingAddress.firstName,
      'customerLastName': order.billingAddress.lastName,
      'totalItemCount': order.items.length,
      'totalQtyOrdered': order.totalQtyOrdered,
      'grandTotal': order.grandTotal,
      'baseGrandTotal': order.grandTotal,
      'subTotal': order.subtotal,
      'baseSubTotal': order.subtotal,
      'taxAmount': order.tax,
      'baseTaxAmount': order.tax,
      'discountAmount': order.discount,
      'baseDiscountAmount': order.discount,
      'shippingAmount': order.shipping,
      'baseShippingAmount': order.shipping,
      'shippingTitle': order.shippingMethod,
      'shippingMethod': order.shippingMethod,
      'couponCode': order.couponCode,
      'orderCurrencyCode': 'USD',
      'baseCurrencyCode': 'USD',
      'channelCurrencyCode': 'USD',
      'createdAt': order.createdAt,
      'updatedAt': order.createdAt,
    };

Map<String, dynamic> _orderDetailNode(MockOrder order) => {
      ..._orderNode(order),
      'grandTotalInvoiced': order.hasInvoice ? order.grandTotal : 0,
      'grandTotalRefunded': 0,
      'payment': {
        'id': '/api/shop/order-payments/${order.id}',
        'methodTitle': order.paymentMethod,
      },
      'items': {
        'edges': [
          for (final item in order.items)
            {
              'node': {
                'id': '/api/shop/order-items/${item.id}',
                '_id': item.id,
                'sku': item.sku,
                'name': item.name,
                // Bagisto's JSON extension slot on order items — carries the
                // ship-from store next to any selected-option lines.
                'additional': (item.options.isEmpty &&
                        item.inventorySourceId == null)
                    ? null
                    : {
                        'options': [
                          ...item.options,
                          if (item.inventorySourceName != null)
                            'Ships from : ${item.inventorySourceName}',
                        ],
                        if (item.inventorySourceId != null)
                          'inventorySourceId': item.inventorySourceId,
                        if (item.inventorySourceName != null)
                          'inventorySourceName': item.inventorySourceName,
                      },
                'price': item.price,
                'total': item.total,
                'qtyOrdered': item.quantity,
                'qtyShipped': order.hasShipment ? item.quantity : 0,
                'qtyInvoiced': order.hasInvoice ? item.quantity : 0,
                'qtyCanceled': order.status == 'canceled' ? item.quantity : 0,
                'qtyRefunded': 0,
              },
            },
        ],
      },
      'addresses': {
        'edges': [
          {
            'node': {
              ...order.billingAddress.toNode(),
              'addressType': 'billing',
              'address': order.billingAddress.address1,
              'orderId': order.id,
            },
          },
          {
            'node': {
              ...order.shippingAddress.toNode(),
              'addressType': 'shipping',
              'address': order.shippingAddress.address1,
              'orderId': order.id,
            },
          },
        ],
      },
    };

Map<String, dynamic> _invoiceNode(MockOrder order) => {
      'id': '/api/shop/customer-invoices/${order.id}',
      '_id': order.id,
      'incrementId': 'INV-${order.incrementId}',
      'state': 'paid',
      'totalQty': order.totalQtyOrdered,
      'emailSent': true,
      'downloadUrl': 'https://example.com/mock/invoice-${order.id}.pdf',
      'grandTotal': order.grandTotal,
      'baseGrandTotal': order.grandTotal,
      'subTotal': order.subtotal,
      'baseSubTotal': order.subtotal,
      'shippingAmount': order.shipping,
      'baseShippingAmount': order.shipping,
      'taxAmount': order.tax,
      'baseTaxAmount': order.tax,
      'discountAmount': order.discount,
      'baseDiscountAmount': order.discount,
      'shippingTaxAmount': 0,
      'baseShippingTaxAmount': 0,
      'subTotalInclTax': order.subtotal + order.tax,
      'baseSubTotalInclTax': order.subtotal + order.tax,
      'shippingAmountInclTax': order.shipping,
      'baseShippingAmountInclTax': order.shipping,
      'baseCurrencyCode': 'USD',
      'channelCurrencyCode': 'USD',
      'orderCurrencyCode': 'USD',
      'transactionId': 'TXN-${order.incrementId}',
      'reminders': 0,
      'nextReminderAt': null,
      'createdAt': order.createdAt,
      'updatedAt': order.createdAt,
      'items': {
        'edges': [
          for (final item in order.items)
            {
              'node': {
                'id': '/api/shop/invoice-items/${item.id}',
                '_id': item.id,
                'sku': item.sku,
                'parentId': null,
                'name': item.name,
                'description': null,
                'price': item.price,
                'basePrice': item.price,
                'qty': item.quantity,
                'total': item.total,
                'baseTotal': item.total,
                'taxAmount': 0,
                'baseTaxAmount': 0,
                'discountPercent': 0,
                'discountAmount': 0,
                'baseDiscountAmount': 0,
                'priceInclTax': item.price,
                'basePriceInclTax': item.price,
                'totalInclTax': item.total,
                'baseTotalInclTax': item.total,
                'productId': item.productId,
                'productType': item.type,
                'orderItemId': item.id,
                'invoiceId': order.id,
                'createdAt': order.createdAt,
                'updatedAt': order.createdAt,
              },
            },
        ],
      },
    };

Map<String, dynamic> _shipmentNode(MockOrder order) => {
      'id': '/api/shop/customer-order-shipments/${order.id}',
      '_id': order.id,
      'status': 'shipped',
      'trackNumber': 'TSI${order.incrementId}ID',
      'shippingNumber': 'TSI${order.incrementId}ID',
      'carrierTitle': order.shippingMethod,
      'totalQty': order.totalQtyOrdered,
      'createdAt': order.createdAt,
      'items': {
        'edges': [
          for (final item in order.items)
            {
              'node': {
                'id': '/api/shop/shipment-items/${item.id}',
                'name': item.name,
                'sku': item.sku,
                'qty': item.quantity,
              },
            },
        ],
      },
    };

/// Reviews the customer has written.
final List<Map<String, dynamic>> _customerReviews = [
  {
    'id': '/api/shop/product-reviews/501',
    '_id': 501,
    'title': 'Exactly what I needed',
    'comment': 'Second pair — the fit is consistent across batches.',
    'rating': 5,
    'status': 'approved',
    'name': 'Ony Arianto',
    'product': _productSummary(5),
    'customer': {'id': '/api/shop/customers/42', '_id': 42},
    'createdAt': '2026-06-20T08:00:00+00:00',
    'updatedAt': '2026-06-20T08:00:00+00:00',
  },
  {
    'id': '/api/shop/product-reviews/502',
    '_id': 502,
    'title': 'Good but heavy',
    'comment': 'Sound quality is great, though it gets warm on long calls.',
    'rating': 4,
    'status': 'approved',
    'name': 'Ony Arianto',
    'product': _productSummary(1),
    'customer': {'id': '/api/shop/customers/42', '_id': 42},
    'createdAt': '2026-06-02T08:00:00+00:00',
    'updatedAt': '2026-06-02T08:00:00+00:00',
  },
];

/// CMS pages linked from the account menu.
final List<Map<String, dynamic>> _cmsPages = [
  {
    'id': '/api/shop/pages/1',
    '_id': 1,
    'layout': 'default',
    'createdAt': '2026-01-04T00:00:00+00:00',
    'updatedAt': '2026-01-04T00:00:00+00:00',
    'translation': {
      'id': '/api/shop/page-translations/1',
      '_id': 1,
      'pageTitle': 'About Us',
      'urlKey': 'about-us',
      'htmlContent':
          '<h2>About this store</h2><p>This storefront is running against the '
              'in-app mock backend. Everything you see — products, orders, '
              'prices — is fixture data defined in <code>lib/core/mock/</code>.</p>',
      'metaTitle': 'About Us',
      'metaDescription': 'About this mock storefront',
      'metaKeywords': 'about, mock',
      'locale': 'en',
    },
  },
  {
    'id': '/api/shop/pages/2',
    '_id': 2,
    'layout': 'default',
    'createdAt': '2026-01-04T00:00:00+00:00',
    'updatedAt': '2026-01-04T00:00:00+00:00',
    'translation': {
      'id': '/api/shop/page-translations/2',
      '_id': 2,
      'pageTitle': 'Return Policy',
      'urlKey': 'return-policy',
      'htmlContent':
          '<h2>Returns</h2><p>Mock policy: 30 days, unused, original packaging. '
              'Refunds land back on the original payment method.</p>',
      'metaTitle': 'Return Policy',
      'metaDescription': 'Mock return policy',
      'metaKeywords': 'returns',
      'locale': 'en',
    },
  },
  {
    'id': '/api/shop/pages/3',
    '_id': 3,
    'layout': 'default',
    'createdAt': '2026-01-04T00:00:00+00:00',
    'updatedAt': '2026-01-04T00:00:00+00:00',
    'translation': {
      'id': '/api/shop/page-translations/3',
      '_id': 3,
      'pageTitle': 'Privacy Policy',
      'urlKey': 'privacy-policy',
      'htmlContent':
          '<h2>Privacy</h2><p>No real data is collected — this build talks to a '
              'mock backend that lives entirely in memory.</p>',
      'metaTitle': 'Privacy Policy',
      'metaDescription': 'Mock privacy policy',
      'metaKeywords': 'privacy',
      'locale': 'en',
    },
  },
];

MockAddress _addressFromInput(Map<String, dynamic> input) {
  final lines = <String>[];
  final address1 = input['address1'];
  if (address1 is List) {
    lines.addAll(address1.map((line) => line.toString()));
  } else if (address1 != null) {
    lines.add(address1.toString());
  }
  if (input['address2'] != null && '${input['address2']}'.isNotEmpty) {
    lines.add('${input['address2']}');
  }

  return MockAddress(
    id: 0,
    firstName: '${input['firstName'] ?? ''}',
    lastName: '${input['lastName'] ?? ''}',
    email: '${input['email'] ?? _store.customer?.email ?? ''}',
    companyName: input['companyName']?.toString(),
    address1: lines.isEmpty ? '' : lines.first,
    address2: lines.length > 1 ? lines.sublist(1).join(', ') : null,
    city: '${input['city'] ?? ''}',
    state: '${input['state'] ?? ''}',
    country: '${input['country'] ?? ''}',
    postcode: '${input['postcode'] ?? ''}',
    phone: '${input['phone'] ?? ''}',
    isDefault: input['defaultAddress'] as bool? ?? false,
    // Indonesian extension fields (custom backend, not stock Bagisto).
    label: _optionalText(input['label']),
    district: _optionalText(input['district']),
    subDistrict: _optionalText(input['subDistrict']),
  );
}

String? _optionalText(dynamic value) {
  if (value == null) return null;
  final text = value.toString().trim();
  return text.isEmpty ? null : text;
}

final Map<String, MockResolver> accountResolvers = {
  // ── Profile ──
  'getCustomerProfile': (request) {
    final customer = _requireCustomer();
    return {
      'readCustomerProfile': {
        'id': '/api/shop/customers/${customer.id}',
        '_id': customer.id,
        'firstName': customer.firstName,
        'lastName': customer.lastName,
        'name': customer.name,
        'email': customer.email,
        'dateOfBirth': customer.dateOfBirth,
        'gender': customer.gender,
        'phone': customer.phone,
        'status': '1',
        'subscribedToNewsLetter': true,
        'isVerified': '1',
        'image': null,
      },
    };
  },

  'createCustomerProfileUpdate': (request) {
    final customer = _requireCustomer();
    final input = request.variables['input'] as Map<String, dynamic>? ?? const {};
    if (input['firstName'] != null) {
      customer.firstName = '${input['firstName']}';
    }
    if (input['lastName'] != null) customer.lastName = '${input['lastName']}';
    if (input['phone'] != null) customer.phone = '${input['phone']}';
    if (input['gender'] != null) customer.gender = '${input['gender']}';
    if (input['dateOfBirth'] != null) {
      customer.dateOfBirth = '${input['dateOfBirth']}';
    }
    if (input['email'] != null && '${input['email']}'.isNotEmpty) {
      customer.email = '${input['email']}';
    }

    return {
      'createCustomerProfileUpdate': {
        'customerProfileUpdate': {
          'id': '/api/shop/customers/${customer.id}',
          'success': true,
          'message': 'Profile updated successfully',
        },
      },
    };
  },

  'createCustomerProfileDelete': (request) {
    // CustomerProfileDelete returns the deleted customer record, not a
    // success/message pair — capture it before the session is torn down.
    final customer = _store.customer;
    _store.resetSession();
    return {
      'createCustomerProfileDelete': {
        'customerProfileDelete': {
          'id': customer == null
              ? null
              : '/api/shop/customers/${customer.id}',
          '_id': customer?.id.toString(),
          'email': customer?.email,
        },
      },
    };
  },

  // ── Addresses ──
  'getCustomerAddresses': (request) {
    _requireCustomer();
    return {
      'getCustomerAddresses': mockConnection([
        for (final address in _store.addresses)
          {
            ...address.toNode(),
            'addressType': 'customer',
            'useForShipping': true,
            'createdAt': '2026-02-01T00:00:00+00:00',
            'updatedAt': '2026-02-01T00:00:00+00:00',
          },
      ]),
    };
  },

  'createAddUpdateCustomerAddress': (request) {
    _requireCustomer();
    final input = request.variables['input'] as Map<String, dynamic>? ?? const {};
    final addressId = parseMockId(input['addressId']);

    MockAddress stored;
    if (addressId != null && addressId > 0) {
      final index = _store.addresses.indexWhere((a) => a.id == addressId);
      stored = _addressFromInput(input).copyWith(id: addressId);
      if (index >= 0) {
        if (stored.isDefault) {
          for (var i = 0; i < _store.addresses.length; i++) {
            _store.addresses[i] = _store.addresses[i].copyWith(isDefault: false);
          }
        }
        _store.addresses[index] = stored;
      } else {
        stored = _store.addAddress(_addressFromInput(input));
      }
    } else {
      stored = _store.addAddress(_addressFromInput(input));
    }

    return {
      'createAddUpdateCustomerAddress': {
        'addUpdateCustomerAddress': {
          // createAddUpdateCustomerAddressPayloadData carries the address
          // fields only — no useForShipping, no success/message pair.
          ...stored.toNode(),
        },
      },
    };
  },

  // Same payload shape; the app sends this when toggling the default flag.
  'setDefaultAddress': (request) {
    _requireCustomer();
    final input = request.variables['input'] as Map<String, dynamic>? ?? const {};
    final addressId = parseMockId(input['addressId']);

    for (var i = 0; i < _store.addresses.length; i++) {
      _store.addresses[i] = _store.addresses[i]
          .copyWith(isDefault: _store.addresses[i].id == addressId);
    }

    final updated = _store.addresses.firstWhere(
      (a) => a.id == addressId,
      orElse: () => _store.addresses.first,
    );

    return {
      'createAddUpdateCustomerAddress': {
        'addUpdateCustomerAddress': {
          ...updated.toNode(),
        },
      },
    };
  },

  'deleteCustomerAddress': (request) {
    _requireCustomer();
    final input = request.variables['input'] as Map<String, dynamic>? ?? const {};
    final addressId = parseMockId(input['id'] ?? input['addressId']);
    _store.addresses.removeWhere((address) => address.id == addressId);

    return {
      'createDeleteCustomerAddress': {
        'deleteCustomerAddress': {
          'id': '/api/shop/customer-addresses/$addressId',
          'success': true,
          'message': 'Address deleted successfully',
        },
      },
    };
  },

  // ── Wishlist ──
  'GetAllWishlists': (request) {
    _requireCustomer();
    return {
      'wishlists': mockConnection([
        for (var i = 0; i < _store.wishlistProductIds.length; i++)
          {
            'id': '/api/shop/wishlists/${_store.wishlistProductIds[i]}',
            '_id': _store.wishlistProductIds[i],
            'product': _productSummary(_store.wishlistProductIds[i]),
            'customer': {
              'id': '/api/shop/customers/${_store.customer?.id}',
              'email': _store.customer?.email,
            },
            'channel': {
              'id': '/api/shop/channels/1',
              'code': 'default',
              'translation': {'name': 'Default'},
            },
            'createdAt': '2026-06-${(10 + i).toString().padLeft(2, '0')}T09:00:00+00:00',
            'updatedAt': '2026-06-${(10 + i).toString().padLeft(2, '0')}T09:00:00+00:00',
          },
      ]),
    };
  },

  'CreateWishlist': (request) {
    final input = request.variables['input'] as Map<String, dynamic>? ?? const {};
    final productId = parseMockId(input['productId'] ?? input['product_id']);
    if (productId != null && !_store.wishlistProductIds.contains(productId)) {
      _store.wishlistProductIds.insert(0, productId);
    }
    final product = mockProductByNumericId(productId);

    return {
      'createWishlist': {
        'wishlist': {
          'id': '/api/shop/wishlists/$productId',
          '_id': productId,
          'product': {
            'id': product?['id'],
            'name': product?['name'],
            'price': product?['price'],
          },
          'createdAt': '2026-08-01T09:00:00+00:00',
          'success': true,
          'message': 'Product added to wishlist',
        },
      },
    };
  },

  'DeleteWishlist': (request) {
    final input = request.variables['input'] as Map<String, dynamic>? ?? const {};
    final id = parseMockId(input['id'] ?? input['wishlistId']);
    _store.wishlistProductIds.remove(id);
    return {
      'deleteWishlist': {
        'wishlist': {'id': '/api/shop/wishlists/$id', '_id': id},
      },
    };
  },

  'MoveWishlistToCart': (request) {
    final input = request.variables['input'] as Map<String, dynamic>? ?? const {};
    final id = parseMockId(input['id'] ?? input['wishlistId']);
    final product = mockProductByNumericId(id);
    if (product != null) {
      _store.addToCart(product: product, quantity: 1);
      _store.wishlistProductIds.remove(id);
    }
    return {
      'moveWishlistToCart': {
        'wishlistToCart': {'message': 'Item moved to cart successfully'},
      },
    };
  },

  // ── Compare ──
  'GetCompareItems': (request) {
    return {
      'compareItems': mockConnection([
        for (final productId in _store.compareProductIds)
          {
            'id': '/api/shop/compare-items/$productId',
            '_id': productId,
            'product': _productSummary(productId),
            'customer': {
              'id': '/api/shop/customers/${_store.customer?.id}',
              'email': _store.customer?.email,
              'firstName': _store.customer?.firstName,
              'lastName': _store.customer?.lastName,
            },
            'createdAt': '2026-06-12T09:00:00+00:00',
            'updatedAt': '2026-06-12T09:00:00+00:00',
          },
      ]),
    };
  },

  'CreateCompareItem': (request) {
    final input = request.variables['input'] as Map<String, dynamic>? ?? const {};
    final productId = parseMockId(input['productId'] ?? input['product_id']);
    if (productId != null && !_store.compareProductIds.contains(productId)) {
      _store.compareProductIds.add(productId);
    }
    return {
      'createCompareItem': {
        'compareItem': {
          'id': '/api/shop/compare-items/$productId',
          '_id': productId,
          'createdAt': '2026-08-01T09:00:00+00:00',
          'updatedAt': '2026-08-01T09:00:00+00:00',
          'product': {'id': '/api/shop/products/$productId'},
          'customer': {'id': '/api/shop/customers/${_store.customer?.id}'},
        },
      },
    };
  },

  'DeleteCompareItem': (request) {
    final id = parseMockId(request.variables['id']);
    _store.compareProductIds.remove(id);
    final product = mockProductByNumericId(id);
    return {
      'deleteCompareItem': {
        'compareItem': {
          'id': '/api/shop/compare-items/$id',
          'product': {
            'sku': product?['sku'],
            'type': product?['type'],
            'createdAt': '2026-06-12T09:00:00+00:00',
          },
        },
      },
    };
  },

  'createDeleteAllCompareItems': (request) {
    _store.compareProductIds.clear();
    return {
      'createDeleteAllCompareItems': {
        'deleteAllCompareItems': {'message': 'Compare list cleared'},
      },
    };
  },

  // ── Orders ──
  'getCustomerOrders': (request) {
    _requireCustomer();
    final status = request.variable<String>('status');
    final orders = status == null || status.isEmpty
        ? _store.orders
        : _store.orders.where((order) => order.status == status).toList();

    return {
      'customerOrders': mockConnection([
        for (final order in orders) _orderNode(order),
      ]),
    };
  },

  'getCustomerOrder': (request) {
    _requireCustomer();
    final id = request.intVariable('id');
    final order = _store.orders.firstWhere(
      (o) => o.id == id,
      orElse: () => _store.orders.isEmpty
          ? throw StateError('No mock order with id $id')
          : _store.orders.first,
    );
    return {'customerOrder': _orderDetailNode(order)};
  },

  'createReorderOrder': (request) {
    final input = request.variables['input'] as Map<String, dynamic>? ?? const {};
    final orderId = parseMockId(input['orderId']);
    final order = _store.orders.firstWhere(
      (o) => o.id == orderId,
      orElse: () => throw StateError('No mock order with id $orderId'),
    );

    var added = 0;
    for (final item in order.items) {
      final product = mockProductByNumericId(item.productId);
      if (product == null) continue;
      _store.addToCart(product: product, quantity: item.quantity);
      added++;
    }

    return {
      'createReorderOrder': {
        'reorderOrder': {
          'success': true,
          'message': 'Items added to your cart',
          'orderId': '${order.id}',
          'itemsAddedCount': added,
        },
      },
    };
  },

  // ── Invoices & shipments ──
  'getCustomerInvoices': (request) {
    _requireCustomer();
    final orderId = request.intVariable('orderId');
    final orders = _store.orders.where((order) =>
        order.hasInvoice && (orderId == null || order.id == orderId));
    return {
      'customerInvoices': mockConnection([
        for (final order in orders) _invoiceNode(order),
      ]),
    };
  },

  'getCustomerInvoice': (request) {
    _requireCustomer();
    final id = request.intVariable('id');
    final order = _store.orders.firstWhere(
      (o) => o.id == id,
      orElse: () => throw StateError('No mock invoice with id $id'),
    );
    return {'customerInvoice': _invoiceNode(order)};
  },

  'getOrderShipments': (request) {
    _requireCustomer();
    final orderId = request.intVariable('orderId');
    final orders = _store.orders
        .where((order) => order.hasShipment && order.id == orderId);
    return {
      'customerOrderShipments': mockConnection([
        for (final order in orders) _shipmentNode(order),
      ]),
    };
  },

  'getOrderShipment': (request) {
    _requireCustomer();
    final id = request.intVariable('id');
    final order = _store.orders.firstWhere(
      (o) => o.id == id,
      orElse: () => throw StateError('No mock shipment with id $id'),
    );
    return {'customerOrderShipment': _shipmentNode(order)};
  },

  // ── Reviews ──
  'productReviews': (request) {
    final productId = request.intVariable('productId');
    final product = mockProductByNumericId(productId);
    final reviews = product == null
        ? const <dynamic>[]
        : ((product['reviews'] as Map<String, dynamic>)['edges'] as List)
            .map((edge) => (edge as Map)['node'] as Map<String, dynamic>)
            .toList();

    return {
      'productReviews': mockConnection([
        for (final review in reviews) review as Map<String, dynamic>,
      ]),
    };
  },

  'getCustomerReviews': (request) {
    _requireCustomer();
    return {'customerReviews': mockConnection(_customerReviews)};
  },

  'createProductReview': (request) {
    final input = request.variables['input'] as Map<String, dynamic>? ?? const {};
    final review = {
      'id': '/api/shop/product-reviews/${600 + _customerReviews.length}',
      '_id': 600 + _customerReviews.length,
      'name': '${input['name'] ?? _store.customer?.name ?? 'Guest'}',
      'title': '${input['title'] ?? ''}',
      'rating': input['rating'] is num ? input['rating'] : 5,
      'comment': '${input['comment'] ?? ''}',
      'status': 'pending',
      'createdAt': '2026-08-10T09:00:00+00:00',
      'updatedAt': '2026-08-10T09:00:00+00:00',
    };
    _customerReviews.insert(0, {
      ...review,
      'product': _productSummary(parseMockId(input['productId']) ?? 1),
      'customer': {'id': '/api/shop/customers/${_store.customer?.id}'},
    });

    return {
      'createProductReview': {'productReview': review},
    };
  },

  // ── Downloadables ──
  'getCustomerDownloadableProducts': (request) {
    _requireCustomer();
    return {
      'customerDownloadableProducts': mockConnection([
        {
          '_id': 1,
          'productName': 'Lightroom Preset Pack — Coastal',
          'name': 'Coastal preset pack (.zip)',
          'fileName': 'coastal-presets.zip',
          'downloadUrl': 'https://example.com/mock/coastal-presets.zip',
          'type': 'file',
          'downloadBought': 5,
          'downloadUsed': 1,
          'downloadCanceled': false,
          'status': true,
          'remainingDownloads': 4,
          'order': {
            '_id': 4207,
            'incrementId': '5207',
            'status': 'completed',
          },
          'createdAt': '2026-06-18T14:02:00+00:00',
          'updatedAt': '2026-06-18T14:02:00+00:00',
        },
      ]),
    };
  },

  // ── CMS & contact ──
  'getCmsPages': (request) => {
        'pages': {
          'edges': [
            for (final page in _cmsPages) {'node': page},
          ],
        },
      },

  'createContactUs': (request) => {
        'createContactUs': {
          'contactUs': {
            'success': true,
            'message': 'Thanks — we have received your message.',
          },
        },
      },
};
