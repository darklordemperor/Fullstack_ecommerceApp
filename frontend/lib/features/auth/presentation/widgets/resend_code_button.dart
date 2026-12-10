import 'dart:async';

import 'package:ecommerce_frontend/core/extensions/localization_context.dart';
import 'package:material_ui/material_ui.dart';

/// "Resend code" that stays disabled until [availableAt], showing the
/// remaining seconds. Mirrors the API's one-minute resend cooldown so users
/// are not shown an error for pressing too early.
///
/// The countdown is taken from [availableAt] once and then ticks down with its
/// own timer, so it stops on its own (also under fake time in widget tests).
class ResendCodeButton extends StatefulWidget {
  const ResendCodeButton({
    super.key,
    required this.availableAt,
    required this.onResend,
    this.busy = false,
  });

  final DateTime availableAt;
  final VoidCallback onResend;
  final bool busy;

  @override
  State<ResendCodeButton> createState() => _ResendCodeButtonState();
}

class _ResendCodeButtonState extends State<ResendCodeButton> {
  Timer? _ticker;
  int _remaining = 0;

  @override
  void initState() {
    super.initState();
    _start();
  }

  @override
  void didUpdateWidget(ResendCodeButton oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.availableAt != widget.availableAt) _start();
  }

  @override
  void dispose() {
    _ticker?.cancel();
    super.dispose();
  }

  void _start() {
    _ticker?.cancel();
    final millis = widget.availableAt.difference(DateTime.now()).inMilliseconds;
    _remaining = millis <= 0 ? 0 : (millis / 1000).ceil();
    if (_remaining == 0) return;
    _ticker = Timer.periodic(const Duration(seconds: 1), (timer) {
      setState(() => _remaining--);
      if (_remaining <= 0) timer.cancel();
    });
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final waiting = _remaining > 0;
    return TextButton(
      onPressed: waiting || widget.busy ? null : widget.onResend,
      child: Text(waiting ? l10n.resendCodeIn(_remaining) : l10n.resendCode),
    );
  }
}
