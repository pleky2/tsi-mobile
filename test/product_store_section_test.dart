import 'package:bagisto_flutter/features/category/data/models/inventory_source_model.dart';
import 'package:bagisto_flutter/features/category/data/models/product_model.dart';
import 'package:bagisto_flutter/features/category/data/repository/category_repository.dart';
import 'package:bagisto_flutter/features/product/presentation/bloc/product_detail_bloc.dart';
import 'package:bagisto_flutter/features/product/presentation/widgets/product_store_section.dart';
import 'package:bagisto_flutter/l10n/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:graphql_flutter/graphql_flutter.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() => SharedPreferences.setMockInitialValues({}));

  final jakarta = InventorySourceModel(
    id: 1,
    code: 'jakarta-flagship',
    name: 'Jakarta Flagship Store',
    street: 'Jl. Jenderal Sudirman No. 52',
    city: 'Jakarta',
    postcode: '12190',
    priority: 1,
    availability: const {1: true},
  );
  final bandung = InventorySourceModel(
    id: 3,
    code: 'bandung',
    name: 'Bandung Store',
    street: 'Jl. Braga No. 18',
    city: 'Bandung',
    postcode: '40111',
    priority: 3,
    availability: const {1: false},
  );

  ProductModel product({String type = 'simple'}) => ProductModel.fromJson({
        'id': '/api/shop/products/1',
        '_id': 1,
        'name': 'Aurora Wireless Headphones',
        'type': type,
      });

  Widget subject(_SeededProductDetailBloc bloc) => BlocProvider<
          ProductDetailBloc>.value(
        value: bloc,
        child: MaterialApp(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: const Scaffold(
            body: SingleChildScrollView(child: ProductStoreSection()),
          ),
        ),
      );

  testWidgets('lists stores with availability badges and selects on tap',
      (tester) async {
    final bloc = _SeededProductDetailBloc(
      ProductDetailState(
        status: ProductDetailStatus.loaded,
        product: product(),
        inventorySources: [jakarta, bandung],
      ),
    );

    await tester.pumpWidget(subject(bloc));
    await tester.pumpAndSettle();

    expect(find.text('Choose Store'), findsOneWidget);
    expect(find.text('Jakarta Flagship Store'), findsOneWidget);
    expect(find.text('Bandung Store'), findsOneWidget);
    expect(find.text('Available'), findsOneWidget);
    expect(find.text('Unavailable'), findsOneWidget);

    // Tapping the available store selects it.
    await tester.tap(find.text('Jakarta Flagship Store'));
    await tester.pumpAndSettle();
    expect(bloc.state.selectedInventorySourceId, 1);

    // Tapping the unavailable store does nothing.
    await tester.tap(find.text('Bandung Store'));
    await tester.pumpAndSettle();
    expect(bloc.state.selectedInventorySourceId, 1);
  });

  testWidgets('shows the inline reminder when add-to-cart was blocked',
      (tester) async {
    final bloc = _SeededProductDetailBloc(
      ProductDetailState(
        status: ProductDetailStatus.loaded,
        product: product(),
        inventorySources: [jakarta],
        storeSelectionNotice: StoreSelectionNotice.required,
      ),
    );

    await tester.pumpWidget(subject(bloc));
    await tester.pumpAndSettle();

    expect(find.text('Please choose a store first'), findsOneWidget);
  });

  testWidgets('renders nothing for products that never ship', (tester) async {
    final bloc = _SeededProductDetailBloc(
      ProductDetailState(
        status: ProductDetailStatus.loaded,
        product: product(type: 'downloadable'),
        inventorySources: [jakarta],
      ),
    );

    await tester.pumpWidget(subject(bloc));
    await tester.pumpAndSettle();

    expect(find.text('Choose Store'), findsNothing);
  });
}

class _SeededProductDetailBloc extends ProductDetailBloc {
  _SeededProductDetailBloc(ProductDetailState seed)
      : super(
          repository: CategoryRepository(
            client: GraphQLClient(
              link: HttpLink('https://example.com/graphql'),
              cache: GraphQLCache(store: InMemoryStore()),
            ),
          ),
        ) {
    emit(seed);
  }
}
