import 'package:flutter/material.dart';

import '../services/api_service.dart';
import 'widgets/ui_components.dart';

class ForgotPasswordScreen extends StatefulWidget {
  const ForgotPasswordScreen({super.key});

  @override
  State<ForgotPasswordScreen> createState() => _ForgotPasswordScreenState();
}

class _ForgotPasswordScreenState extends State<ForgotPasswordScreen> {
  final emailController = TextEditingController();
  final tokenController = TextEditingController();
  final newPasswordController = TextEditingController();
  final confirmPasswordController = TextEditingController();
  bool _sending = false;
  bool _resetting = false;
  String? _devTokenHint;

  @override
  void dispose() {
    emailController.dispose();
    tokenController.dispose();
    newPasswordController.dispose();
    confirmPasswordController.dispose();
    super.dispose();
  }

  Future<void> _sendReset() async {
    setState(() => _sending = true);
    try {
      final data = await ApiService.instance.forgotPassword(email: emailController.text);
      if (!mounted) return;
      final token = data['resetToken']?.toString();
      setState(() {
        _devTokenHint = token;
        if (token != null && token.isNotEmpty) {
          tokenController.text = token;
        }
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(data['message']?.toString() ?? 'Check your email.')),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(e.toString().replaceFirst('Exception: ', ''))),
      );
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  Future<void> _resetPassword() async {
    if (newPasswordController.text != confirmPasswordController.text) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Passwords do not match')),
      );
      return;
    }
    setState(() => _resetting = true);
    try {
      await ApiService.instance.resetPassword(
        email: emailController.text.trim(),
        token: tokenController.text.trim(),
        newPassword: newPasswordController.text,
      );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Password updated. You can sign in now.')),
      );
      Navigator.of(context).pop();
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(e.toString().replaceFirst('Exception: ', ''))),
      );
    } finally {
      if (mounted) setState(() => _resetting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: kBg,
      appBar: AppBar(
        backgroundColor: kPrimary,
        foregroundColor: Colors.white,
        title: const Text('Forgot Password'),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_rounded),
          onPressed: () => Navigator.of(context).pop(),
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(18, 24, 18, 24),
        children: [
          const Text(
            'Enter your account email. We will send reset instructions.',
            style: TextStyle(color: Color(0xFF666666), fontSize: 18),
          ),
          const SizedBox(height: 18),
          const FieldLabel('Email Address *'),
          const SizedBox(height: 8),
          StyledTextField(controller: emailController, hintText: 'enumerator@census.gov.et'),
          const SizedBox(height: 16),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              onPressed: _sending ? null : _sendReset,
              style: ElevatedButton.styleFrom(
                backgroundColor: kPrimary,
                foregroundColor: Colors.white,
                minimumSize: const Size.fromHeight(52),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
              ),
              child: _sending
                  ? const SizedBox(
                      width: 22,
                      height: 22,
                      child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                    )
                  : const Text('Send reset code', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w600)),
            ),
          ),
          if (_devTokenHint != null) ...[
            const SizedBox(height: 12),
            Text(
              'Development: reset token was returned by the server. In production you receive this by email.',
              style: TextStyle(color: Colors.grey.shade700, fontSize: 13),
            ),
          ],
          const SizedBox(height: 28),
          const Text(
            'Reset password',
            style: TextStyle(fontSize: 22, fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 12),
          const FieldLabel('Reset token *'),
          const SizedBox(height: 8),
          StyledTextField(controller: tokenController, hintText: 'Paste token from email'),
          const SizedBox(height: 14),
          const FieldLabel('New password *'),
          const SizedBox(height: 8),
          StyledTextField(
            controller: newPasswordController,
            hintText: 'At least 6 characters',
            obscureText: true,
          ),
          const SizedBox(height: 14),
          const FieldLabel('Confirm new password *'),
          const SizedBox(height: 8),
          StyledTextField(
            controller: confirmPasswordController,
            hintText: 'Repeat password',
            obscureText: true,
          ),
          const SizedBox(height: 20),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              onPressed: _resetting ? null : _resetPassword,
              style: ElevatedButton.styleFrom(
                backgroundColor: kPrimary,
                foregroundColor: Colors.white,
                minimumSize: const Size.fromHeight(52),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
              ),
              child: _resetting
                  ? const SizedBox(
                      width: 22,
                      height: 22,
                      child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                    )
                  : const Text('Update password', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w600)),
            ),
          ),
        ],
      ),
    );
  }
}
