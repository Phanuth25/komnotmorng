import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:komnotmorng2/viewmodels/update_vm.dart';
import 'package:komnotmorng2/views/widgets/auth_layout.dart';

class UpdateEmailScreen extends StatefulWidget {
  const UpdateEmailScreen({super.key});

  @override
  State<UpdateEmailScreen> createState() => _UpdateEmailScreenState();
}

class _UpdateEmailScreenState extends State<UpdateEmailScreen> {
  final formKey = GlobalKey<FormState>();
  final email = TextEditingController();
  final password = TextEditingController();
  final vm = Get.put(UpdateEmailViewModel());

  @override
  void dispose() {
    email.dispose();
    password.dispose();
    super.dispose();
  }

  String? validateEmail(String? value) {
    final v = value?.trim().toLowerCase() ?? '';
    return v.endsWith('@gmail.com') && v.length > 10
        ? null
        : 'Enter a Gmail address';
  }

  Future<void> save() async {
    if (vm.isLoading.value || !formKey.currentState!.validate()) return;

    final error = await vm.updateEmail(email.text.trim(), password.text);
    if (!mounted) return;

    if (error == null) Navigator.pop(context);
    Get.snackbar(
      error == null ? 'Email updated' : 'Error',
      error ?? 'Reminders will now go to your new email.',
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Update email')),
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(20),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 420),
              child: Form(
                key: formKey,
                child: Column(
                  children: [
                    TextFormField(
                      controller: email,
                      keyboardType: TextInputType.emailAddress,
                      textInputAction: TextInputAction.next,
                      validator: validateEmail,
                      decoration: authDecoration(context, 'New Gmail'),
                    ),
                    const SizedBox(height: 16),
                    PasswordField(
                      controller: password,
                      label: 'Current password',
                      validator: (v) =>
                          (v == null || v.isEmpty) ? 'Required' : null,
                      onSubmitted: (_) => save(),
                    ),
                    const SizedBox(height: 24),
                    Obx(
                      () => FilledButton(
                        onPressed: vm.isLoading.value ? null : save,
                        child: Text(vm.isLoading.value ? 'Saving...' : 'Save'),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
