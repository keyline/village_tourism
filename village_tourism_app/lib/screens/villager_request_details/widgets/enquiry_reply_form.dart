import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../providers/villager_workspace_provider.dart';

class EnquiryReplyForm extends StatefulWidget {
  const EnquiryReplyForm({required this.requestId, super.key});
  final String requestId;
  @override
  State<EnquiryReplyForm> createState() => _EnquiryReplyFormState();
}

class _EnquiryReplyFormState extends State<EnquiryReplyForm> {
  final _form = GlobalKey<FormState>();
  final _message = TextEditingController();
  String? _error;
  @override
  void dispose() {
    _message.dispose();
    super.dispose();
  }

  void _send() {
    if (!_form.currentState!.validate()) return;
    final error = context.read<VillagerWorkspaceProvider>().reply(
      widget.requestId,
      _message.text,
    );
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
          minLines: 3,
          maxLines: 6,
          maxLength: 2000,
          textCapitalization: TextCapitalization.sentences,
          decoration: const InputDecoration(
            labelText: 'Your reply',
            alignLabelWithHint: true,
            errorMaxLines: 3,
          ),
          validator: (value) => value == null || value.trim().isEmpty
              ? 'Enter your reply.'
              : null,
        ),
        if (_error != null)
          Text(
            _error!,
            style: Theme.of(context).textTheme.bodySmall
                ?.copyWith(color: Theme.of(context).colorScheme.error),
          ),
        const SizedBox(height: 12),
        FilledButton(onPressed: _send, child: const Text('Send reply')),
      ],
    ),
  );
}
