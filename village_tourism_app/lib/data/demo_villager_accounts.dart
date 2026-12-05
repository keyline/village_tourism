import '../models/villager_application.dart';
import '../models/villager_registration.dart';
import 'demo_locations.dart';

final demoVillagerApplications = List<VillagerApplication>.unmodifiable([
  VillagerApplication(
    registration: const VillagerRegistration(
      firstName: 'Bina',
      phone: '9000000003',
      address: 'Artists Lane, near the village school, Raghurajpur',
      village: raghurajpurVillage,
    ),
    submittedAt: DateTime(2026, 11, 28, 10),
    status: VillagerApprovalStatus.approved,
  ),
  VillagerApplication(
    registration: const VillagerRegistration(
      firstName: 'Sita',
      phone: '9000000001',
      address: 'Artisans Lane, near the village school, Pipili',
      village: pipiliVillage,
    ),
    submittedAt: DateTime(2026, 12, 1, 10),
  ),
  VillagerApplication(
    registration: const VillagerRegistration(
      firstName: 'Manoj',
      phone: '9000000002',
      address: 'Village art lane, Amadubi',
      village: amadubiVillage,
    ),
    submittedAt: DateTime(2026, 12, 1, 11),
    status: VillagerApprovalStatus.rejected,
    rejectionReason:
        'Please add a nearby landmark and postal code to your address.',
  ),
]);
