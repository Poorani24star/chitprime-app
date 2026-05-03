class AppRoutes {
  static const splash = '/';
  static const roleSelect = '/role-select';
  static const adminLogin = '/admin-login';
  static const userLogin = '/user-login';
  static const register = '/register';
  static const groupList = '/groups';
  static const groupDashboard = '/group/:groupId';
  static const subGroupDashboard = '/subgroup/:subGroupId';
  static const createSubGroup = '/create-subgroup/:groupId';
  static const notifications = '/notifications';
  static const profile = '/profile';
  static const adminDashboard = '/admin/:groupId';
  static const memberManagement = '/members/:groupId';
  static const reports = '/reports/:groupId';
  static const chatScreen = '/chat/:subGroupId';
  static const pollsScreen = '/polls/:subGroupId';
  static const fundScreen = '/fund/:subGroupId';
  static const auctionScreen = '/auction/:subGroupId';
  static const lotteryScreen = '/lottery/:subGroupId';
  static const activityScreen = '/activity/:subGroupId';
  static const createFundRequest = '/fund-request/:subGroupId';
  static const createAuction = '/auction-create/:subGroupId';
  static const createLottery = '/lottery-create/:subGroupId';
  static const fundDetail = '/fund-detail/:requestId';
  static const joinGroup = '/join-group';
  static const createGroup = '/create-group';
}
