import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/router/app_router.dart';
import '../../../core/theme/app_colors.dart';
import '../data/auth_service.dart';
import 'auth_widgets.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _formKey = GlobalKey<FormState>();
  final _email = TextEditingController();
  final _password = TextEditingController();
  bool _loading = false;

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  void _showMessage(String message, {bool isError = true}) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(message),
          backgroundColor: isError ? Colors.red.shade700 : AppColors.primary,
        ),
      );
  }

  Future<void> _submit() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    setState(() => _loading = true);
    try {
      await AuthService.instance.signIn(
        email: _email.text,
        password: _password.text,
      );
      if (!mounted) return;
      context.go(AppRoutes.home);
    } on AuthFailure catch (e) {
      _showMessage(e.message);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _resetPassword() async {
    final email = _email.text.trim();
    if (!email.contains('@')) {
      _showMessage('Informe seu e-mail acima para recuperar a senha.');
      return;
    }
    setState(() => _loading = true);
    try {
      await AuthService.instance.resetPassword(email);
      _showMessage(
        'Enviamos um link de recuperação para $email.',
        isError: false,
      );
    } on AuthFailure catch (e) {
      _showMessage(e.message);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return AuthScaffold(
      onBack: () =>
          context.canPop() ? context.pop() : context.go(AppRoutes.welcome),
      children: [
        Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              AuthField(
                label: 'Seu e-mail',
                hint: 'E-mail',
                controller: _email,
                keyboardType: TextInputType.emailAddress,
                validator: (v) =>
                    (v == null || !v.contains('@')) ? 'E-mail inválido' : null,
              ),
              const SizedBox(height: 20),
              AuthField(
                label: 'Sua senha',
                hint: 'Senha',
                controller: _password,
                obscure: true,
                validator: (v) => (v == null || v.isEmpty)
                    ? 'Informe sua senha'
                    : null,
              ),
            ],
          ),
        ),
        Align(
          alignment: Alignment.center,
          child: TextButton(
            onPressed: _loading ? null : _resetPassword,
            child: const Text(
              'Esqueceu a senha?',
              style: TextStyle(
                fontStyle: FontStyle.italic,
                color: Colors.black45,
              ),
            ),
          ),
        ),
        const SizedBox(height: 8),
        AuthButton(
          label: 'ENTRAR',
          loading: _loading,
          onPressed: _submit,
        ),
        TextButton(
          onPressed: _loading
              ? null
              : () => context.pushReplacement(AppRoutes.register),
          child: const Text(
            'Criar uma conta',
            style: TextStyle(color: AppColors.primary),
          ),
        ),
      ],
    );
  }
}
