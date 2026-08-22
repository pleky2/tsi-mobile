import 'package:bagisto_flutter/features/home/data/models/home_models.dart';
import 'package:bagisto_flutter/features/home/presentation/widgets/flash_sale_section.dart';
import 'package:bagisto_flutter/l10n/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() => SharedPreferences.setMockInitialValues({}));

  const product = HomeProduct(
    id: '/api/shop/products/1',
    numericId: 1,
    sku: 'AUR-HP-01',
    type: 'simple',
    name: 'Aurora Wireless Headphones',
    urlKey: 'aurora-wireless-headphones',
    price: 199,
    specialPrice: 149,
    formattedPrice: r'$199.00',
    formattedSpecialPrice: r'$149.00',
    isSaleable: true,
  );

  Widget subject(FlashSaleEvent event, {VoidCallback? onExpired}) =>
      MaterialApp(
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(
          body: SingleChildScrollView(
            child: FlashSaleSection(
              event: event,
              onExpired: onExpired ?? () {},
              itemBuilder: (context, p, width) =>
                  SizedBox(width: width, child: Text(p.name)),
            ),
          ),
        ),
      );

  testWidgets('renders title, boxed countdown and products', (tester) async {
    final event = FlashSaleEvent(
      id: '/api/shop/flash-sales/1',
      title: 'Flash Sale',
      // Fixed distance from now: 2h 5m 30s → boxes 02 : 05 : 3x
      endsAt: DateTime.now().add(
        const Duration(hours: 2, minutes: 5, seconds: 30),
      ),
      products: const [product],
    );

    await tester.pumpWidget(subject(event));
    await tester.pump();

    expect(find.text('Flash Sale'), findsOneWidget);
    expect(find.text('Aurora Wireless Headphones'), findsOneWidget);
    expect(find.text('02'), findsOneWidget);
    expect(find.text('05'), findsOneWidget);

    // The countdown ticks — cancel pending timers cleanly.
    await tester.pump(const Duration(seconds: 1));
  });

  testWidgets('fires onExpired exactly once when the countdown is over',
      (tester) async {
    // tester.pump advances the fake clock for timers but not DateTime.now(),
    // so an already-past deadline is the only deterministic way to cross zero.
    var expiredCalls = 0;
    final event = FlashSaleEvent(
      id: '/api/shop/flash-sales/1',
      title: 'Flash Sale',
      endsAt: DateTime.now().subtract(const Duration(milliseconds: 1)),
      products: const [product],
    );

    await tester.pumpWidget(
      subject(event, onExpired: () => expiredCalls++),
    );
    await tester.pump();
    // Further ticks must not re-fire the callback.
    await tester.pump(const Duration(seconds: 1));
    await tester.pump(const Duration(seconds: 1));

    expect(expiredCalls, 1);
    expect(find.text('00'), findsNWidgets(3));
  });

  test('event parses both Bagisto datetime shapes and gates on activity', () {
    expect(
      FlashSaleEvent.parseEndsAt('2026-08-20 18:00:00'),
      DateTime(2026, 8, 20, 18),
    );
    expect(
      FlashSaleEvent.parseEndsAt('2026-08-20T18:00:00Z'),
      DateTime.utc(2026, 8, 20, 18),
    );

    final past = FlashSaleEvent(
      id: '1',
      title: 'Over',
      endsAt: DateTime.now().subtract(const Duration(minutes: 1)),
      products: const [product],
    );
    expect(past.isActive, isFalse);

    final noProducts = FlashSaleEvent(
      id: '2',
      title: 'Empty',
      endsAt: DateTime.now().add(const Duration(hours: 1)),
      products: const [],
    );
    expect(noProducts.isActive, isFalse);
  });
}
