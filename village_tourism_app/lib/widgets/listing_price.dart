import 'package:intl/intl.dart';

import '../models/listing.dart';

String listingPrice(Listing listing) => listing.price == 0
    ? 'Free entry'
    : NumberFormat.currency(
        locale: 'en_IN',
        symbol: '₹',
        decimalDigits: 0,
      ).format(listing.price);
