import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import '../../config/app_colors.dart';
import '../../models/sub_group_model.dart';
import '../../providers/auth_provider.dart';
import 'tabs/chat_tab.dart';
import 'tabs/polls_tab.dart';
import 'tabs/fund_tab.dart';
import 'tabs/auction_tab.dart';
import 'tabs/lottery_tab.dart';
import 'tabs/activity_tab.dart';

class SubGroupDashboardScreen extends StatefulWidget {
  final SubGroupModel subGroup;
  const SubGroupDashboardScreen({super.key, required this.subGroup});

  @override
  State<SubGroupDashboardScreen> createState() =>
      _SubGroupDashboardScreenState();
}

class _SubGroupDashboardScreenState extends State<SubGroupDashboardScreen>
    with TickerProviderStateMixin {
  late TabController _tabController;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 6, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final currentUser = context.watch<AuthProvider>().currentUser;
    final isAdmin = currentUser?.uid == widget.subGroup.adminUid;
    final cycleProgress = widget.subGroup.cycleDuration > 0
        ? widget.subGroup.currentCycle / widget.subGroup.cycleDuration
        : 0.0;

    return Scaffold(
      body: NestedScrollView(
        headerSliverBuilder: (context, innerBoxIsScrolled) => [
          SliverAppBar(
            pinned: true,
            floating: false,
            expandedHeight: 0,
            flexibleSpace: Container(
              decoration:
                  const BoxDecoration(gradient: AppColors.primaryGradient),
            ),
            leading: IconButton(
              icon: const Icon(Icons.arrow_back, color: Colors.white),
              onPressed: () => Navigator.pop(context),
            ),
            title: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  widget.subGroup.subGroupName,
                  style: GoogleFonts.poppins(
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                    color: Colors.white,
                  ),
                  overflow: TextOverflow.ellipsis,
                ),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.2),
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: Text(
                    _fundTypeLabel(widget.subGroup.fundType),
                    style: GoogleFonts.poppins(
                      fontSize: 10,
                      color: Colors.white,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ),
              ],
            ),
            actions: [
              IconButton(
                icon: const Icon(Icons.notifications_outlined,
                    color: Colors.white),
                onPressed: () {},
              ),
              if (isAdmin)
                PopupMenuButton<String>(
                  icon: const Icon(Icons.more_vert, color: Colors.white),
                  onSelected: (val) {},
                  itemBuilder: (_) => const [
                    PopupMenuItem(value: 'pause', child: Text('Pause Group')),
                    PopupMenuItem(value: 'edit', child: Text('Edit Group')),
                  ],
                ),
            ],
            bottom: PreferredSize(
              preferredSize: const Size.fromHeight(kTextTabBarHeight + 80),
              child: Column(
                children: [
                  // Sticky header
                  Container(
                    color: Colors.white,
                    padding: const EdgeInsets.symmetric(
                        horizontal: 16, vertical: 10),
                    child: Column(
                      children: [
                        Row(
                          children: [
                            Text(
                              'Cycle ${widget.subGroup.currentCycle}/${widget.subGroup.cycleDuration}',
                              style: GoogleFonts.poppins(
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                                color: AppColors.textPrimary,
                              ),
                            ),
                            const SizedBox(width: 8),
                            Container(
                              width: 4,
                              height: 4,
                              decoration: const BoxDecoration(
                                color: AppColors.textSecondary,
                                shape: BoxShape.circle,
                              ),
                            ),
                            const SizedBox(width: 8),
                            Text(
                              '₹${widget.subGroup.monthlyContribution.toStringAsFixed(0)}/month',
                              style: GoogleFonts.poppins(
                                fontSize: 12,
                                color: AppColors.textSecondary,
                              ),
                            ),
                            const Spacer(),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 10, vertical: 4),
                              decoration: BoxDecoration(
                                color: AppColors.successLight,
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: Text(
                                '✅ Paid',
                                style: GoogleFonts.poppins(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w600,
                                  color: AppColors.success,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 6),
                        ClipRRect(
                          borderRadius: BorderRadius.circular(4),
                          child: LinearProgressIndicator(
                            value: cycleProgress.clamp(0.0, 1.0),
                            backgroundColor: AppColors.surface,
                            color: AppColors.secondary,
                            minHeight: 6,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              'Cycle Progress',
                              style: GoogleFonts.poppins(
                                fontSize: 10,
                                color: AppColors.textSecondary,
                              ),
                            ),
                            Text(
                              '${(cycleProgress * 100).toStringAsFixed(0)}%',
                              style: GoogleFonts.poppins(
                                fontSize: 10,
                                fontWeight: FontWeight.w600,
                                color: AppColors.secondary,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  // TabBar
                  Container(
                    color: Colors.white,
                    child: TabBar(
                      controller: _tabController,
                      isScrollable: true,
                      tabAlignment: TabAlignment.start,
                      labelStyle: GoogleFonts.poppins(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                      ),
                      unselectedLabelStyle: GoogleFonts.poppins(
                        fontSize: 12,
                        fontWeight: FontWeight.w400,
                      ),
                      labelColor: AppColors.primary,
                      unselectedLabelColor: AppColors.textSecondary,
                      indicatorColor: AppColors.primary,
                      indicatorSize: TabBarIndicatorSize.label,
                      dividerColor: AppColors.divider,
                      tabs: const [
                        Tab(
                            icon: Icon(Icons.chat_bubble_outline, size: 16),
                            text: 'Chat'),
                        Tab(
                            icon: Icon(Icons.poll_outlined, size: 16),
                            text: 'Polls'),
                        Tab(
                            icon: Icon(Icons.account_balance_wallet_outlined,
                                size: 16),
                            text: 'Fund'),
                        Tab(
                            icon: Icon(Icons.gavel_outlined, size: 16),
                            text: 'Auction'),
                        Tab(
                            icon: Icon(Icons.casino_outlined, size: 16),
                            text: 'Lottery'),
                        Tab(
                            icon: Icon(Icons.campaign_outlined, size: 16),
                            text: 'Activity'),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
        body: TabBarView(
          controller: _tabController,
          children: [
            ChatTab(subGroup: widget.subGroup, isAdmin: isAdmin),
            PollsTab(subGroup: widget.subGroup, isAdmin: isAdmin),
            FundTab(subGroup: widget.subGroup, isAdmin: isAdmin),
            AuctionTab(subGroup: widget.subGroup, isAdmin: isAdmin),
            LotteryTab(subGroup: widget.subGroup, isAdmin: isAdmin),
            ActivityTab(subGroup: widget.subGroup, isAdmin: isAdmin),
          ],
        ),
      ),
    );
  }

  String _fundTypeLabel(String type) {
    switch (type) {
      case 'auction':
        return '🔨 Auction';
      case 'lottery':
        return '🎲 Lottery';
      case 'on_request':
        return '📋 On-request';
      case 'festival':
        return '🎉 Festival';
      default:
        return type;
    }
  }
}
