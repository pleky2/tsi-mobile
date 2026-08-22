import 'package:bagisto_flutter/features/account/data/models/account_models.dart';
import 'package:bagisto_flutter/features/account/presentation/utils/indonesian_phone.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('Indonesian mobile numbers', () {
    test('normalises +62 / 62 / spaced input to the local 08 form', () {
      expect(normalizeIndonesianMobile('+62 811-1234-5678'), '081112345678');
      expect(normalizeIndonesianMobile('62 812 3456 789'), '08123456789');
      expect(normalizeIndonesianMobile('0812.3456.7890'), '081234567890');
      expect(normalizeIndonesianMobile('  0811 1234 5678 '), '081112345678');
    });

    test('accepts 10–13 digit 08 numbers and rejects everything else', () {
      expect(isValidIndonesianMobile('0811123456'), isTrue); // 10 digits
      expect(isValidIndonesianMobile('0811123456789'), isTrue); // 13 digits
      expect(isValidIndonesianMobile('+62 811 1234 5678'), isTrue);
      expect(isValidIndonesianMobile('081112345'), isFalse); // 9 digits
      expect(isValidIndonesianMobile('08111234567890'), isFalse); // 14 digits
      expect(isValidIndonesianMobile('0211234567'), isFalse); // landline
      expect(isValidIndonesianMobile('12345'), isFalse);
      expect(isValidIndonesianMobile(''), isFalse);
    });
  });

  group('Recipient name split/join', () {
    test('last word becomes the last name', () {
      expect(
        splitRecipientName('Budi Santoso Putra'),
        (firstName: 'Budi Santoso', lastName: 'Putra'),
      );
      expect(
        splitRecipientName('  Siti   Aminah '),
        (firstName: 'Siti', lastName: 'Aminah'),
      );
    });

    test('one-word names get the "-" placeholder, hidden again on join', () {
      final split = splitRecipientName('Sukarno');
      expect(split, (firstName: 'Sukarno', lastName: '-'));
      expect(joinRecipientName(split.firstName, split.lastName), 'Sukarno');
      expect(joinRecipientName('Budi', 'Santoso'), 'Budi Santoso');
      expect(joinRecipientName('Budi', ''), 'Budi');
    });

    test('CustomerAddress.recipientName hides the placeholder', () {
      const address = CustomerAddress(
        firstName: 'Sukarno',
        lastName: '-',
        address: 'Jl. A',
        city: 'Jakarta Selatan',
        state: 'JK',
        country: 'ID',
        zipCode: '12190',
      );
      expect(address.recipientName, 'Sukarno');
    });
  });

  group('CustomerAddress Indonesian fields', () {
    test('parses the extension fields and formats kelurahan/kecamatan', () {
      final address = CustomerAddress.fromJson({
        'id': '/api/shop/customer-addresses/7',
        '_id': 7,
        'firstName': 'Budi',
        'lastName': 'Santoso',
        'address': 'Jl. Melati No. 5',
        'city': 'Jakarta Selatan',
        'state': 'JK',
        'country': 'ID',
        'postcode': '12190',
        'phone': '081234567890',
        'defaultAddress': true,
        'label': 'Rumah',
        'district': 'Kebayoran Baru',
        'subDistrict': ' Senayan ',
      });

      expect(address.label, 'Rumah');
      expect(address.district, 'Kebayoran Baru');
      expect(address.subDistrict, 'Senayan');
      // Country "ID" is not repeated on every card
      expect(
        address.formattedAddress,
        'Jl. Melati No. 5, Senayan, Kebayoran Baru, Jakarta Selatan, JK, 12190',
      );
    });

    test('blank extension values parse as null and copyWith carries them', () {
      final address = CustomerAddress.fromJson({
        'firstName': 'A',
        'lastName': 'B',
        'address': 'x',
        'city': 'y',
        'state': 'z',
        'country': 'US',
        'postcode': '1',
        'label': '',
        'district': null,
      });
      expect(address.label, isNull);
      expect(address.district, isNull);
      expect(address.subDistrict, isNull);
      expect(address.copyWith(label: 'Kantor').label, 'Kantor');
      // Non-Indonesian addresses still show their country
      expect(address.formattedAddress, 'x, y, z, US, 1');
    });
  });

  group('IndonesiaRegion', () {
    test('parses id/name/code/postcode and exposes stateValue', () {
      final province = IndonesiaRegion.fromJson({
        'id': 31,
        'name': 'DKI Jakarta',
        'code': 'JK',
        'postcode': null,
      });
      expect(province.stateValue, 'JK');

      final unseeded = IndonesiaRegion.fromJson({
        'id': '94',
        'name': 'Papua',
        'code': '',
      });
      expect(unseeded.id, 94);
      expect(unseeded.code, isNull);
      expect(unseeded.stateValue, 'Papua');

      final village = IndonesiaRegion.fromJson({
        'id': 3171011001,
        'name': 'Senayan',
        'postcode': '12190',
      });
      expect(village.postcode, '12190');
    });

    test('levels map to the backend enum values', () {
      expect(IndonesiaRegionLevel.province.graphqlValue, 'PROVINCE');
      expect(IndonesiaRegionLevel.city.graphqlValue, 'CITY');
      expect(IndonesiaRegionLevel.district.graphqlValue, 'DISTRICT');
      expect(IndonesiaRegionLevel.subDistrict.graphqlValue, 'SUB_DISTRICT');
    });
  });
}
