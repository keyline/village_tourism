import 'dart:math';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../data/tourist_catalog_repository.dart';
import '../../models/tourist_activity.dart';
import '../../models/tourist_listing.dart';
import '../../navigator/app_routes.dart';
import '../../providers/enquiry_provider.dart';
import '../../providers/tourist_session_provider.dart';
import '../../service/api_error.dart';
import '../../theme/app_theme.dart';
import '../../theme/heritage_theme.dart';
import '../../widgets/account_page_layout.dart';
import '../listing_request/widgets/request_contact_fields.dart';

class EnquiryCreateScreen extends StatefulWidget {
  const EnquiryCreateScreen({
    required this.module,
    required this.contentId,
    super.key,
  });
  final String module;
  final int contentId;

  @override
  State<EnquiryCreateScreen> createState() => _EnquiryCreateScreenState();
}

class _EnquiryCreateScreenState extends State<EnquiryCreateScreen> {
  late Future<TouristListing> _listing = context
      .read<TouristCatalogRepository>()
      .fetchListing(widget.module, widget.contentId);
  final _form = GlobalKey<FormState>();
  late final _name = TextEditingController(
    text: context.read<TouristSessionProvider>().profile?.name,
  );
  late final _phone = TextEditingController(
    text: context.read<TouristSessionProvider>().profile?.phone,
  );
  final _message = TextEditingController();
  late final _requestKey = List.generate(
    16,
    (_) => Random.secure().nextInt(256).toRadixString(16).padLeft(2, '0'),
  ).join();
  bool _saving = false;
  String? _error;

  @override
  void dispose() {
    _name.dispose();
    _phone.dispose();
    _message.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_saving || !_form.currentState!.validate()) return;
    final token = context.read<TouristSessionProvider>().accessToken;
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      final enquiry = await context.read<EnquiryProvider>().submit(
        module: widget.module,
        contentId: widget.contentId,
        name: _name.text,
        phone: _phone.text,
        message: _message.text,
        requestKey: _requestKey,
      );
      if (!mounted ||
          token != context.read<TouristSessionProvider>().accessToken) {
        return;
      }
      FocusManager.instance.primaryFocus?.unfocus();
      context.goNamed(
        AppRoutes.enquiryDetails,
        pathParameters: {'enquiryId': '${enquiry.id}'},
        queryParameters: {'sent': '1'},
      );
    } catch (error) {
      if (mounted &&
          token == context.read<TouristSessionProvider>().accessToken) {
        setState(
          () => _error =
              error is DioException && error.response?.statusCode == 404
              ? 'This listing is no longer available for enquiries.'
              : apiErrorMessage(error),
        );
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final profile = context.watch<TouristSessionProvider>().profile;
    if (profile == null) return const SizedBox.shrink();
    return FutureBuilder<TouristListing>(
      future: _listing,
      builder: (context, snapshot) {
        if (!snapshot.hasData) {
          return HeritageScaffold(
            appBar: AppBar(
              title: const Text(
                'Send an enquiry',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
              flexibleSpace: const HeritageAppBarBackground(),
              actions: heritageAppBarActions(context),
            ),
            body: Center(
              child: snapshot.hasError
                  ? Padding(
                      padding: const EdgeInsets.all(24),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            snapshot.error is DioException &&
                                    (snapshot.error as DioException)
                                            .response
                                            ?.statusCode ==
                                        404
                                ? 'This listing is no longer available.'
                                : apiErrorMessage(snapshot.error!),
                            textAlign: TextAlign.center,
                          ),
                          TextButton(
                            onPressed: () => setState(
                              () => _listing = context
                                  .read<TouristCatalogRepository>()
                                  .fetchListing(
                                    widget.module,
                                    widget.contentId,
                                  ),
                            ),
                            child: const Text('Retry listing'),
                          ),
                        ],
                      ),
                    )
                  : const CircularProgressIndicator(),
            ),
          );
        }
        final listing = snapshot.data!;
        final text = Theme.of(context).textTheme;
        return AccountPageLayout(
          title: 'Send an enquiry',
          heading: listing.enquiryHandledBySetu
              ? 'Ask the SETU team'
              : 'Ask the host',
          description: listing.enquiryHandledBySetu
              ? 'Your enquiry will be handled by the SETU team. An enquiry is not a confirmed booking.'
              : 'Ask about this experience, availability or visit details. An enquiry is not a confirmed booking.',
          icon: Icons.mail_outline_rounded,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: AppColors.forTheme(context, JharkhandColors.highlight),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(listing.moduleLabel, style: text.labelSmall),
                    const SizedBox(height: 4),
                    Text(listing.name, style: text.titleSmall),
                    const SizedBox(height: 5),
                    Text(listing.location, style: text.bodySmall),
                  ],
                ),
              ),
              const SizedBox(height: 18),
              if (!listing.canEnquire)
                Text(
                  'This listing cannot receive enquiries right now.',
                  style: text.bodyMedium,
                )
              else
                Form(
                  key: _form,
                  child: AutofillGroup(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        RequestContactFields(
                          nameController: _name,
                          phoneController: _phone,
                          email: profile.email,
                        ),
                        const SizedBox(height: 12),
                        TextFormField(
                          key: const Key('enquiry-message'),
                          controller: _message,
                          validator: TouristActivity.validateMessage,
                          minLines: 3,
                          maxLines: 5,
                          maxLength: 1000,
                          keyboardType: TextInputType.multiline,
                          decoration: const InputDecoration(
                            labelText: 'Your enquiry',
                            hintText: 'What would you like to know?',
                            alignLabelWithHint: true,
                            errorMaxLines: 3,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          listing.enquiryHandledBySetu
                              ? 'Your contact details will be shared with the SETU team and any enterprise assigned to help with your enquiry.'
                              : 'Your name, verified email and any phone number you provide will be shared with the host and SETU team for this enquiry.',
                          style: text.bodySmall,
                        ),
                        if (_error != null)
                          Padding(
                            padding: const EdgeInsets.only(top: 12),
                            child: Text(
                              _error!,
                              style: text.bodySmall?.copyWith(
                                color: Theme.of(context).colorScheme.error,
                              ),
                            ),
                          ),
                        const SizedBox(height: 18),
                        FilledButton.icon(
                          key: const Key('submit-enquiry'),
                          onPressed: _saving ? null : _submit,
                          icon: _saving
                              ? const SizedBox(
                                  width: 16,
                                  height: 16,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                  ),
                                )
                              : const Icon(Icons.send_outlined, size: 18),
                          label: Text(_saving ? 'Sending?' : 'Send enquiry'),
                        ),
                      ],
                    ),
                  ),
                ),
            ],
          ),
        );
      },
    );
  }
}
