import 'dart:io';
import 'package:auto_size_text/auto_size_text.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_svg/svg.dart';
import 'package:octo_image/octo_image.dart';
import 'package:cn_pocket_hr/l10n/app_localizations.dart';
import 'package:cn_pocket_hr/screens/notifications/notifications.dart';
import 'package:cn_pocket_hr/api/api_service.dart';
import 'package:cn_pocket_hr/helpers/design_config.dart';
import 'package:cn_pocket_hr/helpers/hr_colors.dart';
import 'package:cn_pocket_hr/helpers/custom_blur_hash.dart';
import 'package:localstorage/localstorage.dart';
import 'package:cn_pocket_hr/services/fcm_service.dart';
import 'package:cn_pocket_hr/services/secure_token_service.dart';
import 'package:cn_pocket_hr/ui/adaptive_layout.dart';
import 'package:cn_pocket_hr/ui/tablet_components.dart';

class MobileProfile extends StatefulWidget {
  const MobileProfile({Key? key}) : super(key: key);

  @override
  _MobileProfileState createState() => _MobileProfileState();
}

class _MobileProfileState extends State<MobileProfile> {
  final APIService _apiService = APIService();
  final LocalStorage storage = LocalStorage('pocketHR');

  bool _loadingMe = false;
  String? _error;
  bool _photoLoading = false;
  bool _savingImage = false;
  File? _selectedImage;
  final GlobalKey<ScaffoldState> _scaffoldKey = GlobalKey<ScaffoldState>();

  // Profile data
  String _headerFullName = '';
  String _headerEpf = '';
  String _profilePhotoUrl = '';
  String _email = '';
  String _designation = '';
  String _department = '';
  String _phone = '';
  String _address = '';
  String _nic = '';
  String _dob = '';

  // Colors
  static Color get _primaryColor => HRColors.darkOrangeColor;
  static const Color _backgroundColor = Color.fromARGB(255, 248, 250, 252);
  static const Color _cardColor = Colors.white;

  // ── Lifecycle ──────────────────────────────────────────────────────────────

  @override
  void initState() {
    super.initState();
    AdaptiveOrientation.applyDefault();
    _loadProfileData();
  }

  // ── Data loading ───────────────────────────────────────────────────────────

  Future<void> _loadProfileData() async {
    if (_loadingMe) return;
    setState(() {
      _loadingMe = true;
      _error = null;
    });

    try {
      final meProfile = await _apiService.fetchMeProfileWithBearer();
      if (meProfile == null) {
        setState(() {
          _error = AppLocalizations.of(context)!.failedToConnectToServer;
        });
        return;
      }

      final dataAny =
          meProfile['data'] ?? meProfile['result'] ?? meProfile['user'];
      if (dataAny is! Map) return;
      final data = Map<String, dynamic>.from(dataAny);

      // Helper: read custom field value
      String cf(String key) {
        final cfs = data['customfields'];
        if (cfs is List) {
          for (final item in cfs) {
            if (item is Map && item['input_name']?.toString() == key) {
              return item['input_value']?.toString() ?? '';
            }
          }
        }
        return '';
      }

      // Get user ID and profile photo filename from documents array
      final uid = (data['_id'] ?? data['id'] ?? '').toString();
      String? profileFileName;

      // Extract profile photo filename from documents array
      final documents = data['documents'];
      if (documents is List) {
        for (final doc in documents) {
          if (doc is Map && doc['input_name']?.toString() == 'cf_avatar') {
            profileFileName = doc['input_value']?.toString();
            break;
          }
        }
      }

      debugPrint('[PROFILE] User ID: $uid');
      debugPrint('[PROFILE] Profile filename: $profileFileName');

      // Save to storage
      await storage.ready;
      if (uid.isNotEmpty) await storage.setItem('uid', uid);
      if (profileFileName != null && profileFileName.isNotEmpty) {
        await storage.setItem('profile_photo_filename', profileFileName);
      }

      setState(() {
        _email = (data['email'] ?? '').toString();
        _headerFullName = '${cf('cf_first_name')} ${cf('cf_last_name')}'.trim();
        _headerEpf = cf('cf_epf_no');
        _designation = cf('cf_designation');
        _department = cf('cf_department');
        _phone = cf('cf_phone');
        _address = cf('cf_address');
        _nic = cf('cf_nic');
        _dob = cf('cf_dob');
      });

      // Build photo URL
      await _buildProfilePhotoUrl(uid: uid, fileName: profileFileName);
    } catch (e) {
      debugPrint('[PROFILE] Error loading profile: $e');
      setState(() {
        _error = DesignConfig.getFriendlyErrorMessage(context, e);
      });
    } finally {
      if (mounted) setState(() => _loadingMe = false);
    }
  }

