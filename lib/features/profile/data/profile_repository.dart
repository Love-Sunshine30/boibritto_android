import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/errors/failure.dart';
import '../../../core/network/api_endpoints.dart';
import '../../../core/providers/database_provider.dart';
import '../../../core/providers/dio_provider.dart';
import 'profile_local_data_source.dart';
import 'models/own_profile.dart';
import 'models/public_profile.dart';
import 'models/user.dart';

class ProfileRepository {
  ProfileRepository(this._dio, this._local);
  final Dio _dio;
  final ProfileLocalDataSource _local;

  Future<OwnProfile?> getCachedProfile() => _local.getCached();

  Future<OwnProfile> refreshProfile() async {
    try {
      final response = await _dio.get<Map<String, dynamic>>(ApiEndpoints.me);
      final profile = OwnProfile.fromJson(response.data!['data'] as Map<String, dynamic>);
      await _local.upsert(profile.user);
      return profile;
    } catch (e) {
      throw Failure.from(e);
    }
  }

  /// NOTE: `PATCH /me`'s body schema (`UpdateProfileRequest`) still isn't
  /// defined in openapi.yml — assuming `{ name, whatsapp_number }`, both
  /// optional. Confirm with backend, same open item as before, now
  /// widened to include `name`.
  Future<User> updateProfile({String? name, String? whatsappNumber}) async {
    try {
      final response = await _dio.patch<Map<String, dynamic>>(
        ApiEndpoints.me,
        data: {
          if (name != null) 'name': name,
          if (whatsappNumber != null) 'whatsapp_number': whatsappNumber,
        },
      );
      final user = User.fromJson(response.data!['data'] as Map<String, dynamic>);
      await _local.upsert(user);
      return user;
    } catch (e) {
      throw Failure.from(e);
    }
  }

  Future<PublicProfile> getPublicProfile(int userId) async {
    try {
      final response =
          await _dio.get<Map<String, dynamic>>(ApiEndpoints.user(userId));
      return PublicProfile.fromJson(response.data!['data'] as Map<String, dynamic>);
    } catch (e) {
      throw Failure.from(e);
    }
  }
}

final profileLocalDataSourceProvider = Provider<ProfileLocalDataSource>((ref) {
  return ProfileLocalDataSource(ref.watch(databaseProvider));
});

final profileRepositoryProvider = Provider<ProfileRepository>((ref) {
  return ProfileRepository(ref.watch(dioProvider), ref.watch(profileLocalDataSourceProvider));
});