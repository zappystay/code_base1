import 'dart:async';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

class ResendTimerWidget extends StatefulWidget {
  final VoidCallback onResend;

  const ResendTimerWidget({super.key, required this.onResend});

  @override
  State<ResendTimerWidget> createState() => ResendTimerWidgetState();
}

class ResendTimerWidgetState extends State<ResendTimerWidget> {
  int _seconds = 30;
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _startTimer();
  }

  void _startTimer() {
    _timer?.cancel();
    setState(() => _seconds = 30);
    _timer = Timer.periodic(const Duration(seconds: 1), (t) {
      if (!mounted) {
        t.cancel();
        return;
      }
      setState(() {
        if (_seconds > 0) {
          _seconds--;
        } else {
          t.cancel();
        }
      });
    });
  }

  void restart() => _startTimer();

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (_seconds > 0) {
      return RichText(
        text: TextSpan(
          style: GoogleFonts.dmSans(
            fontSize: 14,
            color: const Color(0xFF666666),
          ),
          children: [
            const TextSpan(text: 'Resend OTP in '),
            TextSpan(
              text: '${_seconds}s',
              style: GoogleFonts.dmSans(
                fontSize: 14,
                fontWeight: FontWeight.w700,
                color: const Color(0xFFE50914),
              ),
            ),
          ],
        ),
      );
    }

    return GestureDetector(
      onTap: () {
        _startTimer();
        widget.onResend();
      },
      child: Text(
        'Resend OTP',
        style: GoogleFonts.dmSans(
          fontSize: 14,
          fontWeight: FontWeight.w700,
          color: const Color(0xFFE50914),
          decoration: TextDecoration.underline,
          decorationColor: const Color(0xFFE50914),
        ),
      ),
    );
  }
}
