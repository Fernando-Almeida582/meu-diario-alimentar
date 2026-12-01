import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import '../controllers/auth_controller.dart';

class LoginView extends StatefulWidget {
  const LoginView({super.key, required this.auth});
  final AuthController auth;

  @override
  State<LoginView> createState() => _LoginViewState();
}

class _LoginViewState extends State<LoginView> {
  final _email = TextEditingController();
  final _password = TextEditingController();
  bool _register = false;
  bool _busy = false;
  bool _hidePassword = true;
  String? _message;

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  bool get _validEmail =>
      RegExp(r'^\S+@\S+\.\S+$').hasMatch(_email.text.trim());

  Future<void> _run(Future<void> Function() action, {String? success}) async {
    if (_busy) return;
    setState(() {
      _busy = true;
      _message = null;
    });
    String? message;
    try {
      await action();
      message = success;
    } on FirebaseAuthException catch (error) {
      message = switch (error.code) {
        'weak-password' => 'Escolha uma senha com pelo menos 6 caracteres.',
        'email-already-in-use' => 'Já existe uma conta com esse e-mail.',
        'invalid-email' => 'Confira o e-mail informado.',
        'invalid-credential' ||
        'wrong-password' ||
        'user-not-found' => 'Confira seu e-mail e sua senha.',
        'network-request-failed' => 'Confira sua conexão e tente novamente.',
        'popup-closed-by-user' || 'cancelled-popup-request' => null,
        'account-exists-with-different-credential' =>
          'Entre com o método que você já usa para este e-mail.',
        _ => 'Não foi possível concluir. Tente novamente.',
      };
    } catch (_) {
      message = 'Não foi possível concluir. Tente novamente.';
    }
    if (mounted) {
      setState(() {
        _busy = false;
        _message = message;
      });
    }
  }

  void _submit() {
    if (!_validEmail || _password.text.isEmpty) {
      setState(() => _message = 'Preencha o e-mail e a senha.');
      return;
    }
    _run(
      () => widget.auth.email(
        _email.text.trim(),
        _password.text,
        register: _register,
      ),
    );
  }

  void _reset() {
    if (!_validEmail) {
      setState(() => _message = 'Informe seu e-mail para recuperar a senha.');
      return;
    }
    _run(
      () => widget.auth.resetPassword(_email.text.trim()),
      success:
          'Se houver uma conta com esse e-mail, você receberá um link para redefinir a senha.',
    );
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    body: SafeArea(
      child: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 400),
            child: AutofillGroup(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Center(
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(18),
                      child: Image.asset(
                        'assets/app_icon.png',
                        width: 72,
                        height: 72,
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  Text(
                    'Meu Diário Alimentar',
                    style: Theme.of(context).textTheme.headlineMedium,
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 8),
                  Text(
                    _register
                        ? 'Crie sua conta para salvar seus registros.'
                        : 'Entre para acompanhar suas metas.',
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 28),
                  TextField(
                    controller: _email,
                    enabled: !_busy,
                    keyboardType: TextInputType.emailAddress,
                    autofillHints: const [AutofillHints.email],
                    textInputAction: TextInputAction.next,
                    decoration: const InputDecoration(labelText: 'E-mail'),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: _password,
                    enabled: !_busy,
                    obscureText: _hidePassword,
                    autofillHints: [
                      _register
                          ? AutofillHints.newPassword
                          : AutofillHints.password,
                    ],
                    onSubmitted: (_) => _submit(),
                    decoration: InputDecoration(
                      labelText: 'Senha',
                      suffixIcon: IconButton(
                        tooltip: _hidePassword
                            ? 'Mostrar senha'
                            : 'Ocultar senha',
                        onPressed: () =>
                            setState(() => _hidePassword = !_hidePassword),
                        icon: Icon(
                          _hidePassword
                              ? Icons.visibility
                              : Icons.visibility_off,
                        ),
                      ),
                    ),
                  ),
                  if (_message case final message?)
                    Padding(
                      padding: const EdgeInsets.only(top: 12),
                      child: Semantics(liveRegion: true, child: Text(message)),
                    ),
                  const SizedBox(height: 16),
                  FilledButton(
                    onPressed: _busy ? null : _submit,
                    child: Text(_register ? 'Criar conta' : 'Entrar'),
                  ),
                  SizedBox(height: 12),
                  OutlinedButton.icon(
                    onPressed: _busy ? null : () => _run(widget.auth.google),
                    style: OutlinedButton.styleFrom(
                      backgroundColor: Colors.white,
                      foregroundColor: const Color(0xff1f1f1f),
                      side: const BorderSide(color: Color(0xff747775)),
                      minimumSize: const Size(0, 48),
                    ),
                    icon: Image.asset(
                      'assets/google_g.png',
                      width: 20,
                      height: 20,
                      fit: BoxFit.contain,
                      excludeFromSemantics: true,
                    ),
                    label: const Text('Continuar com Google'),
                  ),
                  if (!_register)
                    TextButton(
                      onPressed: _busy ? null : _reset,
                      child: const Text('Esqueci minha senha'),
                    ),
                  TextButton(
                    onPressed: _busy
                        ? null
                        : () => setState(() {
                            _register = !_register;
                            _message = null;
                          }),
                    child: Text(
                      _register ? 'Já tenho uma conta' : 'Criar uma conta',
                    ),
                  ),
                  if (_busy) const LinearProgressIndicator(),
                ],
              ),
            ),
          ),
        ),
      ),
    ),
  );
}
