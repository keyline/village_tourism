import 'dart:math';

import 'package:dio/dio.dart';
import 'package:setu/data/enquiry_repository.dart';
import 'package:setu/models/enquiry.dart';
import 'package:setu/models/tourist_listing.dart';

const enquiryListing = TouristListing(
  id: 7,
  module: 'tours',
  name: 'Village craft trail',
  state: 'Odisha',
  district: 'Koraput',
  villages: ['Dasmantpur'],
  canEnquire: true,
);

Enquiry enquiryFixture({
  int id = 1,
  String email = 'traveller@example.com',
  EnquiryReply? reply,
  String? currentListingName,
  bool? listingAvailable,
}) => Enquiry(
  id: id,
  reference: 'ENQ-${id.toString().padLeft(6, '0')}',
  module: 'tours',
  contentId: 7,
  listingName: 'Village craft trail',
  currentListingName: currentListingName,
  listingAvailable: listingAvailable,
  location: 'Dasmantpur, Koraput, Odisha',
  name: 'Mira',
  email: email,
  phone: '',
  message: 'Could you share more details about the craft trail?',
  createdAt: DateTime(2026, 12, 10, 12),
  status: reply == null ? 'pending' : 'replied',
  reply: reply,
);

class FakeEnquiryRepository extends EnquiryRepository {
  FakeEnquiryRepository({String Function(String)? identity})
    : identity = identity ?? ((token) => token);
  final String Function(String) identity;
  final List<Enquiry> records = [];
  final Map<String, Enquiry> requests = {};
  final List<String> submittedKeys = [];
  final List<({String token, bool host, int page})> inboxRequests = [];
  Future<EnquiryPage> Function(String, bool, int)? loader;
  Future<Enquiry> Function()? sender;
  int failures = 0;
  int replyFailures = 0;
  final List<({String token, int id, String message})> replyRequests = [];
  Future<Enquiry> Function()? replier;

  DioException failure(int status, String message) => DioException(
    requestOptions: RequestOptions(),
    response: Response(
      requestOptions: RequestOptions(),
      statusCode: status,
      data: {'message': message},
    ),
  );

  @override
  Future<EnquiryPage> fetchInbox(
    String token, {
    bool host = false,
    int page = 1,
  }) async {
    inboxRequests.add((token: token, host: host, page: page));
    if (loader != null) return loader!(token, host, page);
    final visible =
        records.where((item) => host || item.email == identity(token)).toList()
          ..sort((a, b) => b.id.compareTo(a.id));
    return (
      items: visible.skip((page - 1) * 20).take(20).toList(),
      page: page,
      lastPage: max(1, (visible.length / 20).ceil()),
      total: visible.length,
    );
  }

  @override
  Future<Enquiry> fetchEnquiry(
    String token,
    int id, {
    bool host = false,
  }) async {
    final result = records
        .where(
          (item) => item.id == id && (host || item.email == identity(token)),
        )
        .firstOrNull;
    if (result == null) throw failure(404, 'Not found.');
    return result;
  }

  @override
  Future<Enquiry> reply(String token, int id, String message) async {
    replyRequests.add((token: token, id: id, message: message.trim()));
    if (replyFailures > 0) {
      replyFailures--;
      throw DioException(requestOptions: RequestOptions());
    }
    final original = records.firstWhere((item) => item.id == id);
    final result = replier != null
        ? await replier!()
        : Enquiry(
            id: original.id,
            reference: original.reference,
            module: original.module,
            contentId: original.contentId,
            listingName: original.listingName,
            currentListingName: original.currentListingName,
            listingAvailable: original.listingAvailable,
            location: original.location,
            name: original.name,
            email: original.email,
            phone: original.phone,
            message: original.message,
            createdAt: original.createdAt,
            status: 'replied',
            reply: EnquiryReply(
              message: message.trim(),
              name: 'Village host',
              repliedAt: DateTime(2026, 12, 10, 13),
            ),
          );
    records[records.indexWhere((item) => item.id == id)] = result;
    return result;
  }

  @override
  Future<Enquiry> submit(
    String token, {
    required String module,
    required int contentId,
    required String name,
    required String phone,
    required String message,
    required String requestKey,
  }) async {
    submittedKeys.add(requestKey);
    if (sender != null) return sender!();
    if (failures > 0) {
      failures--;
      throw DioException(requestOptions: RequestOptions());
    }
    final email = identity(token);
    final existing = requests['$email:$requestKey'];
    if (existing != null) return existing;
    final result = Enquiry(
      id: records.length + 1,
      reference: 'ENQ-${(records.length + 1).toString().padLeft(6, '0')}',
      module: module,
      contentId: contentId,
      listingName: enquiryListing.name,
      location: enquiryListing.location,
      name: name.trim(),
      email: email,
      phone: phone.trim(),
      message: message.trim(),
      createdAt: DateTime(2026, 12, 10, 12),
    );
    records.add(result);
    requests['$email:$requestKey'] = result;
    return result;
  }
}
