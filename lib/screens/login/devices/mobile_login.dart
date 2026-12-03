import 'package:auto_size_text/auto_size_text.dart';
import 'package:cn_pocket_hr/helpers/hr_colors.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:localstorage/localstorage.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:provider/provider.dart';
import 'package:cn_pocket_hr/providers/connection_provider.dart';

import 'package:cn_pocket_hr/l10n/app_localizations.dart';
import 'package:cn_pocket_hr/screens/main/main_screen.dart';
import 'package:cn_pocket_hr/api/api_service.dart';
import 'package:cn_pocket_hr/providers/locale_provider.dart';
import 'package:cn_pocket_hr/services/sso_service.dart';
import 'package:cn_pocket_hr/services/device_details_service.dart';
import 'package:cn_pocket_hr/screens/login/otp_page.dart';
import 'package:cn_pocket_hr/config/flavor_config.dart';
import 'package:cn_pocket_hr/services/fcm_service.dart';
import 'package:cn_pocket_hr/services/security_service.dart';
import 'package:cn_pocket_hr/services/secure_token_service.dart';
import 'package:cn_pocket_hr/screens/location/location_permission_dialog.dart';
import 'package:cn_pocket_hr/ui/adaptive_layout.dart';
import 'package:cn_pocket_hr/ui/break_points.dart';
import 'package:cn_pocket_hr/ui/tablet_components.dart';

class MobileLogin extends StatefulWidget {
  const MobileLogin({Key? key}) : super(key: key);

  @override
  State<MobileLogin> createState() => _MobileLoginState();
}

