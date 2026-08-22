import 'dart:convert';

import '../mock_link.dart';
import '../mock_store.dart';
import 'mock_catalog.dart';
import 'mock_inventory_sources.dart';

final _store = MockStore.instance;

/// Wraps a cart payload in the envelope the repository unwraps, e.g.
/// `createAddProductInCart.addProductInCart`.
Map<String, dynamic> _envelope(
  String outerKey,
  String innerKey, {
  String message = 'Success',
}) =>
    {
      outerKey: {innerKey: _store.cartPayload(message: message)},
    };

/// Resolves the product a cart mutation refers to, following configurable
/// variants back to their parent for naming and imagery.
Map<String, dynamic>? _productFor(int? productId) {
  if (productId == null) return null;
  return mockProductByNumericId(productId);
}

/// Human-readable option lines shown under a cart item.
List<String> _optionLabels(MockRequest request) {
  final labels = <String>[];

  final superAttribute = request.variables['superAttribute'];
  if (superAttribute is List) {
    for (final entry in superAttribute) {
      if (entry is Map) {
        labels.add('${entry.keys.first}: ${entry.values.first}');
      }
    }
  }

  final customizable = request.variables['customizableOptions'];
  if (customizable is Map) {
    for (final entry in customizable.entries) {
      labels.add('${entry.key}: ${entry.value}');
    }
  }

  final booking = request.variables['booking'];
  if (booking is String && booking.isNotEmpty) {
    try {
      final decoded = jsonDecode(booking) as Map<String, dynamic>;
      final date = decoded['date'] ?? decoded['date_from'];
      if (date != null) labels.add('Date: $date');
      final slot = decoded['slot'];
      if (slot != null) labels.add('Slot: $slot');
    } catch (_) {}
  }

  final links = request.variables['links'];
  if (links is List && links.isNotEmpty) {
    labels.add('Downloads: ${links.length} file(s)');
  }

  return labels;
}

/// Shared handler for every `Add*ProductToCart` mutation.
Map<String, dynamic> _addToCart(MockRequest request) {
  final quantity = request.intVariable('quantity') ?? 1;
  final variantId = request.intVariable('selectedConfigurableOption');
  final productId = request.intVariable('productId');

  final parent = _productFor(productId);
  if (parent == null) {
    throw StateError('No mock product with id $productId');
  }

  // Physical products must name a ship-from store; a compliant backend
  // rejects the mutation the same way (custom inventorySourceId extension).
  final parentType = parent['type'] as String? ?? 'simple';
  final requiresSource = parentType != 'virtual' &&
      parentType != 'downloadable' &&
      parentType != 'booking';
  final sourceId = request.intVariable('inventorySourceId');
  Map<String, dynamic>? source;
  if (requiresSource) {
    if (sourceId == null) {
      throw StateError(
        'Please choose a store before adding this product to the cart.',
      );
    }
    source = mockInventorySourceById(sourceId);
    if (source == null || source['status'] != 1) {
      throw StateError('The chosen store is not available.');
    }
    final stockCheckId = variantId ?? parent['_id'] as int;
    if (!mockSourceHasStock(source, stockCheckId)) {
      throw StateError('The chosen store has no stock for this product.');
    }
  }
  final sourceName = source?['name'] as String?;

  // Configurable: price and label follow the chosen variant.
  double? priceOverride;
  var displayProduct = parent;
  if (variantId != null) {
    final variant = mockProductByNumericId(variantId);
    if (variant != null) {
      final special = (variant['specialPrice'] as num?) ?? 0;
      priceOverride = special > 0
          ? special.toDouble()
          : (variant['price'] as num).toDouble();
      displayProduct = {
        ...parent,
        'name': variant['name'] ?? parent['name'],
        'sku': variant['sku'] ?? parent['sku'],
        'baseImageUrl': variant['baseImageUrl'] ?? parent['baseImageUrl'],
      };
    }
  }

  // Grouped products add each associated line separately.
  final groupedQty = request.variables['groupedQty'];
  if (groupedQty is String && groupedQty.isNotEmpty) {
    try {
      final decoded = jsonDecode(groupedQty) as Map<String, dynamic>;
      for (final entry in decoded.entries) {
        final child = mockProductByNumericId(int.tryParse(entry.key));
        final childQty = int.tryParse('${entry.value}') ?? 1;
        if (child != null && childQty > 0) {
          _store.addToCart(
            product: child,
            quantity: childQty,
            inventorySourceId: sourceId,
            inventorySourceName: sourceName,
          );
        }
      }
      return _envelope(
        'createAddProductInCart',
        'addProductInCart',
        message: 'Products added to cart successfully',
      );
    } catch (_) {
      // fall through to a normal add
    }
  }

  // Bundles add the parent plus the selected option products.
  final bundleOptions = request.variables['bundleOptions'];
  if (bundleOptions is String && bundleOptions.isNotEmpty) {
    try {
      final decoded = jsonDecode(bundleOptions) as Map<String, dynamic>;
      final labels = <String>[];
      var bundlePrice = 0.0;
      for (final entry in decoded.entries) {
        final ids = (entry.value as List?) ?? const [];
        for (final rawId in ids) {
          final option = mockProductByNumericId(int.tryParse('$rawId'));
          if (option == null) continue;
          labels.add('${option['name']}');
          bundlePrice += (option['price'] as num).toDouble();
        }
      }
      _store.addToCart(
        product: parent,
        quantity: quantity,
        options: labels,
        priceOverride: bundlePrice > 0 ? bundlePrice : null,
        inventorySourceId: sourceId,
        inventorySourceName: sourceName,
      );
      return _envelope(
        'createAddProductInCart',
        'addProductInCart',
        message: 'Product added to cart successfully',
      );
    } catch (_) {
      // fall through
    }
  }

  _store.addToCart(
    product: displayProduct,
    quantity: quantity,
    variantId: variantId,
    options: _optionLabels(request),
    priceOverride: priceOverride,
    inventorySourceId: requiresSource ? sourceId : null,
    inventorySourceName: requiresSource ? sourceName : null,
  );

  return _envelope(
    'createAddProductInCart',
    'addProductInCart',
    message: 'Product added to cart successfully',
  );
}

