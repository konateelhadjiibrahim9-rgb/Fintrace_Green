import 'package:flutter/foundation.dart';

/// Runs an ESG data load only after the Premium entitlement is available.
void runPremiumESGDataLoad({
  required bool hasPremiumAccess,
  required VoidCallback load,
}) {
  if (hasPremiumAccess) load();
}
