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
import 'package:cn_pocket_hr/services/passport_face_validator.dart';
import 'package:cn_pocket_hr/ui/theme/app_tokens.dart';
import 'package:cn_pocket_hr/ui/widgets/app_design_primitives.dart';
import 'package:image_picker/image_picker.dart';
import 'package:cn_pocket_hr/helpers/design_config.dart';
import 'package:cn_pocket_hr/helpers/hr_colors.dart';
import 'package:cn_pocket_hr/helpers/custom_blur_hash.dart';
import 'package:localstorage/localstorage.dart';
import 'package:cn_pocket_hr/services/fcm_service.dart';
import 'package:cn_pocket_hr/services/secure_token_service.dart';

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
    SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);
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

  final ImagePicker _imagePicker = ImagePicker();

  Future<void> _pickImage() async {
    final source = await AppModalSheet.show<ImageSource>(
      context: context,
      title: 'Update Profile Picture',
      builder: (ctx) => Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Text(
            'Use a clear, straight-on passport-style photo of your face.',
            style: AppTypography.caption,
          ),
          const SizedBox(height: 14),
          ListTile(
            contentPadding: EdgeInsets.zero,
            leading: Container(
              width: 42,
              height: 42,
              decoration: BoxDecoration(
                color: _primaryColor.withOpacity(0.1),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(Icons.camera_alt_rounded, color: _primaryColor),
            ),
            title: const Text(
              'Take Photo',
              style: TextStyle(fontWeight: FontWeight.w700, fontSize: 14.5),
            ),
            subtitle: const Text(
              'Opens front camera',
              style: AppTypography.caption,
            ),
            onTap: () => Navigator.pop(ctx, ImageSource.camera),
          ),
          const AppHairlineDivider(verticalPadding: 4),
          ListTile(
            contentPadding: EdgeInsets.zero,
            leading: Container(
              width: 42,
              height: 42,
              decoration: BoxDecoration(
                color: _primaryColor.withOpacity(0.1),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(Icons.photo_library_rounded, color: _primaryColor),
            ),
            title: const Text(
              'Choose from Gallery',
              style: TextStyle(fontWeight: FontWeight.w700, fontSize: 14.5),
            ),
            subtitle: const Text(
              'Select an existing clear face photo',
              style: AppTypography.caption,
            ),
            onTap: () => Navigator.pop(ctx, ImageSource.gallery),
          ),
        ],
      ),
    );

    if (source == null || !mounted) return;
    await _selectAndValidateImage(source);
  }

  Future<void> _selectAndValidateImage(ImageSource source) async {
    try {
      final picked = await _imagePicker.pickImage(
        source: source,
        preferredCameraDevice: CameraDevice.front,
        maxWidth: 1600,
        maxHeight: 1600,
        imageQuality: 92,
      );
      if (picked == null || !mounted) return;

      setState(() => _savingImage = true);
      final validation =
          await PassportFaceValidator.validateAndPrepare(File(picked.path));
      if (!mounted) return;
      setState(() => _savingImage = false);

      if (!validation.isValid || validation.croppedFile == null) {
        await _showValidationErrorSheet(
          validation.errorMessage ?? 'Please choose a clear photo of your face.',
          source,
        );
        return;
      }

      await _showAvatarPreviewSheet(validation.croppedFile!, source);
    } on PlatformException catch (e) {
      if (!mounted) return;
      setState(() => _savingImage = false);
      final isDenied = e.code.toLowerCase().contains('denied') ||
          e.code.toLowerCase().contains('permission');
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            isDenied
                ? 'Camera / Photo permission is required. Please enable it in device Settings.'
                : 'Could not open camera or gallery. Please try again.',
          ),
          backgroundColor: Colors.red,
        ),
      );
    } catch (_) {
      if (!mounted) return;
      setState(() => _savingImage = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: AutoSizeText(
              AppLocalizations.of(context)!.failedToUpdatePicture),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  Future<void> _showValidationErrorSheet(
    String message,
    ImageSource lastSource,
  ) async {
    final retry = await AppModalSheet.show<bool>(
      context: context,
      title: 'Photo Needs Adjustment',
      builder: (ctx) => Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: AppSemanticColors.lateBg,
              borderRadius: BorderRadius.circular(AppRadius.tile),
              border: Border.all(color: const Color(0xFFFDE68A)),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Icon(Icons.face_retouching_off_rounded,
                    color: AppSemanticColors.late, size: 22),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    message,
                    style: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                      color: AppSemanticColors.pendingFg,
                      height: 1.4,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: OutlinedButton(
                  onPressed: () => Navigator.pop(ctx, false),
                  child: const Text('Cancel'),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: _primaryColor,
                    foregroundColor: Colors.white,
                  ),
                  onPressed: () => Navigator.pop(ctx, true),
                  child: const Text('Try Again'),
                ),
              ),
            ],
          ),
        ],
      ),
    );
    if (retry == true && mounted) {
      await _selectAndValidateImage(lastSource);
    }
  }

  Future<void> _showAvatarPreviewSheet(
    File croppedFile,
    ImageSource source,
  ) async {
    bool uploading = false;
    String? uploadError;

    final action = await AppModalSheet.show<String>(
      context: context,
      title: 'Preview Profile Picture',
      isDismissible: false,
      enableDrag: false,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSheetState) {
          return Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const AppStatusPill(
                label: 'Face Verified',
                color: AppSemanticColors.presentStrong,
                icon: Icons.verified_rounded,
                padding: EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              ),
              const SizedBox(height: 14),
              ClipOval(
                child: Image.file(
                  croppedFile,
                  width: 150,
                  height: 150,
                  fit: BoxFit.cover,
                ),
              ),
              if (uploadError != null) ...[
                const SizedBox(height: 12),
                Text(
                  uploadError!,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: AppSemanticColors.absentStrong,
                  ),
                ),
              ],
              const SizedBox(height: 18),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: uploading
                          ? null
                          : () => Navigator.pop(ctx, 'retake'),
                      child: const Text('Retake'),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: _primaryColor,
                        foregroundColor: Colors.white,
                      ),
                      onPressed: uploading
                          ? null
                          : () async {
                              setSheetState(() {
                                uploading = true;
                                uploadError = null;
                              });
                              final res = await _apiService
                                  .uploadProfileAvatar(croppedFile);
                              if (!ctx.mounted) return;
                              if (res.success) {
                                if (mounted) {
                                  setState(() {
                                    _selectedImage = croppedFile;
                                    if (res.avatarUrl != null &&
                                        res.avatarUrl!.isNotEmpty) {
                                      _profilePhotoUrl =
                                          '${res.avatarUrl}?size=200x200';
                                    }
                                  });
                                }
                                Navigator.pop(ctx, 'uploaded');
                              } else {
                                setSheetState(() {
                                  uploading = false;
                                  uploadError = res.message;
                                });
                              }
                            },
                      child: uploading
                          ? const SizedBox(
                              width: 18,
                              height: 18,
                              child: CircularProgressIndicator(
                                strokeWidth: 2.2,
                                color: Colors.white,
                              ),
                            )
                          : const Text('Use Photo'),
                    ),
                  ),
                ],
              ),
            ],
          );
        },
      ),
    );

    if (!mounted) return;
    if (action == 'retake') {
      await _selectAndValidateImage(source);
    } else if (action == 'uploaded') {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: AutoSizeText(
              AppLocalizations.of(context)!.profilePictureUpdated),
          backgroundColor: Colors.green,
        ),
      );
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

  Widget _avatarFallback() {
    final firstLetter =
        _headerFullName.isNotEmpty ? _headerFullName[0].toUpperCase() : 'H';
    return Container(
      color: Colors.black.withOpacity(0.08),
      child: Center(
        child: Text(
          firstLetter,
          style: const TextStyle(
            fontSize: 36,
            fontWeight: FontWeight.bold,
            color: Colors.black,
          ),
        ),
      ),
    );
  }

  Widget _buildTopProfileHeader() {
    const double size = 115;

    Widget avatarImage;
    if (_selectedImage != null) {
      avatarImage = Image.file(
        _selectedImage!,
        fit: BoxFit.cover,
        width: size,
        height: size,
      );
    } else if (_savingImage || _photoLoading) {
      avatarImage = const Center(
        child: CupertinoActivityIndicator(
          color: Colors.black,
          radius: 14,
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
        errorBuilder: (context, error, stacktrace) => _avatarFallback(),
        width: size,
        height: size,
        fit: BoxFit.cover,
      );
    } else {
      avatarImage = _avatarFallback();
    }

    return Column(
      children: [
        const SizedBox(height: 12),
        Center(
          child: GestureDetector(
            onTap: _savingImage ? null : _pickImage,
            child: Stack(
              clipBehavior: Clip.none,
              children: [
                Container(
                  width: size,
                  height: size,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withOpacity(0.08),
                        blurRadius: 16,
                        offset: const Offset(0, 4),
                      ),
                    ],
                  ),
                  child: ClipOval(
                    child: _savingImage
                        ? Container(
                            color: Colors.black12,
                            child: Center(
                              child: CircularProgressIndicator(
                                strokeWidth: 2.5,
                                color: _primaryColor,
                              ),
                            ),
                          )
                        : avatarImage,
                  ),
                ),
                Positioned(
                  right: 0,
                  bottom: 0,
                  child: Container(
                    width: 30,
                    height: 30,
                    decoration: BoxDecoration(
                      color: _primaryColor,
                      shape: BoxShape.circle,
                      border: Border.all(color: Colors.white, width: 2),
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
          ),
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
        if (_headerEpf.isNotEmpty) ...[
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
        if (_designation.isNotEmpty || _department.isNotEmpty) ...[
          const SizedBox(height: 10),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              if (_designation.isNotEmpty) ...[
                _buildBadge(_designation, null),
                const SizedBox(width: 8),
              ],
              if (_department.isNotEmpty)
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
        color: Colors.black.withOpacity(0.06),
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
      margin: const EdgeInsets.symmetric(
        horizontal: AppSpacing.gutter,
        vertical: AppSpacing.sm,
      ),
      decoration: BoxDecoration(
        color: AppSemanticColors.surfaceSubtle,
        borderRadius: BorderRadius.circular(AppRadius.banner),
        border: Border.all(color: AppSemanticColors.divider),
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
                color: AppSemanticColors.divider,
              ),
          ],
        ],
      ),
    );
  }

  // ── Build ──────────────────────────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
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