  /// Resolve profile photo URL via APIService
  Future<void> _buildProfilePhotoUrl(
      {required String uid, String? fileName}) async {
    if (uid.isEmpty || fileName == null || fileName.isEmpty) {
      debugPrint('[PROFILE] ⚠️ Missing UID or filename for photo');
      setState(() {
        _profilePhotoUrl = '';
        _photoLoading = false;
      });
      return;
    }

    if (mounted) setState(() => _photoLoading = true);

    try {
      final resolved =
          await _apiService.getResolvedProfilePhotoUrl(size: '150-150');
      debugPrint('[PROFILE] Resolved photo URL: $resolved');
      if (resolved != null && resolved.isNotEmpty) {
        setState(() => _profilePhotoUrl = resolved);
      } else {
        setState(() => _profilePhotoUrl = '');
      }
    } catch (e) {
      debugPrint('[PROFILE] Error resolving photo URL: $e');
      setState(() => _profilePhotoUrl = '');
    } finally {
      if (mounted) setState(() => _photoLoading = false);
    }
  }

  /// Auth headers for CachedNetworkImageProvider
  Map<String, String> _authHeaders() {
    final oauthToken = SecureTokenService.getOauthTokenSync();
    final accessToken = SecureTokenService.getAccessTokenSync();
    final tenant = storage.getItem('tenant')?.toString() ?? '';

    return {
      'Accept': 'image/*',
      if (oauthToken.isNotEmpty) 'Oauth-Token': oauthToken,
      if (accessToken.isNotEmpty) 'Authorization': 'Bearer $accessToken',
      if (tenant.isNotEmpty) 'Tenant': tenant,
    };
  }

