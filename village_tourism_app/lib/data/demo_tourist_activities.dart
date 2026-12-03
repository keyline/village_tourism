import '../models/tourist_activity.dart';
import '../models/tourist_profile.dart';
import 'demo_listings.dart';

List<TouristActivity> sampleActivities(TouristProfile profile, DateTime now) =>
    [
      for (final (index, listingId) in [
        (1, 'gotipua-evening'),
        (2, 'homestay'),
        (3, 'pipili-applique'),
      ])
        TouristActivity(
          id: 'SAMPLE-$index',
          email: profile.email,
          name: profile.displayName,
          phone: profile.phone,
          listing: listingById(listingId)!,
          createdAt: now.subtract(Duration(days: index)),
          hostReply: index == 3
              ? 'Thank you for your interest. Our applique pieces are handmade in Pipili, with different colours and designs available. You are welcome to visit the collective to see the collection and discuss your preferences.'
              : '',
          repliedAt: index == 3 ? now.subtract(const Duration(days: 2)) : null,
          message: index == 1
              ? ''
              : index == 2
              ? 'Could you share details about a two-night village stay?'
              : 'I would like to know more about the handmade applique pieces.',
          isSample: true,
        ),
    ];
