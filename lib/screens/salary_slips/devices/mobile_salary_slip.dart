import 'dart:io';
import 'package:auto_size_text/auto_size_text.dart';
import 'package:path_provider/path_provider.dart';
import 'package:open_app_file/open_app_file.dart';
import 'package:cn_pocket_hr/l10n/app_localizations.dart' show AppLocalizations;
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_svg/svg.dart';
import 'package:intl/intl.dart';
// import 'package:cn_pocket_hr/screens/salary_slips/devices/mobile_salary_slip_detail.dart';

import 'package:cn_pocket_hr/constants/slideanimation.dart';
import 'package:cn_pocket_hr/screens/notifications/notifications.dart';
import 'package:cn_pocket_hr/api/api_service.dart';
import 'package:cn_pocket_hr/helpers/hr_colors.dart';
import 'package:cn_pocket_hr/services/fcm_service.dart';
import 'package:cn_pocket_hr/helpers/design_config.dart';
import 'package:cn_pocket_hr/ui/theme/app_tokens.dart';
import 'package:cn_pocket_hr/ui/widgets/app_design_primitives.dart';

class MobileSalarySlip extends StatefulWidget {
  const MobileSalarySlip({Key? key}) : super(key: key);

  @override
  State<MobileSalarySlip> createState() => _MobileSalarySlipState();
}

