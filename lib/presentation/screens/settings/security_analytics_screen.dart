import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Состояние аналитики безопасности (заглушка)
class SecurityAnalyticsState {
  final bool isLoading;
  final String? error;
  final int suspicionScore;
  final Map<String, dynamic> metrics;
  final List<Map<String, dynamic>> sessions;

  SecurityAnalyticsState({
    this.isLoading = false,
    this.error,
    this.suspicionScore = 0,
    this.metrics = const {},
    this.sessions = const [],
  });

  SecurityAnalyticsState copyWith({
    bool? isLoading,
    String? error,
    int? suspicionScore,
    Map<String, dynamic>? metrics,
    List<Map<String, dynamic>>? sessions,
  }) {
    return SecurityAnalyticsState(
      isLoading: isLoading ?? this.isLoading,
      error: error,
      suspicionScore: suspicionScore ?? this.suspicionScore,
      metrics: metrics ?? this.metrics,
      sessions: sessions ?? this.sessions,
    );
  }
}

/// Notifier для аналитики безопасности (заглушка)
class SecurityAnalyticsNotifier extends StateNotifier<SecurityAnalyticsState> {
  SecurityAnalyticsNotifier() : super(SecurityAnalyticsState());

  Future<void> loadAnalytics() async {
    state = state.copyWith(isLoading: true, error: null);
    
    // Заглушка - возвращаем пустые данные
    await Future.delayed(const Duration(milliseconds: 500));
    
    state = state.copyWith(
      isLoading: false,
      suspicionScore: 0,
      metrics: {},
      sessions: [],
    );
  }

  Future<void> refreshAnalytics() async {
    await loadAnalytics();
  }
}

/// Провайдер аналитики безопасности
final securityAnalyticsProvider = StateNotifierProvider<SecurityAnalyticsNotifier, SecurityAnalyticsState>((ref) {
  return SecurityAnalyticsNotifier();
});

/// Экран аналитики безопасности
class SecurityAnalyticsScreen extends ConsumerStatefulWidget {
  const SecurityAnalyticsScreen({super.key});

  @override
  ConsumerState<SecurityAnalyticsScreen> createState() => _SecurityAnalyticsScreenState();
}

class _SecurityAnalyticsScreenState extends ConsumerState<SecurityAnalyticsScreen> {
  @override
  void initState() {
    super.initState();
    Future.microtask(() {
      if (mounted) {
        ref.read(securityAnalyticsProvider.notifier).loadAnalytics();
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final analyticsState = ref.watch(securityAnalyticsProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Security Analytics'),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: () {
              ref.read(securityAnalyticsProvider.notifier).refreshAnalytics();
            },
          ),
        ],
      ),
      body: analyticsState.isLoading
          ? const Center(child: CircularProgressIndicator())
          : analyticsState.error != null
              ? Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Icon(Icons.error_outline, size: 48, color: Colors.red),
                      const SizedBox(height: 16),
                      Text(analyticsState.error ?? 'Unknown error'),
                      const SizedBox(height: 24),
                      ElevatedButton(
                        onPressed: () {
                          ref.read(securityAnalyticsProvider.notifier).loadAnalytics();
                        },
                        child: const Text('Retry'),
                      ),
                    ],
                  ),
                )
              : SingleChildScrollView(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _buildSuspicionScoreCard(analyticsState),
                      const SizedBox(height: 24),
                      _buildCurrentMetricsCard(analyticsState),
                      const SizedBox(height: 24),
                      _buildStatisticsCard(analyticsState),
                    ],
                  ),
                ),
    );
  }

  Widget _buildSuspicionScoreCard(SecurityAnalyticsState state) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Suspicion Score',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 16),
            Center(
              child: Text(
                '${state.suspicionScore}',
                style: TextStyle(
                  fontSize: 48,
                  fontWeight: FontWeight.bold,
                  color: state.suspicionScore > 50 ? Colors.red : Colors.green,
                ),
              ),
            ),
            const SizedBox(height: 8),
            Center(
              child: Text(
                state.suspicionScore > 50 ? 'High Risk' : 'Low Risk',
                style: TextStyle(
                  color: state.suspicionScore > 50 ? Colors.red : Colors.green,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildCurrentMetricsCard(SecurityAnalyticsState state) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Current Metrics',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 16),
            if (state.metrics.isEmpty)
              const Center(child: Text('No metrics available'))
            else
              ...state.metrics.entries.map((e) => Padding(
                padding: const EdgeInsets.symmetric(vertical: 4),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(e.key),
                    Text(e.value.toString()),
                  ],
                ),
              )),
          ],
        ),
      ),
    );
  }

  Widget _buildStatisticsCard(SecurityAnalyticsState state) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Statistics',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 16),
            const Center(child: Text('Security analytics disabled')),
          ],
        ),
      ),
    );
  }
}
