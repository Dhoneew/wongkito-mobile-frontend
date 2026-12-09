import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../theme/wkm_style.dart';
import '../models/auth_models.dart';
import '../repositories/auth_repository.dart';
import '../viewmodels/auth_viewmodel.dart';
import 'login_page.dart';

// ==========================================
// STEP 1: LUPA PASSWORD (MINTA KODE OTP)
// ==========================================
class ForgotPasswordPage extends StatefulWidget {
  final AuthRepository? repository;

  const ForgotPasswordPage({super.key, this.repository});

  @override
  State<ForgotPasswordPage> createState() => _ForgotPasswordPageState();
}

class _ForgotPasswordPageState extends State<ForgotPasswordPage> {
  static const Color orange = WkmColors.orange;
  static const Color dark = WkmColors.dark;
  static const Color bg = WkmColors.background;
  static const Color grey = WkmColors.muted;

  final _emailController = TextEditingController();
  final _formKey = GlobalKey<FormState>();

  late final AuthViewModel viewModel;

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
    _emailController.dispose();
    super.dispose();
  }

  Future<void> _sendOtp() async {
    if (viewModel.isLoading) return;
    if (!_formKey.currentState!.validate()) return;

    FocusScope.of(context).unfocus();

    final email = _emailController.text.trim();
    final success = await viewModel.requestPasswordResetOtp(email);

    if (!mounted) return;

    if (!success) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            viewModel.errorMessage ?? 'Gagal mengirim kode OTP.',
          ),
          backgroundColor: WkmColors.danger,
        ),
      );
      return;
    }

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          viewModel.successMessage ??
              'Jika email terdaftar, kode OTP reset password telah dikirim.',
        ),
        backgroundColor: WkmColors.success,
      ),
    );

    // Hanya meneruskan devOtp saat debug mode dan backend mengirimkannya.
    final devOtpForDebug = kDebugMode ? viewModel.devOtp : null;

    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => ResetPasswordPage(
          email: email,
          devOtpHint: devOtpForDebug,
          repository: widget.repository,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: bg,
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0.5,
        leading: wkmBackButton(() => Navigator.pop(context)),
        titleSpacing: 0,
        title: const Text(
          'Lupa Password',
          style: TextStyle(
            fontFamily: 'Poppins',
            fontSize: 16,
            fontWeight: FontWeight.bold,
            color: dark,
          ),
        ),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 28),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                const SizedBox(height: 10),
                const Text(
                  'Masukkan email akunmu untuk\nmenerima kode OTP reset password.',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontFamily: 'Inter',
                    fontSize: 13,
                    color: grey,
                    height: 1.4,
                  ),
                ),
                const SizedBox(height: 32),
                TextFormField(
                  controller: _emailController,
                  keyboardType: TextInputType.emailAddress,
                  textInputAction: TextInputAction.done,
                  onFieldSubmitted: (_) => _sendOtp(),
                  style: const TextStyle(
                    fontFamily: 'Inter',
                    fontSize: 13,
                    color: dark,
                  ),
                  validator: (val) => viewModel.validateEmail(val ?? ''),
                  decoration: InputDecoration(
                    hintText: 'Email',
                    hintStyle: const TextStyle(
                      fontFamily: 'Inter',
                      fontSize: 13,
                      color: WkmColors.muted,
                    ),
                    prefixIcon: const Icon(
                      Icons.email,
                      color: WkmColors.orange,
                      size: 20,
                    ),
                    filled: true,
                    fillColor: Colors.white,
                    errorStyle: const TextStyle(
                      fontFamily: 'Inter',
                      fontSize: 11,
                      color: WkmColors.danger,
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: const BorderSide(
                        color: WkmColors.orange,
                        width: 1.2,
                      ),
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: const BorderSide(
                        color: WkmColors.orange,
                        width: 1.5,
                      ),
                    ),
                    errorBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: const BorderSide(
                        color: WkmColors.danger,
                        width: 1.2,
                      ),
                    ),
                    focusedErrorBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: const BorderSide(
                        color: WkmColors.danger,
                        width: 1.5,
                      ),
                    ),
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 13,
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                wkmPrimaryButton(
                  label: 'Kirim Kode OTP',
                  onPressed: _sendOtp,
                  loading: viewModel.isLoading,
                  height: 48,
                ),
                const SizedBox(height: 48),
                Container(
                  width: 170,
                  height: 170,
                  decoration: const BoxDecoration(
                    color: WkmColors.softOrange,
                    shape: BoxShape.circle,
                  ),
                  child: Center(
                    child: Container(
                      width: 90,
                      height: 60,
                      decoration: BoxDecoration(
                        color: orange,
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: CustomPaint(
                        size: const Size(90, 60),
                        painter: _EnvelopePainter(),
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 20),
                const Text(
                  'Kami akan mengirimkan kode OTP 6 digit\nuntuk mereset password kamu',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontFamily: 'Inter',
                    fontSize: 12,
                    color: grey,
                    height: 1.4,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

// ==========================================
// STEP 2: RESET PASSWORD (OTP + PASSWORD BARU)
// ==========================================
class ResetPasswordPage extends StatefulWidget {
  final String email;

  /// Hanya tampil pada mode development jika backend mengembalikan `devOtp`.
  final String? devOtpHint;
  final AuthRepository? repository;

  const ResetPasswordPage({
    super.key,
    required this.email,
    this.devOtpHint,
    this.repository,
  });

  @override
  State<ResetPasswordPage> createState() => _ResetPasswordPageState();
}

class _ResetPasswordPageState extends State<ResetPasswordPage> {
  static const Color dark = WkmColors.dark;
  static const Color bg = WkmColors.background;
  static const Color grey = WkmColors.muted;

  final _otpController = TextEditingController();
  final _passwordController = TextEditingController();
  final _confirmController = TextEditingController();
  final _resetFormKey = GlobalKey<FormState>();

  late final AuthViewModel viewModel;

  bool _obscurePassword = true;
  bool _obscureConfirm = true;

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
    _otpController.dispose();
    _passwordController.dispose();
    _confirmController.dispose();
    super.dispose();
  }

  bool get _isConfirmed => viewModel.passwordsMatch(
        _passwordController.text,
        _confirmController.text,
      );

  Future<void> _savePassword() async {
    if (viewModel.isLoading) return;
    FocusScope.of(context).unfocus();

    if (!(_resetFormKey.currentState?.validate() ?? false)) return;
    if (!viewModel.isPasswordStrong(_passwordController.text)) return;
    if (!_isConfirmed) return;

    final success = await viewModel.resetPassword(
      email: widget.email,
      otpCode: _otpController.text,
      newPassword: _passwordController.text,
    );

    if (!mounted) return;

    if (!success) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(viewModel.errorMessage ?? 'Gagal mereset password.'),
          backgroundColor: WkmColors.danger,
        ),
      );
      return;
    }

    Navigator.pushReplacement(
      context,
      MaterialPageRoute(
        builder: (_) => ResetSuccessPage(
          message: viewModel.successMessage,
          repository: widget.repository,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final pwd = _passwordController.text;

    return Scaffold(
      backgroundColor: bg,
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0.5,
        leading: wkmBackButton(() => Navigator.pop(context)),
        titleSpacing: 0,
        title: const Text(
          'Reset Password',
          style: TextStyle(
            fontFamily: 'Poppins',
            fontSize: 16,
            fontWeight: FontWeight.bold,
            color: dark,
          ),
        ),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: EdgeInsets.only(
            left: 24,
            right: 24,
            top: 24,
            bottom: 28 + MediaQuery.of(context).viewInsets.bottom,
          ),
          child: Form(
            key: _resetFormKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Masukkan kode OTP 6 digit untuk ${widget.email} beserta kata sandi baru.',
                  style: const TextStyle(
                    fontFamily: 'Inter',
                    fontSize: 12.5,
                    color: grey,
                    height: 1.4,
                  ),
                ),

                if (kDebugMode &&
                    widget.devOtpHint != null &&
                    widget.devOtpHint!.isNotEmpty) ...[
                  const SizedBox(height: 12),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: WkmColors.softOrange,
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: WkmColors.orange),
                    ),
                    child: Text(
                      'Mode pengembangan: OTP dari server adalah ${widget.devOtpHint}',
                      style: const TextStyle(
                        fontFamily: 'Inter',
                        fontSize: 11.5,
                        fontWeight: FontWeight.w600,
                        color: dark,
                      ),
                    ),
                  ),
                ],

                const SizedBox(height: 18),

                // INPUT 1: KODE OTP 6 DIGIT
                TextFormField(
                  controller: _otpController,
                  keyboardType: TextInputType.number,
                  inputFormatters: [
                    FilteringTextInputFormatter.digitsOnly,
                    LengthLimitingTextInputFormatter(6),
                  ],
                  textInputAction: TextInputAction.next,
                  style: const TextStyle(
                    fontFamily: 'Inter',
                    fontSize: 14,
                    letterSpacing: 4,
                    fontWeight: FontWeight.w600,
                    color: dark,
                  ),
                  validator: (val) => viewModel.validateOtp(val ?? ''),
                  decoration: InputDecoration(
                    hintText: 'Kode OTP (6 digit)',
                    hintStyle: const TextStyle(
                      fontFamily: 'Inter',
                      fontSize: 13,
                      letterSpacing: 0,
                      color: WkmColors.muted,
                    ),
                    prefixIcon: const Icon(
                      Icons.pin_outlined,
                      color: WkmColors.orange,
                      size: 20,
                    ),
                    filled: true,
                    fillColor: Colors.white,
                    errorStyle: const TextStyle(
                      fontFamily: 'Inter',
                      fontSize: 11,
                      color: WkmColors.danger,
                    ),
                    enabledBorder: _inputBorder(WkmColors.orange),
                    focusedBorder: _inputBorder(WkmColors.orange, 1.5),
                    errorBorder: _inputBorder(WkmColors.danger),
                    focusedErrorBorder: _inputBorder(WkmColors.danger, 1.5),
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 13,
                    ),
                  ),
                ),

                const SizedBox(height: 14),

                // INPUT 2: PASSWORD BARU
                _buildInputField(
                  controller: _passwordController,
                  hintText: 'Password baru',
                  icon: Icons.key,
                  obscureText: _obscurePassword,
                  onToggle: () =>
                      setState(() => _obscurePassword = !_obscurePassword),
                  onChanged: (_) => setState(() {}),
                  validator: (value) =>
                      viewModel.validateStrongPassword(value ?? ''),
                ),

                const SizedBox(height: 14),

                // INPUT 3: KONFIRMASI PASSWORD BARU
                _buildInputField(
                  controller: _confirmController,
                  hintText: 'Konfirmasi password baru',
                  icon: Icons.key,
                  obscureText: _obscureConfirm,
                  textInputAction: TextInputAction.done,
                  onSubmitted: (_) => _savePassword(),
                  onToggle: () =>
                      setState(() => _obscureConfirm = !_obscureConfirm),
                  onChanged: (_) => setState(() {}),
                  validator: (value) {
                    if (value == null || value.isEmpty) {
                      return 'Konfirmasi password wajib diisi';
                    }
                    if (!viewModel.passwordsMatch(
                      _passwordController.text,
                      value,
                    )) {
                      return 'Konfirmasi password tidak cocok';
                    }
                    return null;
                  },
                ),

                const SizedBox(height: 20),

                const Text(
                  'Password harus terdiri dari:',
                  style: TextStyle(
                    fontFamily: 'Inter',
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: grey,
                  ),
                ),

                const SizedBox(height: 10),

                _buildChecklistItem(
                  title: 'Minimal 8 karakter',
                  isValid: AuthValidators.hasMinLength(pwd),
                ),
                const SizedBox(height: 6),
                _buildChecklistItem(
                  title: 'Mengandung huruf besar (A-Z) dan huruf kecil (a-z)',
                  isValid: AuthValidators.hasUpperCase(pwd) &&
                      AuthValidators.hasLowerCase(pwd),
                ),
                const SizedBox(height: 6),
                _buildChecklistItem(
                  title: 'Mengandung angka (0-9) dan simbol (!@#-_)',
                  isValid: AuthValidators.hasDigit(pwd) &&
                      AuthValidators.hasSymbol(pwd),
                ),
                const SizedBox(height: 6),
                _buildChecklistItem(
                  title: 'Tanpa spasi',
                  isValid: pwd.isNotEmpty && AuthValidators.hasNoSpaces(pwd),
                ),
                const SizedBox(height: 6),
                _buildChecklistItem(
                  title: 'Konfirmasi password baru cocok',
                  isValid: _isConfirmed,
                ),

                const SizedBox(height: 32),

                wkmPrimaryButton(
                  label: 'Simpan Password',
                  onPressed: _savePassword,
                  loading: viewModel.isLoading,
                  height: 48,
                ),
              ],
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
    required bool obscureText,
    required VoidCallback onToggle,
    required ValueChanged<String> onChanged,
    TextInputAction textInputAction = TextInputAction.next,
    ValueChanged<String>? onSubmitted,
    String? Function(String?)? validator,
  }) {
    return TextFormField(
      controller: controller,
      obscureText: obscureText,
      onChanged: onChanged,
      validator: validator,
      textInputAction: textInputAction,
      onFieldSubmitted: onSubmitted,
      style: const TextStyle(fontFamily: 'Inter', fontSize: 13, color: dark),
      decoration: InputDecoration(
        hintText: hintText,
        hintStyle: const TextStyle(
          fontFamily: 'Inter',
          fontSize: 13,
          color: WkmColors.muted,
        ),
        prefixIcon: Icon(icon, color: WkmColors.orange, size: 20),
        suffixIcon: IconButton(
          icon: Icon(
            obscureText
                ? Icons.visibility_off_outlined
                : Icons.visibility_outlined,
            color: WkmColors.muted,
            size: 18,
          ),
          onPressed: onToggle,
        ),
        filled: true,
        fillColor: Colors.white,
        errorStyle: const TextStyle(
          fontFamily: 'Inter',
          fontSize: 11,
          color: WkmColors.danger,
        ),
        enabledBorder: _inputBorder(WkmColors.orange),
        focusedBorder: _inputBorder(WkmColors.orange, 1.5),
        errorBorder: _inputBorder(WkmColors.danger),
        focusedErrorBorder: _inputBorder(WkmColors.danger, 1.5),
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 14,
          vertical: 13,
        ),
      ),
    );
  }

  Widget _buildChecklistItem({required String title, required bool isValid}) {
    return Row(
      children: [
        Icon(
          Icons.check_circle,
          size: 18,
          color: isValid ? WkmColors.success : WkmColors.disabled,
        ),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            title,
            style: TextStyle(
              fontFamily: 'Inter',
              fontSize: 11,
              color: isValid ? dark : WkmColors.muted,
              fontWeight: isValid ? FontWeight.w500 : FontWeight.normal,
            ),
          ),
        ),
      ],
    );
  }
}

