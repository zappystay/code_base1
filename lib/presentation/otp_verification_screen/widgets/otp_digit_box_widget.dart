import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

class OtpDigitBoxWidget extends StatelessWidget {
  final TextEditingController controller;
  final FocusNode focusNode;
  final bool isFilled;
  final bool hasError;

  const OtpDigitBoxWidget({
    super.key,
    required this.controller,
    required this.focusNode,
    required this.isFilled,
    this.hasError = false,
  });

  @override
  Widget build(BuildContext context) {
    final borderColor = hasError
        ? const Color(0xFFE50914)
        : isFilled
        ? const Color(0xFFE50914)
        : const Color(0xFF2A2A2A);

    return AnimatedContainer(
      duration: const Duration(milliseconds: 200),
      width: 46,
      height: 58,
      decoration: BoxDecoration(
        color: isFilled
            ? const Color(0xFFE50914).withValues(alpha: 0.1)
            : const Color(0xFF1A1A1A),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: borderColor, width: isFilled ? 2.0 : 1.5),
        boxShadow: isFilled
            ? [
                BoxShadow(
                  color: const Color(0xFFE50914).withValues(alpha: 0.2),
                  blurRadius: 10,
                  offset: const Offset(0, 3),
                ),
              ]
            : [],
      ),
      child: Center(
        child: TextField(
          controller: controller,
          focusNode: focusNode,
          textAlign: TextAlign.center,
          keyboardType: TextInputType.number,
          maxLength: 1,
          style: GoogleFonts.dmSans(
            fontSize: 22,
            fontWeight: FontWeight.w700,
            color: Colors.white,
          ),
          decoration: const InputDecoration(
            counterText: '',
            border: InputBorder.none,
            contentPadding: EdgeInsets.zero,
          ),
        ),
      ),
    );
  }
}
