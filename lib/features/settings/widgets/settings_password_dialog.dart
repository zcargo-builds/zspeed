import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:z_speed/features/auth/cubit/auth_cubit.dart';

class SettingsPasswordDialog {
  SettingsPasswordDialog._();

  static void show({
    required BuildContext context,
    required void Function(String message, {Color color}) showSnackBar,
  }) {
    showDialog(
      context: context,
      builder: (_) => _ChangePasswordDialog(
        authCubit: context.read<AuthCubit>(),
        showSnackBar: showSnackBar,
      ),
    );
  }
}

class _ChangePasswordDialog extends StatefulWidget {
  final AuthCubit authCubit;
  final void Function(String message, {Color color}) showSnackBar;

  const _ChangePasswordDialog({
    required this.authCubit,
    required this.showSnackBar,
  });

  @override
  State<_ChangePasswordDialog> createState() => _ChangePasswordDialogState();
}

class _ChangePasswordDialogState extends State<_ChangePasswordDialog> {
  final _formKey = GlobalKey<FormState>();
  final _currentCtrl = TextEditingController();
  final _newCtrl = TextEditingController();
  final _confirmCtrl = TextEditingController();
  bool _isSaving = false;

  @override
  void dispose() {
    _currentCtrl.dispose();
    _newCtrl.dispose();
    _confirmCtrl.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _isSaving = true);

    final error = await widget.authCubit.changePassword(
      currentPassword: _currentCtrl.text,
      newPassword: _newCtrl.text,
    );

    if (!mounted) return;
    setState(() => _isSaving = false);

    if (error == null) {
      widget.showSnackBar('Password changed successfully!');
      Navigator.pop(context);
    } else {
      widget.showSnackBar(error, color: Colors.red);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return AlertDialog(
      backgroundColor: theme.cardColor,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: isDark
            ? const BorderSide(color: Color(0xFF2A2F40))
            : BorderSide.none,
      ),
      title: Text(
        'Change Password',
        style: TextStyle(
          color: theme.colorScheme.onSurface,
          fontWeight: FontWeight.bold,
        ),
      ),
      content: SingleChildScrollView(
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              _buildField(
                context: context,
                controller: _currentCtrl,
                label: 'Current Password',
                icon: Icons.lock,
                validator: (v) => (v == null || v.isEmpty)
                    ? 'Please enter current password'
                    : null,
              ),
              const SizedBox(height: 12),
              _buildField(
                context: context,
                controller: _newCtrl,
                label: 'New Password',
                icon: Icons.lock_outline,
                validator: (v) => (v == null || v.length < 8)
                    ? 'Password must be at least 8 characters'
                    : null,
              ),
              const SizedBox(height: 12),
              _buildField(
                context: context,
                controller: _confirmCtrl,
                label: 'Confirm New Password',
                icon: Icons.lock_reset,
                validator: (v) =>
                    v != _newCtrl.text ? 'Passwords do not match' : null,
              ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: _isSaving ? null : () => Navigator.pop(context),
          child: Text(
            'Cancel',
            style: TextStyle(
              color: isDark ? Colors.grey.shade400 : Colors.black54,
            ),
          ),
        ),
        ElevatedButton(
          onPressed: _isSaving ? null : _submit,
          style: ElevatedButton.styleFrom(
            backgroundColor: const Color(0xFFF35535),
            foregroundColor: Colors.white,
          ),
          child: _isSaving
              ? const SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(
                    color: Colors.white,
                    strokeWidth: 2,
                  ),
                )
              : const Text(
                  'Update Password',
                  style: TextStyle(color: Colors.white),
                ),
        ),
      ],
    );
  }

  Widget _buildField({
    required BuildContext context,
    required TextEditingController controller,
    required String label,
    required IconData icon,
    String? Function(String?)? validator,
  }) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    return TextFormField(
      controller: controller,
      style: TextStyle(color: theme.colorScheme.onSurface),
      obscureText: true,
      decoration: InputDecoration(
        labelText: label,
        labelStyle: TextStyle(
          color: isDark ? Colors.grey.shade400 : Colors.black54,
        ),
        prefixIcon: Icon(icon, color: const Color(0xFFF35535)),
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
        enabledBorder: OutlineInputBorder(
          borderSide: BorderSide(
            color: isDark ? const Color(0xFF2A2F40) : Colors.grey.shade400,
          ),
          borderRadius: BorderRadius.circular(8),
        ),
        focusedBorder: OutlineInputBorder(
          borderSide: const BorderSide(color: Color(0xFFF35535)),
          borderRadius: BorderRadius.circular(8),
        ),
      ),
      validator: validator,
    );
  }
}
