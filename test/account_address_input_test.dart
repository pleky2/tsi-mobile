import 'package:bagisto_flutter/features/account/data/models/account_models.dart';
import 'package:bagisto_flutter/features/account/data/repository/account_repository.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test(
    'buildCustomerAddressMutationInput omits useForShipping for account add edit flow',
    () {
      final input = buildCustomerAddressMutationInput(
        addressId: 42,
        firstName: 'Jane',
        lastName: 'Doe',
        address: '221B Baker Street',
        city: 'London',
        state: 'LDN',
        country: 'GB',
        postcode: 'NW16XE',
        phone: '+441234567890',
        email: 'jane@example.com',
        defaultAddress: true,
      );

      expect(input['addressId'], 42);
      expect(input['defaultAddress'], isTrue);
      expect(input['email'], 'jane@example.com');
      expect(input.containsKey('useForShipping'), isFalse);
    },
  );

  test(
    'buildSetDefaultCustomerAddressMutationInput includes full address payload and omits useForShipping',
    () {
      final input = buildSetDefaultCustomerAddressMutationInput(
        address: const CustomerAddress(
          id: 'gid://bagisto/Address/42',
          numericId: 42,
          firstName: 'Jane',
          lastName: 'Doe',
          email: 'jane@example.com',
          address: '221B Baker Street',
          city: 'London',
          state: 'LDN',
          country: 'GB',
          zipCode: 'NW16XE',
          phone: '+441234567890',
          isDefault: false,
          useForShipping: false,
        ),
      );

      expect(input['addressId'], 42);
      expect(input['firstName'], 'Jane');
      expect(input['lastName'], 'Doe');
      expect(input['address1'], '221B Baker Street');
      expect(input['city'], 'London');
      expect(input['state'], 'LDN');
      expect(input['country'], 'GB');
      expect(input['postcode'], 'NW16XE');
      expect(input['phone'], '+441234567890');
      expect(input['email'], 'jane@example.com');
      expect(input['defaultAddress'], isTrue);
      expect(input.containsKey('useForShipping'), isFalse);
    },
  );

  test(
    'buildCustomerAddressMutationInput only sends the Indonesian extension when set',
    () {
      final stock = buildCustomerAddressMutationInput(
        firstName: 'Jane',
        lastName: 'Doe',
        address: '221B Baker Street',
        city: 'London',
        state: 'LDN',
        country: 'GB',
        postcode: 'NW16XE',
        phone: '+441234567890',
        label: '  ',
      );
      expect(stock.containsKey('label'), isFalse);
      expect(stock.containsKey('district'), isFalse);
      expect(stock.containsKey('subDistrict'), isFalse);
      expect(stock.containsKey('address2'), isFalse);

      final indonesian = buildCustomerAddressInputPayload(
        const CustomerAddressInput(
          firstName: 'Budi',
          lastName: 'Santoso',
          phone: '081234567890',
          address: 'Jl. Melati No. 5',
          notes: 'Pagar hijau',
          label: 'Rumah',
          state: 'JK',
          city: 'Jakarta Selatan',
          district: 'Kebayoran Baru',
          subDistrict: 'Senayan',
          postcode: '12190',
          defaultAddress: true,
        ),
        addressId: 7,
      );
      expect(indonesian['addressId'], 7);
      expect(indonesian['country'], 'ID');
      expect(indonesian['state'], 'JK');
      expect(indonesian['city'], 'Jakarta Selatan');
      expect(indonesian['address1'], 'Jl. Melati No. 5');
      expect(indonesian['address2'], 'Pagar hijau');
      expect(indonesian['label'], 'Rumah');
      expect(indonesian['district'], 'Kebayoran Baru');
      expect(indonesian['subDistrict'], 'Senayan');
      expect(indonesian['defaultAddress'], isTrue);
      expect(indonesian.containsKey('email'), isFalse);
      expect(indonesian.containsKey('companyName'), isFalse);
    },
  );

  test('set-default payload carries the Indonesian extension fields', () {
    final input = buildSetDefaultCustomerAddressMutationInput(
      address: const CustomerAddress(
        numericId: 3,
        firstName: 'Budi',
        lastName: 'Santoso',
        address: 'Jl. Melati No. 5',
        city: 'Jakarta Selatan',
        state: 'JK',
        country: 'ID',
        zipCode: '12190',
        phone: '081234567890',
        label: 'Kantor',
        district: 'Kebayoran Baru',
        subDistrict: 'Senayan',
      ),
    );
    expect(input['label'], 'Kantor');
    expect(input['district'], 'Kebayoran Baru');
    expect(input['subDistrict'], 'Senayan');
    expect(input['defaultAddress'], isTrue);
  });
}
