import 'package:sms_autofill/sms_autofill.dart';

class _SmsListener with CodeAutoFill {
  final void Function(String otp) onOtpReceived;

  _SmsListener(this.onOtpReceived);

  @override
  void codeUpdated() {
    final received = code;
    if (received != null && received.isNotEmpty) {
      onOtpReceived(received);
    }
  }
}

_SmsListener? _listener;

void initSmsAutofill(void Function(String otp) onOtpReceived) async {
  try {
    _listener = _SmsListener(onOtpReceived);
    _listener!.listenForCode();
  } catch (_) {
    // Silently fail if SMS autofill is unavailable
  }
}

void disposeSmsAutofill() {
  try {
    _listener?.cancel();
    _listener?.unregisterListener();
    _listener = null;
  } catch (_) {}
}
