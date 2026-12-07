import 'package:dio/dio.dart';
import 'package:setu/data/demo_villager_accounts.dart';
import 'package:setu/data/villager_repository.dart';
import 'package:setu/models/village.dart';
import 'package:setu/models/villager_application.dart';
import 'package:setu/models/villager_auth.dart';
import 'package:setu/models/villager_registration.dart';
import 'package:setu/models/villager_registration_options.dart';
import 'package:setu/providers/villager_onboarding_provider.dart';

class FakeVillagerRepository extends VillagerRepository {
  FakeVillagerRepository({Iterable<VillagerApplication>? applications}) {
    for (final application in applications ?? demoVillagerApplications) {
      this.applications[application.registration.phone] = application;
    }
  }

  final Map<String, VillagerApplication> applications = {};
  Future<VillagerSession> Function(String)? sessionLoader;
  Future<({String token, VillagerSession session})> Function(String, String)?
  verificationLoader;
  Future<VillagerApplication> Function(String, VillagerRegistration, int)?
  submissionLoader;
  final List<String> revokedTokens = [];
  Future<VillagerRegistrationOptions> Function()? optionsLoader;

  @override
  Future<VillagerRegistrationOptions> fetchRegistrationOptions(
    String token,
  ) async => optionsLoader == null
      ? const VillagerRegistrationOptions(
          types: [
            VillagerTypeOption(
              value: 'Guide Tour Agency',
              detailField: 'guide_type',
            ),
            VillagerTypeOption(value: 'Others', detailField: 'other_type'),
          ],
          guideTypes: ['Paraja', 'Kandha'],
        )
      : await optionsLoader!();

  @override
  Future<VillagerOtpChallenge> requestCode(String phone) async =>
      VillagerOtpChallenge(
        id: phone,
        expiresIn: const Duration(minutes: 5),
        resendAfter: const Duration(seconds: 30),
        localCode: '123456',
      );

  @override
  Future<({String token, VillagerSession session})> verifyCode(
    String challengeId,
    String code,
  ) async {
    if (verificationLoader != null) {
      return verificationLoader!(challengeId, code);
    }
    if (code != '123456') {
      throw DioException(
        requestOptions: RequestOptions(),
        response: Response(
          requestOptions: RequestOptions(),
          statusCode: 422,
          data: {'message': 'Incorrect code. Please try again.'},
        ),
      );
    }
    return (token: challengeId, session: await fetchSession(challengeId));
  }

  @override
  Future<VillagerSession> fetchSession(String token) async =>
      sessionLoader == null
      ? VillagerSession(phone: token, application: applications[token])
      : await sessionLoader!(token);

  @override
  Future<VillagerApplication> submitRegistration(
    String token,
    VillagerRegistration registration,
    int submissionVersion,
  ) async {
    if (submissionLoader != null) {
      return submissionLoader!(token, registration, submissionVersion);
    }
    final application = VillagerApplication(
      registration: VillagerRegistration(
        firstName: registration.firstName.trim(),
        lastName: registration.lastName.trim(),
        address: registration.address.trim(),
        phone: token,
        village: registration.village,
        email: registration.email.trim(),
        state: registration.state,
        district: registration.district,
        additionalVillages: registration.additionalVillages,
        villagerType: registration.villagerType,
        guideType: registration.guideType,
        otherType: registration.otherType.trim(),
      ),
      submittedAt: DateTime(2026, 12, 3),
      submissionVersion: submissionVersion + 1,
    );
    applications[token] = application;
    return application;
  }

  @override
  Future<void> signOut(String token) async {
    revokedTokens.add(token);
  }
}

VillagerOnboardingProvider testVillagerProvider({
  DateTime Function()? now,
  Iterable<Village> Function()? availableVillages,
  Iterable<VillagerApplication> initialApplications = const [],
  FakeVillagerRepository? repository,
}) => VillagerOnboardingProvider(
  repository:
      repository ?? FakeVillagerRepository(applications: initialApplications),
  now: now,
  availableVillages: availableVillages,
);
