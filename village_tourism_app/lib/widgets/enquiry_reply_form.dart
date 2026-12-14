import 'package:flutter/material.dart';

import '../service/api_error.dart';

class EnquiryReplyForm extends StatefulWidget {
  const EnquiryReplyForm({required this.onReply, super.key});
  final Future<String?> Function(String message) onReply;
  @override
  State<EnquiryReplyForm> createState() => _EnquiryReplyFormState();
}

class _EnquiryReplyFormState extends State<EnquiryReplyForm> {
  final _form = GlobalKey<FormState>();
  final _message = TextEditingController();
  String? _error;
  bool _sending = false;
  @override
  void dispose() {
    _message.dispose();
    super.dispose();
  }

  Future<void> _send() async {
    if (_sending || !_form.currentState!.validate()) return;
    setState(() {
      _sending = true;
      _error = null;
    });
    String? error;
    try {
      error = await widget.onReply(_message.text.trim());
    } catch (exception) {
      error = apiErrorMessage(exception);
    }
    if (!mounted) return;
    setState(() => _sending = false);
    if (error != null) {
      setState(() => _error = error);
      return;
    }
    FocusManager.instance.primaryFocus?.unfocus();
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Reply sent. The traveller can see it in My Activity.'),
      ),
    );
  }

  @override
  Widget build(BuildContext context) => Form(
    key: _form,
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          'Reply to this enquiry',
          style: Theme.of(context).textTheme.titleSmall,
        ),
        const SizedBox(height: 4),
        Text(
          'Send one response. The traveller can read it in My Activity.',
          style: Theme.of(context).textTheme.bodySmall,
        ),
        const SizedBox(height: 10),
        TextFormField(
          style: Theme.of(context).textTheme.bodyMedium,
          key: const Key('host-reply'),
          controller: _message,
          readOnly: _sending,
          minLines: 3,
          maxLines: 6,
          maxLength: 2000,
          textCapitalization: TextCapitalization.sentences,
          decoration: const InputDecoration(
            labelText: 'Your reply',
            alignLabelWithHint: true,
            errorMaxLines: 3,
          ),
          validator: (value) {
            final message = value?.trim() ?? '';
            if (message.isEmpty) return 'Enter your reply.';
            if (message.length > 2000) return 'Use up to 2,000 characters.';
            return null;
          },
          onChanged: (_) {
            if (_error != null) setState(() => _error = null);
          },
        ),
        if (_error != null)
          Text(
            _error!,
            style: Theme.of(context).textTheme.bodySmall
                ?.copyWith(color: Theme.of(context).colorScheme.error),
          ),
        const SizedBox(height: 12),
        FilledButton(
          onPressed: _sending ? null : _send,
          child: Text(_sending ? 'Sending reply...' : 'Send reply'),
        ),
      ],
    ),
  );
}
