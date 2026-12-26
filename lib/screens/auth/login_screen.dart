import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import '../../app/routes/app_routes.dart';
import '../../app/theme/app_colors.dart';
import '../../core/constants/api_constants.dart';
import '../../core/constants/app_constants.dart';
import '../../core/network/api_client.dart';
import '../../core/widgets/app_header.dart';
import '../../providers/auth_provider.dart';
import '../../providers/employee_provider.dart';
import '../../widgets/custom_button.dart';

class LoginScreen extends StatefulWidget {
  final AuthProvider? authProvider;
  final EmployeeProvider? employeeProvider;

  const LoginScreen({
    super.key,
    this.authProvider,
    this.employeeProvider,
  });

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _emailController = TextEditingController(text: AppConstants.defaultEmail);
  final _passwordController = TextEditingController(text: 'password123');
  bool _obscurePassword = true;
  bool _isLoading = false;

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _handleLogin() async {
    final email = _emailController.text.trim();
    final password = _passwordController.text;
    if (email.isEmpty || password.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Enter your email address and password.'),
          backgroundColor: Color(0xFFDC2626),
          behavior: SnackBarBehavior.floating,
        ),
      );
      return;
    }

    setState(() => _isLoading = true);
    if (widget.authProvider != null) {
      final success = await widget.authProvider!.login(email, password);
      if (!mounted) return;
      if (success) {
        await widget.employeeProvider?.syncAll(
          currentUserId: widget.authProvider!.currentUser?.id,
        );
        if (!mounted) return;
        setState(() => _isLoading = false);
        Navigator.of(context).pushReplacementNamed(AppRoutes.dashboard);
      } else {
        setState(() => _isLoading = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              widget.authProvider!.errorMessage ??
                  'Sign in failed. Check your credentials.',
            ),
            backgroundColor: const Color(0xFFDC2626),
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
      return;
    }

    await Future.delayed(const Duration(milliseconds: 600));
    if (mounted) {
      setState(() => _isLoading = false);
      Navigator.of(context).pushReplacementNamed(AppRoutes.dashboard);
    }
  }

  void _showSupportDialog() {
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        insetPadding: EdgeInsets.symmetric(horizontal: 20.w, vertical: 24.h),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16.r)),
        title: Text(
          'Contact Support',
          style: TextStyle(fontSize: 18.sp, fontWeight: FontWeight.w700),
        ),
        content: SingleChildScrollView(
          child: Text(
            'Need help signing in?\n\nEmail: support@valupro.in\nPhone: +91 98400 11003\n\nServer: ${ApiClient.instance.baseUrl}',
            style: TextStyle(fontSize: 14.sp, height: 1.5),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () {
              Navigator.of(ctx).pop();
              _showServerConfigDialog();
            },
            child: Text('Server URL', style: TextStyle(fontSize: 13.5.sp)),
          ),
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: Text('Close', style: TextStyle(fontSize: 13.5.sp)),
          ),
        ],
      ),
    );
  }

  void _showServerConfigDialog() {
    final controller = TextEditingController(text: ApiClient.instance.baseUrl);
    String? statusMessage;
    bool statusOk = false;
    bool testing = false;

    showDialog<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          insetPadding: EdgeInsets.symmetric(horizontal: 18.w, vertical: 24.h),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16.r)),
          title: Text(
            'Backend Server URL',
            style: TextStyle(fontSize: 17.sp, fontWeight: FontWeight.w700),
          ),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                TextField(
                  controller: controller,
                  keyboardType: TextInputType.url,
                  style: TextStyle(fontSize: 13.sp),
                  decoration: InputDecoration(
                    labelText: 'API Base URL (/api/v1)',
                    hintText: 'http://192.168.1.38:2030/api/v1',
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(10.r),
                    ),
                  ),
                ),
                SizedBox(height: 10.h),
                Wrap(
                  spacing: 6.w,
                  runSpacing: 6.h,
                  children: [
                    ActionChip(
                      label: Text('LAN IP', style: TextStyle(fontSize: 11.sp)),
                      onPressed: () => controller.text =
                          'http://192.168.1.38:2030/api/v1',
                    ),
                    ActionChip(
                      label: Text('USB Local', style: TextStyle(fontSize: 11.sp)),
                      onPressed: () => controller.text =
                          'http://127.0.0.1:2030/api/v1',
                    ),
                    ActionChip(
                      label: Text('Emulator', style: TextStyle(fontSize: 11.sp)),
                      onPressed: () => controller.text =
                          'http://10.0.2.2:2030/api/v1',
                    ),
                  ],
                ),
                if (statusMessage != null) ...[
                  SizedBox(height: 10.h),
                  Text(
                    statusMessage!,
                    style: TextStyle(
                      fontSize: 12.sp,
                      fontWeight: FontWeight.w600,
                      color: statusOk ? AppColors.completedGreen : AppColors.reworkRed,
                    ),
                  ),
                ],
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: testing
                  ? null
                  : () async {
                      setDialogState(() => testing = true);
                      final ok = await ApiClient.instance.testHealth(
                        controller.text.trim(),
                      );
                      setDialogState(() {
                        testing = false;
                        statusOk = ok;
                        statusMessage = ok
                            ? '✓ Connected to backend server'
                            : '✕ Could not reach server at that URL';
                      });
                    },
              child: Text(
                testing ? 'Testing...' : 'Test',
                style: TextStyle(fontSize: 13.sp),
              ),
            ),
            TextButton(
              onPressed: () async {
                await ApiClient.instance.setCustomBaseUrl(null);
                controller.text = ApiConstants.baseUrl;
                if (ctx.mounted) Navigator.of(ctx).pop();
              },
              child: Text('Reset', style: TextStyle(fontSize: 13.sp)),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF1D4ED8),
                foregroundColor: Colors.white,
              ),
              onPressed: () async {
                await ApiClient.instance.setCustomBaseUrl(controller.text);
                if (ctx.mounted) Navigator.of(ctx).pop();
              },
              child: Text('Save', style: TextStyle(fontSize: 13.sp)),
            ),
          ],
        ),
      ),
    );
  }

  InputDecoration _buildFieldDecoration({
    required String hintText,
    required IconData prefixIcon,
    required bool isDark,
    Widget? suffixIcon,
  }) {
    final borderColor = isDark ? AppColors.darkBorder : const Color(0xFFD0D7E2);
    final fillColor = isDark ? AppColors.darkSurfaceMuted : Colors.white;
    final iconColor = isDark ? AppColors.darkTextMuted : const Color(0xFF94A3B8);

    return InputDecoration(
      hintText: hintText,
      hintStyle: TextStyle(
        color: iconColor,
        fontSize: 14.sp,
        fontWeight: FontWeight.w400,
      ),
      filled: true,
      fillColor: fillColor,
      prefixIcon: Padding(
        padding: EdgeInsets.only(left: 14.w, right: 10.w),
        child: Icon(prefixIcon, color: iconColor, size: 20.sp),
      ),
      prefixIconConstraints: BoxConstraints(minWidth: 44.w, minHeight: 46.h),
      suffixIcon: suffixIcon,
      contentPadding: EdgeInsets.symmetric(horizontal: 14.w, vertical: 14.h),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12.r),
        borderSide: BorderSide(color: borderColor, width: 1),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12.r),
        borderSide: BorderSide(color: borderColor, width: 1),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12.r),
        borderSide: const BorderSide(color: Color(0xFF1D4ED8), width: 1.5),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final primaryText = isDark ? Colors.white : const Color(0xFF1E293B);
    final mutedText = isDark ? AppColors.darkTextMuted : const Color(0xFF64748B);

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: Scaffold(
        backgroundColor: isDark ? AppColors.darkScaffold : const Color(0xFFF4F7FC),
        body: Stack(
          children: [
            // Layered blue wave hero background & subtle bottom wave
            Positioned.fill(
              child: CustomPaint(
                painter: _LoginBackgroundPainter(isDark: isDark),
              ),
            ),
            SafeArea(
              child: LayoutBuilder(
                builder: (context, constraints) {
                  return SingleChildScrollView(
                    physics: const ClampingScrollPhysics(),
                    padding: EdgeInsets.symmetric(horizontal: 20.w, vertical: 16.h),
                    child: ConstrainedBox(
                      constraints: BoxConstraints(
                        minHeight: (constraints.maxHeight - 32.h).clamp(0.0, double.infinity),
                      ),
                      child: Center(
                        child: ConstrainedBox(
                          constraints: BoxConstraints(maxWidth: 420.w),
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              SizedBox(height: 12.h),
                              // Brand Logo & App Name on blue hero background
                              const YaBrandLogo(size: 72),
                              SizedBox(height: 18.h),
                              Text(
                                'YA Valuation & Reports',
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                  fontSize: 22.sp,
                                  fontWeight: FontWeight.w700,
                                  color: Colors.white,
                                  letterSpacing: -0.2,
                                ),
                              ),
                              SizedBox(height: 6.h),
                              Text(
                                'Sign in to access your field tasks',
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                  fontSize: 13.5.sp,
                                  fontWeight: FontWeight.w400,
                                  color: const Color(0xFFE0EAFF),
                                ),
                              ),
                              SizedBox(height: 28.h),

                              // Floating White Sign In Card
                              Container(
                                width: double.infinity,
                                padding: EdgeInsets.fromLTRB(22.w, 26.h, 22.w, 22.h),
                                decoration: BoxDecoration(
                                  color: isDark ? AppColors.darkCard : Colors.white,
                                  borderRadius: BorderRadius.circular(22.r),
                                  border: isDark
                                      ? Border.all(color: AppColors.darkBorder)
                                      : null,
                                  boxShadow: isDark
                                      ? const [
                                          BoxShadow(
                                            color: Color.fromRGBO(0, 0, 0, 0.35),
                                            blurRadius: 24,
                                            offset: Offset(0, 12),
                                          ),
                                        ]
                                      : const [
                                          BoxShadow(
                                            color: Color.fromRGBO(15, 23, 42, 0.10),
                                            blurRadius: 30,
                                            offset: Offset(0, 12),
                                          ),
                                          BoxShadow(
                                            color: Color.fromRGBO(15, 23, 42, 0.04),
                                            blurRadius: 8,
                                            offset: Offset(0, 2),
                                          ),
                                        ],
                                ),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.stretch,
                                  children: [
                                    Text(
                                      'Sign In',
                                      textAlign: TextAlign.center,
                                      style: TextStyle(
                                        fontSize: 23.sp,
                                        fontWeight: FontWeight.w800,
                                        color: primaryText,
                                        letterSpacing: -0.3,
                                      ),
                                    ),
                                    SizedBox(height: 6.h),
                                    Text(
                                      'Enter your credentials to access your account.',
                                      textAlign: TextAlign.center,
                                      style: TextStyle(
                                        fontSize: 12.8.sp,
                                        fontWeight: FontWeight.w400,
                                        color: mutedText,
                                      ),
                                    ),
                                    SizedBox(height: 24.h),

                                    // Email Address Field
                                    Text(
                                      'Email address',
                                      style: TextStyle(
                                        fontSize: 13.sp,
                                        fontWeight: FontWeight.w600,
                                        color: primaryText,
                                      ),
                                    ),
                                    SizedBox(height: 7.h),
                                    TextFormField(
                                      controller: _emailController,
                                      keyboardType: TextInputType.emailAddress,
                                      textInputAction: TextInputAction.next,
                                      style: TextStyle(
                                        fontSize: 14.5.sp,
                                        color: primaryText,
                                        fontWeight: FontWeight.w400,
                                      ),
                                      decoration: _buildFieldDecoration(
                                        hintText: 'Enter your email',
                                        prefixIcon: Icons.mail_outline_rounded,
                                        isDark: isDark,
                                      ),
                                    ),
                                    SizedBox(height: 18.h),

                                    // Password Field
                                    Text(
                                      'Password',
                                      style: TextStyle(
                                        fontSize: 13.sp,
                                        fontWeight: FontWeight.w600,
                                        color: primaryText,
                                      ),
                                    ),
                                    SizedBox(height: 7.h),
                                    TextFormField(
                                      controller: _passwordController,
                                      obscureText: _obscurePassword,
                                      textInputAction: TextInputAction.done,
                                      onFieldSubmitted: (_) => _handleLogin(),
                                      style: TextStyle(
                                        fontSize: 14.5.sp,
                                        color: primaryText,
                                        letterSpacing: _obscurePassword ? 1.5 : 0,
                                      ),
                                      decoration: _buildFieldDecoration(
                                        hintText: 'Enter your password',
                                        prefixIcon: Icons.lock_outline_rounded,
                                        isDark: isDark,
                                        suffixIcon: IconButton(
                                          icon: Icon(
                                            _obscurePassword
                                                ? Icons.visibility_off_outlined
                                                : Icons.visibility_outlined,
                                            color: isDark
                                                ? AppColors.darkTextMuted
                                                : const Color(0xFF94A3B8),
                                            size: 20.sp,
                                          ),
                                          onPressed: () => setState(
                                            () => _obscurePassword = !_obscurePassword,
                                          ),
                                        ),
                                      ),
                                    ),
                                    SizedBox(height: 10.h),

                                    // Forgot Password
                                    Align(
                                      alignment: Alignment.centerRight,
                                      child: TextButton(
                                        onPressed: () {
                                          Navigator.of(context).pushNamed(
                                            AppRoutes.forgotPassword,
                                          );
                                        },
                                        style: TextButton.styleFrom(
                                          padding: EdgeInsets.symmetric(
                                            horizontal: 4.w,
                                            vertical: 4.h,
                                          ),
                                          minimumSize: Size.zero,
                                          tapTargetSize:
                                              MaterialTapTargetSize.shrinkWrap,
                                        ),
                                        child: Text(
                                          'Forgot password?',
                                          style: TextStyle(
                                            color: isDark
                                                ? AppColors.primaryLight
                                                : const Color(0xFF1D4ED8),
                                            fontSize: 13.sp,
                                            fontWeight: FontWeight.w600,
                                          ),
                                        ),
                                      ),
                                    ),
                                    SizedBox(height: 20.h),

                                    // Pill-shaped Sign In Button
                                    Container(
                                      decoration: BoxDecoration(
                                        borderRadius: BorderRadius.circular(26.r),
                                        boxShadow: const [
                                          BoxShadow(
                                            color: Color.fromRGBO(29, 78, 216, 0.28),
                                            blurRadius: 12,
                                            offset: Offset(0, 4),
                                          ),
                                        ],
                                      ),
                                      child: CustomButton(
                                        text: 'Sign In',
                                        isLoading: _isLoading,
                                        onPressed: _handleLogin,
                                        height: 50,
                                        borderRadius: 26,
                                        backgroundColor: const Color(0xFF1D4ED8),
                                      ),
                                    ),
                                    SizedBox(height: 18.h),

                                    // Support Footer inside Card
                                    Center(
                                      child: InkWell(
                                        borderRadius: BorderRadius.circular(8.r),
                                        onTap: _showSupportDialog,
                                        child: Padding(
                                          padding: EdgeInsets.symmetric(
                                            horizontal: 8.w,
                                            vertical: 4.h,
                                          ),
                                          child: Text(
                                            'Need help? Contact support',
                                            textAlign: TextAlign.center,
                                            style: TextStyle(
                                              fontSize: 12.5.sp,
                                              fontWeight: FontWeight.w400,
                                              color: mutedText,
                                            ),
                                          ),
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              SizedBox(height: 16.h),
                            ],
                          ),
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _LoginBackgroundPainter extends CustomPainter {
  final bool isDark;

  const _LoginBackgroundPainter({required this.isDark});

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;

    // 1. Base light/dark canvas
    final basePaint = Paint()
      ..color = isDark ? AppColors.darkScaffold : const Color(0xFFF4F7FC);
    canvas.drawRect(Offset.zero & size, basePaint);

    // 2. Subtle bottom pale-blue wave (matching screenshot bottom area)
    final bottomWavePath = Path()
      ..moveTo(0, h * 0.87)
      ..quadraticBezierTo(w * 0.35, h * 0.82, w * 0.7, h * 0.88)
      ..quadraticBezierTo(w * 0.88, h * 0.91, w, h * 0.86)
      ..lineTo(w, h)
      ..lineTo(0, h)
      ..close();
    final bottomWavePaint = Paint()
      ..color = isDark
          ? const Color.fromRGBO(30, 58, 138, 0.16)
          : const Color(0xFFE9F0FB);
    canvas.drawPath(bottomWavePath, bottomWavePaint);

    // 3. Top royal-blue curved hero region
    final heroPath = Path()
      ..moveTo(0, 0)
      ..lineTo(w, 0)
      ..lineTo(w, h * 0.45)
      ..quadraticBezierTo(w * 0.60, h * 0.43, 0, h * 0.39)
      ..close();

    final heroPaint = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: isDark
            ? const [Color(0xFF1E3A8A), Color(0xFF172554)]
            : const [Color(0xFF2053DE), Color(0xFF1442C2)],
      ).createShader(Rect.fromLTWH(0, 0, w, h * 0.48));
    canvas.drawPath(heroPath, heroPaint);

    // Clip decorative internal waves to the blue hero shape
    canvas.save();
    canvas.clipPath(heroPath);

    // Subtle lighter curved highlight on top-left
    final topLeftWave = Path()
      ..moveTo(0, 0)
      ..lineTo(w * 0.36, 0)
      ..quadraticBezierTo(w * 0.20, h * 0.16, w * 0.45, h * 0.28)
      ..quadraticBezierTo(w * 0.25, h * 0.38, 0, h * 0.34)
      ..close();
    canvas.drawPath(
      topLeftWave,
      Paint()
        ..color = isDark
            ? const Color.fromRGBO(59, 130, 246, 0.12)
            : const Color.fromRGBO(255, 255, 255, 0.06),
    );

    // Subtle deeper organic curve on middle-right
    final rightWave = Path()
      ..moveTo(w * 0.42, h * 0.45)
      ..quadraticBezierTo(w * 0.34, h * 0.22, w * 0.66, h * 0.18)
      ..quadraticBezierTo(w * 0.86, h * 0.16, w, h * 0.20)
      ..lineTo(w, h * 0.48)
      ..close();
    canvas.drawPath(
      rightWave,
      Paint()
        ..color = isDark
            ? const Color.fromRGBO(15, 23, 42, 0.25)
            : const Color.fromRGBO(13, 46, 148, 0.22),
    );

    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _LoginBackgroundPainter oldDelegate) {
    return oldDelegate.isDark != isDark;
  }
}
