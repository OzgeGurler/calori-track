import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../models/user_model.dart';
import '../../navigation/app_routes.dart';
import '../../services/api_exception.dart';
import '../../state/auth_controller.dart';

class AdminUsersScreen extends StatefulWidget {
  final AuthController authController;
  final VoidCallback? onDataChanged;

  const AdminUsersScreen({
    super.key,
    required this.authController,
    this.onDataChanged,
  });

  @override
  State<AdminUsersScreen> createState() => AdminUsersScreenState();
}

class AdminUsersScreenState extends State<AdminUsersScreen> {
  final _searchController = TextEditingController();
  String _roleFilter = 'all';
  bool _loading = true;
  String? _error;
  List<UserModel> _users = const [];
  final Set<int> _revealedHashUserIds = {};
  final Map<int, String> _sessionAssignedPasswords = {};

  @override
  void initState() {
    super.initState();
    loadUsers();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> loadUsers() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final list = await widget.authController.api.listAdminUsers();
      if (!mounted) return;
      setState(() => _users = list);
    } on ApiException catch (e) {
      if (!mounted) return;
      if (e.isUnauthorized) {
        await widget.authController.logout();
        if (!mounted) return;
        Navigator.pushNamedAndRemoveUntil(
          context,
          AppRoutes.login,
          (_) => false,
        );
        return;
      }
      setState(() => _error = e.message);
    } finally {
      if (mounted) {
        setState(() => _loading = false);
      }
    }
  }

  Future<void> openCreateUserDialog() async {
    final nameCtrl = TextEditingController();
    final emailCtrl = TextEditingController();
    final passwordCtrl = TextEditingController();
    String selectedRole = 'user';
    bool saving = false;
    String? dialogError;

    final created = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            return AlertDialog(
              title: const Text('Yeni Kullanıcı Ekle'),
              content: SizedBox(
                width: 400,
                child: SingleChildScrollView(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      TextField(
                        controller: nameCtrl,
                        textCapitalization: TextCapitalization.words,
                        decoration: const InputDecoration(
                          labelText: 'Ad Soyad',
                          prefixIcon: Icon(Icons.person_outline),
                        ),
                      ),
                      const SizedBox(height: 10),
                      TextField(
                        controller: emailCtrl,
                        keyboardType: TextInputType.emailAddress,
                        decoration: const InputDecoration(
                          labelText: 'E-posta',
                          prefixIcon: Icon(Icons.email_outlined),
                        ),
                      ),
                      const SizedBox(height: 10),
                      TextField(
                        controller: passwordCtrl,
                        obscureText: true,
                        decoration: const InputDecoration(
                          labelText: 'Şifre (en az 6 karakter)',
                          prefixIcon: Icon(Icons.lock_outline),
                        ),
                      ),
                      const SizedBox(height: 12),
                      DropdownButtonFormField<String>(
                        initialValue: selectedRole,
                        decoration: const InputDecoration(
                          labelText: 'Rol',
                          prefixIcon: Icon(Icons.admin_panel_settings_outlined),
                        ),
                        items: const [
                          DropdownMenuItem(
                            value: 'user',
                            child: Text('Normal Kullanıcı (user)'),
                          ),
                          DropdownMenuItem(
                            value: 'admin',
                            child: Text('Yönetici (admin)'),
                          ),
                        ],
                        onChanged: (v) {
                          if (v != null) {
                            setDialogState(() => selectedRole = v);
                          }
                        },
                      ),
                      if (dialogError != null) ...[
                        const SizedBox(height: 10),
                        Text(
                          dialogError!,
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
                          final name = nameCtrl.text.trim();
                          final email = emailCtrl.text.trim();
                          final password = passwordCtrl.text;

                          if (name.length < 2) {
                            setDialogState(
                              () => dialogError =
                                  'Ad soyad en az 2 karakter olmalıdır.',
                            );
                            return;
                          }
                          if (email.isEmpty || !email.contains('@')) {
                            setDialogState(
                              () => dialogError =
                                  'Geçerli bir e-posta adresi girin.',
                            );
                            return;
                          }
                          if (password.length < 6) {
                            setDialogState(
                              () => dialogError =
                                  'Şifre en az 6 karakter olmalıdır.',
                            );
                            return;
                          }

                          setDialogState(() {
                            saving = true;
                            dialogError = null;
                          });

                          try {
                            await widget.authController.api.createAdminUser(
                              fullName: name,
                              email: email,
                              password: password,
                              role: selectedRole,
                            );
                            if (dialogContext.mounted) {
                              Navigator.pop(dialogContext, true);
                            }
                          } on ApiException catch (e) {
                            setDialogState(() {
                              dialogError = e.message;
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
                      : const Text('Oluştur'),
                ),
              ],
            );
          },
        );
      },
    );

    nameCtrl.dispose();
    emailCtrl.dispose();
    passwordCtrl.dispose();

    if (created == true && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Yeni kullanıcı veritabanına eklendi.')),
      );
      widget.onDataChanged?.call();
      await loadUsers();
    }
  }

  Future<void> _toggleRole(UserModel targetUser) async {
    final newRole = targetUser.isAdmin ? 'user' : 'admin';
    final newRoleLabel = newRole == 'admin' ? 'Yönetici (Admin)' : 'Kullanıcı';

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Kullanıcı Rolünü Değiştir'),
        content: Text(
          '"${targetUser.fullName}" (${targetUser.email}) hesabının rolünü '
          '"$newRoleLabel" olarak güncellemek istiyor musunuz?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Vazgeç'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Onayla'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;

    try {
      await widget.authController.api.updateUserRole(
        userId: targetUser.id,
        role: newRole,
      );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('${targetUser.fullName} artık $newRoleLabel.'),
        ),
      );
      widget.onDataChanged?.call();
      await loadUsers();
    } on ApiException catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(e.message)),
      );
    }
  }

  Future<void> _deleteUser(UserModel targetUser) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Kullanıcıyı Sil'),
        content: Text(
          '"${targetUser.fullName}" (${targetUser.email}) hesabını ve tüm öğün/kilo kayıtlarını '
          'veritabanından kalıcı olarak silmek istediğinize emin misiniz?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Vazgeç'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: Colors.redAccent),
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Kalıcı Olarak Sil'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;

    try {
      await widget.authController.api.deleteAdminUser(targetUser.id);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('${targetUser.fullName} silindi.')),
      );
      widget.onDataChanged?.call();
      await loadUsers();
    } on ApiException catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(e.message)),
      );
    }
  }

  Future<void> _openResetPasswordDialog(UserModel targetUser) async {
    final newPassCtrl = TextEditingController();
    final confirmPassCtrl = TextEditingController();
    bool obscure = false;
    bool saving = false;
    String? dialogError;

    final assignedPassword = await showDialog<String>(
      context: context,
      builder: (dialogContext) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            return AlertDialog(
              title: const Text('Kullanıcı Şifresini Güncelle'),
              content: SizedBox(
                width: 400,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '${targetUser.fullName} (${targetUser.email})',
                      style: TextStyle(
                        fontSize: 13,
                        color: Colors.grey.shade700,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: newPassCtrl,
                      obscureText: obscure,
                      decoration: InputDecoration(
                        labelText: 'Yeni Şifre (en az 6 karakter)',
                        prefixIcon: const Icon(Icons.vpn_key_outlined),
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
                      controller: confirmPassCtrl,
                      obscureText: obscure,
                      decoration: const InputDecoration(
                        labelText: 'Yeni Şifre (Tekrar)',
                        prefixIcon: Icon(Icons.check_circle_outline),
                      ),
                    ),
                    if (dialogError != null) ...[
                      const SizedBox(height: 10),
                      Text(
                        dialogError!,
                        style: TextStyle(
                          color: Colors.red.shade700,
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ],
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
                          final pass = newPassCtrl.text;
                          if (pass.length < 6) {
                            setDialogState(
                              () => dialogError =
                                  'Şifre en az 6 karakter olmalıdır.',
                            );
                            return;
                          }
                          if (pass != confirmPassCtrl.text) {
                            setDialogState(
                              () => dialogError = 'Şifreler eşleşmiyor.',
                            );
                            return;
                          }

                          setDialogState(() {
                            saving = true;
                            dialogError = null;
                          });

                          try {
                            await widget.authController.api
                                .resetUserPasswordByAdmin(
                              userId: targetUser.id,
                              newPassword: pass,
                            );
                            if (dialogContext.mounted) {
                              Navigator.pop(dialogContext, pass);
                            }
                          } on ApiException catch (e) {
                            setDialogState(() {
                              dialogError = e.message;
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
                      : const Text('Şifreyi Ata'),
                ),
              ],
            );
          },
        );
      },
    );

    newPassCtrl.dispose();
    confirmPassCtrl.dispose();

    if (assignedPassword != null && mounted) {
      setState(() {
        _sessionAssignedPasswords[targetUser.id] = assignedPassword;
        _revealedHashUserIds.add(targetUser.id);
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            '${targetUser.email} için yeni şifre atandı: $assignedPassword',
          ),
        ),
      );
      await loadUsers();
    }
  }

  List<UserModel> get _filteredUsers {
    final query = _searchController.text.trim().toLowerCase();
    return _users.where((user) {
      if (_roleFilter != 'all' && user.role != _roleFilter) {
        return false;
      }
      if (query.isNotEmpty) {
        return user.fullName.toLowerCase().contains(query) ||
            user.email.toLowerCase().contains(query);
      }
      return true;
    }).toList();
  }

  @override
  Widget build(BuildContext context) {
    final currentAdminId = widget.authController.currentUser?.id;
    final visibleUsers = _filteredUsers;

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              FilledButton.icon(
                onPressed: openCreateUserDialog,
                icon: const Icon(Icons.person_add_alt_1),
                label: const Text('Yeni Kullanıcı / Admin Ekle'),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: _searchController,
                decoration: InputDecoration(
                  hintText: 'Ad veya e-posta ara...',
                  prefixIcon: const Icon(Icons.search),
                  suffixIcon: _searchController.text.isNotEmpty
                      ? IconButton(
                          icon: const Icon(Icons.clear),
                          onPressed: () {
                            _searchController.clear();
                            setState(() {});
                          },
                        )
                      : null,
                ),
                onChanged: (_) => setState(() {}),
              ),
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Row(
            children: [
              ChoiceChip(
                label: Text('Tümü (${_users.length})'),
                selected: _roleFilter == 'all',
                onSelected: (_) => setState(() => _roleFilter = 'all'),
              ),
              const SizedBox(width: 8),
              ChoiceChip(
                label: const Text('Admin'),
                selected: _roleFilter == 'admin',
                onSelected: (_) => setState(() => _roleFilter = 'admin'),
              ),
              const SizedBox(width: 8),
              ChoiceChip(
                label: const Text('Kullanıcı'),
                selected: _roleFilter == 'user',
                onSelected: (_) => setState(() => _roleFilter = 'user'),
              ),
            ],
          ),
        ),
        const SizedBox(height: 6),
        Expanded(
          child: _loading
              ? const Center(child: CircularProgressIndicator())
              : _error != null
                  ? Center(
                      child: Padding(
                        padding: const EdgeInsets.all(24),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(_error!, textAlign: TextAlign.center),
                            const SizedBox(height: 12),
                            FilledButton.tonal(
                              onPressed: loadUsers,
                              child: const Text('Tekrar Dene'),
                            ),
                          ],
                        ),
                      ),
                    )
                  : visibleUsers.isEmpty
                      ? Center(
                          child: Text(
                            'Kullanıcı bulunamadı.',
                            style: TextStyle(color: Colors.grey.shade600),
                          ),
                        )
                      : RefreshIndicator(
                          onRefresh: loadUsers,
                          child: ListView.builder(
                            padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
                            itemCount: visibleUsers.length,
                            itemBuilder: (context, index) {
                              final user = visibleUsers[index];
                              final isSelf = user.id == currentAdminId;

                              return Card(
                                margin: const EdgeInsets.only(bottom: 10),
                                child: Padding(
                                  padding: const EdgeInsets.all(14),
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Row(
                                        children: [
                                          CircleAvatar(
                                            backgroundColor: user.isAdmin
                                                ? Colors.deepOrange.shade100
                                                : Colors.green.shade100,
                                            child: Icon(
                                              user.isAdmin
                                                  ? Icons.admin_panel_settings
                                                  : Icons.person_outline,
                                              color: user.isAdmin
                                                  ? Colors.deepOrange.shade800
                                                  : Colors.green.shade800,
                                            ),
                                          ),
                                          const SizedBox(width: 12),
                                          Expanded(
                                            child: Column(
                                              crossAxisAlignment:
                                                  CrossAxisAlignment.start,
                                              children: [
                                                Text(
                                                  '${user.fullName}${isSelf ? ' (Siz)' : ''}',
                                                  style: const TextStyle(
                                                    fontWeight: FontWeight.bold,
                                                    fontSize: 15,
                                                  ),
                                                ),
                                                Text(
                                                  user.email,
                                                  style: TextStyle(
                                                    fontSize: 12,
                                                    color: Colors.grey.shade600,
                                                  ),
                                                ),
                                              ],
                                            ),
                                          ),
                                          Container(
                                            padding: const EdgeInsets.symmetric(
                                              horizontal: 10,
                                              vertical: 4,
                                            ),
                                            decoration: BoxDecoration(
                                              color: user.isAdmin
                                                  ? Colors.deepOrange.shade100
                                                  : Colors.blue.shade50,
                                              borderRadius:
                                                  BorderRadius.circular(14),
                                            ),
                                            child: Text(
                                              user.isAdmin
                                                  ? 'Admin'
                                                  : 'Kullanıcı',
                                              style: TextStyle(
                                                fontSize: 11,
                                                fontWeight: FontWeight.w600,
                                                color: user.isAdmin
                                                    ? Colors.deepOrange.shade900
                                                    : Colors.blue.shade900,
                                              ),
                                            ),
                                          ),
                                        ],
                                      ),
                                      const SizedBox(height: 10),
                                      Container(
                                        padding: const EdgeInsets.all(10),
                                        decoration: BoxDecoration(
                                          color: Colors.grey.shade50,
                                          borderRadius:
                                              BorderRadius.circular(10),
                                          border: Border.all(
                                            color: Colors.grey.shade200,
                                          ),
                                        ),
                                        child: Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                            Row(
                                              children: [
                                                const Icon(
                                                  Icons.email_outlined,
                                                  size: 15,
                                                  color: Colors.blueGrey,
                                                ),
                                                const SizedBox(width: 6),
                                                Expanded(
                                                  child: Text(
                                                    'E-posta: ${user.email}',
                                                    style: const TextStyle(
                                                      fontSize: 12,
                                                      fontWeight:
                                                          FontWeight.w500,
                                                    ),
                                                  ),
                                                ),
                                                InkWell(
                                                  onTap: () {
                                                    Clipboard.setData(
                                                      ClipboardData(
                                                        text: user.email,
                                                      ),
                                                    );
                                                    ScaffoldMessenger.of(
                                                      context,
                                                    ).showSnackBar(
                                                      const SnackBar(
                                                        content: Text(
                                                          'E-posta kopyalandı.',
                                                        ),
                                                      ),
                                                    );
                                                  },
                                                  child: const Padding(
                                                    padding: EdgeInsets.all(4),
                                                    child: Icon(
                                                      Icons.copy,
                                                      size: 15,
                                                      color: Colors.grey,
                                                    ),
                                                  ),
                                                ),
                                              ],
                                            ),
                                            const SizedBox(height: 6),
                                            Row(
                                              crossAxisAlignment:
                                                  CrossAxisAlignment.start,
                                              children: [
                                                const Icon(
                                                  Icons.key_outlined,
                                                  size: 15,
                                                  color: Colors.blueGrey,
                                                ),
                                                const SizedBox(width: 6),
                                                Expanded(
                                                  child: Text(
                                                    _revealedHashUserIds
                                                            .contains(user.id)
                                                        ? (_sessionAssignedPasswords
                                                                .containsKey(
                                                                    user.id)
                                                            ? 'Atanan Şifre: ${_sessionAssignedPasswords[user.id]}\nHash (bcrypt): ${user.passwordHash ?? '-'}'
                                                            : 'Hash (bcrypt): ${user.passwordHash ?? 'Gizli'}')
                                                        : 'Şifre: •••••••••••• (bcrypt korumalı)',
                                                    style: TextStyle(
                                                      fontSize: 11,
                                                      color:
                                                          Colors.grey.shade700,
                                                      fontFamily: 'monospace',
                                                    ),
                                                  ),
                                                ),
                                                InkWell(
                                                  onTap: () {
                                                    setState(() {
                                                      if (_revealedHashUserIds
                                                          .contains(user.id)) {
                                                        _revealedHashUserIds
                                                            .remove(user.id);
                                                      } else {
                                                        _revealedHashUserIds
                                                            .add(user.id);
                                                      }
                                                    });
                                                  },
                                                  child: Padding(
                                                    padding:
                                                        const EdgeInsets.all(4),
                                                    child: Icon(
                                                      _revealedHashUserIds
                                                              .contains(user.id)
                                                          ? Icons
                                                              .visibility_off_outlined
                                                          : Icons
                                                              .visibility_outlined,
                                                      size: 16,
                                                      color: Colors.blueGrey,
                                                    ),
                                                  ),
                                                ),
                                              ],
                                            ),
                                          ],
                                        ),
                                      ),
                                      const SizedBox(height: 8),
                                      Text(
                                        'ID #${user.id} • Hedef: ${user.targetCalories.round()} kcal '
                                        '• P:${user.targetProtein.round()}g K:${user.targetCarbs.round()}g Y:${user.targetFat.round()}g'
                                        '${user.bmi != null ? ' • VKİ: ${user.bmi!.toStringAsFixed(1)}' : ''}',
                                        style: TextStyle(
                                          fontSize: 12,
                                          color: Colors.grey.shade600,
                                        ),
                                      ),
                                      const SizedBox(height: 8),
                                      Wrap(
                                        spacing: 8,
                                        runSpacing: 6,
                                        alignment: WrapAlignment.end,
                                        children: [
                                          OutlinedButton.icon(
                                            onPressed: () =>
                                                _openResetPasswordDialog(user),
                                            style: OutlinedButton.styleFrom(
                                              visualDensity:
                                                  VisualDensity.compact,
                                            ),
                                            icon: const Icon(
                                              Icons.lock_reset,
                                              size: 16,
                                            ),
                                            label: const Text('Şifre Ata'),
                                          ),
                                          OutlinedButton.icon(
                                            onPressed: isSelf
                                                ? null
                                                : () => _toggleRole(user),
                                            style: OutlinedButton.styleFrom(
                                              visualDensity:
                                                  VisualDensity.compact,
                                            ),
                                            icon: const Icon(
                                              Icons.swap_horiz,
                                              size: 16,
                                            ),
                                            label: Text(
                                              isSelf
                                                  ? 'Mevcut Hesap'
                                                  : (user.isAdmin
                                                      ? 'Kullanıcı Yap'
                                                      : 'Admin Yap'),
                                            ),
                                          ),
                                          if (!isSelf)
                                            OutlinedButton.icon(
                                              onPressed: () =>
                                                  _deleteUser(user),
                                              style: OutlinedButton.styleFrom(
                                                foregroundColor:
                                                    Colors.redAccent,
                                                side: const BorderSide(
                                                  color: Colors.redAccent,
                                                ),
                                                visualDensity:
                                                    VisualDensity.compact,
                                              ),
                                              icon: const Icon(
                                                Icons.delete_outline,
                                                size: 16,
                                              ),
                                              label: const Text('Sil'),
                                            ),
                                        ],
                                      ),
                                    ],
                                  ),
                                ),
                              );
                            },
                          ),
                        ),
        ),
      ],
    );
  }
}
