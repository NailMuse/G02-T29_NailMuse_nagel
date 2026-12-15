// src/lib/models/deposit_model.dart
// FR-11 Deposit Tracking 

import 'enums.dart';
import 'model_utils.dart';

class DepositModel {
  final String depositId;
  final String appointmentId;
  final String userId;
  final double depositAmount;
  final String depositStatus; // 'pending' | 'verified' | 'forfeited'
  final String? receiptImageUrl;
  final DateTime depositUpdatedAt;

  const DepositModel({
    required this.depositId,
    required this.appointmentId,
    required this.userId,
    required this.depositAmount,
    required this.depositStatus,
    this.receiptImageUrl,
    required this.depositUpdatedAt,
  });

  /// BR-04: Minimum 20% of service price, rounded to 2 decimal places.
  static double calculateMinimumDeposit(double servicePrice) {
    if (servicePrice <= 0) return 0.0;
    return double.parse((servicePrice * 0.20).toStringAsFixed(2));
  }

  /// BR-13: Cancelling less than 48 hours before the appointment forfeits the deposit.
  static String statusAfterCancellation({
    required DateTime appointmentDateTime,
    required String currentDepositStatus,
    DateTime? now,
  }) {
    final referenceTime = now ?? DateTime.now();
    final hoursLeft = appointmentDateTime.difference(referenceTime).inHours;
    if (hoursLeft < 48) {
      return DepositStatus.forfeited;
    }
    return currentDepositStatus;
  }

  DepositModel copyWith({
    double? depositAmount,
    String? depositStatus,
    String? receiptImageUrl,
    DateTime? depositUpdatedAt,
  }) {
    return DepositModel(
      depositId: depositId,
      appointmentId: appointmentId,
      userId: userId,
      depositAmount: depositAmount ?? this.depositAmount,
      depositStatus: depositStatus ?? this.depositStatus,
      receiptImageUrl: receiptImageUrl ?? this.receiptImageUrl,
      depositUpdatedAt: depositUpdatedAt ?? this.depositUpdatedAt,
    );
  }

  factory DepositModel.fromMap(Map<String, dynamic> data) {
    return DepositModel(
      depositId: data['depositId'] ?? '',
      appointmentId: data['appointmentId'] ?? '',
      userId: data['userId'] ?? '',
      depositAmount: (data['depositAmount'] ?? 0).toDouble(),
      depositStatus: data['depositStatus'] ?? DepositStatus.pending,
      receiptImageUrl: data['receiptImageUrl'],
      depositUpdatedAt: toDateTime(data['depositUpdatedAt']),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'depositId': depositId,
      'appointmentId': appointmentId,
      'userId': userId,
      'depositAmount': depositAmount,
      'depositStatus': depositStatus,
      'receiptImageUrl': receiptImageUrl,
      'depositUpdatedAt': depositUpdatedAt.toIso8601String(),
    };
  }
}