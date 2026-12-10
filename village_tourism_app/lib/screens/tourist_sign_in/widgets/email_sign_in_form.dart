import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../../models/tourist_profile.dart';
import '../../../navigator/app_routes.dart';
import '../../../navigator/tourist_destination.dart';
import '../../../providers/tourist_session_provider.dart';

class EmailSignInForm extends StatefulWidget {
  const EmailSignInForm({this.returnTo, super.key});

  final String? returnTo;

  @override
  State<EmailSignInForm> createState() => _EmailSignInFormState();
}

class _EmailSignInFormState extends State<EmailSignInForm> {
  final _formKey = GlobalKey<FormState>();
  late final _emailController = TextEditingController(
    text: context.read<TouristSessionProvider>().pendingEmail ?? '',
  );
  String? _error;
  bool _opening = false;

  @override
  void dispose() {
    _emailController.dispose();
    super.dispose();
  }

  Future<void> _continue() async {
    if (_opening || !_formKey.currentState!.validate()) return;
    setState(() => _opening = true);
    final error = await context.read<TouristSessionProvider>().requestCode(
      _emailController.text,
    );
    if (!mounted) return;
    setState(() {
      _error = error;
      _opening = false;
    });
    if (error != null) return;
    FocusManager.instance.primaryFocus?.unfocus();
    setState(() => _opening = true);
    await context.pushNamed(
      AppRoutes.verifyEmail,
      queryParameters: touristReturnQuery(widget.returnTo),
    );
    if (mounted) setState(() => _opening = false);
  }

  @override
  Widget build(BuildContext context) {
    return Form(
      key: _formKey,
      child: AutofillGroup(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            TextFormField(
              key: const Key('tourist-email'),
              controller: _emailController,
              validator: TouristProfile.validateEmail,
              keyboardType: TextInputType.emailAddress,
              textInputAction: TextInputAction.done,
              autofillHints: const [AutofillHints.email],
              autocorrect: false,
              textCapitalization: TextCapitalization.none,
              style: Theme.of(context).textTheme.bodyMedium,
              decoration: InputDecoration(
                labelText: 'Email address',
                hintText: 'you@example.com',
                errorText: _error,
                errorMaxLines: 3,
              ),
              onChanged: (_) {
                if (_error != null) setState(() => _error = null);
              },
              onFieldSubmitted: (_) => _continue(),
            ),
            const SizedBox(height: 8),
            Text(
              'No password needed. Your phone number is optional.',
              style: Theme.of(context).textTheme.bodySmall,
            ),
            const SizedBox(height: 18),
            FilledButton.icon(
              onPressed: _opening ? null : _continue,
              icon: const Icon(Icons.arrow_forward_rounded, size: 16),
              iconAlignment: IconAlignment.end,
              label: const Text('Continue with email'),
            ),
            const SizedBox(height: 8),
            TextButton(
              onPressed: () => context.goNamed(AppRoutes.explore),
              child: const Text('Continue as guest'),
            ),
          ],
        ),
      ),
    );
  }
}
