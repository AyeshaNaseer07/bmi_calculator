import 'dart:developer';

import 'package:flutter/services.dart';

class PlatformCode {
  PlatformCode._();

  static const _channel = MethodChannel("bmi.calculator/log_transaction");
  static Future<String> getSubscriptionStatus(List<String> productIds) async {
    try {
      final result = await _channel.invokeMethod<String>(
        'getSubscriptionStatus',
        productIds,
      );
      return result ?? 'unknown';
    } catch (e) {
      log("⚠️ Failed to read subscription status: $e");
      return 'unknown';
    }
  }

  /// Finishes all unfinished StoreKit 2 transactions. Returns how many.
  static Future<int> finishUnfinishedTransactions() async {
    try {
      return await _channel.invokeMethod<int>('finishUnfinishedTransactions') ??
          0;
    } catch (e) {
      log("⚠️ Failed to finish unfinished transactions: $e");
      return 0;
    }
  }

  static void listenForEntitlementChanges(void Function() onChanged) {
    _channel.setMethodCallHandler((call) async {
      if (call.method == 'entitlementsChanged') onChanged();
    });
  }

  /// Logs the purchase just made. The native side skips repeats, and logs
  /// renewals and later approvals itself.
  static Future<void> logTransactionToFirebase(String productId) async {
    try {
      await _channel.invokeMethod('logStoreKitTransaction', productId);
    } catch (e) {
      log("⚠️ Failed to log StoreKit2 transaction: $e");
    }
  }
}
