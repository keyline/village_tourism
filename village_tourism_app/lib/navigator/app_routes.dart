abstract final class AppRoutes {
  static const rootPath = '/';
  static const notifications = 'notifications';
  static const notificationsPath = '/notifications';
  static const settings = 'settings';
  static const settingsPath = '/settings';
  static const about = 'about';
  static const aboutPath = '/about';

  static const explore = 'explore';
  static const explorePath = '/explore';
  static const search = 'search';
  static const searchPath = '/search';
  static const searchQueryParameter = 'q';
  static const listingTypeQueryParameter = 'type';
  static const sortQueryParameter = 'sort';
  static const nearestSort = 'nearest';
  static const villages = 'villages';
  static const villagesPath = '/villages';
  static const attractionDetails = 'attraction-details';
  static const attractionIdParameter = 'attractionId';
  static const attractionDetailsPath = '/attractions/:$attractionIdParameter';
  static const listingDetails = 'listing-details';
  static const enquire = 'enquire';
  static const enquirePath = '/discover/:module/:contentId/enquire';
  static const enquiryDetails = 'enquiry-details';
  static const enquiryDetailsPath = '/enquiries/:enquiryId';
  static const villagerEnquiryDetails = 'villager-enquiry-details';
  static const villagerEnquiryDetailsPath =
      '/villager/workspace/enquiries/:enquiryId';
  static const touristListingDetails = 'tourist-listing-details';
  static const touristListingDetailsPath = '/discover/:module/:contentId';
  static const listingIdParameter = 'listingId';
  static const listingDetailsPath = '/listings/:$listingIdParameter';
  static const activity = 'activity';
  static const activityPath = '/activity';
  static const request = 'listing-request';
  static const requestPath = '$listingDetailsPath/request';
  static const activityDetails = 'activity-details';
  static const activityIdParameter = 'activityId';
  static const activityDetailsPath = '$activityPath/:$activityIdParameter';
  static const requestConfirmation = 'request-confirmation';
  static const requestConfirmationPath = '$activityDetailsPath/confirmation';
  static const returnToQueryParameter = 'returnTo';
  static const profile = 'profile';
  static const profilePath = '/profile';
  static const signIn = 'sign-in';
  static const signInPath = '/sign-in';
  static const verifyEmail = 'verify-email';
  static const verifyEmailPath = '/verify-email';
  static const editProfile = 'edit-profile';
  static const editProfilePath = '/profile/edit';
  static const accountRole = 'account-role';
  static const accountRolePath = '/account-role';
  static const villagerRegister = 'villager-register';
  static const villagerSignIn = 'villager-sign-in';
  static const villagerSignInPath = '/villager/sign-in';
  static const villagerRegisterPath = '/villager/register';
  static const villagerVerifyPhone = 'villager-verify-phone';
  static const villagerVerifyPhonePath = '/villager/verify-phone';
  static const villagerApproval = 'villager-approval';
  static const villagerApprovalPath = '/villager/approval';
  static const villagerProfile = 'villager-profile';
  static const villagerProfilePath = '/villager/profile';
  static const villagerWorkspace = 'villager-workspace';
  static const villagerWorkspacePath = '/villager/workspace';
  static const villagerListings = 'villager-listings';
  static const villagerListingsPath = '$villagerWorkspacePath/listings';
  static const villagerEnquiries = 'villager-enquiries';
  static const villagerEnquiriesPath = '$villagerWorkspacePath/enquiries';

  static const villagerCreateListing = 'villager-create-listing';
  static const villagerContentChooser = 'villager-content-chooser';
  static const villagerContentChooserPath =
      '$villagerWorkspacePath/content/new';
  static const villagerContentSection = 'villager-content-section';
  static const villagerContentSectionPath =
      '$villagerWorkspacePath/content/:module';
  static const villagerCreateContent = 'villager-create-content';
  static const villagerCreateContentPath = '$villagerContentSectionPath/new';
  static const villagerEditContent = 'villager-edit-content';
  static const villagerViewContent = 'villager-view-content';
  static const villagerViewContentPath =
      '$villagerContentSectionPath/:contentId';
  static const villagerEditContentPath =
      '$villagerContentSectionPath/:contentId/edit';
  static const villagerCreateListingPath = '$villagerListingsPath/new';
  static const villagerListingDetails = 'villager-listing-details';
  static const villagerListingDetailsPath =
      '$villagerListingsPath/:$listingIdParameter';
  static const villagerEditListing = 'villager-edit-listing';
  static const villagerEditListingPath = '$villagerListingDetailsPath/edit';
  static const villagerRequestDetails = 'villager-request-details';
  static const villagerRequestDetailsPath =
      '$villagerWorkspacePath/requests/:$activityIdParameter';
}
