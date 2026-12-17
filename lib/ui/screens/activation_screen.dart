import 'package:flutter/material.dart';

import '../../core/activation.dart';
import 'home_screen.dart';

/// Shows the activation screen until the right code has been entered once.
class ActivationGate extends StatefulWidget {
  const ActivationGate({super.key});

  @override
  State<ActivationGate> createState() => _ActivationGateState();
}

class _ActivationGateState extends State<ActivationGate> {
  late final Future<bool> _future = Activation.isActivated();
  bool _justActivated = false;

  @override
  Widget build(BuildContext context) {
    if (_justActivated) return const HomeScreen();
    return FutureBuilder<bool>(
      future: _future,
      builder: (context, snap) {
        if (!snap.hasData) {
          return const Scaffold(
              body: Center(child: CircularProgressIndicator()));
        }
        if (snap.data == true) return const HomeScreen();
        return ActivationScreen(
            onActivated: () => setState(() => _justActivated = true));
      },
    );
  }
}

class ActivationScreen extends StatefulWidget {
  const ActivationScreen({super.key, required this.onActivated});
  final VoidCallback onActivated;

  @override
  State<ActivationScreen> createState() => _ActivationScreenState();
}

class _ActivationScreenState extends State<ActivationScreen> {
  final _ctrl = TextEditingController();
  String? _error;
  bool _busy = false;

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_busy) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    final result = await Activation.tryActivate(_ctrl.text);
    if (!mounted) return;
    switch (result) {
      case ActivationResult.success:
        widget.onActivated();
        return;
      case ActivationResult.wrong:
        _error = 'الرمز غير صحيح';
      case ActivationResult.tooManyAttempts:
        _error = 'محاولات كثيرة، انتظر 30 ثانية ثم حاول مرة أخرى';
    }
    setState(() => _busy = false);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 420),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.lock_outline,
                      size: 80, color: theme.colorScheme.primary),
                  const SizedBox(height: 16),
                  Text('تفعيل التطبيق',
                      style: theme.textTheme.headlineMedium
                          ?.copyWith(fontWeight: FontWeight.bold)),
                  const SizedBox(height: 8),
                  Text('أدخل رمز التفعيل للمتابعة',
                      style: theme.textTheme.bodyLarge),
                  const SizedBox(height: 24),
                  TextField(
                    controller: _ctrl,
                    autofocus: true,
                    textDirection: TextDirection.ltr,
                    textAlign: TextAlign.center,
                    style: const TextStyle(fontSize: 24, letterSpacing: 2),
                    autocorrect: false,
                    enableSuggestions: false,
                    textInputAction: TextInputAction.done,
                    onSubmitted: (_) => _submit(),
                    decoration: InputDecoration(
                      labelText: 'رمز التفعيل',
                      errorText: _error,
                      border: const OutlineInputBorder(),
                    ),
                  ),
                  const SizedBox(height: 20),
                  FilledButton(
                    onPressed: _busy ? null : _submit,
                    child: const Text('تفعيل'),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
