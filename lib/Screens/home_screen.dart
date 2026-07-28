import 'dart:async';

import 'package:fast_quote/Screens/Settings/Components/Profile/profile_provider.dart';
import 'package:fast_quote/Utils/common_functions.dart';
import 'package:fast_quote/Utils/constants.dart';
import 'package:fast_quote/Utils/in_app_tour_target.dart';
import 'package:fast_quote/Utils/local_shared_preferences.dart';
import 'package:fast_quote/Utils/route_names.dart';
import 'package:fast_quote/Widgets/Anime/fade_in_anime.dart';
import 'package:fast_quote/Widgets/animated_dialogue.dart';
import 'package:fast_quote/Widgets/no_internet_widget.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_svg/svg.dart';
import 'package:provider/provider.dart';
import 'package:tutorial_coach_mark/tutorial_coach_mark.dart';

import 'Auth/internet_provider.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final stepsToStart = GlobalKey();
  final customerSupKey = GlobalKey();
  final listOfDataKey = GlobalKey();
  final customerKey = GlobalKey();
  final productKey = GlobalKey();
  final termsKey = GlobalKey();
  final settingsKey = GlobalKey();
  final mainKey = GlobalKey();
  bool tutorialMark = false;

  late TutorialCoachMark tutorialCoachMark;

  // ---------------------------------------------------------------------
  // Tutorial / app-tour
  // ---------------------------------------------------------------------

  void _initHomeScreenAppTour(bool isVisible) {
    tutorialCoachMark = TutorialCoachMark(
      targets: addHomeTargetsPage(
        isStepsVisible: isVisible,
        stepsToStart: stepsToStart,
        customerSupKey: customerSupKey,
        listOfDataKey: listOfDataKey,
        customerKey: customerKey,
        productKey: productKey,
        termsKey: termsKey,
        settingsKey: settingsKey,
        mainKey: mainKey,
      ),
      colorShadow: primaryColor,
      paddingFocus: 10,
      hideSkip: false,
      opacityShadow: 0.8,
      textStyleSkip: TextStyle(fontWeight: FontWeight.bold, color: whiteColor),
      onFinish: () {
        LocalPreferences().setTutorialCompleteBool(true);
      },
      onSkip: () {
        LocalPreferences().setTutorialCompleteBool(true);
        return true;
      },
    );
  }

  void _showHomeScreenAppTour() {
    Future.delayed(const Duration(seconds: 1), () {
      LocalPreferences().getTutorialCompleteBool().then((value) {
        if (value == false) {
          if (context.mounted) {
            setState(() => tutorialMark = false);
            tutorialCoachMark.show(context: context);
          }
        } else {
          setState(() => tutorialMark = false);
        }
      });
    });
  }

  @override
  void initState() {
    SystemChrome.setSystemUIOverlayStyle(
      SystemUiOverlayStyle(
        systemNavigationBarColor: bgColor,
        systemNavigationBarIconBrightness: Brightness.dark,
        statusBarColor: bgColor,
        statusBarIconBrightness: Brightness.dark,
      ),
    );

    saveInitData();
    super.initState();
  }

  // ---------------------------------------------------------------------
  // Navigation helpers (unchanged routes/args, kept for compatibility)
  // ---------------------------------------------------------------------

  navigateToSettings() async {
    await Navigator.pushNamed(context, RouteNames.settingsScreen).then(onRefresh);
  }

  navigateToSubscription() async {
    await Navigator.pushNamed(context, RouteNames.subscriptionScreen).then(onRefresh);
  }

  navigateToBusinessSettings() async {
    await Navigator.pushNamed(context, RouteNames.manageBusiness).then(onRefresh);
  }

  navigateToQuotationSettings() async {
    await Navigator.pushNamed(context, RouteNames.quotationSetting).then(onRefresh);
  }

  navigateToInvoiceSettings() async {
    await Navigator.pushNamed(context, RouteNames.invoiceSetting).then(onRefresh);
  }

  navigateToCreateEnquiry() async {
    await Navigator.pushNamed(
      context,
      RouteNames.createEnquiry,
      arguments: {"enquiryData": "", "from": "home"},
    ).then(onRefresh);
  }

  navigateToEnquiryList() async {
    await Navigator.pushNamed(context, RouteNames.enquiryList).then(onRefresh);
  }

  navigateToCreateQuotation() async {
    await Navigator.pushNamed(
      context,
      RouteNames.createQuotation,
      arguments: {
        "quotationData": "",
        "quotationNo": "",
        "from": "Home",
        "enqId": "",
      },
    ).then(onRefresh);
  }

  navigateToQuotationList() async {
    await Navigator.pushNamed(context, RouteNames.quotationList).then(onRefresh);
  }

  navigateToCreateInvoice() async {
    await Navigator.pushNamed(
      context,
      RouteNames.createInvoice,
      arguments: {"invoiceData": "", "invoiceNo": "", "from": "Home"},
    ).then(onRefresh);
  }

  navigateToInvoiceList() async {
    await Navigator.pushNamed(context, RouteNames.invoiceList).then(onRefresh);
  }

  navigateToSavedTemplates() async {
    await Navigator.pushNamed(context, RouteNames.templatesScreen).then(onRefresh);
  }

  FutureOr onRefresh(dynamic value) {
    saveInitData();
  }

  saveInitData() async {
    WidgetsBinding.instance.addPostFrameCallback((timeStamp) {
      final provider = Provider.of<ProfileProvider>(context, listen: false);
      provider.getProfile(context).then((value) {
        setState(() => tutorialMark = true);
        provider.getHomeData(context).then((value) {
          _initHomeScreenAppTour(
            provider.isQuotationFill &&
                provider.isBusinessFill &&
                provider.isInvoiceFill,
          );
          _showHomeScreenAppTour();
        });
      });
    });

    String taxLabel = await LocalPreferences().getTaxLabel() ?? "";
    String productHsnLabel = await LocalPreferences().getProductHSNLabel() ?? "";
    String otherChargesLabel = await LocalPreferences().getOtherChargesLabel() ?? "";
    if (taxLabel.isEmpty) LocalPreferences().setTaxLabel("Tax");
    if (productHsnLabel.isEmpty) LocalPreferences().setProductHSNLabel("HSN");
    if (otherChargesLabel.isEmpty) {
      LocalPreferences().setOtherChargesLabel("Other Charges");
    }
  }

  // ---------------------------------------------------------------------
  // Gated-action helper — replaces the ~10 duplicated
  // "if setup incomplete -> CustomDialog; else if subscription expired ->
  // SubscriptionErrorCustomDialog; else -> proceed" blocks that used to be
  // copy-pasted under every card's onTap.
  // ---------------------------------------------------------------------

  void _handleGatedTap({
    required bool isSetupComplete,
    required VoidCallback onProceed,
    required VoidCallback onIncompleteSetup,
    required String incompleteMessage,
  }) {
    final provider = Provider.of<ProfileProvider>(context, listen: false);

    if (!isSetupComplete) {
      showDialog(
        context: context,
        builder: (_) => CustomDialog(
          onTap: () {
            Navigator.pop(context);
            onIncompleteSetup();
          },
          text: incompleteMessage,
        ),
      );
      return;
    }

    if (provider.status) {
      showDialog(
        context: context,
        builder: (_) => SubscriptionErrorCustomDialog(
          btnText: "Subscribe",
          onTap: () {
            Navigator.pop(context);
            navigateToSubscription();
          },
          text: "Your Subscription is ended.",
        ),
      );
      return;
    }

    onProceed();
  }

  String get _greeting {
    final hour = DateTime.now().hour;
    if (hour < 12) return "Good Morning";
    if (hour < 17) return "Good Afternoon";
    return "Good Evening";
  }

  @override
  Widget build(BuildContext context) {
    final provider = Provider.of<ProfileProvider>(context);
    final networkStatus = Provider.of<NetworkStatus>(context);
    final setupComplete = provider.isQuotationFill &&
        provider.isBusinessFill &&
        provider.isInvoiceFill;

    return Material(
      child: Scaffold(
        backgroundColor: bgColor,
        body: networkStatus == NetworkStatus.online
            ? Center(
          child: Container(
            alignment: Alignment.center,
            constraints: const BoxConstraints(minWidth: 800, maxWidth: 800),
            child: AbsorbPointer(
              absorbing: tutorialMark,
              child: SingleChildScrollView(
                physics: const BouncingScrollPhysics(),
                child: Column(
                  children: [
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 16.0),
                      child: Column(
                        children: [
                          SizedBox(height: 52.h),
                          _buildHeader(provider),
                          SizedBox(height: 20.h),
                          _buildCountsAndTemplates(provider),
                          SizedBox(height: 22.h),
                          _buildManageRow(),
                        ],
                      ),
                    ),
                    if (!setupComplete) ...[
                      SizedBox(height: 18.h),
                      _buildStepsToStartCard(provider),
                    ],
                    SizedBox(height: 22.h),
                    _buildQuickActionsPanel(provider),
                  ],
                ),
              ),
            ),
          ),
        )
            : const NoInternetWidget(),
      ),
    );
  }

  // ---------------------------------------------------------------------
  // Header: greeting + support pill
  // ---------------------------------------------------------------------

  Widget _buildHeader(ProfileProvider provider) {
    return FadeInWidget(
      duration: const Duration(milliseconds: 400),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '$_greeting 👋',
                  style: TextStyle(
                    fontSize: 14.5.sp,
                    color: secondary.withOpacity(0.85),
                    fontWeight: FontWeight.w600,
                    letterSpacing: 0.2,
                  ),
                ),
                SizedBox(height: 4.h),
                Text(
                  provider.userName,
                  style: TextStyle(
                    fontWeight: FontWeight.w800,
                    fontSize: 25.sp,
                    color: primaryColor,
                    letterSpacing: -0.5,
                    height: 1.1,
                  ),
                ),
              ],
            ),
          ),
          SizedBox(width: 12.w),
          Material(
            color: Colors.transparent,
            child: InkWell(
              key: customerSupKey,
              borderRadius: BorderRadius.circular(16.r),
              onTap: () => Navigator.pushNamed(context, RouteNames.supportScreen),
              child: Container(
                padding: EdgeInsets.symmetric(horizontal: 14.w, vertical: 10.h),
                decoration: BoxDecoration(
                  color: primaryColor.withOpacity(0.08),
                  borderRadius: BorderRadius.circular(16.r),
                  border: Border.all(color: primaryColor.withOpacity(0.15)),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    SvgPicture.asset(
                      "assets/images/support.svg",
                      height: 17.sp,
                      colorFilter: ColorFilter.mode(primaryColor, BlendMode.srcIn),
                    ),
                    SizedBox(width: 6.w),
                    Text(
                      "Support",
                      style: TextStyle(
                        color: primaryColor,
                        fontWeight: FontWeight.w700,
                        fontSize: 13.sp,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ---------------------------------------------------------------------
  // Enquiry / Quotation / Invoice counts + Templates CTA
  // ---------------------------------------------------------------------

  Widget _buildCountsAndTemplates(ProfileProvider provider) {
    return Column(
      key: listOfDataKey,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Expanded(
              child: FadeInWidget(
                duration: const Duration(milliseconds: 300),
                child: ModernCountCard(
                  count: provider.enquiryLength.toString(),
                  title: "Enquiries",
                  gradientColors: const [Color(0xFF8E2DE2), Color(0xFF4A00E0)],
                  onTap: () => _handleGatedTap(
                    isSetupComplete: provider.isBusinessFill,
                    onProceed: navigateToEnquiryList,
                    onIncompleteSetup: navigateToBusinessSettings,
                    incompleteMessage:
                    "Fill the Business Settings details first for viewing Enquiries.",
                  ),
                ),
              ),
            ),
            SizedBox(width: 10.w),
            Expanded(
              child: FadeInWidget(
                duration: const Duration(milliseconds: 400),
                child: ModernCountCard(
                  count: provider.quotationLength.toString(),
                  title: "Quotations",
                  gradientColors: const [Color(0xFF11998E), Color(0xFF38EF7D)],
                  onTap: () => _handleGatedTap(
                    isSetupComplete: provider.isQuotationFill && provider.isBusinessFill,
                    onProceed: navigateToQuotationList,
                    onIncompleteSetup: navigateToQuotationSettings,
                    incompleteMessage:
                    "Fill Invoice and Business Settings first for viewing Quotations.",
                  ),
                ),
              ),
            ),
            SizedBox(width: 10.w),
            Expanded(
              child: FadeInWidget(
                duration: const Duration(milliseconds: 500),
                child: ModernCountCard(
                  count: provider.invoiceLength.toString(),
                  title: "Invoices",
                  gradientColors: const [Color(0xFF2193B0), Color(0xFF6DD5ED)],
                  onTap: () => _handleGatedTap(
                    isSetupComplete: provider.isInvoiceFill && provider.isBusinessFill,
                    onProceed: navigateToInvoiceList,
                    onIncompleteSetup: navigateToInvoiceSettings,
                    incompleteMessage:
                    "Fill Invoice and Business Settings first for viewing Invoices.",
                  ),
                ),
              ),
            ),
          ],
        ),
        SizedBox(height: 12.h),
        FadeInWidget(
          duration: const Duration(milliseconds: 500),
          child: _TemplatesBanner(
            onTap: () => _handleGatedTap(
              isSetupComplete: provider.isBusinessFill,
              onProceed: navigateToSavedTemplates,
              onIncompleteSetup: navigateToSavedTemplates,
              incompleteMessage:
              "Fill the Business Settings details first for viewing Enquiries.",
            ),
          ),
        ),
      ],
    );
  }

  // ---------------------------------------------------------------------
  // Customer / Product / Terms / Settings row
  // ---------------------------------------------------------------------

  Widget _buildManageRow() {
    return FadeInWidget(
      duration: const Duration(milliseconds: 600),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
        children: [
          ManageDashboard(
            key: customerKey,
            title: "Customer",
            iconString: "assets/images/customer.svg",
            onPressed: () => Navigator.of(context).pushNamed(
              RouteNames.customerScreen,
              arguments: {"from": "false"},
            ),
          ),
          ManageDashboard(
            key: productKey,
            title: "Product",
            iconString: "assets/images/product.svg",
            onPressed: () => Navigator.pushNamed(
              context,
              RouteNames.productScreen,
              arguments: {"from": "false", "fromPage": "Home", "action": "Home"},
            ),
          ),
          ManageDashboard(
            key: termsKey,
            title: "Terms",
            iconString: "assets/images/terms.svg",
            onPressed: () => Navigator.pushNamed(
              context,
              RouteNames.termsScreen,
              arguments: {"initPage": 0},
            ),
          ),
          ManageDashboard(
            key: settingsKey,
            title: "Settings",
            iconString: "assets/images/settings.svg",
            onPressed: navigateToSettings,
          ),
        ],
      ),
    );
  }

  // ---------------------------------------------------------------------
  // "Steps to start" onboarding card
  // ---------------------------------------------------------------------

  Widget _buildStepsToStartCard(ProfileProvider provider) {
    return Container(
      key: stepsToStart,
      margin: const EdgeInsets.symmetric(horizontal: 16.0),
      decoration: BoxDecoration(
        color: const Color(0xFFFFFBEB),
        borderRadius: BorderRadius.circular(16.r),
        border: Border.all(color: const Color(0xFFFCD34D), width: 1.2),
        boxShadow: [
          BoxShadow(
            color: Colors.amber.withValues(alpha: 0.08),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Padding(
        padding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 16.h),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(Icons.check_circle_outline_rounded, color: primaryColor, size: 20.sp),
                SizedBox(width: 8.w),
                Text(
                  "Steps to start using FastQuote :",
                  style: TextStyle(
                    fontWeight: FontWeight.w700,
                    fontSize: 14.sp,
                    color: primaryColor,
                  ),
                ),
              ],
            ),
            SizedBox(height: 12.h),
            StepsToStart(
              isTrue: provider.isBusinessFill,
              step: "1. Fill your Business Settings.",
              onTap: navigateToBusinessSettings,
            ),
            SizedBox(height: 8.h),
            StepsToStart(
              isTrue: provider.isQuotationFill,
              step: "2. Fill your Quotation Settings.",
              onTap: navigateToQuotationSettings,
            ),
            SizedBox(height: 8.h),
            StepsToStart(
              isTrue: provider.isInvoiceFill,
              step: "3. Fill your Invoice Settings.",
              onTap: navigateToInvoiceSettings,
            ),
          ],
        ),
      ),
    );
  }

  // ---------------------------------------------------------------------
  // Bottom "Quick Actions" sheet
  // ---------------------------------------------------------------------

  Widget _buildQuickActionsPanel(ProfileProvider provider) {
    final quickActions = <_QuickActionSpec>[
      _QuickActionSpec(
        title: 'Create Enquiry',
        icon: 'assets/images/fileadd.svg',
        delayMs: 800,
        onPressed: () => _handleGatedTap(
          isSetupComplete: provider.isBusinessFill,
          onProceed: navigateToCreateEnquiry,
          onIncompleteSetup: navigateToBusinessSettings,
          incompleteMessage:
          "Fill the Business Settings details first for creating Enquiries.",
        ),
      ),
      _QuickActionSpec(
        title: 'Enquiry List',
        icon: 'assets/images/fileedit.svg',
        delayMs: 700,
        onPressed: () => _handleGatedTap(
          isSetupComplete: provider.isBusinessFill,
          onProceed: navigateToEnquiryList,
          onIncompleteSetup: navigateToBusinessSettings,
          incompleteMessage:
          "Fill the Business Settings details first for viewing Enquiries.",
        ),
      ),
      _QuickActionSpec(
        title: 'Create Quotation',
        icon: 'assets/images/fileadd.svg',
        delayMs: 900,
        onPressed: () => _handleGatedTap(
          isSetupComplete: provider.isQuotationFill && provider.isBusinessFill,
          onProceed: navigateToCreateQuotation,
          onIncompleteSetup: navigateToQuotationSettings,
          incompleteMessage:
          "Fill Quotation and Business Settings first for creating Quotations.",
        ),
      ),
      _QuickActionSpec(
        title: 'Quotation List',
        icon: 'assets/images/fileedit.svg',
        delayMs: 800,
        onPressed: () => _handleGatedTap(
          isSetupComplete: provider.isQuotationFill && provider.isBusinessFill,
          onProceed: navigateToQuotationList,
          onIncompleteSetup: navigateToQuotationSettings,
          incompleteMessage:
          "Fill Quotation and Business Settings first for viewing Quotations.",
        ),
      ),
      _QuickActionSpec(
        title: 'Create Invoice',
        icon: 'assets/images/fileadd.svg',
        delayMs: 1000,
        onPressed: () => _handleGatedTap(
          isSetupComplete: provider.isInvoiceFill && provider.isBusinessFill,
          onProceed: navigateToCreateInvoice,
          onIncompleteSetup: navigateToInvoiceSettings,
          incompleteMessage:
          "Fill Invoice and Business Settings first for creating Invoices.",
        ),
      ),
      _QuickActionSpec(
        title: 'Invoice List',
        icon: 'assets/images/fileedit.svg',
        delayMs: 1100,
        onPressed: () => _handleGatedTap(
          isSetupComplete: provider.isInvoiceFill && provider.isBusinessFill,
          onProceed: navigateToInvoiceList,
          onIncompleteSetup: navigateToInvoiceSettings,
          incompleteMessage:
          "Fill Invoice and Business Settings first for viewing Invoices.",
        ),
      ),
      _QuickActionSpec(
        title: 'Challan List',
        icon: 'assets/images/fileedit.svg',
        delayMs: 1100,
        onPressed: () => Navigator.pushNamed(context, RouteNames.challanList),
      ),
      _QuickActionSpec(
        title: 'Market Place',
        icon: 'assets/images/market_place.svg',
        delayMs: 1100,
        onPressed: () => CommonFunctions.showWarningSnackbar(context, "Comming Soon.."),
      ),
    ];

    return Container(
      key: mainKey,
      width: double.infinity,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(28.r)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            spreadRadius: 2,
            blurRadius: 16,
            offset: const Offset(0, -4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: EdgeInsets.only(left: 20.w, right: 20.w, top: 22.h, bottom: 4.h),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  "Quick Actions",
                  style: TextStyle(
                    fontSize: 16.sp,
                    fontWeight: FontWeight.bold,
                    color: primaryColor,
                    letterSpacing: -0.2,
                  ),
                ),
                Container(
                  width: 32.w,
                  height: 4.h,
                  decoration: BoxDecoration(
                    color: Colors.grey.shade300,
                    borderRadius: BorderRadius.circular(2.r),
                  ),
                ),
              ],
            ),
          ),
          GridView.count(
            physics: const NeverScrollableScrollPhysics(),
            shrinkWrap: true,
            crossAxisCount: 3,
            childAspectRatio: 0.9,
            children: [
              for (final action in quickActions)
                FadeInWidget(
                  duration: Duration(milliseconds: action.delayMs),
                  child: DashBoardWidget(
                    onPressed: action.onPressed,
                    title: action.title,
                    iconString: action.icon,
                  ),
                ),
            ],
          ),
          SizedBox(height: 16.h),
        ],
      ),
    );
  }
}

