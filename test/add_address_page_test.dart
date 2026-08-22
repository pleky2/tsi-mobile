import 'package:bagisto_flutter/features/account/data/models/account_models.dart';
import 'package:bagisto_flutter/features/account/data/repository/account_repository.dart';
import 'package:bagisto_flutter/features/account/presentation/bloc/address_book_bloc.dart';
import 'package:bagisto_flutter/features/account/presentation/pages/add_address_page.dart';
import 'package:bagisto_flutter/l10n/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:graphql_flutter/graphql_flutter.dart';

void main() {
  testWidgets(
    'add address form shows label chips, Indonesian fields and one default toggle',
    (tester) async {
      await tester.pumpWidget(_buildTestApp());
      await tester.pumpAndSettle();

      // Label chips
      expect(find.byKey(const ValueKey('address-label-home')), findsOneWidget);
      expect(
        find.byKey(const ValueKey('address-label-office')),
        findsOneWidget,
      );
      expect(find.byKey(const ValueKey('address-label-other')), findsOneWidget);

      // Indonesian field set — no country / company / VAT fields
      expect(find.text('Recipient name*'), findsOneWidget);
      expect(find.text('Mobile number*'), findsOneWidget);
      expect(find.text('Province*'), findsOneWidget);
      expect(find.text('City / Regency*'), findsOneWidget);
      expect(find.text('District*'), findsOneWidget);
      expect(find.text('Sub-district / Village*'), findsOneWidget);
      expect(find.text('Postcode*'), findsOneWidget);
      expect(find.text('Full address*'), findsOneWidget);
      expect(find.text('Country*'), findsNothing);
      expect(find.text('Company Name'), findsNothing);
      expect(find.text('VAT id'), findsNothing);

      // Exactly one default toggle
      expect(find.text('Set as default address'), findsOneWidget);
      expect(find.byType(Switch), findsOneWidget);

      // Custom label field only appears for "Other"
      expect(find.text('e.g. Parents\' house'), findsNothing);
      await tester.tap(find.byKey(const ValueKey('address-label-other')));
      await tester.pumpAndSettle();
      expect(find.text('e.g. Parents\' house'), findsOneWidget);
    },
  );

  testWidgets('edit mode restores recipient, phone and the region pickers', (
    tester,
  ) async {
    await tester.pumpWidget(
      _buildTestApp(
        editingAddress: const CustomerAddress(
          id: '/api/shop/customer-addresses/42',
          numericId: 42,
          firstName: 'Budi',
          lastName: 'Santoso',
          address: 'Jl. Melati No. 5',
          city: 'Jakarta Selatan',
          state: 'JK',
          country: 'ID',
          zipCode: '12190',
          phone: '081234567890',
          label: 'Rumah',
          district: 'Kebayoran Baru',
          subDistrict: 'Senayan',
          isDefault: true,
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Edit Address'), findsOneWidget);
    expect(find.widgetWithText(TextFormField, 'Budi Santoso'), findsOneWidget);
    expect(find.widgetWithText(TextFormField, '081234567890'), findsOneWidget);
    // Province code "JK" was resolved to its name via the regions query
    expect(find.widgetWithText(TextFormField, 'DKI Jakarta'), findsOneWidget);
    expect(
      find.widgetWithText(TextFormField, 'Jakarta Selatan'),
      findsOneWidget,
    );
    expect(
      find.widgetWithText(TextFormField, 'Kebayoran Baru'),
      findsOneWidget,
    );
    expect(find.widgetWithText(TextFormField, 'Senayan'), findsOneWidget);
    expect(find.byType(Switch), findsOneWidget);
    expect(tester.widget<Switch>(find.byType(Switch)).value, isTrue);
  });

  testWidgets('submit validates the Indonesian phone number', (tester) async {
    await tester.pumpWidget(_buildTestApp());
    await tester.pumpAndSettle();

    await tester.enterText(
      find.widgetWithText(TextFormField, 'Recipient name*'),
      'Siti',
    );
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Mobile number*'),
      '12345',
    );
    await tester.tap(find.text('Save Address'));
    await tester.pumpAndSettle();

    expect(
      find.text('Enter a valid Indonesian mobile number (08… or +62…)'),
      findsOneWidget,
    );
  });
}

Widget _buildTestApp({CustomerAddress? editingAddress}) {
  final repository = _FakeAccountRepository();

  return RepositoryProvider<AccountRepository>.value(
    value: repository,
    child: MaterialApp(
      locale: const Locale('en'),
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      home: BlocProvider(
        create: (_) => AddressBookBloc(repository: repository),
        child: AddAddressPage(editingAddress: editingAddress),
      ),
    ),
  );
}

class _FakeAccountRepository extends AccountRepository {
  _FakeAccountRepository()
    : super(
        client: GraphQLClient(
          link: HttpLink('https://example.com/graphql'),
          cache: GraphQLCache(store: InMemoryStore()),
        ),
      );

  @override
  Future<List<IndonesiaRegion>> getIndonesiaRegions({
    required IndonesiaRegionLevel level,
    int? parentId,
  }) async {
    switch (level) {
      case IndonesiaRegionLevel.province:
        return const [
          IndonesiaRegion(id: 31, name: 'DKI Jakarta', code: 'JK'),
          IndonesiaRegion(id: 32, name: 'Jawa Barat', code: 'JB'),
        ];
      case IndonesiaRegionLevel.city:
        return parentId == 31
            ? const [IndonesiaRegion(id: 3171, name: 'Jakarta Selatan')]
            : const [];
      case IndonesiaRegionLevel.district:
        return parentId == 3171
            ? const [IndonesiaRegion(id: 317101, name: 'Kebayoran Baru')]
            : const [];
      case IndonesiaRegionLevel.subDistrict:
        return parentId == 317101
            ? const [
                IndonesiaRegion(
                  id: 3171011001,
                  name: 'Senayan',
                  postcode: '12190',
                ),
              ]
            : const [];
    }
  }
}
