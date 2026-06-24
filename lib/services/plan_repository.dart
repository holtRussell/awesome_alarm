import 'dart:convert';

import 'package:awesome_alarm/models/wake_plan.dart';
import 'package:shared_preferences/shared_preferences.dart';

class PlanRepository {
  PlanRepository(this._prefs);

  static const _planKey = 'active_wake_plan';

  final SharedPreferences _prefs;

  static Future<PlanRepository> create() async {
    final prefs = await SharedPreferences.getInstance();
    return PlanRepository(prefs);
  }

  WakePlan? loadPlan() {
    final raw = _prefs.getString(_planKey);
    if (raw == null) return null;
    return WakePlan.fromJson(jsonDecode(raw) as Map<String, dynamic>);
  }

  Future<void> savePlan(WakePlan plan) async {
    await _prefs.setString(_planKey, jsonEncode(plan.toJson()));
  }

  Future<void> clearPlan() async {
    await _prefs.remove(_planKey);
  }
}
