import 'package:flutter/material.dart';

import '../../../main.dart';
import '../../../theme/wkm_style.dart';
import '../models/auth_models.dart';
import '../repositories/auth_repository.dart';
import '../viewmodels/auth_viewmodel.dart';

class RegisterPage extends StatefulWidget {
  final AuthRepository? repository;

  const RegisterPage({super.key, this.repository});

  @override
  State<RegisterPage> createState() => _RegisterPageState();
}

class _RegisterPageState extends State<RegisterPage> {
  static const Color orange = WkmColors.orange;
  static const Color primaryOrange = WkmColors.orange;
  static const Color bg = WkmColors.background;
  static const Color dark = WkmColors.dark;
  static const Color grey = WkmColors.muted;

  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _usernameController = TextEditingController();
  final _emailController = TextEditingController();
  final _phoneController = TextEditingController();
  final _passwordController = TextEditingController();
  final _confirmPasswordController = TextEditingController();

  late final AuthViewModel viewModel;

  bool _obscurePassword = true;
  bool _obscureConfirmPassword = true;

  @override
  void initState() {
    super.initState();
    viewModel = AuthViewModel(widget.repository ?? AuthRepository());
    viewModel.addListener(_onAuthChanged);
  }

  void _onAuthChanged() {
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    viewModel.removeListener(_onAuthChanged);
    viewModel.dispose();

    _nameController.dispose();
    _usernameController.dispose();
    _emailController.dispose();
    _phoneController.dispose();
    _passwordController.dispose();
    _confirmPasswordController.dispose();

    super.dispose();
  }

