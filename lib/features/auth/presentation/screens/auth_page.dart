import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import '../../../../core/theme/app_theme.dart';
import '../../data/auth_service.dart';

enum AuthMode { signIn, register }

class AuthPage extends StatefulWidget {
  const AuthPage({super.key, required this.authService});

  final AuthService authService;

  @override
  State<AuthPage> createState() => _AuthPageState();
}

class _AuthPageState extends State<AuthPage> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _phoneController = TextEditingController();
  final _cityController = TextEditingController();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _confirmPasswordController = TextEditingController();
  final _resetEmailController = TextEditingController();

  AuthMode _mode = AuthMode.signIn;
  bool _isLoading = false;
  bool _hidePassword = true;

  @override
  void dispose() {
    _nameController.dispose();
    _phoneController.dispose();
    _cityController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    _confirmPasswordController.dispose();
    _resetEmailController.dispose();
    super.dispose();
  }

  bool get _isRegisterMode => _mode == AuthMode.register;

  Future<void> _submit() async {
    final form = _formKey.currentState;
    if (form == null || !form.validate()) {
      return;
    }

    FocusScope.of(context).unfocus();
    setState(() => _isLoading = true);

    try {
      if (_isRegisterMode) {
        await widget.authService.register(
          name: _nameController.text,
          phone: _phoneController.text,
          city: _cityController.text,
          email: _emailController.text.trim(),
          password: _passwordController.text.trim(),
        );
        if (!mounted) return;
        _showSnackBar('Conta criada com sucesso.');
      } else {
        await widget.authService.signIn(
          email: _emailController.text.trim(),
          password: _passwordController.text.trim(),
        );
      }
    } on FirebaseAuthException catch (error) {
      _showSnackBar(_mapFirebaseError(error), isError: true);
    } on FirebaseException catch (error) {
      _showSnackBar(_mapFirebasePlatformError(error), isError: true);
    } catch (_) {
      _showSnackBar('Nao foi possivel concluir a operacao.', isError: true);
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  Future<void> _showResetDialog() async {
    _resetEmailController.text = _emailController.text.trim();

    await showDialog<void>(
      context: context,
      builder: (dialogContext) {
        bool isSending = false;

        return StatefulBuilder(
          builder: (_, setDialogState) {
            Future<void> sendReset() async {
              final email = _resetEmailController.text.trim();
              if (email.isEmpty || !email.contains('@')) {
                _showSnackBar('Informe um email valido.', isError: true);
                return;
              }

              setDialogState(() => isSending = true);

              try {
                await widget.authService.sendPasswordResetEmail(email: email);
                if (!mounted || !dialogContext.mounted) return;
                Navigator.of(dialogContext).pop();
                _showSnackBar('Email de redefinicao enviado.');
              } on FirebaseAuthException catch (error) {
                _showSnackBar(_mapFirebaseError(error), isError: true);
              } on FirebaseException catch (error) {
                _showSnackBar(_mapFirebasePlatformError(error), isError: true);
              } catch (_) {
                _showSnackBar(
                  'Nao foi possivel enviar o email de redefinicao.',
                  isError: true,
                );
              } finally {
                setDialogState(() => isSending = false);
              }
            }

            return AlertDialog(
              title: const Text('Esqueci minha senha'),
              content: TextField(
                controller: _resetEmailController,
                keyboardType: TextInputType.emailAddress,
                decoration: const InputDecoration(
                  labelText: 'Email',
                  hintText: 'voce@email.com',
                ),
              ),
              actions: [
                TextButton(
                  onPressed: isSending ? null : () => Navigator.of(context).pop(),
                  child: const Text('Cancelar'),
                ),
                ElevatedButton(
                  onPressed: isSending ? null : sendReset,
                  child: Text(isSending ? 'Enviando...' : 'Enviar link'),
                ),
              ],
            );
          },
        );
      },
    );
  }

  void _toggleMode(AuthMode mode) {
    if (_mode == mode) return;
    setState(() {
      _mode = mode;
      _formKey.currentState?.reset();
      _nameController.clear();
      _phoneController.clear();
      _cityController.clear();
      _emailController.clear();
      _passwordController.clear();
      _confirmPasswordController.clear();
    });
  }

  void _showSnackBar(String message, {bool isError = false}) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        backgroundColor: isError ? Colors.red.shade700 : AppTheme.espresso,
        content: Text(message),
      ),
    );
  }

  String? _validateName(String? value) {
    if (!_isRegisterMode) return null;
    if (value == null || value.trim().length < 3) {
      return 'Informe seu nome completo.';
    }
    return null;
  }

  String? _validatePhone(String? value) {
    if (!_isRegisterMode) return null;
    final digits = value?.replaceAll(RegExp(r'\D'), '') ?? '';
    if (digits.length < 10) {
      return 'Informe um telefone valido.';
    }
    return null;
  }

  String? _validateCity(String? value) {
    if (!_isRegisterMode) return null;
    if (value == null || value.trim().length < 2) {
      return 'Informe sua cidade.';
    }
    return null;
  }

  String? _validateEmail(String? value) {
    if (value == null || value.trim().isEmpty) {
      return 'Informe seu email.';
    }
    if (!value.contains('@') || !value.contains('.')) {
      return 'Informe um email valido.';
    }
    return null;
  }

  String? _validatePassword(String? value) {
    if (value == null || value.isEmpty) {
      return 'Informe sua senha.';
    }
    if (_isRegisterMode) {
      if (value.length < 8) {
        return 'Use pelo menos 8 caracteres.';
      }
      if (!RegExp(r'[A-Z]').hasMatch(value)) {
        return 'Inclua uma letra maiuscula.';
      }
      if (!RegExp(r'[a-z]').hasMatch(value)) {
        return 'Inclua uma letra minuscula.';
      }
      if (!RegExp(r'[0-9]').hasMatch(value)) {
        return 'Inclua um numero.';
      }
      if (!RegExp(r'[!@#$%^&*(),.?":{}|<>_\-\[\]\\\/+=;~`]').hasMatch(value)) {
        return 'Inclua um caractere especial.';
      }
    }
    return null;
  }

  String? _validateConfirmPassword(String? value) {
    if (!_isRegisterMode) return null;
    if (value == null || value.isEmpty) {
      return 'Confirme sua senha.';
    }
    if (value != _passwordController.text) {
      return 'As senhas nao coincidem.';
    }
    return null;
  }

  String _mapFirebaseError(FirebaseAuthException error) {
    switch (error.code) {
      case 'invalid-email':
        return 'Email invalido.';
      case 'user-not-found':
      case 'wrong-password':
      case 'invalid-credential':
        return 'Email ou senha incorretos.';
      case 'email-already-in-use':
        return 'Este email ja esta em uso.';
      case 'weak-password':
        return 'Senha muito fraca.';
      case 'too-many-requests':
        return 'Muitas tentativas. Tente novamente em instantes.';
      case 'network-request-failed':
        return 'Falha de conexao com a internet.';
      case 'user-creation-failed':
        return 'Nao foi possivel criar o usuario.';
      default:
        return error.message ?? 'Ocorreu um erro na autenticacao.';
    }
  }

  String _mapFirebasePlatformError(FirebaseException error) {
    switch (error.code) {
      case 'permission-denied':
        return 'O Firestore recusou a gravacao. Verifique as regras do banco.';
      case 'unavailable':
        return 'Firestore indisponivel no momento. Tente novamente.';
      case 'failed-precondition':
        return 'Firestore ainda nao foi inicializado no projeto Firebase.';
      default:
        return error.message ?? 'Ocorreu um erro ao acessar o Firebase.';
    }
  }

  @override
  Widget build(BuildContext context) {
    final isWide = MediaQuery.of(context).size.width >= 980;

    return Scaffold(
      body: SafeArea(
        child: isWide
            ? Row(
                children: [
                  Expanded(child: _AuthHeroPanel(mode: _mode)),
                  Expanded(
                    child: Center(
                      child: SingleChildScrollView(
                        padding: const EdgeInsets.all(32),
                        child: ConstrainedBox(
                          constraints: const BoxConstraints(maxWidth: 460),
                          child: _AuthFormCard(
                            formKey: _formKey,
                            mode: _mode,
                            isLoading: _isLoading,
                            hidePassword: _hidePassword,
                            nameController: _nameController,
                            phoneController: _phoneController,
                            cityController: _cityController,
                            emailController: _emailController,
                            passwordController: _passwordController,
                            confirmPasswordController: _confirmPasswordController,
                            onModeChanged: _toggleMode,
                            onSubmit: _submit,
                            onForgotPassword: _showResetDialog,
                            onTogglePassword:
                                () => setState(() => _hidePassword = !_hidePassword),
                            validateName: _validateName,
                            validatePhone: _validatePhone,
                            validateCity: _validateCity,
                            validateEmail: _validateEmail,
                            validatePassword: _validatePassword,
                            validateConfirmPassword: _validateConfirmPassword,
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              )
            : SingleChildScrollView(
                padding: const EdgeInsets.all(20),
                child: Column(
                  children: [
                    const SizedBox(height: 12),
                    const _AuthHeroPanel(mode: AuthMode.signIn, compact: true),
                    const SizedBox(height: 20),
                    _AuthFormCard(
                      formKey: _formKey,
                      mode: _mode,
                      isLoading: _isLoading,
                      hidePassword: _hidePassword,
                      nameController: _nameController,
                      phoneController: _phoneController,
                      cityController: _cityController,
                      emailController: _emailController,
                      passwordController: _passwordController,
                      confirmPasswordController: _confirmPasswordController,
                      onModeChanged: _toggleMode,
                      onSubmit: _submit,
                      onForgotPassword: _showResetDialog,
                      onTogglePassword:
                          () => setState(() => _hidePassword = !_hidePassword),
                      validateName: _validateName,
                      validatePhone: _validatePhone,
                      validateCity: _validateCity,
                      validateEmail: _validateEmail,
                      validatePassword: _validatePassword,
                      validateConfirmPassword: _validateConfirmPassword,
                    ),
                  ],
                ),
              ),
      ),
    );
  }
}

class _AuthHeroPanel extends StatelessWidget {
  const _AuthHeroPanel({required this.mode, this.compact = false});

  final AuthMode mode;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final borderRadius = BorderRadius.circular(compact ? 28 : 0);

    return Container(
      constraints: BoxConstraints(minHeight: compact ? 250 : double.infinity),
      decoration: BoxDecoration(
        borderRadius: borderRadius,
        image: const DecorationImage(
          image: AssetImage('assets/banner.png'),
          fit: BoxFit.cover,
        ),
      ),
      child: Container(
        decoration: BoxDecoration(
          borderRadius: borderRadius,
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              Colors.black.withValues(alpha: 0.25),
              Colors.black.withValues(alpha: 0.65),
            ],
          ),
        ),
        padding: const EdgeInsets.all(28),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.end,
          children: [
            Image.asset(
              'assets/logo.png',
              height: compact ? 46 : 62,
              fit: BoxFit.contain,
            ),
            const SizedBox(height: 18),
            Text(
              mode == AuthMode.register
                  ? 'Cadastre-se para organizar pedidos e atendimento.'
                  : 'Entre para continuar a operacao da loja.',
              style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                color: Colors.white,
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 10),
            Text(
              'Um painel enxuto para pesquisar pecas, acompanhar estoque e registrar pedidos.',
              style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                color: Colors.white.withValues(alpha: 0.88),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _AuthFormCard extends StatelessWidget {
  const _AuthFormCard({
    required this.formKey,
    required this.mode,
    required this.isLoading,
    required this.hidePassword,
    required this.nameController,
    required this.phoneController,
    required this.cityController,
    required this.emailController,
    required this.passwordController,
    required this.confirmPasswordController,
    required this.onModeChanged,
    required this.onSubmit,
    required this.onForgotPassword,
    required this.onTogglePassword,
    required this.validateName,
    required this.validatePhone,
    required this.validateCity,
    required this.validateEmail,
    required this.validatePassword,
    required this.validateConfirmPassword,
  });

  final GlobalKey<FormState> formKey;
  final AuthMode mode;
  final bool isLoading;
  final bool hidePassword;
  final TextEditingController nameController;
  final TextEditingController phoneController;
  final TextEditingController cityController;
  final TextEditingController emailController;
  final TextEditingController passwordController;
  final TextEditingController confirmPasswordController;
  final ValueChanged<AuthMode> onModeChanged;
  final VoidCallback onSubmit;
  final VoidCallback onForgotPassword;
  final VoidCallback onTogglePassword;
  final String? Function(String?) validateName;
  final String? Function(String?) validatePhone;
  final String? Function(String?) validateCity;
  final String? Function(String?) validateEmail;
  final String? Function(String?) validatePassword;
  final String? Function(String?) validateConfirmPassword;

  bool get isRegisterMode => mode == AuthMode.register;

  @override
  Widget build(BuildContext context) {
    return Card(
      color: AppTheme.paper,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(32),
        side: const BorderSide(color: AppTheme.line),
      ),
      child: Padding(
        padding: const EdgeInsets.all(30),
        child: Form(
          key: formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                isRegisterMode ? 'Criar conta' : 'Entrar',
                style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                isRegisterMode
                    ? 'Preencha os dados para liberar cadastro e emissao de pedidos.'
                    : 'Use seu email para acessar o painel do brecho.',
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  color: AppTheme.warmGray,
                ),
              ),
              const SizedBox(height: 24),
              Container(
                padding: const EdgeInsets.all(4),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(color: AppTheme.line),
                ),
                child: SegmentedButton<AuthMode>(
                  segments: const [
                    ButtonSegment(
                      value: AuthMode.signIn,
                      label: Text('Login'),
                    ),
                    ButtonSegment(
                      value: AuthMode.register,
                      label: Text('Cadastro'),
                    ),
                  ],
                  selected: {mode},
                  showSelectedIcon: false,
                  onSelectionChanged: (selection) {
                    onModeChanged(selection.first);
                  },
                ),
              ),
              const SizedBox(height: 24),
              if (isRegisterMode) ...[
                TextFormField(
                  controller: nameController,
                  textInputAction: TextInputAction.next,
                  validator: validateName,
                  decoration: const InputDecoration(
                    labelText: 'Nome',
                    hintText: 'Seu nome',
                  ),
                ),
                const SizedBox(height: 14),
                TextFormField(
                  controller: phoneController,
                  keyboardType: TextInputType.phone,
                  textInputAction: TextInputAction.next,
                  validator: validatePhone,
                  decoration: const InputDecoration(
                    labelText: 'Telefone',
                    hintText: '(11) 99999-9999',
                  ),
                ),
                const SizedBox(height: 14),
                TextFormField(
                  controller: cityController,
                  textInputAction: TextInputAction.next,
                  validator: validateCity,
                  decoration: const InputDecoration(
                    labelText: 'Cidade',
                    hintText: 'Sua cidade',
                  ),
                ),
                const SizedBox(height: 14),
              ],
              TextFormField(
                controller: emailController,
                keyboardType: TextInputType.emailAddress,
                textInputAction: TextInputAction.next,
                validator: validateEmail,
                decoration: const InputDecoration(
                  labelText: 'Email',
                  hintText: 'voce@email.com',
                ),
              ),
              const SizedBox(height: 14),
              TextFormField(
                controller: passwordController,
                obscureText: hidePassword,
                textInputAction: TextInputAction.done,
                validator: validatePassword,
                onFieldSubmitted: (_) => onSubmit(),
                decoration: InputDecoration(
                  labelText: 'Senha',
                  hintText: 'Digite sua senha',
                  suffixIcon: IconButton(
                    onPressed: onTogglePassword,
                    icon: Icon(
                      hidePassword ? Icons.visibility_outlined : Icons.visibility_off_outlined,
                    ),
                  ),
                ),
              ),
              if (isRegisterMode) ...[
                const SizedBox(height: 14),
                TextFormField(
                  controller: confirmPasswordController,
                  obscureText: hidePassword,
                  textInputAction: TextInputAction.done,
                  validator: validateConfirmPassword,
                  onFieldSubmitted: (_) => onSubmit(),
                  decoration: InputDecoration(
                    labelText: 'Confirmar senha',
                    hintText: 'Repita sua senha',
                    suffixIcon: IconButton(
                      onPressed: onTogglePassword,
                      icon: Icon(
                        hidePassword
                            ? Icons.visibility_outlined
                            : Icons.visibility_off_outlined,
                      ),
                    ),
                  ),
                ),
              ],
              const SizedBox(height: 10),
              Align(
                alignment: Alignment.centerRight,
                child: TextButton(
                  onPressed: isLoading ? null : onForgotPassword,
                  child: const Text('Esqueci minha senha'),
                ),
              ),
              const SizedBox(height: 8),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: isLoading ? null : onSubmit,
                  child: Text(
                    isLoading
                        ? 'Carregando...'
                        : isRegisterMode
                        ? 'Criar conta'
                        : 'Entrar',
                  ),
                ),
              ),
              const SizedBox(height: 12),
              Text(
                isRegisterMode
                    ? 'As informacoes ficam vinculadas ao usuario no Firebase.'
                    : 'A sessao permanece salva no navegador ate o logout.',
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: AppTheme.warmGray,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