final Map<String, MockResolver> cartResolvers = {
  'CreateCart': (request) {
    _store.guestSessionToken ??=
        'mock-guest-session-${DateTime.fromMillisecondsSinceEpoch(0).microsecondsSinceEpoch}-${_store.cartId}';
    return {
      'createCartToken': {
        'cartToken': {
          'id': '${_store.cartId}',
          'cartToken': _store.guestSessionToken,
          'customerId': _store.customer?.id,
          'success': true,
          'message': 'Cart token created',
          'sessionToken': _store.guestSessionToken,
          'isGuest': !_store.isLoggedIn,
        },
      },
    };
  },

  'AddSimpleProductToCart': _addToCart,
  'AddConfigurableProductToCart': _addToCart,
  'AddDownloadableProductToCart': _addToCart,
  'AddGroupedProductToCart': _addToCart,
  'AddBundleProductToCart': _addToCart,
  'AddBookingProductToCart': _addToCart,

  'GetCartItem': (request) =>
      {'createReadCart': {'readCart': _store.cartPayload()}},

  'UpdateCartItem': (request) {
    final itemId = request.intVariable('cartItemId');
    final quantity = request.intVariable('quantity') ?? 1;
    for (final item in _store.cartItems) {
      if (item.id == itemId) {
        item.quantity = quantity;
        break;
      }
    }
    if (quantity <= 0) {
      _store.cartItems.removeWhere((item) => item.id == itemId);
    }
    // Keep any coupon proportional to the new subtotal.
    if (_store.couponCode != null) {
      _store.applyCoupon(_store.couponCode!);
    }
    return _envelope(
      'createUpdateCartItem',
      'updateCartItem',
      message: 'Cart updated successfully',
    );
  },

  'RemoveCartItem': (request) {
    final itemId = request.intVariable('cartItemId');
    _store.cartItems.removeWhere((item) => item.id == itemId);
    if (_store.cartItems.isEmpty) {
      _store.removeCoupon();
    } else if (_store.couponCode != null) {
      _store.applyCoupon(_store.couponCode!);
    }
    return _envelope(
      'createRemoveCartItem',
      'removeCartItem',
      message: 'Item removed from cart',
    );
  },

  'ApplyCoupon': (request) {
    final code = request.variable<String>('couponCode') ?? '';
    final error = _store.applyCoupon(code);
    if (error != null) throw StateError(error);
    return _envelope(
      'createApplyCoupon',
      'applyCoupon',
      message: 'Coupon applied successfully',
    );
  },

  'RemoveCoupon': (request) {
    _store.removeCoupon();
    return _envelope(
      'createRemoveCoupon',
      'removeCoupon',
      message: 'Coupon removed successfully',
    );
  },

  'createMergeCart': (request) => _envelope(
        'createMergeCart',
        'mergeCart',
        message: 'Cart merged successfully',
      ),
};
