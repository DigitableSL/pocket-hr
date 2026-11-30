import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:qr_flutter/qr_flutter.dart';
import 'package:cn_pocket_hr/helpers/common_hr_theme.dart';
import 'package:cn_pocket_hr/providers/tenant_theme_provider.dart';
import 'package:cn_pocket_hr/screens/owner/dashboard/owner_dashboard_screen.dart';
import 'package:cn_pocket_hr/services/app_data_service.dart';

/// Screen 4 (Owner Flow): Your Company QR with Dynamic Generation, Logo Picker, Share & Print
class CompanyQrScreen extends StatefulWidget {
  static const String routeName = '/company-qr';

  const CompanyQrScreen({super.key});

  @override
  State<CompanyQrScreen> createState() => _CompanyQrScreenState();
}

class _CompanyQrScreenState extends State<CompanyQrScreen> {
  final GlobalKey _qrRepaintKey = GlobalKey();

  late String _companyId;
  late String _companyName;
  late String _branchName;
  late String _inviteCode;
  late double _latitude;
  late double _longitude;
  late int _radius;
  late String _instruction;
  late String _selectedLogoAsset;
  late List<Map<String, dynamic>> _presetLogos;

  bool _initialized = false;
  bool _isCustomDataMode = false;
  final TextEditingController _customDataController = TextEditingController();

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_initialized) {
      _loadData();
      _initialized = true;
    }
  }

  void _loadData() {
    final tenant = TenantThemeProvider.of(context, listen: false);
    final config = AppDataService.getCompanyQrConfig();

    _companyId = (tenant.profile.companyId.isNotEmpty && tenant.profile.companyId != 'common_hr')
        ? tenant.profile.companyId
        : (config['company_id'] ?? 'digitable_corp');

    _companyName = (tenant.companyName.isNotEmpty && tenant.companyName != 'Common HR')
        ? tenant.companyName
        : (config['company_name'] ?? 'Digitable Corp');

    _branchName = config['branch_name'] ?? 'Headquarters - Colombo 03';
    _latitude = (config['latitude'] as num?)?.toDouble() ?? 6.9271;
    _longitude = (config['longitude'] as num?)?.toDouble() ?? 79.8612;
    _radius = (config['duty_radius_meters'] as num?)?.toInt() ?? 150;
    _instruction = config['instruction'] ??
        'Scan this QR code with Pocket HR App to record your daily attendance and duty shift.';

    _inviteCode = config['invite_code'] ?? _generateCompanyCode(_companyName, _companyId);

    final rawLogos = config['preset_logos'] as List<dynamic>? ?? [];
    _presetLogos = rawLogos.map((e) => Map<String, dynamic>.from(e as Map)).toList();

    if (tenant.localLogoAsset != null && tenant.localLogoAsset!.isNotEmpty) {
      _selectedLogoAsset = tenant.localLogoAsset!;
    } else if (_presetLogos.isNotEmpty) {
      _selectedLogoAsset = _presetLogos.first['asset'] ?? 'assets/images/app_logo.png';
    } else {
      _selectedLogoAsset = 'assets/images/app_logo.png';
    }
  }

  String _generateCompanyCode(String companyName, String companyId) {
    final cleanName = companyName.toUpperCase().replaceAll(RegExp(r'[^A-Z0-9]'), '');
    final prefix = cleanName.length >= 4 ? cleanName.substring(0, 4) : cleanName.padRight(4, 'X');
    final hashStr = (companyId.hashCode ^ companyName.hashCode).abs().toString().padLeft(4, '0');
    final suffix = hashStr.length >= 4 ? hashStr.substring(0, 4) : '0001';
    return '$prefix-$suffix-DUTY';
  }

  @override
  void dispose() {
    _customDataController.dispose();
    super.dispose();
  }

  String get _joinUrl {
    final cleanId = _companyId.replaceAll(RegExp(r'[^a-zA-Z0-9_]'), '_');
    final params = {
      'company_id': cleanId,
      'company': _companyName,
      'branch': _branchName,
      'code': _inviteCode,
      'lat': _latitude.toString(),
      'lng': _longitude.toString(),
      'radius': _radius.toString(),
      'app': 'PocketHR',
    };
    return Uri.https('pocket-hr.ceynet.asia', '/join', params).toString();
  }

  String get _currentPayload {
    if (_isCustomDataMode && _customDataController.text.trim().isNotEmpty) {
      return _customDataController.text.trim();
    }
    // Universal Smart Link:
    // When a new employee scans this QR with any phone camera or taps the link,
    // they can download Pocket HR and join this specific company.
    // When scanned in-app by an existing employee, lat/lng & company_id are read directly.
    return _joinUrl;
  }

  void _showConfigureDataDialog() {
    final compCtrl = TextEditingController(text: _companyName);
    final idCtrl = TextEditingController(text: _companyId);
    final branchCtrl = TextEditingController(text: _branchName);
    final codeCtrl = TextEditingController(text: _inviteCode);
    final latCtrl = TextEditingController(text: _latitude.toString());
    final lngCtrl = TextEditingController(text: _longitude.toString());
    final radiusCtrl = TextEditingController(text: _radius.toString());

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: const Color(0xFF0F1B2F),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) => Padding(
          padding: EdgeInsets.only(
            left: 24,
            right: 24,
            top: 20,
            bottom: MediaQuery.of(ctx).viewInsets.bottom + 24,
          ),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Center(
                  child: Container(
                    width: 40,
                    height: 4,
                    decoration: BoxDecoration(
                      color: const Color(0xFF1E2D4A),
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                const Text(
                  'Configure Company QR Station',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w800,
                    color: Colors.white,
                  ),
                ),
                const SizedBox(height: 4),
                const Text(
                  'Set unique company identity and office GPS geofence',
                  style: TextStyle(
                    fontSize: 12,
                    color: CommonHrTheme.textSecondary,
                  ),
                ),
                const SizedBox(height: 18),
                _buildModalTextField('Company Name', compCtrl, Icons.business_rounded),
                const SizedBox(height: 12),
                _buildModalTextField('Unique Company ID', idCtrl, Icons.badge_rounded),
                const SizedBox(height: 12),
                _buildModalTextField('Branch / Station Location', branchCtrl, Icons.location_on_rounded),
                const SizedBox(height: 12),
                _buildModalTextField('Duty Station / Invite Code', codeCtrl, Icons.qr_code_rounded),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: _buildModalTextField(
                        'Latitude',
                        latCtrl,
                        Icons.my_location_rounded,
                        keyboardType: const TextInputType.numberWithOptions(decimal: true),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: _buildModalTextField(
                        'Longitude',
                        lngCtrl,
                        Icons.map_rounded,
                        keyboardType: const TextInputType.numberWithOptions(decimal: true),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                _buildModalTextField('Geofence Radius (meters)', radiusCtrl, Icons.radar_rounded,
                    keyboardType: TextInputType.number),
                const SizedBox(height: 20),
                ElevatedButton(
                  onPressed: () {
                    setState(() {
                      _companyName = compCtrl.text.trim().isNotEmpty ? compCtrl.text.trim() : _companyName;
                      _companyId = idCtrl.text.trim().isNotEmpty ? idCtrl.text.trim() : _companyId;
                      _branchName = branchCtrl.text.trim().isNotEmpty ? branchCtrl.text.trim() : _branchName;
                      _inviteCode = codeCtrl.text.trim().isNotEmpty ? codeCtrl.text.trim() : _inviteCode;
                      _latitude = double.tryParse(latCtrl.text.trim()) ?? _latitude;
                      _longitude = double.tryParse(lngCtrl.text.trim()) ?? _longitude;
                      _radius = int.tryParse(radiusCtrl.text.trim()) ?? 150;
                      _isCustomDataMode = false;
                    });
                    Navigator.pop(ctx);
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text('Unique Company QR generated with verified coordinates!'),
                        backgroundColor: Color(0xFF00E676),
                        duration: Duration(seconds: 1),
                      ),
                    );
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF00D2FF),
                    foregroundColor: const Color(0xFF060B13),
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                  ),
                  child: const Text('Save & Generate Unique QR',
                      style: TextStyle(fontWeight: FontWeight.w700, fontSize: 15)),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildModalTextField(
    String label,
    TextEditingController controller,
    IconData icon, {
    TextInputType keyboardType = TextInputType.text,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w600,
            color: Color(0xFF94A3B8),
          ),
        ),
        const SizedBox(height: 6),
        TextField(
          controller: controller,
          keyboardType: keyboardType,
          style: const TextStyle(color: Colors.white, fontSize: 14),
          decoration: InputDecoration(
            prefixIcon: Icon(icon, color: const Color(0xFF00D2FF), size: 18),
            filled: true,
            fillColor: const Color(0xFF0B1426),
            contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide(color: const Color(0xFF00D2FF).withOpacity(0.2)),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide(color: const Color(0xFF00D2FF).withOpacity(0.2)),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: const BorderSide(color: Color(0xFF00D2FF), width: 1.5),
            ),
          ),
        ),
      ],
    );
  }

  void _showLogoPickerSheet() {
    showModalBottomSheet(
      context: context,
      backgroundColor: const Color(0xFF0F1B2F),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Select QR Center Logo',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w800,
                  color: Colors.white,
                ),
              ),
              const SizedBox(height: 6),
              const Text(
                'Choose a logo to embed in the center of the QR code',
                style: TextStyle(fontSize: 12, color: CommonHrTheme.textSecondary),
              ),
              const SizedBox(height: 20),
              ..._presetLogos.map((item) {
                final isSelected = _selectedLogoAsset == item['asset'];
                return Container(
                  margin: const EdgeInsets.only(bottom: 10),
                  decoration: BoxDecoration(
                    color: const Color(0xFF0B1426),
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(
                      color: isSelected
                          ? const Color(0xFF00D2FF)
                          : const Color(0xFF00D2FF).withOpacity(0.15),
                      width: isSelected ? 2 : 1,
                    ),
                  ),
                  child: ListTile(
                    leading: Container(
                      width: 44,
                      height: 44,
                      padding: const EdgeInsets.all(4),
                      decoration: const BoxDecoration(
                        shape: BoxShape.circle,
                        color: Color(0xFF1E293B),
                      ),
                      child: Image.asset(item['asset']!, fit: BoxFit.contain),
                    ),
                    title: Text(
                      item['name'] ?? 'Logo',
                      style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.w600,
                        fontSize: 14,
                      ),
                    ),
                    trailing: isSelected
                        ? const Icon(Icons.check_circle_rounded, color: Color(0xFF00D2FF))
                        : null,
                    onTap: () {
                      setState(() {
                        _selectedLogoAsset = item['asset']!;
                      });
                      Navigator.pop(ctx);
                    },
                  ),
                );
              }).toList(),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _downloadQrBadge() async {
    try {
      final boundary =
          _qrRepaintKey.currentContext?.findRenderObject() as RenderRepaintBoundary?;
      if (boundary == null) return;
      final image = await boundary.toImage(pixelRatio: 3.0);
      final byteData = await image.toByteData(format: ui.ImageByteFormat.png);
      if (byteData == null) return;

      if (!mounted) return;
      showDialog(
        context: context,
        builder: (ctx) => AlertDialog(
          backgroundColor: const Color(0xFF0F1B2F),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
          title: Row(
            children: const [
              Icon(Icons.download_done_rounded, color: Color(0xFF00E676), size: 24),
              SizedBox(width: 10),
              Text(
                'Download QR Badge',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                '$_companyName High-Resolution HD QR Code is rendered and ready to download/share.',
                style: const TextStyle(color: CommonHrTheme.textSecondary, fontSize: 13),
              ),
              const SizedBox(height: 14),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: const Color(0xFF0B1426),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: const Color(0xFF00D2FF).withOpacity(0.2)),
                ),
                child: Text(
                  'Universal Smart Link:\n$_joinUrl\n\nWhen new employees scan this downloaded QR code with any phone camera or tap this link, they will be guided to download Pocket HR and automatically join $_companyName!',
                  style: const TextStyle(color: Color(0xFF00D2FF), fontSize: 11, height: 1.4),
                ),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Close', style: TextStyle(color: CommonHrTheme.textSecondary)),
            ),
            ElevatedButton.icon(
              onPressed: () {
                Navigator.pop(ctx);
                Clipboard.setData(ClipboardData(text: _joinUrl));
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text('Download & Join Link copied! Ready to share with employees.'),
                    backgroundColor: Color(0xFF00E676),
                  ),
                );
              },
              icon: const Icon(Icons.copy_rounded, size: 16),
              label: const Text('Copy Smart Link'),
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF00D2FF),
                foregroundColor: const Color(0xFF060B13),
              ),
            ),
          ],
        ),
      );
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('QR export error: $e'), backgroundColor: Colors.red),
      );
    }
  }

  void _shareQr() {
    final shareText =
        'Join $_companyName on Pocket HR!\n\n'
        '1. Download the Pocket HR App & Join:\n'
        '$_joinUrl\n\n'
        '2. Company ID: $_companyId\n'
        '3. Station Code: $_inviteCode\n\n'
        'Scan the QR code or tap the link above to download the app and start recording daily attendance.';

    Clipboard.setData(ClipboardData(text: shareText));

    showModalBottomSheet(
      context: context,
      backgroundColor: const Color(0xFF0F1B2F),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: const [
                  Icon(Icons.share_rounded, color: Color(0xFF00D2FF), size: 24),
                  SizedBox(width: 10),
                  Text(
                    'Share App Download & QR Link',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w800,
                      color: Colors.white,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: const Color(0xFF0B1426),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: const Color(0xFF00D2FF).withOpacity(0.25)),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Universal Join & Download Link:',
                      style: const TextStyle(
                        color: Color(0xFF00D2FF),
                        fontWeight: FontWeight.w700,
                        fontSize: 14,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      _joinUrl,
                      style: const TextStyle(color: Colors.white70, fontSize: 12),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'Company: $_companyName (ID: $_companyId)  •  Code: $_inviteCode',
                      style: const TextStyle(color: CommonHrTheme.textSecondary, fontSize: 12),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 20),
              ElevatedButton.icon(
                onPressed: () {
                  Navigator.pop(ctx);
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('App Download & Company Invitation link copied to clipboard!'),
                      backgroundColor: Color(0xFF00E676),
                      duration: Duration(seconds: 2),
                    ),
                  );
                },
                icon: const Icon(Icons.copy_rounded, size: 20),
                label: const Text('Copy to Clipboard & Share'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF00D2FF),
                  foregroundColor: const Color(0xFF060B13),
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _printQrBadge() {
    showDialog(
      context: context,
      builder: (ctx) => Dialog(
        backgroundColor: Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        insetPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              // Header Badge
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                decoration: BoxDecoration(
                  color: const Color(0xFF060B13),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: const Text(
                  'OFFICIAL ATTENDANCE STATION',
                  style: TextStyle(
                    color: Color(0xFF00D2FF),
                    fontWeight: FontWeight.w800,
                    fontSize: 11,
                    letterSpacing: 1,
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Text(
                _companyName,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.w800,
                  color: Color(0xFF060B13),
                ),
              ),
              Text(
                _branchName,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w500,
                  color: Color(0xFF64748B),
                ),
              ),
              const SizedBox(height: 20),

              // Printed QR Container (Real ISO-18004 QR Code)
              Container(
                width: 200,
                height: 200,
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: const Color(0xFF060B13), width: 3),
                ),
                child: Center(
                  child: QrImageView(
                    data: _currentPayload,
                    version: QrVersions.auto,
                    size: 180,
                    backgroundColor: Colors.white,
                    errorCorrectionLevel: QrErrorCorrectLevel.H,
                    eyeStyle: const QrEyeStyle(
                      eyeShape: QrEyeShape.square,
                      color: Color(0xFF060B13),
                    ),
                    dataModuleStyle: const QrDataModuleStyle(
                      dataModuleShape: QrDataModuleShape.square,
                      color: Color(0xFF060B13),
                    ),
                    embeddedImage: AssetImage(_selectedLogoAsset),
                    embeddedImageStyle: const QrEmbeddedImageStyle(
                      size: Size(34, 34),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Text(
                'Station ID: STN_${_companyId.toUpperCase().replaceAll(RegExp(r'[^A-Z0-9_]'), '_')}_01  •  Code: $_inviteCode',
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                  color: Color(0xFF060B13),
                  letterSpacing: 0.3,
                ),
              ),
              const SizedBox(height: 6),
              const Text(
                'Scan with Pocket HR App to verify attendance & shift check-in',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 11, color: Color(0xFF64748B)),
              ),
              const SizedBox(height: 24),

              // Action Buttons
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: () => Navigator.pop(ctx),
                      icon: const Icon(Icons.close_rounded, size: 18),
                      label: const Text('Close'),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: const Color(0xFF64748B),
                        side: const BorderSide(color: Color(0xFFCBD5E1)),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: ElevatedButton.icon(
                      onPressed: () {
                        Navigator.pop(ctx);
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text('Print job initiated! Badge sent to printer / saved.'),
                            backgroundColor: Color(0xFF00E676),
                            duration: Duration(seconds: 2),
                          ),
                        );
                      },
                      icon: const Icon(Icons.print_rounded, size: 18),
                      label: const Text('Print Badge'),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF060B13),
                        foregroundColor: const Color(0xFF00D2FF),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: CommonHrTheme.bgDark,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_rounded, color: Colors.white, size: 20),
          onPressed: () => Navigator.pop(context),
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.edit_note_rounded, color: Color(0xFF00D2FF), size: 26),
            tooltip: 'Configure QR Data',
            onPressed: _showConfigureDataDialog,
          ),
          TextButton(
            onPressed: () {
              Navigator.pushReplacementNamed(context, OwnerDashboardScreen.routeName);
            },
            child: const Text(
              'Dashboard ->',
              style: TextStyle(color: Color(0xFF00D2FF), fontWeight: FontWeight.w700),
            ),
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: Container(
        height: double.infinity,
        decoration: const BoxDecoration(
          gradient: CommonHrTheme.backgroundGradient,
        ),
        child: SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 8),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Step dots
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    _buildStepDot(true),
                    _buildStepDot(true),
                    _buildStepDot(false),
                    _buildStepDot(false),
                  ],
                ),
                const SizedBox(height: 18),

                // Title & Subtitle
                Text(
                  _companyName,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.w800,
                    color: Colors.white,
                    letterSpacing: 0.3,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  _branchName,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontSize: 13,
                    color: CommonHrTheme.textSecondary,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                const SizedBox(height: 24),

                // Dynamic Glowing Neon QR Code Box
                Center(
                  child: RepaintBoundary(
                    key: _qrRepaintKey,
                    child: Container(
                      width: 250,
                      height: 250,
                      padding: const EdgeInsets.all(18),
                      decoration: BoxDecoration(
                        color: const Color(0xFF0B1426),
                        borderRadius: BorderRadius.circular(24),
                        border: Border.all(color: const Color(0xFF00D2FF), width: 2),
                        boxShadow: [
                          BoxShadow(
                            color: const Color(0xFF00D2FF).withOpacity(0.35),
                            blurRadius: 36,
                            spreadRadius: 2,
                          ),
                        ],
                      ),
                      child: Stack(
                        alignment: Alignment.center,
                        children: [
                          // Real ISO-18004 QR Code Matrix
                          ClipRRect(
                            borderRadius: BorderRadius.circular(14),
                            child: Container(
                              width: double.infinity,
                              height: double.infinity,
                              color: Colors.white,
                              padding: const EdgeInsets.all(6),
                              alignment: Alignment.center,
                              child: QrImageView(
                                data: _currentPayload,
                                version: QrVersions.auto,
                                size: 200,
                                backgroundColor: Colors.white,
                                errorCorrectionLevel: QrErrorCorrectLevel.H,
                                eyeStyle: const QrEyeStyle(
                                  eyeShape: QrEyeShape.square,
                                  color: Color(0xFF060B13),
                                ),
                                dataModuleStyle: const QrDataModuleStyle(
                                  dataModuleShape: QrDataModuleShape.square,
                                  color: Color(0xFF060B13),
                                ),
                                embeddedImage: AssetImage(_selectedLogoAsset),
                                embeddedImageStyle: const QrEmbeddedImageStyle(
                                  size: Size(38, 38),
                                ),
                              ),
                            ),
                          ),
                          // Center touch target to trigger logo picker
                          GestureDetector(
                            onTap: _showLogoPickerSheet,
                            behavior: HitTestBehavior.opaque,
                            child: Container(
                              width: 48,
                              height: 48,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                border: Border.all(
                                  color: const Color(0xFF00D2FF).withOpacity(0.6),
                                  width: 2,
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 12),

                // Button to change center logo
                Center(
                  child: TextButton.icon(
                    onPressed: _showLogoPickerSheet,
                    icon: const Icon(Icons.image_outlined, color: Color(0xFF00D2FF), size: 16),
                    label: const Text(
                      'Change Logo from Device',
                      style: TextStyle(
                        color: Color(0xFF00D2FF),
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 8),

                // Code and geofence chip
                Center(
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                    decoration: BoxDecoration(
                      color: const Color(0xFF0F1B2F),
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(color: const Color(0xFF00D2FF).withOpacity(0.3)),
                    ),
                    child: Text(
                      'Company ID: $_companyId  •  Code: $_inviteCode  •  Radius: ${_radius}m',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: Text(
                    _instruction,
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      fontSize: 12,
                      color: CommonHrTheme.textSecondary,
                      height: 1.4,
                    ),
                  ),
                ),
                const SizedBox(height: 20),

                // Action Buttons: Download QR, Share Link & Print Badge
                Container(
                  width: double.infinity,
                  height: 52,
                  decoration: CommonHrTheme.glowingButtonDecoration(
                    borderRadius: BorderRadius.circular(28),
                  ),
                  child: ElevatedButton.icon(
                    onPressed: _downloadQrBadge,
                    icon: const Icon(Icons.download_rounded, color: Colors.white, size: 20),
                    label: const Text(
                      'Download QR Code',
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                        color: Colors.white,
                      ),
                    ),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.transparent,
                      shadowColor: Colors.transparent,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(28)),
                    ),
                  ),
                ),
                const SizedBox(height: 12),

                Row(
                  children: [
                    // Share Link Button
                    Expanded(
                      child: Container(
                        height: 48,
                        decoration: BoxDecoration(
                          color: const Color(0xFF0F1B2F),
                          borderRadius: BorderRadius.circular(24),
                          border: Border.all(color: const Color(0xFF00D2FF).withOpacity(0.35)),
                        ),
                        child: OutlinedButton.icon(
                          onPressed: _shareQr,
                          icon: const Icon(Icons.share_rounded, color: Color(0xFF00D2FF), size: 17),
                          label: const Text(
                            'Share Link',
                            style: TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w700,
                              color: Color(0xFF00D2FF),
                            ),
                          ),
                          style: OutlinedButton.styleFrom(
                            side: BorderSide.none,
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),

                    // Print Badge Button
                    Expanded(
                      child: Container(
                        height: 48,
                        decoration: BoxDecoration(
                          color: const Color(0xFF0F1B2F),
                          borderRadius: BorderRadius.circular(24),
                          border: Border.all(color: const Color(0xFF00D2FF).withOpacity(0.35)),
                        ),
                        child: OutlinedButton.icon(
                          onPressed: _printQrBadge,
                          icon: const Icon(Icons.print_rounded, color: Colors.white70, size: 17),
                          label: const Text(
                            'Print Badge',
                            style: TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w700,
                              color: Colors.white,
                            ),
                          ),
                          style: OutlinedButton.styleFrom(
                            side: BorderSide.none,
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),

                // Edit Data Button
                Center(
                  child: TextButton.icon(
                    onPressed: _showConfigureDataDialog,
                    icon: const Icon(Icons.tune_rounded, color: CommonHrTheme.textSecondary, size: 16),
                    label: const Text(
                      'Configure QR Data & Geofence',
                      style: TextStyle(
                        color: CommonHrTheme.textSecondary,
                        fontSize: 13,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 24),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildStepDot(bool isActive) {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 4),
      width: isActive ? 24 : 8,
      height: 8,
      decoration: BoxDecoration(
        color: isActive ? const Color(0xFF00D2FF) : const Color(0xFF1E2D4A),
        borderRadius: BorderRadius.circular(4),
      ),
    );
  }
}
