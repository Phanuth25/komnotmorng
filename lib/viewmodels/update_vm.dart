import 'package:dio/dio.dart';
import 'package:get/get.dart';
import 'package:komnotmorng2/constants/api_constant.dart';
import 'package:komnotmorng2/data/local_storage.dart';

class UpdateEmailViewModel extends GetxController {
  final isLoading = false.obs;

  /// True if [email] is the one saved when the user logged in.
  Future<bool> isOldEmail(String email) async {
    final saved = await LocalStorage.getEmail();
    return saved.trim().toLowerCase() == email.trim().toLowerCase();
  }

  /// Returns null on success, or an error message to show.
  Future<String?> updateEmail(
    String oldEmail,
    String email,
    String password,
  ) async {
    isLoading.value = true;
    try {
      final response = await Dio().post(
        '${ApiConstants.baseUrl}/update-email',
        data: {
          'user_id': await LocalStorage.getId(),
          'old_email': oldEmail,
          'email': email,
          'password': password,
        },
      );
      await LocalStorage.saveEmail(response.data['email']);
      return null;
    } on DioException catch (e) {
      final data = e.response?.data;
      return (data is Map ? data['message'] : null) ?? 'Could not update email';
    } finally {
      isLoading.value = false;
    }
  }
}