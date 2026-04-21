import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../routes/app_routes.dart';
import '../../services/auth_service.dart';
import '../../services/stay_session.dart';
import './widgets/otp_digit_box_widget.dart';
import './widgets/resend_timer_widget.dart';

import 'otp_autofill_stub.dart' if (dart.library.io) 'otp_autofill_mobile.dart';

class OtpVerificationScreen extends StatefulWidget {
  const OtpVerificationScreen({super.key});

  @override
  State<OtpVerificationScreen> createState() => _OtpVerificationScreenState();
}

class _OtpVerificationScreenState extends State<OtpVerificationScreen>
    with SingleTickerProviderStateMixin {
  String _phoneNumber = '';
  bool _argumentsLoaded = false;

  final List<TextEditingController> _controllers = List.generate(
    6,
    (_) => TextEditingController(),
  );
  final List<FocusNode> _focusNodes = List.generate(6, (_) => FocusNode());
  final GlobalKey<ResendTimerWidgetState> _timerKey = GlobalKey();

  bool _isLoading = false;
  bool _hasError = false;
  String? _errorMessage;

  late final AnimationController _animController;
  late final Animation<double> _fadeAnim;

  @override
  void initState() {
    super.initState();
    _animController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 600),
    );
    _fadeAnim = CurvedAnimation(parent: _animController, curve: Curves.easeOut);
    _animController.forward();

    for (int i = 0; i < 6; i++) {
      final idx = i;
      _controllers[i].addListener(() => _onDigitChanged(idx));
    }

    if (!kIsWeb) {
      initSmsAutofill((otp) {
        if (mounted && otp.length == 6) _fillOtp(otp);
      });
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_argumentsLoaded) {
      _phoneNumber =
          ModalRoute.of(context)?.settings.arguments as String? ?? '';
      _argumentsLoaded = true;
    }
  }

  @override
  void dispose() {
    for (final c in _controllers) {
      c.dispose();
    }
    for (final f in _focusNodes) {
      f.dispose();
    }
    _animController.dispose();
    if (!kIsWeb) disposeSmsAutofill();
    super.dispose();
  }

  void _onDigitChanged(int index) {
    final text = _controllers[index].text;
    if (text.length == 1 && index < 5) {
      _focusNodes[index + 1].requestFocus();
    }
    setState(() {
      _hasError = false;
      _errorMessage = null;
    });
  }

  void _fillOtp(String otp) {
    for (int i = 0; i < 6 && i < otp.length; i++) {
      _controllers[i].text = otp[i];
    }
    setState(() {});
    Future.delayed(const Duration(milliseconds: 300), () {
      if (mounted && _isOtpComplete) _verifyOtp();
    });
  }

  bool get _isOtpComplete =>
      _controllers.every((c) => c.text.trim().isNotEmpty);
  String get _otpCode => _controllers.map((c) => c.text.trim()).join();

  String get _maskedPhone {
    if (_phoneNumber.length < 6) return _phoneNumber;
    final visible = _phoneNumber.substring(_phoneNumber.length - 4);
    return '${_phoneNumber.substring(0, _phoneNumber.length - 7)}***$visible';
  }

  Future<void> _verifyOtp() async {
    if (!_isOtpComplete) {
      setState(() {
        _hasError = true;
        _errorMessage = 'Please enter all 6 digits';
      });
      return;
    }

    setState(() {
      _isLoading = true;
      _hasError = false;
      _errorMessage = null;
    });

    try {
      // 1. Verify OTP
      await AuthService.instance.verifyOtp(
        phoneNumber: _phoneNumber,
        otpCode: _otpCode,
      );

      // 2. Load full session (upsert user + check active stay + load hotel)
      await StaySession.instance.load(_phoneNumber);

      if (!mounted) return;

      // 3. Redirect based on active stay
      if (StaySession.instance.hasActiveStay &&
          StaySession.instance.hotel != null) {
        Navigator.pushNamedAndRemoveUntil(
          context,
          AppRoutes.hotelDetails,
          (route) => false,
          arguments: StaySession.instance.hotel,
        );
      } else {
        Navigator.pushNamedAndRemoveUntil(
          context,
          AppRoutes.mainNav,
          (route) => false,
        );
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _hasError = true;
          _errorMessage = _friendlyError(e.toString());
          _isLoading = false;
        });
        for (final c in _controllers) {
          c.clear();
        }
        _focusNodes[0].requestFocus();
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _resendOtp() async {
    try {
      await AuthService.instance.sendOtp(_phoneNumber);
    } catch (_) {}
  }

  String _friendlyError(String raw) {
    if (raw.contains('expired') || raw.contains('invalid')) {
      return 'Invalid or expired OTP. Please try again.';
    }
    if (raw.contains('rate') || raw.contains('too many')) {
      return 'Too many attempts. Please wait.';
    }
    return 'Verification failed. Please try again.';
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF0A0A0A),
      appBar: AppBar(
        backgroundColor: const Color(0xFF0A0A0A),
        elevation: 0,
        surfaceTintColor: Colors.transparent,
        leading: IconButton(
          icon: Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              color: const Color(0xFF1A1A1A),
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: const Color(0xFF2A2A2A)),
            ),
            child: const Icon(
              Icons.arrow_back_ios_new_rounded,
              color: Colors.white,
              size: 16,
            ),
          ),
          onPressed: () => Navigator.pop(context),
        ),
      ),
      body: SafeArea(
        child: FadeTransition(
          opacity: _fadeAnim,
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 28),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const SizedBox(height: 12),
                _buildHeader(),
                const SizedBox(height: 40),
                _buildOtpRow(),
                if (_errorMessage != null) ...[
                  const SizedBox(height: 12),
                  Text(
                    _errorMessage!,
                    style: GoogleFonts.dmSans(
                      fontSize: 13,
                      color: const Color(0xFFE50914),
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ],
                const SizedBox(height: 32),
                _buildVerifyButton(),
                const SizedBox(height: 24),
                Center(
                  child: ResendTimerWidget(
                    key: _timerKey,
                    onResend: _resendOtp,
                  ),
                ),
                const SizedBox(height: 40),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildHeader() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: 52,
          height: 52,
          decoration: BoxDecoration(
            color: const Color(0xFFE50914).withValues(alpha: 0.12),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: const Color(0xFFE50914).withValues(alpha: 0.25),
            ),
          ),
          child: const Icon(
            Icons.lock_outline_rounded,
            color: Color(0xFFE50914),
            size: 26,
          ),
        ),
        const SizedBox(height: 22),
        Text(
          'Verify your\nnumber',
          style: GoogleFonts.dmSans(
            fontSize: 30,
            fontWeight: FontWeight.w700,
            color: Colors.white,
            height: 1.2,
            letterSpacing: -0.5,
          ),
        ),
        const SizedBox(height: 10),
        RichText(
          text: TextSpan(
            style: GoogleFonts.dmSans(
              fontSize: 14,
              color: const Color(0xFF999999),
            ),
            children: [
              const TextSpan(text: 'Enter the 6-digit code sent to '),
              TextSpan(
                text: _maskedPhone,
                style: GoogleFonts.dmSans(
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                  color: const Color(0xFFE50914),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildOtpRow() {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: List.generate(
        6,
        (i) => OtpDigitBoxWidget(
          controller: _controllers[i],
          focusNode: _focusNodes[i],
          isFilled: _controllers[i].text.isNotEmpty,
          hasError: _hasError,
        ),
      ),
    );
  }

  Widget _buildVerifyButton() {
    return SizedBox(
      width: double.infinity,
      height: 56,
      child: ElevatedButton(
        onPressed: _isLoading ? null : _verifyOtp,
        style: ElevatedButton.styleFrom(
          backgroundColor: const Color(0xFFE50914),
          disabledBackgroundColor: const Color(
            0xFFE50914,
          ).withValues(alpha: 0.5),
          foregroundColor: Colors.white,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
          elevation: 0,
        ),
        child: _isLoading
            ? const SizedBox(
                width: 22,
                height: 22,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                ),
              )
            : Text(
                'Verify & Continue',
                style: GoogleFonts.dmSans(
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                  color: Colors.white,
                ),
              ),
      ),
    );
  }
}
