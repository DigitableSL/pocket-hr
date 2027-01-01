import 'package:flutter_test/flutter_test.dart';
import 'package:cn_pocket_hr/services/auth/tenant_invite_parser.dart';

void main() {
  group('TenantInviteParser', () {
    test('parses CompanyQrScreen HTTPS Smart Link URL cleanly', () {
      const qrUrl =
          'https://pocket-hr.ceynet.asia/join?company_id=digitable_corp&company=Digitable+Corp&branch=Headquarters+-+Colombo+03&code=DIGI-8923-JOIN&lat=6.9271&lng=79.8612&radius=150&app=PocketHR';

      final parsed = TenantInviteParser.parse(qrUrl);
      expect(parsed, isNotNull);
      expect(parsed!.hasIdentifier, isTrue);
      expect(parsed.isSmartLink, isTrue);
      expect(parsed.companyId, 'digitable_corp');
      expect(parsed.companyName, 'Digitable Corp');
      expect(parsed.branchName, 'Headquarters - Colombo 03');
      expect(parsed.inviteCode, 'DIGI-8923-JOIN');
      expect(parsed.latitude, closeTo(6.9271, 0.0001));
      expect(parsed.longitude, closeTo(79.8612, 0.0001));
      expect(parsed.radiusMeters, 150);

      final preview = parsed.toPreviewInvite();
      expect(preview.tenantSlug, 'digitable_corp');
      expect(preview.companyName, 'Digitable Corp');
      expect(preview.inviteCode, 'DIGI-8923-JOIN');
    });

    test('parses custom scheme pockethr://join deep link', () {
      final parsed = TenantInviteParser.parse(
        'pockethr://join?code=ceyn-2026-fast&company_id=ceynet_tech',
      );
      expect(parsed, isNotNull);
      expect(parsed!.inviteCode, 'CEYN-2026-FAST');
      expect(parsed.companyId, 'ceynet_tech');
    });

    test('parses JSON QR payload', () {
      const jsonQr =
          '{"company_id":"acme_hr","company_name":"Acme HR","branch":"Kandy","invite_code":"ACME-0011-DUTY","lat":7.2906,"lng":80.6337,"radius":120}';

      final parsed = TenantInviteParser.parse(jsonQr);
      expect(parsed, isNotNull);
      expect(parsed!.companyId, 'acme_hr');
      expect(parsed.companyName, 'Acme HR');
      expect(parsed.branchName, 'Kandy');
      expect(parsed.inviteCode, 'ACME-0011-DUTY');
      expect(parsed.radiusMeters, 120);
    });

    test('normalizes manual invite code to uppercase', () {
      final parsed = TenantInviteParser.parse('  digi-8923-join  ');
      expect(parsed, isNotNull);
      expect(parsed!.inviteCode, 'DIGI-8923-JOIN');
      expect(parsed.isSmartLink, isFalse);
    });

    test('rejects empty and malformed payloads', () {
      expect(TenantInviteParser.parse(''), isNull);
      expect(TenantInviteParser.parse('   '), isNull);
      expect(TenantInviteParser.parse('ab'), isNull);
      expect(TenantInviteParser.parse('https://example.com/no-params'), isNull);
      expect(TenantInviteParser.parse('{broken json'), isNull);
    });
  });
}
