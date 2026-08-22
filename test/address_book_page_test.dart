import 'package:bagisto_flutter/features/account/data/models/account_models.dart';
import 'package:bagisto_flutter/features/account/data/repository/account_repository.dart';
import 'package:bagisto_flutter/features/account/presentation/bloc/address_book_bloc.dart';
import 'package:bagisto_flutter/features/account/presentation/pages/address_book_page.dart';
import 'package:bagisto_flutter/features/account/presentation/widgets/address_card.dart';
import 'package:bagisto_flutter/l10n/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:graphql_flutter/graphql_flutter.dart';

const _home = CustomerAddress(
  id: '/api/shop/customer-addresses/1',
  numericId: 1,
  firstName: 'Budi',
  lastName: 'Santoso',
  address: 'Jl. Melati No. 5',
  city: 'Jakarta Selatan',
  state: 'DKI Jakarta',
  country: 'ID',
  zipCode: '12190',
  phone: '081234567890',
  label: 'Rumah',
  district: 'Kebayoran Baru',
  subDistrict: 'Senayan',
  isDefault: true,
);

const _office = CustomerAddress(
  id: '/api/shop/customer-addresses/2',
  numericId: 2,
  firstName: 'Budi',
  lastName: 'Santoso',
  address: 'Jl. Juanda No. 95',
  city: 'Kota Bandung',
  state: 'Jawa Barat',
  country: 'ID',
  zipCode: '40135',
  phone: '082233445566',
  label: 'Kantor',
  district: 'Coblong',
  subDistrict: 'Dago',
);

void main() {
  testWidgets('lists address cards with label chips and one default badge', (
    tester,
  ) async {
    final bloc = _SeededAddressBookBloc()
      ..seed(
        const AddressBookState(
          status: AddressBookStatus.loaded,
          addresses: [_home, _office],
        ),
      );

    await tester.pumpWidget(_buildTestApp(bloc));
    await tester.pumpAndSettle();

    expect(find.byType(AddressCard), findsNWidgets(2));
    expect(find.text('Rumah'), findsOneWidget);
    expect(find.text('Kantor'), findsOneWidget);
    expect(find.text('Default'), findsOneWidget);
    expect(
      find.text(
        'Jl. Melati No. 5, Senayan, Kebayoran Baru, Jakarta Selatan, '
        'DKI Jakarta, 12190',
      ),
      findsOneWidget,
    );
    // Only the non-default card offers "Set as Default"
    expect(find.text('Set as Default'), findsOneWidget);
    expect(find.text('Edit'), findsNWidgets(2));
    expect(find.text('Delete'), findsNWidgets(2));
    // Sticky add button, no scroll helper arrows
    expect(find.text('Add Address'), findsOneWidget);
    expect(find.byIcon(Icons.arrow_upward_rounded), findsNothing);
    expect(find.byIcon(Icons.arrow_downward_rounded), findsNothing);
  });

  testWidgets('Set as Default dispatches the full address to the bloc', (
    tester,
  ) async {
    final bloc = _SeededAddressBookBloc()
      ..seed(
        const AddressBookState(
          status: AddressBookStatus.loaded,
          addresses: [_home, _office],
        ),
      );

    await tester.pumpWidget(_buildTestApp(bloc));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Set as Default'));
    await tester.pump();

    expect(bloc.events.whereType<SetDefaultAddress>().single.address, _office);
  });

  testWidgets('Delete asks for confirmation before dispatching', (
    tester,
  ) async {
    final bloc = _SeededAddressBookBloc()
      ..seed(
        const AddressBookState(
          status: AddressBookStatus.loaded,
          addresses: [_office],
        ),
      );

    await tester.pumpWidget(_buildTestApp(bloc));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Delete'));
    await tester.pumpAndSettle();
    expect(find.text('Delete Address'), findsOneWidget);

    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
    expect(bloc.events.whereType<DeleteAddress>(), isEmpty);

    await tester.tap(find.text('Delete'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(TextButton, 'Delete'));
    await tester.pumpAndSettle();
    expect(bloc.events.whereType<DeleteAddress>().single.addressId, 2);
  });

  testWidgets('empty state shows the onboarding copy and the add button', (
    tester,
  ) async {
    final bloc = _SeededAddressBookBloc()
      ..seed(const AddressBookState(status: AddressBookStatus.loaded));

    await tester.pumpWidget(_buildTestApp(bloc));
    await tester.pumpAndSettle();

    expect(find.text('No addresses saved'), findsOneWidget);
    expect(find.text('Add a new address to get started'), findsOneWidget);
    expect(find.text('Add Address'), findsOneWidget);
  });
}

Widget _buildTestApp(AddressBookBloc bloc) {
  return RepositoryProvider<AccountRepository>.value(
    value: _FakeAccountRepository(),
    child: MaterialApp(
      locale: const Locale('en'),
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      home: BlocProvider.value(value: bloc, child: const AddressBookPage()),
    ),
  );
}

/// Records dispatched events instead of hitting the repository.
class _SeededAddressBookBloc extends AddressBookBloc {
  _SeededAddressBookBloc() : super(repository: _FakeAccountRepository());

  final List<AddressBookEvent> events = [];

  void seed(AddressBookState state) => emit(state);

  @override
  void add(AddressBookEvent event) {
    events.add(event);
    // Swallow mutations so the test controls state; loads are harmless.
  }
}

class _FakeAccountRepository extends AccountRepository {
  _FakeAccountRepository()
    : super(
        client: GraphQLClient(
          link: HttpLink('https://example.com/graphql'),
          cache: GraphQLCache(store: InMemoryStore()),
        ),
      );
}
