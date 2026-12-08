import 'package:flutter_test/flutter_test.dart';
import 'package:street_bridge/features/auth/data/dtos/guest_profile_dto.dart';
import 'package:street_bridge/features/auth/domain/entities/guest_profile.dart';

void main() {
  group('GuestProfileDto', () {
    test('should round-trip snake_case JSON and GuestProfile entity', () {
      final json = <String, dynamic>{
        'user_id': 'firebase-uid-4821',
        'guest_code': '4821',
        'display_name': 'Guest_4821',
        'created_at': '2026-12-08T18:00:00.000Z',
      };

      final dto = GuestProfileDto.fromJson(json);
      final entity = dto.toEntity();

      expect(
        entity,
        GuestProfile(
          userId: 'firebase-uid-4821',
          guestCode: '4821',
          displayName: 'Guest_4821',
          createdAt: DateTime.utc(2026, 12, 8, 18),
        ),
      );

      final roundTripped = GuestProfileDto.fromEntity(entity).toJson();
      expect(roundTripped, json);
    });
  });
}