  Future<void> _signUp() async {
    if (viewModel.isLoading) return;
    if (!_formKey.currentState!.validate()) return;
    if (_passwordController.text != _confirmPasswordController.text) return;

    FocusScope.of(context).unfocus();

    final success = await viewModel.register(
      name: _nameController.text,
      username: _usernameController.text,
      email: _emailController.text,
      phone: _phoneController.text,
      password: _passwordController.text,
    );

    if (!mounted) return;

    if (!success) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(viewModel.errorMessage ?? 'Registrasi gagal.'),
          backgroundColor: WkmColors.danger,
        ),
      );
      return;
    }

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          viewModel.successMessage ??
              'Akun berhasil dibuat! Selamat datang di Warkop Wong Kito.',
        ),
        backgroundColor: WkmColors.success,
      ),
    );

    // Backend POST /api/customer/auth/register mengembalikan token sesi aktif.
    Navigator.pushAndRemoveUntil(
      context,
      MaterialPageRoute(builder: (_) => const MainNavigation()),
      (route) => false,
    );
  }

  @override
  Widget build(BuildContext context) {
    final pwd = _passwordController.text;

    return Scaffold(
      backgroundColor: bg,
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: EdgeInsets.only(
              left: 28,
              right: 28,
              top: 20,
              bottom: 20 + MediaQuery.of(context).viewInsets.bottom,
            ),
            child: Form(
              key: _formKey,
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Image.asset(
                    'assets/images/Logo ada nama.png',
                    height: 92,
                    errorBuilder: (context, error, stackTrace) =>
                        const Icon(Icons.local_cafe, size: 72, color: orange),
                  ),

                  const SizedBox(height: 16),

                  const Text(
                    'Buat Akun',
                    style: TextStyle(
                      fontFamily: 'Poppins',
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: dark,
                    ),
                  ),

                  const SizedBox(height: 20),

                  // NAMA LENGKAP (opsional, divalidasi bila diisi)
                  _buildInputField(
                    controller: _nameController,
                    hintText: 'Nama Lengkap (opsional)',
                    icon: Icons.badge_outlined,
                    validator: (val) =>
                        viewModel.validatePersonName(val ?? '', required: false),
                  ),

                  const SizedBox(height: 12),

                  // USERNAME
                  _buildInputField(
                    controller: _usernameController,
                    hintText: 'Nama Pengguna',
                    icon: Icons.person,
                    validator: (val) => viewModel.validateUsername(val ?? ''),
                  ),

                  const SizedBox(height: 12),

                  // EMAIL
                  _buildInputField(
                    controller: _emailController,
                    hintText: 'Email',
                    icon: Icons.email,
                    keyboardType: TextInputType.emailAddress,
                    validator: (val) => viewModel.validateEmail(val ?? ''),
                  ),

                  const SizedBox(height: 12),

                  // NOMOR TELEPON (opsional, divalidasi bila diisi)
                  _buildInputField(
                    controller: _phoneController,
                    hintText: 'Nomor Telepon (opsional)',
                    icon: Icons.phone_outlined,
                    keyboardType: TextInputType.phone,
                    validator: (val) =>
                        viewModel.validatePhone(val ?? '', required: false),
                  ),

                  const SizedBox(height: 12),

                  // PASSWORD
                  _buildInputField(
                    controller: _passwordController,
                    hintText: 'Kata Sandi',
                    icon: Icons.key,
                    isPassword: true,
                    obscureText: _obscurePassword,
                    onChanged: (_) => setState(() {}),
                    onToggleVisibility: () {
                      setState(() => _obscurePassword = !_obscurePassword);
                    },
                    validator: (val) =>
                        viewModel.validateStrongPassword(val ?? ''),
                  ),

                  const SizedBox(height: 12),

                  // CONFIRM PASSWORD
                  _buildInputField(
                    controller: _confirmPasswordController,
                    hintText: 'Konfirmasi Kata Sandi',
                    icon: Icons.key,
                    isPassword: true,
                    obscureText: _obscureConfirmPassword,
                    textInputAction: TextInputAction.done,
                    onSubmitted: (_) => _signUp(),
                    onToggleVisibility: () {
                      setState(
                        () =>
                            _obscureConfirmPassword = !_obscureConfirmPassword,
                      );
                    },
                    validator: (val) {
                      if (val == null || val.isEmpty) {
                        return 'Konfirmasi password wajib diisi';
                      }
                      if (!viewModel.passwordsMatch(
                        _passwordController.text,
                        val,
                      )) {
                        return 'Konfirmasi password tidak cocok';
                      }
                      return null;
                    },
                  ),

                  if (pwd.isNotEmpty) ...[
                    const SizedBox(height: 12),
                    _PasswordRulesChecklist(password: pwd),
                  ],

                  const SizedBox(height: 20),

                  // TOMBOL SIGN UP
                  wkmPrimaryButton(
                    label: 'Daftar',
                    onPressed: _signUp,
                    loading: viewModel.isLoading,
                    height: 48,
                  ),

                  const SizedBox(height: 20),

                  // FOOTER SUDAH PUNYA AKUN
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Text(
                        'Sudah punya akun? ',
                        style: TextStyle(
                          fontFamily: 'Inter',
                          fontSize: 12,
                          color: dark,
                        ),
                      ),
                      TextButton(
                        onPressed: viewModel.isLoading
                            ? null
                            : () => Navigator.pop(context),
                        style: TextButton.styleFrom(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 4,
                            vertical: 12,
                          ),
                          minimumSize: const Size(40, 44),
                          tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                        ),
                        child: const Text(
                          'Masuk',
                          style: TextStyle(
                            fontFamily: 'Inter',
                            fontSize: 12,
                            fontWeight: FontWeight.bold,
                            color: primaryOrange,
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  OutlineInputBorder _inputBorder(Color color, [double width = 1.2]) {
    return OutlineInputBorder(
      borderRadius: BorderRadius.circular(12),
      borderSide: BorderSide(color: color, width: width),
    );
  }

  Widget _buildInputField({
    required TextEditingController controller,
    required String hintText,
    required IconData icon,
    bool isPassword = false,
    bool obscureText = false,
    VoidCallback? onToggleVisibility,
    TextInputType keyboardType = TextInputType.text,
    TextInputAction textInputAction = TextInputAction.next,
    ValueChanged<String>? onChanged,
    ValueChanged<String>? onSubmitted,
    String? Function(String?)? validator,
  }) {
    return TextFormField(
      controller: controller,
      obscureText: isPassword ? obscureText : false,
      keyboardType: keyboardType,
      textInputAction: textInputAction,
      onChanged: onChanged,
      onFieldSubmitted: onSubmitted,
      style: const TextStyle(fontFamily: 'Inter', fontSize: 13, color: dark),
      validator: validator,
      decoration: InputDecoration(
        hintText: hintText,
        hintStyle: const TextStyle(
          fontFamily: 'Inter',
          fontSize: 13,
          color: grey,
        ),
        prefixIcon: Icon(icon, color: WkmColors.orange, size: 19),
        filled: true,
        fillColor: Colors.white,
        errorStyle: const TextStyle(
          fontFamily: 'Inter',
          fontSize: 11,
          color: WkmColors.danger,
        ),
        suffixIcon: isPassword
            ? IconButton(
                icon: Icon(
                  obscureText
                      ? Icons.visibility_off_outlined
                      : Icons.visibility_outlined,
                  color: grey,
                  size: 18,
                ),
                onPressed: onToggleVisibility,
              )
            : null,
        enabledBorder: _inputBorder(WkmColors.orange),
        focusedBorder: _inputBorder(WkmColors.orange, 1.5),
        errorBorder: _inputBorder(WkmColors.danger),
        focusedErrorBorder: _inputBorder(WkmColors.danger, 1.5),
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 14,
          vertical: 12,
        ),
      ),
    );
  }
}

class _PasswordRulesChecklist extends StatelessWidget {
  final String password;

  const _PasswordRulesChecklist({required this.password});

  @override
  Widget build(BuildContext context) {
    final rules = <(String, bool)>[
      ('Minimal 8 karakter', AuthValidators.hasMinLength(password)),
      ('Huruf besar (A-Z)', AuthValidators.hasUpperCase(password)),
      ('Huruf kecil (a-z)', AuthValidators.hasLowerCase(password)),
      ('Angka (0-9)', AuthValidators.hasDigit(password)),
      ('Simbol (!@#-_ dll)', AuthValidators.hasSymbol(password)),
      ('Tanpa spasi', AuthValidators.hasNoSpaces(password)),
    ];

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: WkmColors.border),
      ),
      child: Wrap(
        spacing: 12,
        runSpacing: 6,
        children: rules
            .map(
              (rule) => Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    Icons.check_circle,
                    size: 14,
                    color: rule.$2 ? WkmColors.success : WkmColors.disabled,
                  ),
                  const SizedBox(width: 4),
                  Text(
                    rule.$1,
                    style: TextStyle(
                      fontFamily: 'Inter',
                      fontSize: 10.5,
                      color: rule.$2 ? WkmColors.dark : WkmColors.muted,
                    ),
                  ),
                ],
              ),
            )
            .toList(),
      ),
    );
  }
}
