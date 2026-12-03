abstract final class AppRoutes {
  static const rootPath = '/';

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
  static const listingIdParameter = 'listingId';
  static const listingDetailsPath = '/listings/:$listingIdParameter';
  static const activity = 'activity';
  static const activityPath = '/activity';
  static const profile = 'profile';
  static const profilePath = '/profile';
}
