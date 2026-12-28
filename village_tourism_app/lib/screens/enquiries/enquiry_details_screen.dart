import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../../models/enquiry.dart';
import '../../navigator/app_routes.dart';
import '../../providers/app_session_provider.dart';
import '../../providers/enquiry_provider.dart';
import '../../service/api_error.dart';
import '../../theme/app_theme.dart';
import '../../theme/heritage_theme.dart';
import '../../widgets/account_page_layout.dart';
import '../../widgets/enquiry_reply_form.dart';

class EnquiryDetailsScreen extends StatefulWidget {
  const EnquiryDetailsScreen({
    required this.id,
    this.host = false,
    this.submitted = false,
    super.key,
  });
  final int id;
  final bool host;
  final bool submitted;

  @override
  State<EnquiryDetailsScreen> createState() => _EnquiryDetailsScreenState();
}

class _EnquiryDetailsScreenState extends State<EnquiryDetailsScreen> {
  Future<Enquiry>? _enquiry;
  String? _token;
  Future<Enquiry> _load() => context.read<EnquiryProvider>().fetchEnquiry(
    widget.id,
    host: widget.host,
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final session = context.watch<AppSessionProvider>();
    final token = widget.host
        ? session.villager.accessToken
        : session.tourist.accessToken;
    if (token != _token) {
      _token = token;
      _enquiry = token == null ? null : _load();
    }
  }

  @override
  void didUpdateWidget(EnquiryDetailsScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.id != oldWidget.id || widget.host != oldWidget.host) {
      _enquiry = _load();
    }
  }

  void _back() => context.goNamed(
    widget.host ? AppRoutes.villagerEnquiries : AppRoutes.activity,
  );

  Future<String?> _reply(String message) async {
    final id = widget.id;
    try {
      final saved = await context.read<EnquiryProvider>().reply(id, message);
      if (mounted && widget.id == id && widget.host) {
        setState(() {
          _enquiry = Future.value(saved);
        });
      }
      return null;
    } catch (error) {
      if (mounted &&
          widget.id == id &&
          widget.host &&
          error is DioException &&
          error.response?.statusCode == 409) {
        setState(() {
          _enquiry = _load();
        });
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(apiErrorMessage(error))));
      }
      return apiErrorMessage(error);
    }
  }

  @override
  Widget build(BuildContext context) {
    final session = context.watch<AppSessionProvider>();
    if (widget.host ? !session.isVillager : !session.isTourist) {
      return const SizedBox.shrink();
    }
    return FutureBuilder<Enquiry>(
      key: ValueKey((widget.id, widget.host, _token)),
      future: _enquiry,
      builder: (context, snapshot) {
        if (snapshot.connectionState != ConnectionState.done ||
            !snapshot.hasData) {
          return HeritageScaffold(
            appBar: AppBar(
              flexibleSpace: const HeritageAppBarBackground(),
              actions: heritageAppBarActions(context),
              title: const Text(
                'Enquiry',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
              leading: BackButton(onPressed: _back),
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
                                ? 'This enquiry is unavailable.'
                                : apiErrorMessage(snapshot.error!),
                            textAlign: TextAlign.center,
                          ),
                          TextButton(
                            onPressed: () => setState(() {
                              _enquiry = _load();
                            }),
                            child: const Text('Retry enquiry'),
                          ),
                        ],
                      ),
                    )
                  : const CircularProgressIndicator(),
            ),
          );
        }
        final enquiry = snapshot.data!;
        final text = Theme.of(context).textTheme;
        return AccountPageLayout(
          title: 'Enquiry',
          heading: widget.submitted
              ? 'Enquiry sent'
              : widget.host
              ? 'Traveller enquiry'
              : 'Your enquiry',
          description: widget.submitted
              ? 'Your enquiry has been received. Find it anytime in My Activity.'
              : widget.host
              ? "Review the traveller's request and contact details."
              : 'Your message and enquiry details.',
          icon: widget.submitted
              ? Icons.check_circle_outline_rounded
              : Icons.mail_outline_rounded,
          onBack: _back,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: AppColors.forTheme(context, AppColors.line),
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(enquiry.displayListingName, style: text.titleSmall),
                    if (enquiry.listingAvailable == false) ...[
                      const SizedBox(height: 6),
                      Text('Listing unavailable', style: text.bodySmall),
                    ] else if (enquiry.listingRenamed) ...[
                      const SizedBox(height: 6),
                      Text(
                        'Enquired as: ${enquiry.listingName}',
                        style: text.bodySmall,
                      ),
                    ],
                    const SizedBox(height: 6),
                    Text(enquiry.location, style: text.bodySmall),
                    const SizedBox(height: 10),
                    Text(enquiry.statusLabel, style: text.labelMedium),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              Text(enquiry.reference, style: text.labelMedium),
              const SizedBox(height: 5),
              Text(
                'Sent ${DateFormat('d MMM yyyy, h:mm a').format(enquiry.createdAt)}',
                style: text.bodySmall,
              ),
              const Divider(height: 28),
              Text(
                widget.host ? 'Enquiry' : 'Your enquiry',
                style: text.titleSmall,
              ),
              const SizedBox(height: 8),
              SelectableText(enquiry.message, style: text.bodyMedium),
              if (enquiry.reply case final reply?) ...[
                const SizedBox(height: 20),
                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: AppColors.forTheme(context, AppColors.line),
                    ),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Reply', style: text.titleSmall),
                      const SizedBox(height: 8),
                      SelectableText(reply.message, style: text.bodyMedium),
                      const SizedBox(height: 12),
                      Text('Replied by ${reply.name}', style: text.labelMedium),
                      const SizedBox(height: 4),
                      Text(
                        DateFormat('d MMM yyyy, h:mm a')
                            .format(reply.repliedAt),
                        style: text.bodySmall,
                      ),
                    ],
                  ),
                ),
              ],
              const Divider(height: 28),
              Text(
                widget.host ? 'Traveller contact' : 'Shared contact details',
                style: text.titleSmall,
              ),
              const SizedBox(height: 8),
              Text(enquiry.name, style: text.bodyMedium),
              const SizedBox(height: 5),
              SelectableText(enquiry.email, style: text.bodySmall),
              if (enquiry.phone.isNotEmpty) ...[
                const SizedBox(height: 5),
                SelectableText(enquiry.phone, style: text.bodySmall),
              ],
              const SizedBox(height: 20),
              if (widget.host && enquiry.status == 'pending') ...[
                EnquiryReplyForm(key: ValueKey(enquiry.id), onReply: _reply),
                const SizedBox(height: 12),
              ],
              if (!widget.host) ...[
                FilledButton(
                  onPressed: _back,
                  child: const Text('View My Activity'),
                ),
                TextButton(
                  onPressed: () => context.pushNamed(
                    AppRoutes.touristListingDetails,
                    pathParameters: {
                      'module': enquiry.module,
                      'contentId': '${enquiry.contentId}',
                    },
                  ),
                  child: const Text('View listing'),
                ),
              ],
              TextButton.icon(
                onPressed: () => setState(() {
                  _enquiry = _load();
                }),
                icon: const Icon(Icons.refresh_rounded, size: 18),
                label: const Text('Refresh enquiry'),
              ),
            ],
          ),
        );
      },
    );
  }
}
