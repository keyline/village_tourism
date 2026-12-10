import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../../navigator/app_routes.dart';
import '../../../navigator/tourist_destination.dart';
import '../../../providers/tourist_session_provider.dart';

class OtpCodeForm extends StatefulWidget {
  const OtpCodeForm({
    required this.resendSeconds,
    required this.expired,
    this.returnTo,
    super.key,
  });

  final int resendSeconds;
  final bool expired;
  final String? returnTo;

  @override
  State<OtpCodeForm> createState() => _OtpCodeFormState();
}

class _OtpCodeFormState extends State<OtpCodeForm> {
  final _formKey = GlobalKey<FormState>();
  final _codeController = TextEditingController();
  String? _error;

  @override
  void dispose() {
    _codeController.dispose();
    super.dispose();
  }

  Future<void> _verify() async {
    if (!_formKey.currentState!.validate()) return;
    final error = await context.read<TouristSessionProvider>().verifyCode(
      _codeController.text,
    );
    if (!mounted) return;
    if (error != null) {
      setState(() => _error = error);
      return;
    }
    FocusManager.instance.primaryFocus?.unfocus();
    context.go(touristDestination(widget.returnTo) ?? AppRoutes.profilePath);
  }

  Future<void> _resend() async {
    if (!await context.read<TouristSessionProvider>().resendCode()) {
      if (mounted) {
        setState(() => _error = 'Could not resend the code. Please try again.');
      }
      return;
    }
    if (!mounted) return;
    _formKey.currentState!.reset();
    setState(() {
      _codeController.clear();
      _error = null;
    });
    ScaffoldMessenger.of(context)
        .showSnackBar(const SnackBar(content: Text('A new code is ready.')));
  }

  @override
  Widget build(BuildContext context) {
    final busy = context.watch<TouristSessionProvider>().isBusy;
    return Form(
      key: _formKey,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          TextFormField(
            key: const Key('tourist-otp'),
            controller: _codeController,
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
          const SizedBox(height: 18),
          FilledButton(
            onPressed: widget.expired || busy ? null : _verify,
            child: const Text('Verify & continue'),
          ),
          const SizedBox(height: 8),
          TextButton(
            onPressed: widget.resendSeconds == 0 && !busy ? _resend : null,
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
}
