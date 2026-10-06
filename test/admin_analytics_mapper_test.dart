import 'package:flutter_test/flutter_test.dart';
import 'package:fin_trace/data/services/admin_analytics_service.dart';

void main() {
  test('maps only aggregated API analytics data for the admin dashboard', () {
    final metrics = AdminAnalyticsMapper.dashboard({
      'generatedAt': '2026-09-14T12:00:00.000Z',
      'users': {'total': 10, 'active': 8, 'premium': 2, 'trial': 1},
      'subscriptions': {'active': 2, 'premium': 2, 'trial': 1, 'revenue': 6000},
      'transactions': {'total': 3, 'totalIncome': 10000, 'totalExpense': 4000, 'totalTransfers': 1000},
      'esg': {'totalUsers': 2, 'averageScore': 75, 'usersByGrade': {'A': 1}},
      'partners': {'total': 1, 'active': 1},
      'support': {'total': 1, 'ticketsByStatus': {'open': 1}},
    });

    expect(metrics.userMetrics.totalUsers, 10);
    expect(metrics.revenueMetrics.monthlyRecurringRevenue, 6000);
    expect(metrics.transactionMetrics.totalAmount, 15000);
    expect(metrics.esgMetrics.usersByGrade['A'], 1);
  });

  test('maps a server time series without exposing transaction records', () {
    expect(AdminAnalyticsMapper.timeSeries([
      {'date': '2026-09-13', 'value': 2},
      {'date': '2026-09-14', 'value': 4.5},
    ]), {
      '2026-09-13': [2.0],
      '2026-09-14': [4.5],
    });
  });
}
