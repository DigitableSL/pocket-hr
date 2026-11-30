import 'dart:convert';
import 'package:flutter/services.dart';
import 'package:flutter/material.dart';

/// Central service to load all hardcoded/mock data from assets/data/app_data.json
class AppDataService {
  static Map<String, dynamic>? _cache;

  static Future<Map<String, dynamic>> get data async {
    if (_cache != null) return _cache!;
    try {
      final jsonStr = await rootBundle.loadString('assets/data/app_data.json');
      _cache = jsonDecode(jsonStr) as Map<String, dynamic>;
    } catch (e) {
      debugPrint('[AppDataService] Error loading app_data.json: $e. Using fallback.');
      _cache = _fallbackData;
    }
    return _cache!;
  }

  /// Synchronous getter with fallback if not yet initialized
  static Map<String, dynamic> get currentData => _cache ?? _fallbackData;

  static List<Map<String, dynamic>> getOnboardingSlides() {
    final list = currentData['onboarding_slides'] as List<dynamic>?;
    if (list != null && list.isNotEmpty) {
      return list.map((e) => Map<String, dynamic>.from(e as Map)).toList();
    }
    return (_fallbackData['onboarding_slides'] as List)
        .map((e) => Map<String, dynamic>.from(e as Map))
        .toList();
  }

  static Map<String, dynamic> getCompanyQrConfig() {
    final conf = currentData['company_qr_config'] as Map<String, dynamic>?;
    return conf ?? Map<String, dynamic>.from(_fallbackData['company_qr_config'] as Map);
  }

  static Map<String, dynamic> getOwnerDashboardData() {
    final conf = currentData['owner_dashboard'] as Map<String, dynamic>?;
    return conf ?? Map<String, dynamic>.from(_fallbackData['owner_dashboard'] as Map);
  }

  static Map<String, dynamic> getEmployeeDashboardData() {
    final conf = currentData['employee_dashboard'] as Map<String, dynamic>?;
    return conf ?? Map<String, dynamic>.from(_fallbackData['employee_dashboard'] as Map);
  }

  static const Map<String, dynamic> _fallbackData = {
    "app_info": {
      "app_name": "Digitable HR",
      "version": "1.2.4",
      "tagline": "Workforce & Enterprise Platform"
    },
    "onboarding_slides": [
      {
        "title": "Smart HR Solution for Your Business",
        "description": "Unified multi-company workforce platform to manage team members, track attendance, and handle leaves.",
        "icon": "groups_rounded"
      },
      {
        "title": "Unified Workforce Platform",
        "description": "Seamless management of company operations, duty rosters, and digital self-service HR tools.",
        "icon": "business_center_rounded"
      },
      {
        "title": "Real-Time Geo Attendance",
        "description": "Anti-spoof geo-fenced clock-in & out, live duty tracking, and automated shift verification.",
        "icon": "schedule_rounded"
      }
    ],
    "company_qr_config": {
      "company_name": "Digitable Corp",
      "branch_name": "Headquarters - Colombo 03",
      "invite_code": "DIGI-8923-JOIN",
      "latitude": 6.9271,
      "longitude": 79.8612,
      "duty_radius_meters": 150,
      "instruction": "Scan this QR code with Digitable HR App to record your daily attendance and duty shift.",
      "preset_logos": [
        {
          "id": "app_logo",
          "name": "Digitable HR Emblem",
          "asset": "assets/images/app_logo.png"
        },
        {
          "id": "common_logo",
          "name": "Common HR Logo",
          "asset": "assets/images/common_hr_logo.png"
        },
        {
          "id": "enterprise_logo",
          "name": "Digitable Enterprise",
          "asset": "assets/images/digitable_hr_logo.png"
        }
      ]
    },
    "owner_dashboard": {
      "company_name": "Digitable HR",
      "owner_name": "Admin Owner",
      "stats": {
        "total_employees": 48,
        "present_today": 42,
        "on_leave": 6,
        "pending_requests": 2
      },
      "recent_requests": [
        {
          "id": "req-1",
          "name": "Kasun Silva",
          "role": "Join Request",
          "avatar": "KS",
          "status": "pending",
          "department": "Engineering",
          "timestamp": "10 mins ago"
        },
        {
          "id": "req-2",
          "name": "Nimal Perera",
          "role": "Join Request",
          "avatar": "NP",
          "status": "pending",
          "department": "Operations",
          "timestamp": "25 mins ago"
        }
      ]
    },
    "employee_dashboard": {
      "employee_name": "Sanduni Perera",
      "company_name": "Digitable HR",
      "today_status": "Checked In",
      "check_in_time": "09:15 AM"
    }
  };
}