class _QuickActionSpec {
  final String title;
  final String icon;
  final int delayMs;
  final VoidCallback onPressed;

  _QuickActionSpec({
    required this.title,
    required this.icon,
    required this.delayMs,
    required this.onPressed,
  });
}

// ---------------------------------------------------------------------
// Reusable widgets
// ---------------------------------------------------------------------

class ModernCountCard extends StatelessWidget {
  final String count;
  final String title;
  final List<Color> gradientColors;
  final VoidCallback onTap;

  const ModernCountCard({
    super.key,
    required this.count,
    required this.title,
    required this.gradientColors,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 84.h,
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: gradientColors,
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(18.r),
        boxShadow: [
          BoxShadow(
            color: gradientColors.first.withOpacity(0.35),
            blurRadius: 12,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(18.r),
          onTap: onTap,
          child: ClipRRect(
            borderRadius: BorderRadius.circular(18.r),
            child: Stack(
              children: [
                Positioned(
                  right: -15.w,
                  top: -15.h,
                  child: Container(
                    height: 55.h,
                    width: 55.w,
                    decoration: BoxDecoration(
                      color: Colors.white.withOpacity(0.15),
                      shape: BoxShape.circle,
                    ),
                  ),
                ),
                Positioned(
                  left: -20.w,
                  bottom: -20.h,
                  child: Container(
                    height: 70.h,
                    width: 70.w,
                    decoration: BoxDecoration(
                      color: Colors.white.withOpacity(0.12),
                      shape: BoxShape.circle,
                    ),
                  ),
                ),
                Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(
                        count,
                        style: TextStyle(
                          fontSize: 21.sp,
                          fontWeight: FontWeight.w800,
                          color: whiteColor,
                          letterSpacing: 0.5,
                        ),
                      ),
                      SizedBox(height: 2.h),
                      Text(
                        title,
                        style: TextStyle(
                          fontWeight: FontWeight.w600,
                          fontSize: 12.5.sp,
                          color: whiteColor.withOpacity(0.92),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Gradient "Templates" call-to-action banner (extracted from the old
/// inline InkWell/Container/Stack block for readability + reuse).
class _TemplatesBanner extends StatelessWidget {
  final VoidCallback onTap;
  const _TemplatesBanner({required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: BorderRadius.circular(14.r),
        onTap: onTap,
        child: Container(
          height: 50.h,
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              colors: [Color(0xFFF2994A), Color(0xFFF2C94C)],
              begin: Alignment.centerLeft,
              end: Alignment.centerRight,
            ),
            borderRadius: BorderRadius.circular(14.r),
            boxShadow: [
              BoxShadow(
                color: const Color(0xFFF2994A).withOpacity(0.3),
                blurRadius: 10,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(14.r),
            child: Stack(
              children: [
                Positioned(
                  right: -10.w,
                  top: -10.h,
                  child: CircleAvatar(
                    radius: 30.r,
                    backgroundColor: Colors.white.withOpacity(0.15),
                  ),
                ),
                Center(
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.style_outlined, color: whiteColor, size: 20.sp),
                      SizedBox(width: 8.w),
                      Text(
                        "Templates",
                        style: TextStyle(
                          fontSize: 16.sp,
                          color: whiteColor,
                          fontWeight: FontWeight.w700,
                          letterSpacing: 0.3,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class ManageDashboard extends StatelessWidget {
  final String title, iconString;
  final VoidCallback onPressed;
  const ManageDashboard({
    super.key,
    required this.title,
    required this.iconString,
    required this.onPressed,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      borderRadius: BorderRadius.circular(16.r),
      onTap: onPressed,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            padding: EdgeInsets.symmetric(vertical: 14.h, horizontal: 16.w),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(16.r),
              border: Border.all(color: primaryColor.withOpacity(0.12), width: 1.2),
              boxShadow: [
                BoxShadow(
                  color: primaryColor.withOpacity(0.06),
                  blurRadius: 10,
                  offset: const Offset(0, 3),
                ),
              ],
            ),
            child: SvgPicture.asset(
              iconString,
              colorFilter: ColorFilter.mode(primaryColor, BlendMode.srcIn),
              height: 28.sp,
            ),
          ),
          SizedBox(height: 6.h),
          Text(
            title,
            style: TextStyle(
              fontWeight: FontWeight.w700,
              color: primaryColor,
              fontSize: 12.sp,
              letterSpacing: 0.2,
            ),
          ),
        ],
      ),
    );
  }
}

class DashBoardWidget extends StatelessWidget {
  final String title, iconString;
  final VoidCallback onPressed;

  const DashBoardWidget({
    super.key,
    required this.onPressed,
    required this.title,
    required this.iconString,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.all(8.0.r),
      child: Container(
        decoration: BoxDecoration(
          color: whiteColor,
          borderRadius: BorderRadius.circular(16.r),
          border: Border.all(color: primaryColor.withOpacity(0.12), width: 1),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.03),
              blurRadius: 8,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            borderRadius: BorderRadius.circular(16.r),
            onTap: onPressed,
            child: Padding(
              padding: EdgeInsets.symmetric(horizontal: 4.w, vertical: 8.h),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  Container(
                    padding: EdgeInsets.all(10.r),
                    decoration: BoxDecoration(
                      color: primaryColor.withOpacity(0.08),
                      shape: BoxShape.circle,
                    ),
                    child: SvgPicture.asset(
                      iconString,
                      height: 24.sp,
                      width: 24.sp,
                      colorFilter: ColorFilter.mode(primaryColor, BlendMode.srcIn),
                    ),
                  ),
                  SizedBox(height: 8.h),
                  Text(
                    title,
                    textAlign: TextAlign.center,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: primaryColor,
                      fontWeight: FontWeight.w700,
                      fontSize: 12.sp,
                      height: 1.2,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class StepsToStart extends StatelessWidget {
  final String step;
  final bool isTrue;
  final VoidCallback onTap;
  const StepsToStart({
    super.key,
    required this.isTrue,
    required this.step,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      borderRadius: BorderRadius.circular(8.r),
      onTap: onTap,
      child: Padding(
        padding: EdgeInsets.symmetric(vertical: 2.h),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Expanded(
              child: Text(
                step,
                style: TextStyle(
                  fontWeight: FontWeight.w600,
                  fontSize: 13.sp,
                  color: Colors.black87,
                ),
              ),
            ),
            Container(
              padding: EdgeInsets.symmetric(horizontal: 10.w, vertical: 4.h),
              decoration: BoxDecoration(
                color: isTrue ? const Color(0xFF10B981) : const Color(0xFFEF4444),
                borderRadius: BorderRadius.circular(6.r),
                boxShadow: [
                  BoxShadow(
                    color: (isTrue ? const Color(0xFF10B981) : const Color(0xFFEF4444))
                        .withValues(alpha: 0.25),
                    blurRadius: 4,
                    offset: const Offset(0, 2),
                  ),
                ],
              ),
              child: Text(
                isTrue ? "Complete" : "Pending",
                style: TextStyle(
                  color: whiteColor,
                  fontWeight: FontWeight.bold,
                  fontSize: 11.sp,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}