  Future<void> _pickImage() async {
    try {
      setState(() => _savingImage = true);
      await Future.delayed(const Duration(seconds: 1));
      setState(() {
        _savingImage = false;
      });

      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: AutoSizeText(AppLocalizations.of(context)!.profilePictureUpdated),
        backgroundColor: Colors.green,
      ));
    } catch (e) {
      setState(() => _savingImage = false);
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: AutoSizeText(AppLocalizations.of(context)!.failedToUpdatePicture),
        backgroundColor: Colors.red,
      ));
    }
  }

  // ── UI Widgets ─────────────────────────────────────────────────────────────

  Widget _topCircleButton(
      {required Widget child, required VoidCallback onTap}) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 42,
        height: 42,
        decoration: BoxDecoration(
          color: HRColors.flavorIconBackgroundColor ?? Colors.white,
          borderRadius: BorderRadius.circular(40),
          border: Border.all(color: Colors.black.withOpacity(0.06)),
        ),
        child: Center(child: child),
      ),
    );
  }

  Widget _topHeader() {
    return SafeArea(
      bottom: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(12, 8, 12, 10),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            _topCircleButton(
              onTap: () => _scaffoldKey.currentState?.openDrawer(),
              child: SvgPicture.asset(
                'assets/svg/drawer_icon.svg',
                colorFilter: ColorFilter.mode(
                  HRColors.flavorIconColor,
                  BlendMode.srcIn,
                ),
              ),
            ),
            AutoSizeText(
              AppLocalizations.of(context)!.myProfileTitle,
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.w800,
                color: HRColors.brandDarkText,
              ),
            ),
            GestureDetector(
              onTap: () async {
                await Navigator.pushNamed(context, HRNotifications.routeName);
                await FCMService.loadUnreadCount();
              },
              child: ValueListenableBuilder<int>(
                valueListenable: FCMService.unreadCount,
                builder: (context, count, _) => Stack(
                  clipBehavior: Clip.none,
                  children: [
                    Container(
                      width: 42,
                      height: 42,
                      decoration: BoxDecoration(
                        color: HRColors.flavorIconBackgroundColor ?? Colors.white,
                        borderRadius: BorderRadius.circular(40),
                        border: Border.all(color: Colors.black.withOpacity(0.06)),
                      ),
                      child: Center(
                        child: SvgPicture.asset(
                          'assets/svg/notifications_icon.svg',
                          colorFilter: ColorFilter.mode(
                            HRColors.flavorIconColor,
                            BlendMode.srcIn,
                          ),
                        ),
                      ),
                    ),
                    if (count > 0)
                      Positioned(
                        top: -4,
                        right: -4,
                        child: Container(
                          padding: const EdgeInsets.all(3),
                          decoration: const BoxDecoration(
                            color: Colors.red,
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
      ),
    );
  }

  bool _hasMeaningfulValue(String value) {
    final v = value.trim();
    return v.isNotEmpty &&
        v != '-' &&
        v != '--' &&
        v.toLowerCase() != 'null' &&
        v.toLowerCase() != 'n/a';
  }

  Widget _avatarFallback({double fontSize = 36}) {
    final firstLetter =
        _headerFullName.isNotEmpty ? _headerFullName[0].toUpperCase() : 'H';
    return Container(
      color: HRColors.brandLight,
      child: Center(
        child: Text(
          firstLetter,
          style: TextStyle(
            fontSize: fontSize,
            fontWeight: FontWeight.w800,
            color: HRColors.brandPrimary,
          ),
        ),
      ),
    );
  }

  Widget _buildAvatarCircle({
    required double size,
    bool showRing = false,
    bool showCameraBadge = false,
  }) {
    Widget avatarImage;
    if (_selectedImage != null) {
      avatarImage = Image.file(
        _selectedImage!,
        fit: BoxFit.cover,
        width: size,
        height: size,
      );
    } else if (_savingImage || _photoLoading) {
      avatarImage = Container(
        color: HRColors.brandLight,
        child: Center(
          child: CupertinoActivityIndicator(
            color: HRColors.brandPrimary,
            radius: 14,
          ),
        ),
      );
    } else if (_profilePhotoUrl.isNotEmpty) {
      avatarImage = OctoImage(
        image: CachedNetworkImageProvider(
          _profilePhotoUrl,
          headers: _authHeaders(),
        ),
        placeholderBuilder: OctoBlurHashFix.placeHolder(
          'LRHe%pIA.m_2KjxawKNGIWkWD*M{',
        ),
        errorBuilder: (context, error, stacktrace) =>
            _avatarFallback(fontSize: size * 0.34),
        width: size,
        height: size,
        fit: BoxFit.cover,
      );
    } else {
      avatarImage = _avatarFallback(fontSize: size * 0.34);
    }

    return GestureDetector(
      onTap: _savingImage ? null : _pickImage,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Container(
            width: size,
            height: size,
            padding: showRing ? const EdgeInsets.all(4) : EdgeInsets.zero,
            decoration: BoxDecoration(
              color: Colors.white,
              shape: BoxShape.circle,
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: showRing ? 0.14 : 0.08),
                  blurRadius: showRing ? 18 : 16,
                  offset: const Offset(0, 6),
                ),
              ],
            ),
            child: ClipOval(child: avatarImage),
          ),
          if (showCameraBadge)
            Positioned(
              right: 2,
              bottom: 2,
              child: Container(
                width: 32,
                height: 32,
                decoration: BoxDecoration(
                  color: HRColors.brandPrimary,
                  shape: BoxShape.circle,
                  border: Border.all(color: Colors.white, width: 2.5),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.16),
                      blurRadius: 6,
                      offset: const Offset(0, 2),
                    ),
                  ],
                ),
                child: const Icon(
                  Icons.camera_alt_rounded,
                  size: 15,
                  color: Colors.white,
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildTopProfileHeader() {
    const double size = 115;
    final hasDesignation = _hasMeaningfulValue(_designation);
    final hasDepartment = _hasMeaningfulValue(_department);

    return Column(
      children: [
        const SizedBox(height: 12),
        Center(
          child: _buildAvatarCircle(size: size),
        ),
        const SizedBox(height: 14),
        if (_headerFullName.isNotEmpty)
          AutoSizeText(
            _headerFullName,
            style: const TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.w800,
              color: Colors.black,
            ),
            textAlign: TextAlign.center,
          ),
        if (_hasMeaningfulValue(_headerEpf)) ...[
          const SizedBox(height: 4),
          AutoSizeText(
            '${AppLocalizations.of(context)!.epfLabel} $_headerEpf',
            style: const TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w500,
              color: Colors.black54,
            ),
            textAlign: TextAlign.center,
          ),
        ],
        if (hasDesignation || hasDepartment) ...[
          const SizedBox(height: 10),
          Wrap(
            alignment: WrapAlignment.center,
            spacing: 8,
            runSpacing: 6,
            children: [
              if (hasDesignation) _buildBadge(_designation, null),
              if (hasDepartment)
                _buildBadge(
                  _department,
                  const Icon(Icons.check_rounded, size: 12, color: Colors.black),
                ),
            ],
          ),
        ],
        const SizedBox(height: 16),
      ],
    );
  }

  Widget _buildBadge(String label, Widget? prefixIcon) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: Colors.black.withValues(alpha: 0.06),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (prefixIcon != null) ...[
            prefixIcon,
            const SizedBox(width: 4),
          ],
          AutoSizeText(
            label,
            style: const TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.bold,
              color: Colors.black,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCardItem({
    required IconData icon,
    required String label,
    required String value,
    bool showChevron = false,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 16),
      child: Row(
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: const Color(0xFFF8FAFC),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: Colors.black.withOpacity(0.04)),
            ),
            child: Center(
              child: Icon(
                icon,
                size: 20,
                color: Colors.black87,
              ),
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  label.toUpperCase(),
                  style: const TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.w600,
                    color: Colors.black45,
                    letterSpacing: 0.5,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  value.isNotEmpty
                      ? value
                      : AppLocalizations.of(context)!.notAdded,
                  style: const TextStyle(
                    fontSize: 14.5,
                    fontWeight: FontWeight.w700,
                    color: Colors.black87,
                  ),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
          if (showChevron) ...[
            const SizedBox(width: 8),
            const Icon(
              Icons.chevron_right_rounded,
              size: 18,
              color: Colors.black26,
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildCardGroup(List<Widget> items) {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: _cardColor,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: Colors.black.withOpacity(0.04)),
      ),
      child: Column(
        children: [
          for (int i = 0; i < items.length; i++) ...[
            items[i],
            if (i < items.length - 1)
              const Divider(
                height: 1,
                indent: 74,
                endIndent: 16,
                color: Color(0xFFF1F5F9),
              ),
          ],
        ],
      ),
    );
  }

  // ── Tablet Build ───────────────────────────────────────────────────────────

  Widget _buildTabletDetailRow({
    required IconData icon,
    required String label,
    required String value,
  }) {
    final l10n = AppLocalizations.of(context)!;
    final hasValue = _hasMeaningfulValue(value);

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 20),
      child: Row(
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: HRColors.brandLight,
              borderRadius: BorderRadius.circular(13),
            ),
            child: Icon(icon, size: 20, color: HRColors.brandPrimary),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  label.toUpperCase(),
                  style: TextStyle(
                    fontSize: 10.5,
                    fontWeight: FontWeight.w700,
                    color: HRColors.brandGreyText,
                    letterSpacing: 0.5,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  hasValue ? value.trim() : l10n.notAdded,
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: hasValue ? FontWeight.w700 : FontWeight.w500,
                    color: hasValue
                        ? HRColors.brandDarkText
                        : HRColors.brandGreyText,
                  ),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTabletDetailCard({
    required String title,
    required IconData icon,
    required List<Widget> items,
  }) {
    final List<Widget> children = [];
    for (int i = 0; i < items.length; i++) {
      children.add(items[i]);
      if (i < items.length - 1) {
        children.add(
          Divider(
            height: 1,
            thickness: 1,
            color: HRColors.brandBorder.withValues(alpha: 0.55),
            indent: 78,
            endIndent: 20,
          ),
        );
      }
    }

    return TabletSurfaceCard(
      title: title,
      icon: icon,
      padding: EdgeInsets.zero,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: children,
      ),
    );
  }

  Widget _buildTabletMetaPill({
    required IconData icon,
    required String label,
    required Color primary,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: HRColors.brandLight,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: HRColors.brandBorder.withValues(alpha: 0.8),
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: primary),
          const SizedBox(width: 6),
          Flexible(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 12.5,
                fontWeight: FontWeight.w700,
                color: HRColors.brandDarkText,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTabletIdentityCard(
    BuildContext context, {
    required bool isExpanded,
  }) {
    final l10n = AppLocalizations.of(context)!;
    final primary = HRColors.brandPrimary;
    final double bannerHeight = isExpanded ? 104 : 120;
    final double avatarSize = isExpanded ? 112 : 122;
    final double avatarTop = bannerHeight - (avatarSize / 2);

    final hasEpf = _hasMeaningfulValue(_headerEpf);
    final hasDesignation = _hasMeaningfulValue(_designation);
    final hasDepartment = _hasMeaningfulValue(_department);

    return TabletSurfaceCard(
      padding: EdgeInsets.zero,
      clipBehavior: Clip.antiAlias,
      child: Stack(
        children: [
          // Brand gradient cover header with subtle ambient circles
          Positioned(
            top: 0,
            left: 0,
            right: 0,
            height: bannerHeight,
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [
                    primary,
                    Color.lerp(primary, Colors.black, 0.28)!,
                  ],
                ),
              ),
              child: Stack(
                children: [
                  Positioned(
                    right: -28,
                    top: -32,
                    child: Container(
                      width: 148,
                      height: 148,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: Colors.white.withValues(alpha: 0.06),
                      ),
                    ),
                  ),
                  Positioned(
                    left: -24,
                    bottom: -44,
                    child: Container(
                      width: 120,
                      height: 120,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: Colors.white.withValues(alpha: 0.05),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),

          // Foreground content: ringed opaque avatar overlapping cover + metadata
          Padding(
            padding: EdgeInsets.fromLTRB(24, avatarTop, 24, 24),
            child: Column(
              children: [
                Center(
                  child: _buildAvatarCircle(
                    size: avatarSize,
                    showRing: true,
                    showCameraBadge: true,
                  ),
                ),
                const SizedBox(height: 16),
                if (_headerFullName.isNotEmpty)
                  AutoSizeText(
                    _headerFullName,
                    maxLines: 2,
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 23,
                      fontWeight: FontWeight.w800,
                      letterSpacing: -0.3,
                      color: HRColors.brandDarkText,
                    ),
                  ),
                if (hasEpf || hasDesignation || hasDepartment) ...[
                  const SizedBox(height: 10),
                  Wrap(
                    alignment: WrapAlignment.center,
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      if (hasEpf)
                        _buildTabletMetaPill(
                          icon: Icons.badge_outlined,
                          label: '${l10n.epfLabel} ${_headerEpf.trim()}',
                          primary: primary,
                        ),
                      if (hasDesignation)
                        _buildTabletMetaPill(
                          icon: Icons.work_outline_rounded,
                          label: _designation.trim(),
                          primary: primary,
                        ),
                      if (hasDepartment)
                        _buildTabletMetaPill(
                          icon: Icons.apartment_rounded,
                          label: _department.trim(),
                          primary: primary,
                        ),
                    ],
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTabletProfile(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final isExpanded = context.isExpanded;

    final identityCard = _buildTabletIdentityCard(
      context,
      isExpanded: isExpanded,
    );

    final contactCard = _buildTabletDetailCard(
      title: l10n.employeeDetails,
      icon: Icons.contact_mail_outlined,
      items: [
        _buildTabletDetailRow(
          icon: Icons.phone_outlined,
          label: l10n.phoneLabel,
          value: _phone,
        ),
        _buildTabletDetailRow(
          icon: Icons.mail_outline_rounded,
          label: l10n.emailAddressText,
          value: _email,
        ),
        _buildTabletDetailRow(
          icon: Icons.place_outlined,
          label: l10n.addressLabel,
          value: _address,
        ),
      ],
    );

    final personalCard = _buildTabletDetailCard(
      title: l10n.personalInformation,
      icon: Icons.badge_outlined,
      items: [
        _buildTabletDetailRow(
          icon: Icons.badge_outlined,
          label: l10n.nicLabel,
          value: _nic,
        ),
        _buildTabletDetailRow(
          icon: Icons.cake_outlined,
          label: l10n.dateOfBirth,
          value: _dob,
        ),
      ],
    );

    return Scaffold(
      key: _scaffoldKey,
      backgroundColor: HRColors.backgroundColor,
      body: SafeArea(
        child: Column(
          children: [
            TabletContentFrame(
              padding: EdgeInsets.fromLTRB(
                isExpanded ? 24 : 18,
                14,
                isExpanded ? 24 : 18,
                12,
              ),
              child: TabletPageHeader(title: l10n.myProfileTitle),
            ),
            Expanded(
              child: _loadingMe
                  ? Center(
                      child: CupertinoActivityIndicator(
                        color: HRColors.darkOrangeColor,
                        radius: 16.0,
                      ),
                    )
                  : _error != null
                      ? DesignConfig.buildErrorState(
                          context,
                          message: _error!,
                          onRetry: _loadProfileData,
                        )
                      : RefreshIndicator(
                          color: _primaryColor,
                          onRefresh: _loadProfileData,
                          child: SingleChildScrollView(
                            physics: const AlwaysScrollableScrollPhysics(),
                            child: TabletContentFrame(
                              padding: EdgeInsets.fromLTRB(
                                isExpanded ? 24 : 18,
                                6,
                                isExpanded ? 24 : 18,
                                20,
                              ),
                              child: isExpanded
                                  ? Row(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Expanded(flex: 4, child: identityCard),
                                        const SizedBox(width: 20),
                                        Expanded(
                                          flex: 6,
                                          child: Column(
                                            children: [
                                              contactCard,
                                              const SizedBox(height: 18),
                                              personalCard,
                                            ],
                                          ),
                                        ),
                                      ],
                                    )
                                  : Column(
                                      children: [
                                        identityCard,
                                        const SizedBox(height: 16),
                                        contactCard,
                                        const SizedBox(height: 16),
                                        personalCard,
                                      ],
                                    ),
                            ),
                          ),
                        ),
            ),
          ],
        ),
      ),
    );
  }

  // ── Build ──────────────────────────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    if (context.isTablet) {
      return _buildTabletProfile(context);
    }

    return Scaffold(
      key: _scaffoldKey,
      extendBody: true,
      drawerScrimColor: Colors.black.withOpacity(0.3),
      drawer: Drawer(
        backgroundColor: Colors.transparent,
        elevation: 0,
        child: DesignConfig.drawerContent(_scaffoldKey, context),
      ),
      backgroundColor: _backgroundColor,
      body: Column(
        children: [
          _topHeader(),
          Expanded(
            child: _loadingMe
                ? Center(
                    child: CupertinoActivityIndicator(
                      color: HRColors.darkOrangeColor,
                      radius: 16.0,
                    ),
                  )
                : _error != null
                    ? DesignConfig.buildErrorState(
                        context,
                        message: _error!,
                        onRetry: _loadProfileData,
                      )
                    : RefreshIndicator(
                        color: _primaryColor,
                        onRefresh: _loadProfileData,
                        child: SingleChildScrollView(
                          physics: const AlwaysScrollableScrollPhysics(),
                          child: Column(
                            children: [
                              _buildTopProfileHeader(),
                              _buildCardGroup([
                                _buildCardItem(
                                  icon: Icons.phone_outlined,
                                  label: AppLocalizations.of(context)!.phoneLabel,
                                  value: _phone,
                                ),
                                _buildCardItem(
                                  icon: Icons.mail_outline_rounded,
                                  label: AppLocalizations.of(context)!.emailAddressText,
                                  value: _email,
                                ),
                                _buildCardItem(
                                  icon: Icons.place_outlined,
                                  label: AppLocalizations.of(context)!.addressLabel,
                                  value: _address,
                                ),
                              ]),
                              _buildCardGroup([
                                _buildCardItem(
                                  icon: Icons.badge_outlined,
                                  label: AppLocalizations.of(context)!.nicLabel,
                                  value: _nic,
                                ),
                                _buildCardItem(
                                  icon: Icons.cake_outlined,
                                  label: AppLocalizations.of(context)!.dateOfBirth,
                                  value: _dob,
                                ),
                              ]),
                              const SizedBox(height: 40),
                            ],
                          ),
                        ),
                      ),
          ),
        ],
      ),
    );
  }
}
