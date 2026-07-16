import 'package:flutter/material.dart';
import 'database.dart';
import 'localization.dart';
import 'theme.dart';

class LoginScreen extends StatefulWidget {
  final void Function(AppUser) onAuthenticated;
  final LanguageController language;
  const LoginScreen({
    super.key,
    required this.onAuthenticated,
    required this.language,
  });
  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _formKey = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _username = TextEditingController();
  final _password = TextEditingController();
  bool register = false, loading = false, hide = true;

  Future<void> _submit() async {
    final l = L(widget.language.value);
    if (!_formKey.currentState!.validate()) return;
    setState(() => loading = true);
    try {
      final user = register
          ? await AppDatabase.instance.register(
              _name.text,
              _username.text,
              _password.text,
            )
          : await AppDatabase.instance.login(_username.text, _password.text);
      if (!mounted) return;
      if (user == null) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              l.t(
                'Invalid username or password',
                'Usuario o contraseña incorrectos',
              ),
            ),
          ),
        );
      } else {
        widget.onAuthenticated(user);
      }
    } catch (error) {
      if (mounted) {
        final message = register
            ? l.t(
                'That username is already registered',
                'Ese usuario ya está registrado',
              )
            : l.t(
                'Unable to sign in. Please try again.',
                'No se pudo iniciar sesión. Inténtalo de nuevo.',
              );
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(message)));
        debugPrint('Authentication error: $error');
      }
    } finally {
      if (mounted) setState(() => loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = L(widget.language.value);
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 430),
              child: Column(
                children: [
                  Container(
                    width: 72,
                    height: 72,
                    decoration: BoxDecoration(
                      color: AppColors.surface2,
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: const Icon(
                      Icons.swap_horiz_rounded,
                      color: AppColors.brassStrong,
                      size: 38,
                    ),
                  ),
                  const SizedBox(height: 14),
                  LanguageToggle(controller: widget.language),
                  const SizedBox(height: 14),
                  const Text(
                    'Akmal Currency Exchange',
                    style: TextStyle(
                      fontFamily: 'serif',
                      fontSize: 25,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    l.t(
                      'Zaragoza · exchange bureau',
                      'Zaragoza · casa de cambio',
                    ),
                    style: const TextStyle(color: AppColors.dim),
                  ),
                  const SizedBox(height: 32),
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(20),
                      child: Form(
                        key: _formKey,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Text(
                              register
                                  ? l.t(
                                      'Create local account',
                                      'Crear cuenta local',
                                    )
                                  : l.t('Welcome back', 'Bienvenido de nuevo'),
                              style: const TextStyle(
                                fontFamily: 'serif',
                                fontSize: 20,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            const SizedBox(height: 18),
                            if (register) ...[
                              TextFormField(
                                controller: _name,
                                decoration: InputDecoration(
                                  labelText: l.t(
                                    'Full name',
                                    'Nombre completo',
                                  ),
                                  prefixIcon: const Icon(Icons.person_outline),
                                ),
                                validator: (v) => (v ?? '').trim().isEmpty
                                    ? l.t('Required', 'Obligatorio')
                                    : null,
                              ),
                              const SizedBox(height: 12),
                            ],
                            TextFormField(
                              controller: _username,
                              textInputAction: TextInputAction.next,
                              decoration: InputDecoration(
                                labelText: l.t('Username', 'Usuario'),
                                prefixIcon: const Icon(Icons.badge_outlined),
                              ),
                              validator: (v) => (v ?? '').trim().isEmpty
                                  ? l.t('Required', 'Obligatorio')
                                  : null,
                            ),
                            const SizedBox(height: 12),
                            TextFormField(
                              controller: _password,
                              obscureText: hide,
                              onFieldSubmitted: (_) => _submit(),
                              decoration: InputDecoration(
                                labelText: l.t('Password', 'Contraseña'),
                                prefixIcon: const Icon(Icons.lock_outline),
                                suffixIcon: IconButton(
                                  icon: Icon(
                                    hide
                                        ? Icons.visibility_outlined
                                        : Icons.visibility_off_outlined,
                                  ),
                                  onPressed: () => setState(() => hide = !hide),
                                ),
                              ),
                              validator: (v) => (v ?? '').length < 6
                                  ? l.t(
                                      'Use at least 6 characters',
                                      'Usa al menos 6 caracteres',
                                    )
                                  : null,
                            ),
                            const SizedBox(height: 18),
                            FilledButton(
                              onPressed: loading ? null : _submit,
                              style: FilledButton.styleFrom(
                                padding: const EdgeInsets.all(14),
                              ),
                              child: loading
                                  ? const SizedBox(
                                      width: 22,
                                      height: 22,
                                      child: CircularProgressIndicator(
                                        strokeWidth: 2,
                                      ),
                                    )
                                  : Text(
                                      register
                                          ? l.t(
                                              'Create account',
                                              'Crear cuenta',
                                            )
                                          : l.t('Sign in', 'Iniciar sesión'),
                                    ),
                            ),
                            TextButton(
                              onPressed: () =>
                                  setState(() => register = !register),
                              child: Text(
                                register
                                    ? l.t(
                                        'Already have an account? Sign in',
                                        '¿Ya tienes cuenta? Inicia sesión',
                                      )
                                    : l.t(
                                        'Create a new account',
                                        'Crear una cuenta nueva',
                                      ),
                              ),
                            ),
                            if (!register)
                              const Text(
                                'Demo: admin / admin123',
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                  color: AppColors.dim,
                                  fontSize: 12,
                                ),
                              ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
