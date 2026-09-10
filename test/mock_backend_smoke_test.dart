import 'dart:io';

import 'package:bagisto_flutter/core/constants/api_constants.dart';
import 'package:bagisto_flutter/core/graphql/graphql_client.dart';
import 'package:bagisto_flutter/core/mock/mock_link.dart';
import 'package:bagisto_flutter/core/mock/mock_store.dart';
import 'package:bagisto_flutter/features/account/data/models/account_models.dart';
import 'package:bagisto_flutter/features/account/data/repository/account_repository.dart';
import 'package:bagisto_flutter/features/auth/data/repository/auth_repository.dart';
import 'package:bagisto_flutter/features/cart/data/repository/cart_repository.dart';
import 'package:bagisto_flutter/features/category/data/repository/category_repository.dart';
import 'package:bagisto_flutter/features/checkout/data/repository/checkout_repository.dart';
import 'package:bagisto_flutter/features/home/data/repository/home_repository.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:graphql_flutter/graphql_flutter.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Exercises the mock backend through the real client stack (links + cache),
/// so a regression in either the resolvers or the cache policy is caught here
/// rather than on a device.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() => SharedPreferences.setMockInitialValues({}));

  test('home carousels come back fully populated', () async {
    final repository = HomeRepository(client: GraphQLClientProvider.client.value);

    final sections = await repository.fetchThemeCustomizations();
    expect(sections, isNotEmpty);
    expect(sections.any((s) => s.type == 'product_carousel'), isTrue);

    final products = await repository.fetchProducts(first: 8);
    expect(products, isNotEmpty);

    final first = products.first;
    expect(first.name, isNotEmpty, reason: 'product name was stripped');
    expect(first.price, greaterThan(0), reason: 'product price was stripped');
    expect(first.baseImageUrl, isNotNull, reason: 'product image was stripped');
    expect(first.urlKey, isNotEmpty);
  });

  test('flash sale returns an active event of discounted products', () async {
    final repository = HomeRepository(client: GraphQLClientProvider.client.value);

    final event = await repository.fetchFlashSale();
    expect(event, isNotNull);
    expect(event!.isActive, isTrue);
    expect(event.endsAt, isNotNull);
    expect(event.endsAt!.isAfter(DateTime.now()), isTrue);
    expect(event.products, isNotEmpty);
    // The sale price IS the standard special price — every product must
    // carry one so section, detail page and cart agree.
    expect(
      event.products.every((p) => p.specialPrice != null && p.hasDiscount),
      isTrue,
    );
  });

  test('category listing and product detail resolve', () async {
    final repository =
        CategoryRepository(client: GraphQLClientProvider.client.value);

    final categories = await repository.getHomeCategories();
    expect(categories, isNotEmpty);

    final page = await repository.getFilterProducts(
      filter: '{"category_id":"4"}',
      first: 10,
    );
    expect(page.products, isNotEmpty);
    expect(page.totalCount, greaterThan(0));
    expect(page.products.first.name, isNotNull);

    final product =
        await repository.getProductByUrlKey('everyday-cotton-t-shirt');
    expect(product.name, 'Everyday Cotton T-Shirt');
    expect(product.isConfigurable, isTrue);
    expect(product.configurableAttributes, hasLength(2));
    expect(product.variants, hasLength(9));
    expect(product.allImageUrls, isNotEmpty);
  });

  test('guest cart add / update / coupon / remove keeps totals consistent',
      () async {
    MockStore.instance.resetSession();
    final cart = CartRepository(client: GraphQLClientProvider.client.value);

    final token = await cart.createCartToken();
    expect(token.cartToken, isNotEmpty);
    cart.updateToken(token.sessionToken, isGuest: true);

    // Aurora Wireless Headphones: $199 list, $149 special.
    var state =
        await cart.addToCart(productId: 1, quantity: 2, inventorySourceId: 1);
    expect(state.items, hasLength(1));
    expect(state.items.first.quantity, 2);
    expect(state.subtotal, 298);
    expect(state.items.first.imageUrl, isNotNull);

    state = await cart.updateCartItem(cartItemId: state.items.first.id, quantity: 3);
    expect(state.itemsQty, 3);
    expect(state.subtotal, 447);

    state = await cart.applyCoupon(couponCode: 'WELCOME10');
    expect(state.couponCode, 'WELCOME10');
    expect(state.discountAmount, closeTo(44.7, 0.01));
    expect(state.grandTotal, greaterThan(0));

    state = await cart.removeCartItem(cartItemId: state.items.first.id);
    expect(state.items, isEmpty);
  });

  test('configurable variant add uses the variant price', () async {
    MockStore.instance.resetSession();
    final cart = CartRepository(client: GraphQLClientProvider.client.value);
    final token = await cart.createCartToken();
    cart.updateToken(token.sessionToken, isGuest: true);

    // Variant 103 is Black / L, which carries the $24 special price.
    final state = await cart.addToCart(
      productId: 4,
      quantity: 1,
      selectedConfigurableOption: 103,
      superAttribute: [
        {'color': 1},
        {'size': 8},
      ],
      inventorySourceId: 1,
    );

    expect(state.items, hasLength(1));
    expect(state.items.first.price, 24);
    expect(state.items.first.options, isNotEmpty);
  });

  test('product inventory sources expose per-variant availability', () async {
    final repository =
        CategoryRepository(client: GraphQLClientProvider.client.value);

    final sources = await repository.getProductInventorySources(4);

    // Only active sources, in priority order — the inactive Surabaya store
    // must never surface.
    expect(sources.map((s) => s.code).toList(),
        ['jakarta-flagship', 'bekasi', 'bandung']);

    final jakarta = sources[0];
    final bekasi = sources[1];
    final bandung = sources[2];

    // Variant 103 (Black / L): Bekasi carries no L sizes, Bandung only L.
    expect(jakarta.isAvailableForProduct(103), isTrue);
    expect(bekasi.isAvailableForProduct(103), isFalse);
    expect(bandung.isAvailableForProduct(103), isTrue);
    expect(bandung.isAvailableForProduct(101), isFalse);

    // No variant chosen yet → "any variant in stock" semantics.
    expect(bekasi.isAvailableForProduct(null), isTrue);
    expect(jakarta.addressLine, contains('Jakarta'));
  });

  test('physical add-to-cart requires a store and keeps lines per store',
      () async {
    MockStore.instance.resetSession();
    final cart = CartRepository(client: GraphQLClientProvider.client.value);
    final token = await cart.createCartToken();
    cart.updateToken(token.sessionToken, isGuest: true);

    // No store → the backend (and the mock) reject the mutation.
    await expectLater(
      cart.addToCart(productId: 1, quantity: 1),
      throwsA(isA<OperationException>()),
    );

    // A store with no stock for the product is rejected too (Bekasi has no
    // Vertex action camera, product 3).
    await expectLater(
      cart.addToCart(productId: 3, quantity: 1, inventorySourceId: 2),
      throwsA(isA<OperationException>()),
    );

    // Same product from two stores stays two separate lines, each echoing
    // its ship-from store.
    var state =
        await cart.addToCart(productId: 1, quantity: 1, inventorySourceId: 1);
    state =
        await cart.addToCart(productId: 1, quantity: 1, inventorySourceId: 2);
    expect(state.items, hasLength(2));
    expect(state.items.map((i) => i.inventorySourceId).toSet(), {1, 2});
    expect(state.items.first.inventorySourceName, 'Jakarta Flagship Store');

    // Re-adding from the same store merges into the existing line.
    state =
        await cart.addToCart(productId: 1, quantity: 2, inventorySourceId: 1);
    expect(state.items, hasLength(2));
    expect(
      state.items.firstWhere((i) => i.inventorySourceId == 1).quantity,
      3,
    );

    // Downloadable products never ship — no store needed.
    state = await cart.addToCart(
      productId: 13,
      quantity: 1,
      downloadableLinks: ['1'],
    );
    expect(state.items, hasLength(3));
    expect(
      state.items.firstWhere((i) => i.type == 'downloadable').inventorySourceId,
      isNull,
    );
  });

  test('login exposes the account dashboard, and a bad login is rejected',
      () async {
    MockStore.instance.resetSession();
    final auth = AuthRepository(client: GraphQLClientProvider.client.value);

    final login = await auth.login(
      email: 'demo.user@example.com',
      password: 'ExamplePass123!',
    );
    expect(login.success, isTrue);
    expect(login.token, isNotNull);

    final account = AccountRepository(
      client: GraphQLClientProvider.authenticatedClient(login.token!).value,
    );

    final profile = await account.getCustomerProfile();
    expect(profile.email, 'demo.user@example.com');

    final orders = await account.getCustomerOrders();
    expect(orders.orders, isNotEmpty);

    final detail =
        await account.getCustomerOrder(orders.orders.first.numericId!);
    expect(detail.incrementId, isNotEmpty);
    expect(detail.items, isNotEmpty);

    final addresses = await account.getCustomerAddresses();
    expect(addresses, isNotEmpty);

    final wishlist = await account.getWishlist();
    expect(wishlist.items, isNotEmpty);

    final compare = await account.getCompareItems();
    expect(compare.items, isNotEmpty);

    await expectLater(
      auth.login(email: 'invalid@example.com', password: 'whatever'),
      throwsA(isA<AuthException>()),
    );
  });

  test('sign-up sends group/channel ids and returns an unverified customer',
      () async {
    MockStore.instance.resetSession();
    final auth = AuthRepository(client: GraphQLClientProvider.client.value);

    final customer = await auth.register(
      firstName: 'Siti',
      lastName: 'Rahma',
      email: 'siti.rahma@example.com',
      password: 'secret123',
      confirmPassword: 'secret123',
    );

    expect(customer.email, 'siti.rahma@example.com');
    expect(customer.customerGroupId, defaultCustomerGroupId);
    expect(customer.channelId, '$channelId');
    // Email verification pending: no token, not signed in.
    expect(customer.isEmailVerified, isFalse);
    expect(customer.token, isNull);
    expect(MockStore.instance.customer, isNull);

    await expectLater(
      auth.register(
        firstName: 'Taken',
        lastName: 'Email',
        email: 'taken@example.com',
        password: 'secret123',
        confirmPassword: 'secret123',
      ),
      throwsA(isA<AuthException>()),
    );
  });

  test('google social sign-in registers-or-logs-in and rejects bad accounts',
      () async {
    MockStore.instance.resetSession();
    final auth = AuthRepository(client: GraphQLClientProvider.client.value);

    final login = await auth.socialLogin(
      email: 'demo.google.user@gmail.com',
      firstName: 'Demo',
      lastName: 'Google User',
      signUpType: 'google',
      providerUserId: 'google-uid-1001',
      idToken: 'mock-google-id-token',
    );
    expect(login.success, isTrue);
    expect(login.token, isNotNull);
    expect(MockStore.instance.customer?.email, 'demo.google.user@gmail.com');
    expect(MockStore.instance.customer?.firstName, 'Demo');

    await expectLater(
      auth.socialLogin(
        email: 'invalid@example.com',
        firstName: 'Bad',
        lastName: 'Actor',
        signUpType: 'google',
        providerUserId: 'google-uid-666',
      ),
      throwsA(isA<AuthException>()),
    );
  });

  test('checkout turns a cart into an order and empties it', () async {
    MockStore.instance.resetSession();
    final cart = CartRepository(client: GraphQLClientProvider.client.value);
    final token = await cart.createCartToken();
    cart.updateToken(token.sessionToken, isGuest: true);
    await cart.addToCart(productId: 5, quantity: 1, inventorySourceId: 1);

    final checkout = CheckoutRepository(
      client: GraphQLClientProvider.client.value,
      initialToken: token.sessionToken,
    );

    final saved = await checkout.saveCheckoutAddress({
      'billingFirstName': 'Ony',
      'billingLastName': 'Arianto',
      'billingEmail': 'demo.user@example.com',
      'billingAddress': 'Jl. Sudirman 52',
      'billingCity': 'Jakarta',
      'billingCountry': 'ID',
      'billingState': 'JK',
      'billingPostcode': '12190',
      'billingPhoneNumber': '+62 811 1234 5678',
      'useForShipping': true,
    });
    expect(saved.success, isTrue);

    final rates = await checkout.getShippingRates();
    expect(rates, isNotEmpty);
    expect((await checkout.saveShippingMethod(rates.first.code)).success, isTrue);

    final methods = await checkout.getPaymentMethods();
    expect(methods, isNotEmpty);
    expect(
      (await checkout.savePaymentMethod(methods.first.method)).success,
      isTrue,
    );

    final order = await checkout.placeOrder();
    expect(order.success, isTrue);
    // createCheckoutOrder is an action mutation: it returns orderId, never an
    // order number. The thank-you page reads that back separately.
    expect(order.orderId, isNotNull);
    expect(order.orderIncrementId, isNull);

    final incrementId = await checkout.fetchOrderIncrementId(order.orderId!);
    expect(incrementId, isNotNull);

    // The cart is emptied and the order shows up in history.
    expect((await cart.getCart()).items, isEmpty);
    expect(MockStore.instance.orders.first.incrementId, incrementId);
  });

  test('address book CRUD keeps the Indonesian extension and regions cascade',
      () async {
    MockStore.instance.resetSession();
    final auth = AuthRepository(client: GraphQLClientProvider.client.value);
    final login = await auth.login(
      email: 'demo.user@example.com',
      password: 'ExamplePass123!',
    );
    final account = AccountRepository(
      client: GraphQLClientProvider.authenticatedClient(login.token!).value,
    );

    // Seeded addresses are Indonesian and carry the extension fields.
    final seeded = await account.getCustomerAddresses();
    expect(seeded, hasLength(2));
    final home = seeded.firstWhere((a) => a.isDefault);
    expect(home.label, 'Rumah');
    expect(home.district, 'Kebayoran Baru');
    expect(home.subDistrict, 'Senayan');
    expect(home.city, 'Jakarta Selatan');
    expect(home.country, 'ID');

    // Region hierarchy: provinces have codes, kelurahan carry postcodes.
    final provinces =
        await account.getIndonesiaRegions(level: IndonesiaRegionLevel.province);
    expect(provinces.map((p) => p.code), contains('JK'));
    final jakarta = provinces.firstWhere((p) => p.code == 'JK');
    final cities = await account.getIndonesiaRegions(
      level: IndonesiaRegionLevel.city,
      parentId: jakarta.id,
    );
    expect(cities.map((c) => c.name), contains('Jakarta Selatan'));
    final districts = await account.getIndonesiaRegions(
      level: IndonesiaRegionLevel.district,
      parentId: cities.firstWhere((c) => c.name == 'Jakarta Selatan').id,
    );
    final subDistricts = await account.getIndonesiaRegions(
      level: IndonesiaRegionLevel.subDistrict,
      parentId: districts.first.id,
    );
    expect(subDistricts, isNotEmpty);
    expect(subDistricts.first.postcode, isNotNull);

    // Create → update → set default → delete round-trips the extension.
    final created = await account.createAddress(
      CustomerAddressInput(
        firstName: 'Siti',
        lastName: '-',
        phone: '081299988877',
        label: 'Rumah Ortu',
        state: jakarta.stateValue,
        city: 'Jakarta Selatan',
        district: districts.first.name,
        subDistrict: subDistricts.first.name,
        postcode: subDistricts.first.postcode!,
        address: 'Jl. Mawar No. 9',
        notes: 'Rumah cat putih',
      ),
    );
    expect(created.numericId, isNotNull);
    expect(created.label, 'Rumah Ortu');
    expect(created.recipientName, 'Siti');

    final updated = await account.updateAddress(
      addressId: created.numericId!,
      input: const CustomerAddressInput(
        firstName: 'Siti',
        lastName: 'Aminah',
        phone: '081299988877',
        label: 'Kantor',
        state: 'JK',
        city: 'Jakarta Selatan',
        district: 'Kebayoran Baru',
        subDistrict: 'Senayan',
        postcode: '12190',
        address: 'Jl. Mawar No. 9',
      ),
    );
    expect(updated.label, 'Kantor');
    expect(updated.recipientName, 'Siti Aminah');

    await account.setDefaultAddress(updated);
    final afterDefault = await account.getCustomerAddresses();
    expect(afterDefault.where((a) => a.isDefault).single.numericId,
        created.numericId);

    await account.deleteAddress(addressId: created.numericId!);
    expect(await account.getCustomerAddresses(), hasLength(2));

    // Saved addresses reach checkout with the extension intact.
    final checkout = CheckoutRepository(
      client: GraphQLClientProvider.client.value,
      initialToken: login.token,
    );
    final checkoutAddresses = await checkout.getCustomerAddresses();
    final checkoutHome = checkoutAddresses.firstWhere((a) => a.label == 'Rumah');
    expect(checkoutHome.label, 'Rumah');
    expect(checkoutHome.district, 'Kebayoran Baru');
    final input = checkoutHome.toBillingInput();
    expect(input['billingLabel'], 'Rumah');
    expect(input['billingSubDistrict'], 'Senayan');
    final saved = await checkout.saveCheckoutAddress(input);
    expect(saved.success, isTrue);
    expect(MockStore.instance.checkoutBillingAddress?.label, 'Rumah');
  });

  test('the resolver table covers every operation the app issues', () {
    // Operation names are parsed out of the GraphQL documents, so a query that
    // gains a resolver-less operation fails here rather than at runtime.
    final documented = <String>{};
    for (final file in Directory('lib/core/graphql').listSync().whereType<File>()) {
      documented.addAll(
        RegExp(r'\b(?:query|mutation)\s+([A-Za-z_][A-Za-z0-9_]*)\s*[(\{]')
            .allMatches(file.readAsStringSync())
            .map((match) => match.group(1)!),
      );
    }

    final missing = documented.difference(mockResolvers.keys.toSet());
    expect(missing, isEmpty, reason: 'operations with no mock resolver');
  });
}