class _MobileSalarySlipState extends State<MobileSalarySlip>
    with TickerProviderStateMixin {
  final GlobalKey<ScaffoldState> _scaffoldKey = GlobalKey<ScaffoldState>();
  AnimationController? _animationController;
  final APIService _api = APIService();
  bool _shownSalaryMessage =
      false; // guard to show API message only once per page load

  // Theme aligned with Attendance / Leave screens
  static const Color _pageBg = Color.fromARGB(255, 248, 250, 252);
  static const Color _surface = Color.fromARGB(255, 248, 250, 252);
  static const double _g8 = 8;
  static const double _g12 = 12;
  static const double _g16 = 16;

  // Fonts (keep sizes; normalize weights)
  static const FontWeight _wSemi = FontWeight.w600;
  static const FontWeight _wBold = FontWeight.w700;
  static const FontWeight _wBlack = FontWeight.w900;

  // Render HTML only when there is actual content to show.
  bool get _hasHtml => htmlData.trim().isNotEmpty;

  void showTopToast(String message,
      {Color? background,
      Duration duration = const Duration(seconds: 3),
      VoidCallback? onTap}) {
    DesignConfig.showTopToast(context, message, background: background);
  }

  @override
  void initState() {
    super.initState();
    SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);

    _animationController = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 2000));
    // kick off load
    _loadSlips();
  }

  @override
  void dispose() {
    _animationController?.dispose();
    super.dispose();
  }

  Widget _topActions() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.gutter,
        8,
        AppSpacing.gutter,
        8,
      ),
      child: Row(
        children: [
          InkWell(
            onTap: () => Navigator.of(context).maybePop(),
            borderRadius: BorderRadius.circular(AppRadius.pill),
            child: Container(
              width: 36,
              height: 36,
              decoration: BoxDecoration(
                color: AppSemanticColors.surfaceMuted,
                borderRadius: BorderRadius.circular(AppRadius.pill),
                border: Border.all(color: AppSemanticColors.divider),
              ),
              child: const Icon(
                Icons.arrow_back_ios_new_rounded,
                color: AppSemanticColors.textDark,
                size: 16,
              ),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              AppLocalizations.of(context)!.salarySlips,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: AppTypography.pageTitle,
            ),
          ),
          InkWell(
            onTap: () async {
              await Navigator.pushNamed(context, HRNotifications.routeName);
              await FCMService.loadUnreadCount();
            },
            borderRadius: BorderRadius.circular(AppRadius.pill),
            child: ValueListenableBuilder<int>(
              valueListenable: FCMService.unreadCount,
              builder: (context, count, _) => Stack(
                clipBehavior: Clip.none,
                children: [
                  Container(
                    width: 36,
                    height: 36,
                    decoration: BoxDecoration(
                      color: AppSemanticColors.surfaceMuted,
                      borderRadius: BorderRadius.circular(AppRadius.pill),
                      border: Border.all(color: AppSemanticColors.divider),
                    ),
                    child: Center(
                      child: SvgPicture.asset(
                        "assets/svg/notifications_icon.svg",
                        width: 18,
                        height: 18,
                        colorFilter: const ColorFilter.mode(
                          AppSemanticColors.textDark,
                          BlendMode.srcIn,
                        ),
                      ),
                    ),
                  ),
                  if (count > 0)
                    Positioned(
                      top: -3,
                      right: -3,
                      child: Container(
                        padding: const EdgeInsets.all(3),
                        decoration: const BoxDecoration(
                          color: AppSemanticColors.danger,
                          shape: BoxShape.circle,
                        ),
                        constraints: const BoxConstraints(
                          minWidth: 16,
                          minHeight: 16,
                        ),
                        child: Text(
                          count > 99 ? '99+' : '$count',
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 9,
                            fontWeight: FontWeight.bold,
                          ),
                          textAlign: TextAlign.center,
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSlipsSkeleton() {
    return AppShimmer(
      child: Column(
        children: List.generate(
          6,
          (_) => Container(
            padding: const EdgeInsets.symmetric(vertical: 12),
            decoration: const BoxDecoration(
              border: Border(
                bottom: BorderSide(color: AppSemanticColors.divider),
              ),
            ),
            child: const Row(
              children: [
                AppSkeletonBox(width: 40, height: 40, radius: 10),
                SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      AppSkeletonBox(width: 120, height: 13),
                      SizedBox(height: 6),
                      AppSkeletonBox(width: 160, height: 11),
                    ],
                  ),
                ),
                SizedBox(width: 10),
                AppSkeletonBox(width: 72, height: 20, radius: AppRadius.pill),
              ],
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: const SystemUiOverlayStyle(
        statusBarColor: Colors.transparent,
        statusBarIconBrightness: Brightness.dark,
        statusBarBrightness: Brightness.light,
      ),
      child: Scaffold(
        key: _scaffoldKey,
        backgroundColor: AppSemanticColors.surface,
        body: SafeArea(
          child: Stack(
            children: [
              SingleChildScrollView(
                physics: const AlwaysScrollableScrollPhysics(),
                child: Column(
                  children: [
                    _topActions(),
                    const Divider(
                      height: 1,
                      thickness: 1,
                      color: AppSemanticColors.divider,
                    ),
                    Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: AppSpacing.gutter,
                      ),
                      child: Column(
                        children: [
                          const SizedBox(height: 12),
                          AppSectionHeader(
                            title: AppLocalizations.of(context)!.salarySlipHistory,
                          ),
                          const SizedBox(height: 10),
                          showSlips(),
                          const SizedBox(height: 24),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              if (_hasHtml) showHtml(),
            ],
          ),
        ),
      ),
    );
  }

  Widget showSlips() {
    return FutureBuilder<Map<String, dynamic>>(
      future: _api.getSalarySlips(),
      builder: (context, snap) {
        if (!snap.hasData) {
          return _buildSlipsSkeleton();
        }

        final data = snap.data!;
        final int statusCode = (data['statusCode'] ?? 200) as int;
        final String apiMsg = data['message']?.toString() ?? '';
        final List<Map<String, dynamic>> items =
            (data['slips'] as List?)?.cast<Map<String, dynamic>>() ?? [];

        // Check for specific API Network Validation Bounds Mapping logic
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (!_shownSalaryMessage) {
            String? toastMsg;
            if (statusCode == 401 || statusCode == 403) {
              toastMsg = AppLocalizations.of(context)!.sessionExpired;
              if (apiMsg.isNotEmpty && apiMsg != 'serverError')
                toastMsg = apiMsg;
            }

            if (toastMsg != null && toastMsg.isNotEmpty) {
              showTopToast(
                toastMsg,
                background: HRColors.darkOrangeColor,
                duration: const Duration(seconds: 4),
              );
            }
            _shownSalaryMessage = true;
          }
        });

        if (statusCode >= 400) {
          final rawErr = data['error'];
          final errText = rawErr != null
              ? DesignConfig.getFriendlyErrorMessage(context, rawErr)
              : (apiMsg == 'serverError'
                  ? AppLocalizations.of(context)!.serverError
                  : (apiMsg.isNotEmpty ? apiMsg : AppLocalizations.of(context)!.serverError));
          return Padding(
            padding: const EdgeInsets.symmetric(vertical: 80),
            child: DesignConfig.buildErrorState(
              context,
              message: errText,
              onRetry: _loadSlips,
            ),
          );
        }

        if (items.isEmpty)
          return Padding(
              padding: const EdgeInsets.symmetric(vertical: 40),
              child: Center(
                  child:
                      AutoSizeText(AppLocalizations.of(context)!.noRecords)));

        // convert to _HomeItem list taking dynamic fields from the backend
        final list = items.map((m) {
          final belongsToStr = (m['belongs_to'] ?? '').toString();

          String titleStr =
              AppLocalizations.of(context)!.salarySlips; // default title
          String subStr = '';

          if (belongsToStr.isNotEmpty) {
            final parts = belongsToStr.split('-');
            if (parts.length == 2) {
              try {
                final monthNum = int.parse(parts[0]);
                final dt = DateTime(2000, monthNum, 1);
                final formattedMonth = DateFormat('MMM').format(dt);
                titleStr = "$formattedMonth ${parts[1]}";
                subStr = AppLocalizations.of(context)!.salarySlipLabel;
              } catch (_) {
                titleStr = belongsToStr;
              }
            } else {
              titleStr = belongsToStr;
            }
          } else {
            titleStr = (m['month'] ?? m['title'] ?? 'Salary Slip').toString();
            subStr = (m['year'] ?? m['subtitle'] ?? 'Slip details').toString();
            titleStr = "$titleStr $subStr".trim();
            subStr = AppLocalizations.of(context)!.salarySlips;
          }

          final netPay = (m['net_pay'] ?? 0).toString();

          return _HomeItem(
            items.indexOf(m),
            titleStr,
            subStr,
            HRColors.darkOrangeColor,
            from: '',
            to: '',
            pdfUrl: (m['pdfUrl'] ?? '').toString(),
            id: (m['_id'] ?? m['id'] ?? '').toString(),
            amountStr: AppLocalizations.of(context)!.rs + " $netPay",
            rawData: m, // Pass the entire map as rawData
          );
        }).toList();

        return _buildListFromData(context, list);
      },
    );
  }

  Widget _buildListFromData(BuildContext context, List<_HomeItem> items) {
    return ListView.builder(
      padding: EdgeInsets.zero,
      shrinkWrap: true,
      itemCount: items.length,
      physics: const NeverScrollableScrollPhysics(),
      itemBuilder: (BuildContext context, int index) {
        final it = items[index];

        return SlideAnimation(
          position: index,
          itemCount: items.length,
          slideDirection: SlideDirection.fromLeft,
          animationController: _animationController,
          child: Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: Container(
              decoration: BoxDecoration(
                color: AppSemanticColors.surface,
                borderRadius: BorderRadius.circular(AppRadius.card),
                border: Border.all(color: AppSemanticColors.divider),
              ),
              child: InkWell(
                borderRadius: BorderRadius.circular(AppRadius.card),
                onTap: () async {
                  showTopToast(
                    AppLocalizations.of(context)!.loading,
                    background: HRColors.darkOrangeColor,
                    duration: const Duration(seconds: 1),
                  );

                  final resp = await _api.emailSalarySlip(it.id);
                  final status = resp['status'] ?? false;
                  final msg = resp['message'] ?? '';
                  final dataBytes = resp['data'] as List<int>?;

                  if (status && dataBytes != null) {
                    try {
                      final dir = await getTemporaryDirectory();
                      final file = File('${dir.path}/salary_slip_${it.id}.pdf');
                      await file.writeAsBytes(dataBytes);

                      showTopToast(
                        "Downloaded successfully!",
                        background: Colors.green,
                        duration: const Duration(seconds: 3),
                      );

                      await OpenAppFile.open(file.path);
                    } catch (e) {
                      showTopToast(
                        "Failed to save slip: $e",
                        background: Colors.red,
                        duration: const Duration(seconds: 3),
                      );
                    }
                  } else {
                    final rawErr = resp['error'];
                    showTopToast(
                      rawErr != null
                          ? DesignConfig.getFriendlyErrorMessage(context, rawErr)
                          : (msg.isEmpty ? "Failed to download" : msg),
                      background: Colors.red,
                      duration: const Duration(seconds: 3),
                    );
                  }
                },
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
                  child: Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            AutoSizeText(
                              it.title,
                              style: const TextStyle(
                                fontSize: 14,
                                fontWeight: _wBold,
                                color: Colors.black87,
                              ),
                            ),
                            const SizedBox(height: 4),
                            AutoSizeText(
                              it.subtitle,
                              style: const TextStyle(
                                fontSize: 12,
                                fontWeight: _wSemi,
                                color: Colors.black54,
                              ),
                            ),
                          ],
                        ),
                      ),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          AutoSizeText(
                            it.amountStr ?? '',
                            style: TextStyle(
                              fontSize: 14,
                              fontWeight: _wBlack,
                              color: HRColors.darkOrangeColor,
                            ),
                          ),
                          const SizedBox(height: 4),
                          const Icon(
                            Icons.arrow_forward_ios_rounded,
                            color: Colors.black26,
                            size: 14,
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  void _loadSlips() async {
    setState(() {});
  }

  final htmlData = r"""   """;

  Widget showHtml() {
    return Positioned.fill(
      child: GestureDetector(
        onTap: () => setState(() {}),
        child: Container(
          color: Colors.black.withOpacity(0.25),
          alignment: Alignment.bottomCenter,
          child: Container(
            width: double.infinity,
            constraints: BoxConstraints(
                maxHeight: MediaQuery.of(context).size.height * 0.65),
            decoration: const BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.only(
                topLeft: Radius.circular(22),
                topRight: Radius.circular(22),
              ),
            ),
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(16),
              child: AutoSizeText(
                'HTML preview is not wired yet.',
                style: TextStyle(fontWeight: _wSemi, color: Colors.black87),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _HomeItem {
  const _HomeItem(this.index, this.title, this.subtitle, this.color,
      {required this.from,
      required this.to,
      required this.pdfUrl,
      required this.id,
      this.amountStr,
      required this.rawData});

  final int index;
  final String id;
  final String title;
  final String subtitle;
  final Color color;
  final String from;
  final String to;
  final String pdfUrl;
  final String? amountStr;
  final Map<String, dynamic> rawData;
}

List<_HomeItem> homeList = [];
