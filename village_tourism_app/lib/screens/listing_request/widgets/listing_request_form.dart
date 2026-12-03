import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../../models/listing.dart';
import '../../../models/tourist_activity.dart';
import '../../../navigator/app_routes.dart';
import '../../../providers/tourist_activity_provider.dart';
import '../../../providers/tourist_session_provider.dart';
import '../../../providers/villager_workspace_provider.dart';
import 'request_contact_fields.dart';

class ListingRequestForm extends StatefulWidget {
  const ListingRequestForm({required this.listing, super.key});
  final Listing listing;

  @override
  State<ListingRequestForm> createState() => _ListingRequestFormState();
}

class _ListingRequestFormState extends State<ListingRequestForm> {
  final _formKey = GlobalKey<FormState>();
  late final _name = TextEditingController(
    text: context.read<TouristSessionProvider>().profile?.name,
  );
  late final _phone = TextEditingController(
    text: context.read<TouristSessionProvider>().profile?.phone,
  );
  final _message = TextEditingController();
  String? _error;
  bool _submitting = false;

  @override
  void dispose() {
    _name.dispose();
    _phone.dispose();
    _message.dispose();
    super.dispose();
  }

  void _submit() {
    if (_submitting || !_formKey.currentState!.validate()) return;
    if (!context.read<VillagerWorkspaceProvider>().publicListings.any(
      (item) => item.id == widget.listing.id,
    )) {
      setState(() => _error = 'This listing is no longer available.');
      return;
    }
    setState(() => _submitting = true);
    final result = context.read<TouristActivityProvider>().submit(
      listing: widget.listing,
      name: _name.text,
      phone: _phone.text,
      message: _message.text,
    );
    if (result.error != null) {
      setState(() {
        _error = result.error;
        _submitting = false;
      });
      return;
    }
    FocusManager.instance.primaryFocus?.unfocus();
    context.goNamed(
      AppRoutes.requestConfirmation,
      pathParameters: {AppRoutes.activityIdParameter: result.activity!.id},
    );
  }

  @override
  Widget build(BuildContext context) {
    final profile = context.watch<TouristSessionProvider>().profile;
    if (profile == null) return const SizedBox.shrink();
    final isEvent = widget.listing.type == ListingType.event;
    return Form(
      key: _formKey,
      child: AutofillGroup(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            RequestContactFields(
              nameController: _name,
              phoneController: _phone,
              email: profile.email,
            ),
            if (!isEvent) ...[
              const SizedBox(height: 12),
              TextFormField(
                key: const Key('request-message'),
                controller: _message,
                style: Theme.of(context).textTheme.bodyMedium,
                validator: TouristActivity.validateMessage,
                minLines: 3,
                maxLines: 5,
                maxLength: 1000,
                keyboardType: TextInputType.multiline,
                decoration: const InputDecoration(
                  labelText: 'Your enquiry',
                  hintText: 'Tell the host what you would like to know…',
                  alignLabelWithHint: true,
                  errorMaxLines: 3,
                ),
              ),
            ],
            const SizedBox(height: 12),
            Text(
              'Your contact details are shared with this host for this request. Any payment is arranged directly with the host.',
              style: Theme.of(context).textTheme.bodySmall,
            ),
            if (_error != null) ...[
              const SizedBox(height: 8),
              Text(
                _error!,
                style: Theme.of(context).textTheme.bodySmall
                    ?.copyWith(color: Theme.of(context).colorScheme.error),
              ),
            ],
            const SizedBox(height: 16),
            FilledButton(
              key: const Key('submit-request'),
              onPressed: _submitting ? null : _submit,
              child: Text(isEvent ? 'Confirm registration' : 'Send enquiry'),
            ),
          ],
        ),
      ),
    );
  }
}
