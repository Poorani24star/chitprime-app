class AppConstants {
  // Commission & Tax
  static const double commissionRate = 0.03; // 3%
  static const double gstRate = 0.18; // 18%

  // Validation
  static const int minPasswordLength = 6;
  static const int groupCodeLength = 6;
  static const int subGroupCodeLength = 6;

  // Limits
  static const int maxPollOptions = 6;
  static const int minPollOptions = 2;
  static const int maxGroupNameLength = 50;
  static const int maxDescriptionLength = 500;

  // Durations
  static const Duration auctionMinWindow = Duration(hours: 12);
  static const Duration auctionMaxWindow = Duration(hours: 72);
  static const Duration pollMinDuration = Duration(hours: 1);
  static const Duration pollMaxDuration = Duration(days: 30);
  static const Duration fundDeadlineMinFuture = Duration(days: 1);

  // Ranges
  static const double minContribution = 100;
  static const double maxContribution = 100000;
  static const int minMembers = 2;
  static const int maxMembers = 50;
  static const int minCycleDuration = 6; // months
  static const int maxCycleDuration = 36; // months

  // Avatar
  static const int creditScoreDefault = 650;
  static const int creditScoreMin = 0;
  static const int creditScoreMax = 1000;

  // Test credentials
  static const String testAdminUid = 'test_admin_001';
  static const String testAdminEmail = 'test@admin.chitprime.com';
  static const String testAdminPassword = 'Test@123456';
  static const String testMemberUid = 'test_member_001';
  static const String testMemberEmail = 'test@member.chitprime.com';
  static const String testMemberPassword = 'Test@123456';

  // Pagination
  static const int pageSize = 20;
  static const int initialMessagesLimit = 50;

  // Timeouts
  static const Duration networkTimeout = Duration(seconds: 30);
  static const Duration debounceTimeout = Duration(milliseconds: 500);
  static const Duration typingTimeout = Duration(seconds: 3);

  // Animation
  static const Duration shortAnimation = Duration(milliseconds: 300);
  static const Duration mediumAnimation = Duration(milliseconds: 500);
  static const Duration longAnimation = Duration(seconds: 1);

  // Numbers
  static const double initialBidMultiplier = 1.05; // 5% above starting bid
  static const double minBidIncrement = 100; // Minimum bid increase
}
