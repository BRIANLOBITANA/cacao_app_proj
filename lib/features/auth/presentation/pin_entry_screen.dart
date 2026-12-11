import 'dart:math' as math;
import 'dart:async';

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import 'pin_controls.dart';

class PinEntryScreen extends StatefulWidget {
  const PinEntryScreen({
    super.key,
    required this.length,
    required this.name,
    required this.email,
    required this.attempts,
    required this.onEnter,
    required this.onSwitch,
    required this.onForgot,
  });
  final int length, attempts;
  final String? name, email;
  final Future<bool> Function(String, VoidCallback) onEnter;
  final Future<void> Function() onSwitch, onForgot;
  @override
  State<PinEntryScreen> createState() => _PinEntryScreenState();
}

class _PinEntryScreenState extends State<PinEntryScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController shake = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 400),
  );
  String digits = '';
  String? error;
  bool busy = false, wrong = false, lockedOut = false;
  @override
  void dispose() {
    shake.dispose();
    super.dispose();
  }

  void addDigit(String digit) {
    if (busy || digits.length >= widget.length) return;
    setState(() {
      digits += digit;
      error = null;
    });
    if (digits.length == widget.length) verify();
  }

  void backspace() {
    if (!busy && digits.isNotEmpty) {
      setState(() => digits = digits.substring(0, digits.length - 1));
    }
  }

  void clear() {
    if (!busy) setState(() => digits = '');
  }

  Future<void> verify() async {
    final attemptsAtStart = widget.attempts;
    setState(() => busy = true);
    try {
      final valid = await widget.onEnter(digits, () {
        if (mounted) {
          setState(() {
            lockedOut = true;
            error = 'Too many attempts. Please sign in again.';
            wrong = true;
          });
          unawaited(HapticFeedback.heavyImpact());
          unawaited(shake.forward(from: 0));
        }
      });
      if (valid || !mounted || lockedOut) return;
      final left = 5 - attemptsAtStart - 1;
      setState(() {
        wrong = true;
        error = 'Wrong PIN. $left attempts left.';
      });
      unawaited(HapticFeedback.heavyImpact());
      await shake.forward(from: 0);
      if (mounted) {
        setState(() {
          digits = '';
          wrong = false;
        });
      }
    } catch (_) {
      if (mounted) setState(() => error = 'PIN verification is unavailable.');
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  void showHelp() => showModalBottomSheet<void>(
    context: context,
    backgroundColor: PinPalette(context).background,
    builder: (context) => SafeArea(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              'Need help?',
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.w700,
                color: PinPalette(context).foreground,
              ),
            ),
            const SizedBox(height: 16),
            Text(
              'Contact your cooperative administrator for help signing in.',
              style: TextStyle(color: PinPalette(context).foreground),
            ),
            const SizedBox(height: 12),
            TextButton(
              onPressed: () => Navigator.pop(context),
              style: TextButton.styleFrom(
                foregroundColor: PinPalette(context).link,
              ),
              child: const Text('Close'),
            ),
          ],
        ),
      ),
    ),
  );
  Future<void> accountAction(Future<void> Function() action) async {
    setState(() => busy = true);
    try {
      await action();
    } catch (_) {
      if (mounted) {
        setState(
          () => error = 'Connect to the internet and retry account cleanup.',
        );
      }
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final palette = PinPalette(context);
    final displayName = widget.name?.trim().isNotEmpty == true
        ? widget.name!.trim()
        : maskedEmail(widget.email);
    return Scaffold(
      backgroundColor: palette.background,
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) {
            final compact = constraints.maxHeight < 650;
            final keySize = math.min(
              72.0,
              math.max(44.0, (constraints.maxHeight - 360) / 4.5),
            );
            return SingleChildScrollView(
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 380),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 18),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Align(
                          alignment: Alignment.centerRight,
                          child: TextButton.icon(
                            onPressed: showHelp,
                            icon: const Icon(Icons.help_outline, size: 18),
                            label: const Text('Need Help?'),
                            style: TextButton.styleFrom(
                              foregroundColor: palette.link,
                            ),
                          ),
                        ),
                        SizedBox(height: compact ? 4 : 22),
                        PinBrand(palette: palette, size: compact ? 58 : 78),
                        SizedBox(height: compact ? 12 : 24),
                        Text(
                          'Welcome back, $displayName',
                          textAlign: TextAlign.center,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            color: palette.foreground,
                            fontSize: 18,
                          ),
                        ),
                        SizedBox(height: compact ? 18 : 30),
                        AnimatedBuilder(
                          animation: shake,
                          builder: (context, child) => PinDots(
                            length: widget.length,
                            filled: digits.length,
                            palette: palette,
                            wrong: wrong,
                            offset: wrong
                                ? math.sin(shake.value * math.pi * 8) *
                                      10 *
                                      (1 - shake.value)
                                : 0,
                          ),
                        ),
                        const SizedBox(height: 17),
                        SizedBox(
                          height: 44,
                          child: Center(
                            child: Text(
                              error ?? 'Enter your PIN',
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                color: error == null
                                    ? palette.muted
                                    : palette.error,
                                fontSize: 15,
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(height: 16),
                        PinKeypad(
                          palette: palette,
                          keySize: keySize,
                          enabled: !busy,
                          onDigit: addDigit,
                          onBackspace: backspace,
                          onClear: clear,
                        ),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Flexible(
                              child: Align(
                                alignment: Alignment.centerLeft,
                                child: TextButton(
                                  onPressed: busy
                                      ? null
                                      : () => accountAction(widget.onSwitch),
                                  style: TextButton.styleFrom(
                                    foregroundColor: palette.link,
                                    padding: EdgeInsets.zero,
                                  ),
                                  child: const Text(
                                    'Switch Account',
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                              ),
                            ),
                            Flexible(
                              child: Align(
                                alignment: Alignment.centerRight,
                                child: TextButton(
                                  onPressed: busy
                                      ? null
                                      : () => accountAction(widget.onForgot),
                                  style: TextButton.styleFrom(
                                    foregroundColor: palette.link,
                                    padding: EdgeInsets.zero,
                                  ),
                                  child: const Text(
                                    'Forgot PIN?',
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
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
            );
          },
        ),
      ),
    );
  }
}
