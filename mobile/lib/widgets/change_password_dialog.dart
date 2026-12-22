import 'package:flutter/material.dart';

import '../services/api_exception.dart';
import '../state/auth_controller.dart';

Future<void> showChangePasswordDialog(
  BuildContext context, {
  required AuthController authController,
}) async {
  final currentCtrl = TextEditingController();
  final newCtrl = TextEditingController();
  final confirmCtrl = TextEditingController();
  bool obscure = true;
  bool saving = false;
  String? errorMessage;

  final updated = await showDialog<bool>(
    context: context,
    builder: (dialogContext) {
      return StatefulBuilder(
        builder: (context, setDialogState) {
          return AlertDialog(
            title: const Row(
              children: [
                Icon(Icons.lock_reset_outlined),
                SizedBox(width: 8),
                Text('Şifre Değiştir'),
              ],
            ),
            content: SizedBox(
              width: 380,
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    TextField(
                      controller: currentCtrl,
                      obscureText: obscure,
                      decoration: InputDecoration(
                        labelText: 'Mevcut Şifre',
                        prefixIcon: const Icon(Icons.lock_outline),
                        suffixIcon: IconButton(
                          icon: Icon(
                            obscure
                                ? Icons.visibility_outlined
                                : Icons.visibility_off_outlined,
                          ),
                          onPressed: () =>
                              setDialogState(() => obscure = !obscure),
                        ),
                      ),
                    ),
                    const SizedBox(height: 10),
                    TextField(
                      controller: newCtrl,
                      obscureText: obscure,
                      decoration: const InputDecoration(
                        labelText: 'Yeni Şifre (en az 6 karakter)',
                        prefixIcon: Icon(Icons.vpn_key_outlined),
                      ),
                    ),
                    const SizedBox(height: 10),
                    TextField(
                      controller: confirmCtrl,
                      obscureText: obscure,
                      decoration: const InputDecoration(
                        labelText: 'Yeni Şifre (Tekrar)',
                        prefixIcon: Icon(Icons.check_circle_outline),
                      ),
                    ),
                    if (errorMessage != null) ...[
                      const SizedBox(height: 10),
                      Text(
                        errorMessage!,
                        style: TextStyle(
                          color: Colors.red.shade700,
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
            actions: [
              TextButton(
                onPressed: saving ? null : () => Navigator.pop(dialogContext),
                child: const Text('İptal'),
              ),
              FilledButton(
                onPressed: saving
                    ? null
                    : () async {
                        final current = currentCtrl.text;
                        final next = newCtrl.text;
                        final confirm = confirmCtrl.text;

                        if (current.isEmpty) {
                          setDialogState(
                            () => errorMessage = 'Mevcut şifrenizi girin.',
                          );
                          return;
                        }
                        if (next.length < 6) {
                          setDialogState(
                            () => errorMessage =
                                'Yeni şifre en az 6 karakter olmalıdır.',
                          );
                          return;
                        }
                        if (next != confirm) {
                          setDialogState(
                            () => errorMessage = 'Yeni şifreler eşleşmiyor.',
                          );
                          return;
                        }

                        setDialogState(() {
                          saving = true;
                          errorMessage = null;
                        });

                        try {
                          await authController.api.changeMyPassword(
                            currentPassword: current,
                            newPassword: next,
                          );
                          if (dialogContext.mounted) {
                            Navigator.pop(dialogContext, true);
                          }
                        } on ApiException catch (e) {
                          setDialogState(() {
                            errorMessage = e.message;
                            saving = false;
                          });
                        }
                      },
                child: saving
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.white,
                        ),
                      )
                    : const Text('Güncelle'),
              ),
            ],
          );
        },
      );
    },
  );

  currentCtrl.dispose();
  newCtrl.dispose();
  confirmCtrl.dispose();

  if (updated == true && context.mounted) {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Şifreniz başarıyla güncellendi!'),
      ),
    );
  }
}