class _MobileLoginState extends State<MobileLogin>
    with TickerProviderStateMixin {
  final email = TextEditingController();
  final password = TextEditingController();
  final company = TextEditingController();
  final nicController = TextEditingController();

  // Focus nodes to support Next/Done keyboard actions
  final FocusNode _companyFocus = FocusNode();
  final FocusNode _emailFocus = FocusNode();
  final FocusNode _passwordFocus = FocusNode();

  bool _validateEmail = false;
  bool _validatePassword = false;
  bool _validateCompany = false;

  bool isLoading = false;
  bool buttonDisable = false;

  final LocalStorage storage = LocalStorage('pocketHR');
  final APIService apiService = APIService();
  final SsoService _ssoService = SsoService();

  bool _autoRedirecting = true;

  bool _obscure = true;

  late AnimationController _animController;
  late Animation<double> _logoScale;
  late Animation<double> _bottomFade;
  late Animation<Offset> _bottomSlide;

  late AnimationController _floatController;
  late Animation<double> _floatOffset;

  String _appVersion = '';
  String _appName = '';

  static const Color _accent =
      Color(0xFFF59E0B); // close to HRColors.orangeColor
  static const Color _surface = Color.fromARGB(255, 248, 250, 252);

  @override
  void initState() {
    super.initState();
    AdaptiveOrientation.applyDefault();

    _animController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1500),
    );

    _logoScale = CurvedAnimation(
      parent: _animController,
      curve: const Interval(0.0, 0.55, curve: Curves.elasticOut),
    );

    _bottomFade = CurvedAnimation(
      parent: _animController,
      curve: const Interval(0.55, 1.0, curve: Curves.easeOut),
    );

    _bottomSlide = Tween<Offset>(
      begin: const Offset(0, 0.5),
      end: Offset.zero,
    ).animate(CurvedAnimation(
      parent: _animController,
      curve: const Interval(0.55, 1.0, curve: Curves.easeOut),
    ));

    // Floating up/down loop — starts after scale animation finishes
    _floatController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2200),
    );
    _floatOffset = Tween<double>(begin: -9.0, end: 9.0).animate(
      CurvedAnimation(parent: _floatController, curve: Curves.easeInOut),
    );
    _animController.addStatusListener((status) {
      if (status == AnimationStatus.completed && mounted) {
        _floatController.repeat(reverse: true);
      }
    });

    _loadVersionAndStartAnimation();
    _autoLoginIfPossible();
  }

  Future<void> _loadVersionAndStartAnimation() async {
    try {
      final info = await PackageInfo.fromPlatform();
      if (mounted)
        setState(() {
          _appVersion = info.buildNumber.isNotEmpty
              ? 'v${info.version} (Build ${info.buildNumber})'
              : 'v${info.version}';
          _appName = FlavorConfig.instance.appName;
        });
    } catch (_) {
      if (mounted) setState(() => _appName = FlavorConfig.instance.appName);
    }
    if (mounted) _animController.forward();
  }

  Future<void> _autoLoginIfPossible() async {
    try {
      await storage.ready;
      await SecureTokenService.ensureInitialized();

      // If no token is stored (e.g., user was just logged out or fresh install),
      // show the login screen immediately without triggering security re-navigation.
      final existingToken = await SecureTokenService.getAccessToken();
      if (existingToken.trim().isEmpty) {
        if (mounted) setState(() => _autoRedirecting = false);
        return;
      }

      final isSecure = await SecurityService.verifyDeviceSecurity(
        context: context,
        navigateToLogin: false,
      );
      if (!isSecure) {
        if (mounted) setState(() => _autoRedirecting = false);
        return;
      }

      if (!mounted) return;
      final gpsGranted = await showLocationPermissionDialog(
        context,
        navigateToLogin: false,
      );
      if (!gpsGranted) {
        if (mounted) setState(() => _autoRedirecting = false);
        return;
      }

      final ok = await apiService.hasValidAccessToken();
      if (!ok) {
        // clear any stale tokens
        try {
          await SecureTokenService.clearTokens();
          await storage.setItem('tenant', '');
        } catch (_) {}
        if (mounted) setState(() => _autoRedirecting = false);
        return;
      }

      // Token exists and not expired — try to fetch profile to ensure server accepts it
      try {
        await apiService.fetchMeProfileWithBearer();
        await FCMService.initialize();
        final fcmToken = await FCMService.getToken();
        if (fcmToken == null || fcmToken.isEmpty) {
          apiService.showToast(AppLocalizations.of(context)!.fcmTokenError);
        } else if (fcmToken.startsWith('ERROR:')) {
          apiService.showToast(fcmToken);
        }
        FCMService.sendTokenToBackend();

        if (!mounted) return;
        Navigator.of(context).pushReplacementNamed(HRMain.routeName);
        return;
      } catch (e) {
        // fetch failed — clear tokens and show login
        try {
          await SecureTokenService.clearTokens();
          await storage.setItem('tenant', '');
        } catch (_) {}
        if (mounted) setState(() => _autoRedirecting = false);
        return;
      }
    } catch (_) {
      if (mounted) setState(() => _autoRedirecting = false);
    }
  }

  @override
  void dispose() {
    _animController.dispose();
    _floatController.dispose();
    _companyFocus.dispose();
    _emailFocus.dispose();
    _passwordFocus.dispose();
    email.dispose();
    password.dispose();
    nicController.dispose();
    company.dispose();
    super.dispose();
  }

  Widget langPicker() {
    final provider = Provider.of<LocaleProvider>(context);
    final currentLang = provider.locale?.languageCode ?? 'en';
    return Padding(
      padding: const EdgeInsets.only(top: 14),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          _langButton('EN', 'en', currentLang == 'en', () {
            provider.setLocale(const Locale('en'));
            storage.setItem('lang', 'en');
          }),
          const SizedBox(width: 12),
          _langButton('සිං', 'si', currentLang == 'si', () {
            provider.setLocale(const Locale('si'));
            storage.setItem('lang', 'si');
          }),
          const SizedBox(width: 12),
          _langButton('தமிழ்', 'ta', currentLang == 'ta', () {
            provider.setLocale(const Locale('ta'));
            storage.setItem('lang', 'ta');
          }),
        ],
      ),
    );
  }

  Widget _langButton(String label, String code, bool isSelected, VoidCallback onTap) {
    final isGaea = FlavorConfig.isGaea;
    final primary = FlavorConfig.instance.primaryColor;

    final bg = isSelected
        ? (isGaea ? const Color(0xFFFFD700) : primary)
        : (isGaea
            ? Colors.white.withValues(alpha: 0.12)
            : _surface);
    final fg = isSelected
        ? (isGaea ? const Color(0xFF002F6C) : Colors.white)
        : (isGaea ? Colors.white : Colors.black87);
    final border = isGaea
        ? BorderSide(
            color: isSelected
                ? const Color(0xFFFFD700)
                : Colors.white.withValues(alpha: 0.28),
            width: 1.2,
          )
        : BorderSide.none;

    return SizedBox(
      height: 38,
      child: ElevatedButton(
        onPressed: onTap,
        style: ElevatedButton.styleFrom(
          elevation: isSelected ? 3 : 0,
          backgroundColor: bg,
          foregroundColor: fg,
          side: border,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(19),
          ),
          padding: const EdgeInsets.symmetric(horizontal: 18),
        ),
        child: AutoSizeText(
          label,
          style: TextStyle(
            fontWeight: isSelected ? FontWeight.w900 : FontWeight.w700,
            fontSize: 13,
            color: fg,
          ),
        ),
      ),
    );
  }

  InputDecoration _fieldDecoration(
      {required String label,
      required String hint,
      required IconData icon,
      Widget? suffix}) {
    return InputDecoration(
      labelText: label,
      labelStyle: const TextStyle(
          color: Colors.black54, fontSize: 12, fontWeight: FontWeight.w800),
      hintText: hint,
      hintStyle: const TextStyle(
          color: Colors.black38, fontSize: 12, fontWeight: FontWeight.w600),
      prefixIcon: Icon(icon, color: Colors.black45, size: 20),
      suffixIcon: suffix,
      filled: true,
      fillColor: _accent,
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: BorderSide(color: Colors.black.withOpacity(0.06)),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: BorderSide(color: Colors.black.withOpacity(0.06)),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: _accent, width: 1.6),
      ),
    );
  }

  Widget inputTenant() {
    // Formatter to force lowercase
    final lowerCaseFormatter =
        TextInputFormatter.withFunction((oldValue, newValue) {
      final text = newValue.text.toLowerCase();
      return TextEditingValue(
          text: text, selection: TextSelection.collapsed(offset: text.length));
    });

    return Padding(
      padding: const EdgeInsets.only(top: 10),
      child: TextFormField(
        controller: company,
        focusNode: _companyFocus,
        textInputAction: TextInputAction.next,
        onFieldSubmitted: (_) =>
            FocusScope.of(context).requestFocus(_emailFocus),
        onChanged: (_) => setState(() => _validateCompany = false),
        style: const TextStyle(
            color: Colors.black87, fontSize: 14, fontWeight: FontWeight.w700),
        cursorColor: _accent,
        inputFormatters: [
          lowerCaseFormatter,
          // allow only simple letters (a-z), numbers and spaces
          FilteringTextInputFormatter.allow(RegExp('[a-z0-9 ]')),
        ],
        decoration: _fieldDecoration(
          label: AppLocalizations.of(context)!.companyName,
          hint: AppLocalizations.of(context)!.tenantHint,
          icon: Icons.apartment_rounded,
        ),
      ),
    );
  }

  // Widget inputEmail() {
  //   return Padding(
  //     padding: const EdgeInsets.only(top: 10),
  //     child: TextFormField(
  //       controller: email,
  //       focusNode: _emailFocus,
  //       textInputAction: TextInputAction.next,
  //       onFieldSubmitted: (_) => FocusScope.of(context).requestFocus(_passwordFocus),
  //       onChanged: (_) => setState(() => _validateEmail = false),
  //       style: const TextStyle(color: Colors.black87, fontSize: 14, fontWeight: FontWeight.w700),
  //       cursorColor: _accent,
  //       decoration: _fieldDecoration(
  //         label: AppLocalizations.of(context)!.emailAddressText,
  //         hint: 'name@email.com',
  //         icon: Icons.mail_outline_rounded,
  //       ),
  //       keyboardType: TextInputType.emailAddress,
  //     ),
  //   );
  // }

  // Widget inputPassword() {
  //   return Padding(
  //     padding: const EdgeInsets.only(top: 10),
  //     child: TextFormField(
  //       controller: password,
  //       focusNode: _passwordFocus,
  //       textInputAction: TextInputAction.done,
  //       onFieldSubmitted: (_) => submit(),
  //       obscureText: _obscure,
  //       onChanged: (_) => setState(() => _validatePassword = false),
  //       style: const TextStyle(color: Colors.black87, fontSize: 14, fontWeight: FontWeight.w700),
  //       cursorColor: _accent,
  //       decoration: _fieldDecoration(
  //         label: AppLocalizations.of(context)!.passwordText,
  //         hint: '',
  //         icon: Icons.lock_outline_rounded,
  //         suffix: IconButton(
  //           onPressed: () => setState(() => _obscure = !_obscure),
  //           icon: Icon(_obscure ? Icons.visibility_off_outlined : Icons.visibility_outlined, color: Colors.black45, size: 20),
  //         ),
  //       ),
  //       keyboardType: TextInputType.visiblePassword,
  //     ),
  //   );
  // }

  // Widget inputNic() {
  //   return Padding(
  //     padding: const EdgeInsets.only(top: 10),
  //     child: TextFormField(
  //       controller: nicController,
  //       textInputAction: TextInputAction.next,
  //       onFieldSubmitted: (_) => FocusScope.of(context).requestFocus(_emailFocus),
  //       onChanged: (_) => setState(() => _validateEmail = false),
  //       style: const TextStyle(color: Colors.black87, fontSize: 14, fontWeight: FontWeight.w700),
  //       cursorColor: _accent,
  //       decoration: _fieldDecoration(
  //         label: AppLocalizations.of(context)!.nic,
  //         hint: AppLocalizations.of(context)!.nic,
  //         icon: Icons.badge_outlined,
  //       ),
  //       keyboardType: TextInputType.text,
  //     ),
  //   );
  // }

  Widget _errorText(bool show, String text) {
    if (!show) return const SizedBox(height: 8);
    return Padding(
      padding: const EdgeInsets.only(top: 6),
      child: Align(
        alignment: Alignment.centerLeft,
        child: AutoSizeText(text,
            style: const TextStyle(
                color: Colors.red, fontSize: 12, fontWeight: FontWeight.w700)),
      ),
    );
  }

  void submit() async {
    // Convert submit to use OTP flow (no direct login call)
    setState(() {
      _validateCompany = company.text.isEmpty;
      _validateEmail = nicController.text.isEmpty;
    });
    if (_validateCompany || _validateEmail) return;

    setState(() {
      isLoading = true;
      buttonDisable = true;
    });
    try {
      storage.setItem('company', company.text);
      storage.setItem('email', email.text);
      storage.setItem('password', password.text);

      Map<String, String> deviceInfo = {};
      try {
        final dsvc = DeviceDetailsService();
        final details = await dsvc.collectAll();
        final dev = details['device'] as Map<String, dynamic>? ?? {};
        deviceInfo['model_number'] = (dev['model'] ?? '').toString();
        deviceInfo['device_id'] =
            (dev['androidId'] ?? dev['identifierForVendor'] ?? '').toString();
        deviceInfo['ip_address'] = (details['ip'] ?? '').toString();
      } catch (_) {}

      final tenantName = company.text.trim();
      final nic = nicController.text.trim();

      // final req = await apiService.sendAuthPinMobile(tenant: tenantName, nic: nic, deviceInfo: deviceInfo);
      // if (req['status'] == false) {
      //   apiService.showToast(req['message'] ?? 'Failed to request OTP');
      //   return;
      // }

      final otp = await Navigator.of(context)
          .push<String>(MaterialPageRoute(builder: (_) => const OtpPage()));
      if (otp == null || otp.isEmpty) return;

      // final verify = await apiService.verifyAuthPinMobile(tenant: tenantName, nic: nic, pin: otp, deviceInfo: deviceInfo);
      // if (verify['status'] == false) {
      //   apiService.showToast(verify['message'] ?? 'OTP verification failed');
      //   return;
      // }

      if (!mounted) return;
      Navigator.pushReplacementNamed(context, HRMain.routeName);
    } catch (e, st) {
      debugPrint('[SUBMIT][OTP] ERROR: $e');
      debugPrint(st.toString());
      apiService.showToast(AppLocalizations.of(context)!.loginFailed);
    } finally {
      if (mounted)
        setState(() {
          isLoading = false;
          buttonDisable = false;
        });
    }
  }

  Future<void> _ssoLogin() async {
    final conn = Provider.of<ConnectionProvider>(context, listen: false);
    if (!conn.isOnline) {
      apiService.showToast(AppLocalizations.of(context)!.noInternetConnection);
      return;
    }

    final isSecure = await SecurityService.verifyDeviceSecurity(
      context: context,
      navigateToLogin: false,
    );
    if (!isSecure) {
      return;
    }
    if (!mounted) return;
    final gpsGranted = await showLocationPermissionDialog(
      context,
      navigateToLogin: false,
    );
    if (!gpsGranted) {
      return;
    }
    setState(() {
      isLoading = true;
      buttonDisable = true;
    });

    try {
      final tenantName = FlavorConfig.instance.tenant ?? company.text.trim();
      if (tenantName.isEmpty) {
        setState(() {
          _validateCompany = true;
          isLoading = false;
          buttonDisable = false;
        });
        return;
      }

      final result = await _ssoService.signIn(tenant: tenantName, context: context);
      await SecureTokenService.saveTokens(
        accessToken: result.accessToken,
        refreshToken: result.refreshToken,
      );
      await storage.setItem('tenant', tenantName);

      // Ensure uid is derived from access token for later API calls (e.g., QR locations-by-userid)
      try {
        final ensuredUid = await apiService.ensureUidFromAccessToken();
        if (ensuredUid != null && ensuredUid.isNotEmpty) {
          await storage.setItem('uid', ensuredUid);
        }
      } catch (_) {}

      await FCMService.initialize();
      final fcmToken = await FCMService.getToken();
      if (fcmToken == null || fcmToken.isEmpty) {
        apiService.showToast(AppLocalizations.of(context)!.fcmTokenError);
      } else if (fcmToken.startsWith('ERROR:')) {
        apiService.showToast(fcmToken);
      }
      FCMService.sendTokenToBackend();

      setState(() {
        isLoading = false;
        buttonDisable = false;
      });

      if (!mounted) return;
      Navigator.pushNamed(context, HRMain.routeName);
    } catch (e, st) {
      debugPrint('[SSO][UI][ERROR] $e');
      debugPrint(st.toString());
      apiService.showToast(AppLocalizations.of(context)!.ssoFailed);
      setState(() {
        isLoading = false;
        buttonDisable = false;
      });
    }
  }

  Widget _buildTabletLogin(BuildContext context, BoxConstraints constraints) {
    final l10n = AppLocalizations.of(context)!;
    final primary = FlavorConfig.instance.primaryColor;
    final secondary = FlavorConfig.instance.secondaryColor;
    final splashBg = HRColors.splashbackgroundColor;
    final isGaea = FlavorConfig.isGaea;
    final accentColor = isGaea ? const Color(0xFFFFD700) : HRColors.brandAccent;
    final localeProvider = Provider.of<LocaleProvider>(context);
    final currentLang = localeProvider.locale?.languageCode ?? 'en';
    final isLandscapeSplit =
        constraints.maxWidth >= 860 && constraints.maxWidth > constraints.maxHeight;

    final versionLabel =
        _appVersion.isNotEmpty ? _appVersion : '';

    // Executive high-contrast primary button on crisp white surface
    final ctaBg = primary;
    final ctaFg = Colors.white;
    final ctaArrowBg = accentColor;
    final ctaArrowFg =
        ThemeData.estimateBrightnessForColor(ctaArrowBg) == Brightness.light
            ? HRColors.brandDarkText
            : Colors.white;

    Widget glassLangChip(String label, String code) {
      final selected = currentLang == code;
      return InkWell(
        onTap: () {
          localeProvider.setLocale(Locale(code));
          storage.setItem('lang', code);
        },
        borderRadius: BorderRadius.circular(10),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          curve: Curves.easeOutCubic,
          padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 8),
          decoration: BoxDecoration(
            color: selected
                ? (isGaea ? const Color(0xFFFFD700) : Colors.white)
                : Colors.transparent,
            borderRadius: BorderRadius.circular(10),
          ),
          child: Text(
            label,
            style: TextStyle(
              fontSize: 13,
              fontWeight: selected ? FontWeight.w800 : FontWeight.w600,
              color: selected
                  ? (isGaea ? const Color(0xFF002F6C) : primary)
                  : Colors.white.withValues(alpha: 0.9),
            ),
          ),
        ),
      );
    }

    Widget heroCapabilityChip(IconData icon, String label) {
      return Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: 0.11),
          borderRadius: BorderRadius.circular(999),
          border: Border.all(
            color: Colors.white.withValues(alpha: 0.18),
            width: 1,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 16, color: accentColor),
            const SizedBox(width: 8),
            Text(
              label,
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: Colors.white.withValues(alpha: 0.94),
              ),
            ),
          ],
        ),
      );
    }

    Widget buildHeroVisual({required bool isLandscape}) {
      final logoSize = isLandscape ? 148.0 : 168.0;
      return DecoratedBox(
        decoration: BoxDecoration(
          color: splashBg,
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              Color.lerp(splashBg, Colors.black, 0.14)!,
              splashBg,
              Color.lerp(splashBg, secondary, 0.42)!,
            ],
            stops: const [0.0, 0.48, 1.0],
          ),
        ),
        child: Stack(
          clipBehavior: Clip.hardEdge,
          children: [
            // Soft ambient top-left brand light orb
            Positioned(
              top: -90,
              left: -80,
              child: IgnorePointer(
                child: Container(
                  width: 300,
                  height: 300,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: RadialGradient(
                      colors: [
                        secondary.withValues(alpha: 0.36),
                        secondary.withValues(alpha: 0.0),
                      ],
                    ),
                  ),
                ),
              ),
            ),
            // Soft ambient bottom-right accent glow
            Positioned(
              bottom: -110,
              right: -70,
              child: IgnorePointer(
                child: Container(
                  width: 320,
                  height: 320,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: RadialGradient(
                      colors: [
                        accentColor.withValues(alpha: 0.16),
                        accentColor.withValues(alpha: 0.0),
                      ],
                    ),
                  ),
                ),
              ),
            ),
            // Subtle architectural circle line
            Positioned.fill(
              child: IgnorePointer(
                child: Center(
                  child: Container(
                    width: isLandscape ? 380 : 460,
                    height: isLandscape ? 380 : 460,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: Colors.white.withValues(alpha: 0.06),
                        width: 1.2,
                      ),
                    ),
                  ),
                ),
              ),
            ),

            SafeArea(
              top: !isLandscape,
              bottom: false,
              child: Padding(
                padding: EdgeInsets.fromLTRB(
                  isLandscape ? 36 : 32,
                  isLandscape ? 32 : 14,
                  isLandscape ? 36 : 32,
                  isLandscape ? 32 : 30,
                ),
                child: Column(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  if (!isLandscape)
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 7,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: 0.10),
                            borderRadius: BorderRadius.circular(999),
                            border: Border.all(
                              color: Colors.white.withValues(alpha: 0.16),
                            ),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Container(
                                width: 8,
                                height: 8,
                                decoration: BoxDecoration(
                                  color: accentColor,
                                  shape: BoxShape.circle,
                                ),
                              ),
                              const SizedBox(width: 8),
                              Text(
                                'Enterprise HR Portal',
                                style: TextStyle(
                                  fontSize: 12.5,
                                  fontWeight: FontWeight.w600,
                                  color: Colors.white.withValues(alpha: 0.92),
                                ),
                              ),
                            ],
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.all(4),
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: 0.11),
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(
                              color: Colors.white.withValues(alpha: 0.18),
                            ),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              glassLangChip('EN', 'en'),
                              glassLangChip('සිං', 'si'),
                              glassLangChip('தமிழ்', 'ta'),
                            ],
                          ),
                        ),
                      ],
                    ),

                  const Spacer(),

                  // Floating App Brand Emblem with soft halo
                  ScaleTransition(
                    scale: _logoScale,
                    child: AnimatedBuilder(
                      animation: _floatOffset,
                      builder: (_, child) => Transform.translate(
                        offset: Offset(0, _floatOffset.value),
                        child: child,
                      ),
                      child: Container(
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: Colors.white.withValues(alpha: 0.07),
                          border: Border.all(
                            color: Colors.white.withValues(alpha: 0.16),
                            width: 1.2,
                          ),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withValues(alpha: 0.28),
                              blurRadius: 34,
                              offset: const Offset(0, 14),
                            ),
                          ],
                        ),
                        child: Image.asset(
                          FlavorConfig.instance.splashLogoAsset,
                          width: logoSize,
                          height: logoSize,
                          fit: BoxFit.contain,
                        ),
                      ),
                    ),
                  ),

                  SizedBox(height: isLandscape ? 24 : 28),

                  Text(
                    'Welcome to ${FlavorConfig.instance.appName}',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: isLandscape ? 28 : 32,
                      fontWeight: FontWeight.w800,
                      color: Colors.white,
                      letterSpacing: -0.5,
                      height: 1.15,
                    ),
                  ),

                  const SizedBox(height: 10),

                  ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 420),
                    child: Text(
                      'Manage attendance, leave balances, and your employee profile in one workspace.',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: isLandscape ? 14 : 15,
                        fontWeight: FontWeight.w400,
                        color: Colors.white.withValues(alpha: 0.78),
                        height: 1.45,
                      ),
                    ),
                  ),

                  SizedBox(height: isLandscape ? 22 : 26),

                  Wrap(
                    alignment: WrapAlignment.center,
                    spacing: 10,
                    runSpacing: 10,
                    children: [
                      heroCapabilityChip(
                        Icons.qr_code_scanner_rounded,
                        l10n.attendanceText,
                      ),
                      heroCapabilityChip(
                        Icons.beach_access_outlined,
                        l10n.leaveText,
                      ),
                      heroCapabilityChip(
                        Icons.badge_outlined,
                        l10n.profileText,
                      ),
                    ],
                  ),

                  const Spacer(),
                ],
              ),
              ),
            ),
          ],
        ),
      );
    }

    Widget buildSignInContent({required bool isLandscape}) {
      return FadeTransition(
        opacity: _bottomFade,
        child: SlideTransition(
          position: _bottomSlide,
          child: ConstrainedBox(
            constraints: BoxConstraints(maxWidth: isLandscape ? 380 : 480),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (isLandscape) ...[
                  Align(
                    alignment: Alignment.centerRight,
                    child: TabletPillSegmentedControl<String>(
                      compact: true,
                      height: 40,
                      selected: currentLang,
                      options: const [
                        TabletSegmentOption<String>(value: 'en', label: 'EN'),
                        TabletSegmentOption<String>(value: 'si', label: 'සිං'),
                        TabletSegmentOption<String>(value: 'ta', label: 'தமிழ்'),
                      ],
                      onChanged: (code) {
                        localeProvider.setLocale(Locale(code));
                        storage.setItem('lang', code);
                      },
                    ),
                  ),
                  const SizedBox(height: 36),
                ],

                Row(
                  children: [
                    Container(
                      width: 46,
                      height: 46,
                      decoration: BoxDecoration(
                        color: HRColors.brandLight,
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(
                          color: HRColors.brandBorder.withValues(alpha: 0.9),
                        ),
                      ),
                      child: Icon(
                        Icons.verified_user_outlined,
                        color: primary,
                        size: 22,
                      ),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Employee Sign-In',
                            style: TextStyle(
                              fontSize: 22,
                              fontWeight: FontWeight.w800,
                              color: HRColors.brandDarkText,
                              letterSpacing: -0.3,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            'Continue securely with your organization account',
                            style: TextStyle(
                              fontSize: 13.5,
                              fontWeight: FontWeight.w500,
                              color: HRColors.brandGreyText,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),

                const SizedBox(height: 28),

                // Prominent Executive SSO CTA Button
                SizedBox(
                  height: 60,
                  child: ElevatedButton(
                    onPressed: buttonDisable ? null : _ssoLogin,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: ctaBg,
                      foregroundColor: ctaFg,
                      elevation: 4,
                      shadowColor: primary.withValues(alpha: 0.30),
                      padding: const EdgeInsets.symmetric(horizontal: 20),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(18),
                      ),
                    ),
                    child: isLoading
                        ? Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              SizedBox(
                                width: 20,
                                height: 20,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2.4,
                                  valueColor: AlwaysStoppedAnimation<Color>(
                                    accentColor,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 12),
                              Text(
                                'Signing in...',
                                style: TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.w700,
                                  color: ctaFg,
                                ),
                              ),
                            ],
                          )
                        : Row(
                            children: [
                              const SizedBox(width: 34),
                              Expanded(
                                child: Text(
                                  l10n.continueText,
                                  textAlign: TextAlign.center,
                                  style: TextStyle(
                                    fontWeight: FontWeight.w800,
                                    color: ctaFg,
                                    fontSize: 16.5,
                                    letterSpacing: 0.3,
                                  ),
                                ),
                              ),
                              Container(
                                width: 34,
                                height: 34,
                                decoration: BoxDecoration(
                                  color: ctaArrowBg,
                                  borderRadius: BorderRadius.circular(11),
                                ),
                                child: Icon(
                                  Icons.arrow_forward_rounded,
                                  color: ctaArrowFg,
                                  size: 19,
                                ),
                              ),
                            ],
                          ),
                  ),
                ),

                const SizedBox(height: 20),

                // Subtle Enterprise Trust Bar
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 12,
                  ),
                  decoration: BoxDecoration(
                    color: HRColors.brandLight.withValues(alpha: 0.75),
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(
                      color: HRColors.brandBorder.withValues(alpha: 0.8),
                    ),
                  ),
                  child: Row(
                    children: [
                      Icon(
                        Icons.lock_outline_rounded,
                        size: 17,
                        color: primary,
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          'Protected by Single Sign-On (SSO) authentication',
                          style: TextStyle(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w600,
                            color: HRColors.brandDarkText.withValues(alpha: 0.8),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),

                if (versionLabel.isNotEmpty) ...[
                  const SizedBox(height: 24),
                  Center(
                    child: Text(
                      versionLabel,
                      style: TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w600,
                        color: HRColors.brandGreyText.withValues(alpha: 0.8),
                        letterSpacing: 0.3,
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      );
    }

    // ── Landscape Tablet: Framed Floating Split Card on Soft Tinted Canvas ──
    if (isLandscapeSplit) {
      return AnnotatedRegion<SystemUiOverlayStyle>(
        value: const SystemUiOverlayStyle(
          statusBarColor: Colors.transparent,
          statusBarIconBrightness: Brightness.dark,
          statusBarBrightness: Brightness.light,
          systemNavigationBarColor: Colors.transparent,
          systemNavigationBarIconBrightness: Brightness.dark,
        ),
        child: Scaffold(
          backgroundColor: HRColors.backgroundColor,
          body: SafeArea(
            child: Center(
              child: Padding(
                padding: const EdgeInsets.all(28),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(
                    maxWidth: 1040,
                    maxHeight: 620,
                  ),
                  child: Container(
                    clipBehavior: Clip.antiAlias,
                    decoration: BoxDecoration(
                      color: HRColors.cardColor,
                      borderRadius: BorderRadius.circular(32),
                      border: Border.all(
                        color: HRColors.brandBorder.withValues(alpha: 0.9),
                        width: 1,
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: primary.withValues(alpha: 0.10),
                          blurRadius: 36,
                          offset: const Offset(0, 16),
                        ),
                      ],
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          flex: 11,
                          child: buildHeroVisual(isLandscape: true),
                        ),
                        Expanded(
                          flex: 10,
                          child: Container(
                            color: HRColors.cardColor,
                            alignment: Alignment.center,
                            child: SingleChildScrollView(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 40,
                                vertical: 32,
                              ),
                              child: buildSignInContent(isLandscape: true),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      );
    }

    // ── Portrait Tablet: Rich Top Brand Hero + Elevated White Sign-In Sheet ─
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: const SystemUiOverlayStyle(
        statusBarColor: Colors.transparent,
        statusBarIconBrightness: Brightness.light,
        statusBarBrightness: Brightness.dark,
        systemNavigationBarColor: Colors.transparent,
        systemNavigationBarIconBrightness: Brightness.dark,
      ),
      child: Scaffold(
        backgroundColor: splashBg,
        body: Column(
          children: [
            // Top 58%: Edge-to-edge Brand Hero Canvas with crisp white status bar
            Expanded(
              flex: 58,
              child: buildHeroVisual(isLandscape: false),
            ),

            // Bottom 42%: Crisp Elevated White Sign-In Sheet
            Expanded(
              flex: 42,
              child: Container(
                width: double.infinity,
                decoration: BoxDecoration(
                  color: HRColors.cardColor,
                  borderRadius: const BorderRadius.vertical(
                    top: Radius.circular(36),
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.22),
                      blurRadius: 30,
                      offset: const Offset(0, -8),
                    ),
                  ],
                ),
                child: SafeArea(
                  top: false,
                  child: Center(
                    child: SingleChildScrollView(
                      padding: const EdgeInsets.fromLTRB(36, 32, 36, 24),
                      child: buildSignInContent(isLandscape: false),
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

  @override
  Widget build(BuildContext context) {
    if (_autoRedirecting) {
      return Scaffold(
        backgroundColor: HRColors.splashbackgroundColor,
        body: Center(
          child: CupertinoActivityIndicator(
            color: HRColors.darkOrangeColor,
            radius: 16.0,
          ),
        ),
      );
    }

    final primary = FlavorConfig.instance.primaryColor;
    final size = MediaQuery.of(context).size;
    final bottomPadding = MediaQuery.of(context).padding.bottom;

    return WillPopScope(
      onWillPop: () async => true,
      child: LayoutBuilder(
        builder: (context, constraints) {
          if (constraints.maxWidth >= kCompactMaxWidth) {
            return _buildTabletLogin(context, constraints);
          }

          return Scaffold(
            backgroundColor: HRColors.splashbackgroundColor,
            body: SafeArea(
              child: Stack(
                children: [
                  // ── Logo: slightly above center, scale + float animations ────
                  Align(
                    alignment: const Alignment(0, -0.35),
                    child: ScaleTransition(
                      scale: _logoScale,
                      child: AnimatedBuilder(
                        animation: _floatOffset,
                        builder: (_, child) => Transform.translate(
                          offset: Offset(0, _floatOffset.value),
                          child: child,
                        ),
                        child: Image.asset(
                          FlavorConfig.instance.splashLogoAsset,
                          width: 160.0,
                          height: 160.0,
                          fit: BoxFit.contain,
                        ),
                      ),
                    ),
                  ),

                  // ── Bottom panel: slides + fades in after logo ───────────────
                  Align(
                    alignment: const Alignment(0, 0.95),
                    child: FadeTransition(
                      opacity: _bottomFade,
                      child: SlideTransition(
                        position: _bottomSlide,
                        child: Padding(
                          padding:
                              EdgeInsets.fromLTRB(24, 0, 24, 28 + bottomPadding),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            crossAxisAlignment: CrossAxisAlignment.center,
                            children: [
                              // SSO Login button — centered, wide
                              Builder(
                                builder: (context) {
                                  final isGaea = FlavorConfig.isGaea;
                                  final buttonBg = isGaea
                                      ? const Color(0xFFFFD700)
                                      : (primary == HRColors.splashbackgroundColor
                                          ? const Color(0xFF486A85)
                                          : primary);
                                  final buttonFg = isGaea
                                      ? const Color(0xFF002F6C)
                                      : Colors.white;

                                  return SizedBox(
                                    width: size.width * 0.90,
                                    height: 52,
                                    child: ElevatedButton(
                                      onPressed: buttonDisable ? null : _ssoLogin,
                                      style: ElevatedButton.styleFrom(
                                        backgroundColor: buttonBg,
                                        foregroundColor: buttonFg,
                                        side: isGaea
                                            ? const BorderSide(
                                                color: Color(0xFFFFE066),
                                                width: 1.2,
                                              )
                                            : (primary == HRColors.splashbackgroundColor
                                                ? BorderSide(
                                                    color: Colors.white
                                                        .withValues(alpha: 0.25),
                                                    width: 1.2,
                                                  )
                                                : null),
                                        shape: RoundedRectangleBorder(
                                          borderRadius: BorderRadius.circular(16),
                                        ),
                                        elevation: isGaea ? 6 : 4,
                                        shadowColor: isGaea
                                            ? const Color(0xFFFFD700)
                                                .withValues(alpha: 0.35)
                                            : Colors.black.withValues(alpha: 0.9),
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 28,
                                          vertical: 14,
                                        ),
                                      ),
                                      child: isLoading
                                          ? SizedBox(
                                              width: 22,
                                              height: 22,
                                              child: CircularProgressIndicator(
                                                strokeWidth: 2.5,
                                                valueColor:
                                                    AlwaysStoppedAnimation<Color>(
                                                  isGaea
                                                      ? const Color(0xFF002F6C)
                                                      : HRColors.splashred,
                                                ),
                                              ),
                                            )
                                          : Row(
                                              mainAxisSize: MainAxisSize.min,
                                              children: [
                                                AutoSizeText(
                                                  AppLocalizations.of(context)!
                                                      .continueText,
                                                  style: TextStyle(
                                                    fontWeight: FontWeight.w900,
                                                    color: buttonFg,
                                                    fontSize: 16,
                                                    letterSpacing: 0.5,
                                                  ),
                                                ),
                                                const SizedBox(width: 8),
                                                Icon(
                                                  Icons.arrow_forward_rounded,
                                                  color: buttonFg,
                                                  size: 22,
                                                ),
                                              ],
                                            ),
                                    ),
                                  );
                                },
                              ),

                              const SizedBox(height: 18),

                              // Language picker
                              langPicker(),

                              const SizedBox(height: 16),

                              // App name + version — centered at bottom
                              Center(
                                child: Text(
                                  [_appName, _appVersion]
                                      .where((s) => s.isNotEmpty)
                                      .join('  •  '),
                                  style: TextStyle(
                                    fontSize: 14,
                                    color: FlavorConfig.isGaea
                                        ? const Color(0xFFFFD700)
                                        : HRColors.textYellow,
                                    fontWeight: FontWeight.w700,
                                    letterSpacing: 0.4,
                                  ),
                                ),
                              ),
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
        },
      ),
    );
  }
}
// "lat":6.887676381202608,"lng":79.85718849559953,
// lat: 6.887523333333333, lng: 79.857135
//  lat: 6.887676381202608, lng: 79.85718849559953,    bkend 
// lat: 6.8875253, lng: 79.8571109, body 


 //lat: 6.8875595, lng: 79.8571119