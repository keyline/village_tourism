abstract final class ApiEndpoints {
  static const registrationLocations = 'registration-locations';
  static const states = 'states';
  static const villages = 'villages';
  static const categories = 'categories';
  static const villagerOtp = 'villager/otp';
  static const villagerVerifyOtp = 'villager/otp/verify';
  static const villagerMe = 'villager/me';
  static const villagerRegistrationOptions = 'villager/registration-options';
  static const villagerApplication = 'villager/application';
  static const villagerSession = 'villager/session';
  static const villagerListings = 'villager/listings';
  static String villagerListing(String id) => '$villagerListings/$id';
  static String villagerDeactivateListing(String id) =>
      '${villagerListing(id)}/deactivate';
  static String villagerReactivateListing(String id) =>
      '${villagerListing(id)}/reactivate';
}
