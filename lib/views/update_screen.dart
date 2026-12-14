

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
  final oldEmail = TextEditingController();
  final email = TextEditingController();
  final password = TextEditingController();
  final vm = Get.put(UpdateEmailViewModel());

  bool verified = false; // true after the old email matches
  bool checkingOldEmail = false;
  String? oldEmailError;

  @override
  void dispose() {
    oldEmail.dispose();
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

  // Step 1: the old email must match before the new fields appear
  Future<void> checkOldEmail() async {
    if (checkingOldEmail) return;
    setState(() {
      checkingOldEmail = true;
      oldEmailError = null;
    });

    final match = await vm.isOldEmail(oldEmail.text.trim());
    if (!mounted) return;

    setState(() {
      checkingOldEmail = false;
      verified = match;
      oldEmailError = match
          ? null
          : "Hmm, that doesn't match your account email. Please try again.";
    });
  }

  Future<void> save() async {
    if (vm.isLoading.value || !formKey.currentState!.validate()) return;

    final error = await vm.updateEmail(
      oldEmail.text.trim(),
      email.text.trim(),
      password.text,
    );
    if (!mounted) return;

    if (error == null) Navigator.pop(context);
    Get.snackbar(
      error == null ? 'Email updated' : 'Error',
      error ?? 'Reminders will now go to your new email.',
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Update email'),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 16),
            child: _StepBadge(step: verified ? 2 : 1, totalSteps: 2),
          ),
        ],
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(1),
          child: Divider(
            height: 1,
            thickness: 1,
            color: colors.outlineVariant.withValues(alpha: 0.6),
          ),
        ),
      ),
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) {
            final isCompact = constraints.maxWidth < 600;
            final cardPadding = isCompact ? 24.0 : 32.0;

            return Center(
              child: SingleChildScrollView(
                keyboardDismissBehavior:
                    ScrollViewKeyboardDismissBehavior.onDrag,
                padding: EdgeInsets.symmetric(
                  horizontal: isCompact ? 16 : 24,
                  vertical: isCompact ? 24 : 40,
                ),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 448),
                  child: Container(
                    padding: EdgeInsets.all(cardPadding),
                    decoration: BoxDecoration(
                      color: colors.surfaceContainer,
                      borderRadius: BorderRadius.circular(24),
                      border: Border.all(color: colors.outlineVariant),
                    ),
                    child: AutofillGroup(
                      child: Form(
                        key: formKey,
                        child: AnimatedSize(
                          duration: const Duration(milliseconds: 220),
                          curve: Curves.easeOutCubic,
                          alignment: Alignment.topCenter,
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              // Icon badge
                              Align(
                                alignment: Alignment.centerLeft,
                                child: Container(
                                  width: 48,
                                  height: 48,
                                  decoration: BoxDecoration(
                                    color: colors.secondaryContainer
                                        .withValues(alpha: 0.6),
                                    borderRadius: BorderRadius.circular(16),
                                  ),
                                  child: Icon(
                                    verified
                                        ? Icons.mark_email_read_outlined
                                        : Icons.mark_email_unread_outlined,
                                    color: colors.primary,
                                    size: 24,
                                  ),
                                ),
                              ),
                              const SizedBox(height: 20),

                              // Headline & supportive subtitle
                              Text(
                                verified
                                    ? 'Choose your new Gmail'
                                    : "Let's verify your current email",
                                style: theme.textTheme.headlineSmall?.copyWith(
                                  fontWeight: FontWeight.w600,
                                  color: colors.onSurface,
                                ),
                              ),
                              const SizedBox(height: 8),
                              Text(
                                verified
                                    ? 'Your current email is verified. Enter your new Gmail address and current password to finish updating.'
                                    : "Before switching to a new address, confirm the email currently linked to your account so we know it's really you.",
                                style: theme.textTheme.bodyMedium?.copyWith(
                                  color: colors.onSurfaceVariant,
                                  height: 1.45,
                                ),
                              ),
                              const SizedBox(height: 24),

                              // Step 1: Current email
                              TextFormField(
                                controller: oldEmail,
                                readOnly: verified,
                                keyboardType: TextInputType.emailAddress,
                                autofillHints: const [AutofillHints.email],
                                textInputAction: verified
                                    ? TextInputAction.next
                                    : TextInputAction.done,
                                onFieldSubmitted:
                                    verified ? null : (_) => checkOldEmail(),
                                decoration: authDecoration(
                                  context,
                                  'Current email address',
                                  suffix: verified
                                      ? Icon(
                                          Icons.check_circle,
                                          color: colors.primary,
                                        )
                                      : null,
                                ).copyWith(
                                  hintText: 'you@gmail.com',
                                  prefixIcon: const Icon(Icons.mail_outline),
                                  errorText: oldEmailError,
                                  errorMaxLines: 3,
                                ),
                              ),
                              const SizedBox(height: 20),

                              if (!verified)
                                FilledButton(
                                  onPressed:
                                      checkingOldEmail ? null : checkOldEmail,
                                  style: FilledButton.styleFrom(
                                    minimumSize: const Size.fromHeight(48),
                                    shape: const StadiumBorder(),
                                  ),
                                  child: Text(
                                    checkingOldEmail
                                        ? 'Checking...'
                                        : 'Confirm',
                                  ),
                                )
                              else ...[
                                TextFormField(
                                  controller: email,
                                  keyboardType: TextInputType.emailAddress,
                                  autofillHints: const [AutofillHints.email],
                                  textInputAction: TextInputAction.next,
                                  validator: validateEmail,
                                  decoration: authDecoration(
                                    context,
                                    'New Gmail',
                                  ).copyWith(
                                    hintText: 'new.name@gmail.com',
                                    prefixIcon:
                                        const Icon(Icons.alternate_email),
                                  ),
                                ),
                                const SizedBox(height: 16),
                                PasswordField(
                                  controller: password,
                                  label: 'Current password',
                                  validator: (v) =>
                                      (v == null || v.isEmpty)
                                          ? 'Required'
                                          : null,
                                  onSubmitted: (_) => save(),
                                ),
                                const SizedBox(height: 24),
                                Obx(
                                  () => FilledButton(
                                    onPressed: vm.isLoading.value ? null : save,
                                    style: FilledButton.styleFrom(
                                      minimumSize: const Size.fromHeight(48),
                                      shape: const StadiumBorder(),
                                    ),
                                    child: Text(
                                      vm.isLoading.value ? 'Saving...' : 'Save',
                                    ),
                                  ),
                                ),
                              ],
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}

class _StepBadge extends StatelessWidget {
  const _StepBadge({required this.step, required this.totalSteps});

  final int step;
  final int totalSteps;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: colors.surfaceContainer,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(
          color: colors.outlineVariant.withValues(alpha: 0.6),
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 8,
            height: 8,
            decoration: BoxDecoration(
              color: colors.primary,
              shape: BoxShape.circle,
            ),
          ),
          const SizedBox(width: 6),
          Text(
            'Step $step of $totalSteps',
            style: theme.textTheme.labelMedium?.copyWith(
              color: colors.onSurfaceVariant,
            ),
          ),
        ],
      ),
    );
  }
}

