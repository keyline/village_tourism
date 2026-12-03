import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../../navigator/villager_destination.dart';
import '../../../providers/villager_onboarding_provider.dart';

class VillagerOtpForm extends StatefulWidget {
  const VillagerOtpForm({
    required this.expired,
    required this.resendSeconds,
    super.key,
  });
  final bool expired;
  final int resendSeconds;
  @override
  State<VillagerOtpForm> createState() => _VillagerOtpFormState();
}

class _VillagerOtpFormState extends State<VillagerOtpForm> {
  final _formKey = GlobalKey<FormState>();
  final _code = TextEditingController();
  String? _error;

  @override
  void dispose() {
    _code.dispose();
    super.dispose();
  }

  void _verify() {
    if (!_formKey.currentState!.validate()) return;
    final provider = context.read<VillagerOnboardingProvider>();
    final error = provider.verifyCode(_code.text);
    if (error != null) {
      setState(() => _error = error);
      return;
    }
    FocusManager.instance.primaryFocus?.unfocus();
    context.go(villagerDestination(provider));
  }

  void _resend() {
    if (!context.read<VillagerOnboardingProvider>().resendCode()) return;
    _formKey.currentState!.reset();
    setState(() {
      _code.clear();
      _error = null;
    });
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(const SnackBar(content: Text('Demo SMS code refreshed.')));
  }

  @override
  Widget build(BuildContext context) => Form(
    key: _formKey,
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        TextFormField(
          key: const Key('villager-otp'),
          controller: _code,
          keyboardType: TextInputType.number,
          textInputAction: TextInputAction.done,
          autofillHints: const [AutofillHints.oneTimeCode],
          inputFormatters: [FilteringTextInputFormatter.digitsOnly],
          maxLength: 6,
          textAlign: TextAlign.center,
          style: Theme.of(context).textTheme.titleLarge
              ?.copyWith(letterSpacing: 8),
          decoration: InputDecoration(
            labelText: '6-digit code',
            counterText: '',
            errorText: _error,
            errorMaxLines: 3,
          ),
          validator: (value) =>
              value?.length == 6 ? null : 'Enter the 6-digit code.',
          onChanged: (_) {
            if (_error != null) setState(() => _error = null);
          },
          onFieldSubmitted: (_) => _verify(),
        ),
        const SizedBox(height: 10),
        Text(
          widget.expired
              ? 'Code expired. Request another code to continue.'
              : 'The code is valid for 5 minutes.',
          style: Theme.of(context).textTheme.bodySmall,
        ),
        const SizedBox(height: 16),
        FilledButton(
          onPressed: widget.expired ? null : _verify,
          child: const Text('Verify & continue'),
        ),
        const SizedBox(height: 6),
        TextButton(
          onPressed: widget.resendSeconds == 0 ? _resend : null,
          style: TextButton.styleFrom(minimumSize: const Size(48, 48)),
          child: Text(
            widget.resendSeconds == 0
                ? 'Resend code'
                : 'Resend in ${widget.resendSeconds}s',
          ),
        ),
      ],
    ),
  );
}