// ==========================================
// STEP 3: BERHASIL RESET (SUKSES)
// ==========================================
class ResetSuccessPage extends StatelessWidget {
  final String? message;
  final AuthRepository? repository;

  const ResetSuccessPage({super.key, this.message, this.repository});

  static const Color dark = WkmColors.dark;
  static const Color bg = WkmColors.background;
  static const Color grey = WkmColors.muted;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: bg,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 32),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Spacer(flex: 2),
              Container(
                width: 190,
                height: 190,
                decoration: const BoxDecoration(
                  color: WkmColors.successSoft,
                  shape: BoxShape.circle,
                ),
                child: Center(
                  child: Container(
                    width: 130,
                    height: 130,
                    decoration: const BoxDecoration(
                      color: WkmColors.success,
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(
                      Icons.check,
                      color: Colors.white,
                      size: 72,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 32),
              const Text(
                'Password Berhasil Diubah',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontFamily: 'Poppins',
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: dark,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                message ??
                    'Silakan login kembali menggunakan kata sandi baru Anda.',
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontFamily: 'Inter',
                  fontSize: 12,
                  color: grey,
                  height: 1.4,
                ),
              ),
              const Spacer(flex: 3),
              Center(
                child: SizedBox(
                  width: 200,
                  child: wkmPrimaryButton(
                    label: 'Kembali ke Login',
                    onPressed: () {
                      Navigator.of(context).pushAndRemoveUntil(
                        MaterialPageRoute(
                          builder: (_) => LoginPage(repository: repository),
                        ),
                        (route) => false,
                      );
                    },
                  ),
                ),
              ),
              const SizedBox(height: 20),
            ],
          ),
        ),
      ),
    );
  }
}

class _EnvelopePainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paintLine = Paint()
      ..color = Colors.white
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.5
      ..strokeCap = StrokeCap.round;

    final path = Path();
    path.moveTo(4, 4);
    path.lineTo(size.width / 2, size.height * 0.65);
    path.lineTo(size.width - 4, 4);

    canvas.drawPath(path, paintLine);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
