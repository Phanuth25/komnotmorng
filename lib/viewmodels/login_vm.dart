import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';

import 'package:get/get.dart';
import 'package:komnotmorng2/constants/api_constant.dart';
import 'package:komnotmorng2/data/local_storage.dart';

class LoginViewModel extends GetxController {
  final Dio dio = Dio();
  final isLoading = false.obs;
  final errorMessage = ''.obs;
  final successMessage = ''.obs;
  final userName = ''.obs;
  // ignore: non_constant_identifier_names
  final RxInt user_id = 0.obs;
  final statusCode = ''.obs;
  Future<void> login(String email, String password) async {
    try {
      // Store the password in the controller
      isLoading.value = true;
      errorMessage.value = '';
      successMessage.value = '';
      statusCode.value = '';
      userName.value = '';
      final response = await dio.post(
        "${ApiConstants.baseUrl}/login",
        data: {'email': email, 'password': password},
      );
      if (response.statusCode == 200) {
        statusCode.value = response.statusCode.toString();
        debugPrint('User logged in successfully: ${response.data}');
        successMessage.value = response.data['message'] ?? 'Login successful';
        final data = response.data['data']; // the array
        userName.value = data[0] ?? '';
        user_id.value = data[1] is int
            ? data[1] as int
            : int.tryParse(data[1].toString()) ?? 0;

        debugPrint('User name: ${userName.value}');
        debugPrint('User id: ${user_id.value}');
        await LocalStorage.saveEmail(email);
        await LocalStorage.saveId(user_id.value);
        await LocalStorage.saveName(userName.value); // new
      }
    } on DioException catch (e) {
      statusCode.value = e.response?.statusCode.toString() ?? 'Unknown';
      errorMessage.value = e.response?.data['message'] ?? 'An error occurred';
      debugPrint('URL: ${e.requestOptions.uri}');
      debugPrint('Method: ${e.requestOptions.method}');
      debugPrint('Status: ${e.response?.statusCode}');
      debugPrint('Body: ${e.response?.data}');
    } catch (e) {
      errorMessage.value = e.toString();
    } finally {
      isLoading.value = false;
    }
  }

  Future<void> logout() async {
    try {
      await LocalStorage.removeEverything();
      debugPrint('User logged out successfully');
      Get.offAllNamed(
        '/LoginScreen',
      ); // clears the old screens, so Back can't return
    } catch (e) {
      debugPrint('Error during logout: $e');
    }
  }
}
