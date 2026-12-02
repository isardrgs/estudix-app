import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/router/app_router.dart';
import '../../../core/theme/app_colors.dart';
import '../data/auth_service.dart';
import 'auth_widgets.dart';

class RegisterScreen extends StatefulWidget {
  const RegisterScreen({super.key});

  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  final _formKey = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _email = TextEditingController();
  final _password = TextEditingController();
  final _confirm = TextEditingController();
  bool _loading = false;

  @override
  void dispose() {
    _name.dispose();
    _email.dispose();
    _password.dispose();
    _confirm.dispose();
    super.dispose();
  }

  String? _required(String? v) =>
      (v == null || v.trim().isEmpty) ? 'Campo obrigatório' : null;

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
      final response = await AuthService.instance.signUp(
        name: _name.text,
        email: _email.text,
        password: _password.text,
      );
      if (!mounted) return;
      if (response.session != null) {
        context.go(AppRoutes.bot);
      } else {
        _showMessage(
          'Conta criada! Confirme seu e-mail para entrar.',
          isError: false,
        );
        context.pushReplacement(AppRoutes.login);
      }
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
                label: 'Nome',
                hint: 'Seu nome',
                controller: _name,
                validator: _required,
              ),
              const SizedBox(height: 16),
              AuthField(
                label: 'E-mail',
                hint: 'E-mail',
                controller: _email,
                keyboardType: TextInputType.emailAddress,
                validator: (v) =>
                    (v == null || !v.contains('@')) ? 'E-mail inválido' : null,
              ),
              const SizedBox(height: 16),
              AuthField(
                label: 'Senha',
                hint: 'Senha',
                controller: _password,
                obscure: true,
                validator: (v) => (v == null || v.length < 6)
                    ? 'Mínimo de 6 caracteres'
                    : null,
              ),
              const SizedBox(height: 16),
              AuthField(
                label: 'Confirmar senha',
                hint: 'Confirmar senha',
                controller: _confirm,
                obscure: true,
                validator: (v) =>
                    v != _password.text ? 'As senhas não coincidem' : null,
              ),
            ],
          ),
        ),
        const SizedBox(height: 24),
        AuthButton(
          label: 'CRIAR CONTA',
          loading: _loading,
          onPressed: _submit,
        ),
        TextButton(
          onPressed: _loading
              ? null
              : () => context.pushReplacement(AppRoutes.login),
          child: const Text(
            'Já tenho conta',
            style: TextStyle(color: AppColors.primary),
          ),
        ),
      ],
    );
  }
}
