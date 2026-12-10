import 'dart:async';

import 'package:ecommerce_frontend/core/extensions/date_time_extensions.dart';
import 'package:ecommerce_frontend/core/extensions/duration_extensions.dart';
import 'package:ecommerce_frontend/core/extensions/localization_context.dart';
import 'package:material_ui/material_ui.dart';

const reservationCountdownTick = Duration(seconds: 1);

class ReservationCountdownText extends StatefulWidget {
  const ReservationCountdownText({required this.expiresAt, super.key});

  final DateTime expiresAt;

  @override
  State<ReservationCountdownText> createState() => _ReservationCountdownTextState();
}

class _ReservationCountdownTextState extends State<ReservationCountdownText> {
  Timer? _timer;
  late Duration _remaining;

  @override
  void initState() {
    super.initState();
    _remaining = _calculateRemaining();
    _startTimer();
  }

  @override
  void didUpdateWidget(covariant ReservationCountdownText oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.expiresAt == widget.expiresAt) return;
    _remaining = _calculateRemaining();
    _startTimer();
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  void _startTimer() {
    _timer?.cancel();
    if (_remaining == Duration.zero) return;
    _timer = Timer.periodic(reservationCountdownTick, (_) {
      if (!context.mounted) return;
      final remaining = _calculateRemaining();
      setState(() => _remaining = remaining);
      if (remaining == Duration.zero) _timer?.cancel();
    });
  }

  Duration _calculateRemaining() {
    final remaining = widget.expiresAt.toLocal().difference(DateTimeX.nowLocal());
    if (remaining.isNegative) return Duration.zero;
    return remaining;
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final label = _remaining == Duration.zero
        ? l10n.reservationExpiredRefreshing
        : l10n.reservationTimeRemaining(_remaining.clock);
    return Semantics(
      liveRegion: true,
      label: label,
      child: Text(label),
    );
  }
}
