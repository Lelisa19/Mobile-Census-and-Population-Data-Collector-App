import 'package:flutter/material.dart';

import '../services/api_service.dart';
import 'main_shell.dart';
import 'widgets/ui_components.dart';

class RegisterScreen extends StatefulWidget {
  const RegisterScreen({super.key});

  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  final fullNameController = TextEditingController();
  final employeeIdController = TextEditingController();
  final emailController = TextEditingController();
  final passwordController = TextEditingController();
  final confirmPasswordController = TextEditingController();
  bool _isLoading = false;

  @override
  void dispose() {
    fullNameController.dispose();
    employeeIdController.dispose();
    emailController.dispose();
    passwordController.dispose();
    confirmPasswordController.dispose();
    super.dispose();
  }

  Future<void> _register() async {
    if (passwordController.text != confirmPasswordController.text) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Passwords do not match')),
      );
      return;
    }

    setState(() => _isLoading = true);
    try {
      await ApiService.instance.register(
        fullName: fullNameController.text,
        employeeId: employeeIdController.text,
        email: emailController.text,
        password: passwordController.text,
      );
      if (!mounted) return;
      Navigator.of(context).pushAndRemoveUntil(
        MaterialPageRoute(builder: (_) => const MainShell()),
        (_) => false,
      );
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(error.toString().replaceFirst('Exception: ', ''))),
      );
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: kBg,
      appBar: AppBar(
        backgroundColor: kPrimary,
        foregroundColor: Colors.white,
        title: const Text('Create Account'),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(18, 20, 18, 20),
        children: [
          const FieldLabel('Full Name *'),
          const SizedBox(height: 8),
          StyledTextField(controller: fullNameController, hintText: 'e.g., Abebe Kebede'),
          const SizedBox(height: 14),
          const FieldLabel('Employee ID *'),
          const SizedBox(height: 8),
          StyledTextField(controller: employeeIdController, hintText: 'e.g., ENU-2026-2001'),
          const SizedBox(height: 14),
          const FieldLabel('Email Address *'),
          const SizedBox(height: 8),
          StyledTextField(controller: emailController, hintText: 'enumerator@census.gov.et'),
          const SizedBox(height: 14),
          const FieldLabel('Password *'),
          const SizedBox(height: 8),
          StyledTextField(
            controller: passwordController,
            hintText: 'At least 6 characters',
            obscureText: true,
          ),
          const SizedBox(height: 14),
          const FieldLabel('Confirm Password *'),
          const SizedBox(height: 8),
          StyledTextField(
            controller: confirmPasswordController,
            hintText: 'Repeat your password',
            obscureText: true,
          ),
          const SizedBox(height: 20),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              onPressed: _isLoading ? null : _register,
              style: ElevatedButton.styleFrom(
                backgroundColor: kPrimary,
                foregroundColor: Colors.white,
                minimumSize: const Size.fromHeight(56),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
              ),
              child: _isLoading
                  ? const SizedBox(
                      width: 22,
                      height: 22,
                      child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                    )
                  : const Text('Create account', style: TextStyle(fontSize: 20, fontWeight: FontWeight.w700)),
            ),
          ),
        ],
      ),
    );
  }
}
