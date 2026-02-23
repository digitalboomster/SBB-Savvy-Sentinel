import 'dart:math';

import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';

// Design tokens — industry dashboard palette
const Color _kSurface = Color(0xFF0F172A);
const Color _kSurfaceCard = Color(0xFF1E293B);
const Color _kSurfaceElevated = Color(0xFF334155);
const Color _kBorder = Color(0xFF475569);
const Color _kBorderLight = Color(0xFF64748B);
const Color _kTextPrimary = Color(0xFFF8FAFC);
const Color _kTextSecondary = Color(0xFF94A3B8);
const Color _kTextMuted = Color(0xFF64748B);
const Color _kAccentBlue = Color(0xFF3B82F6);
const Color _kAccentCyan = Color(0xFF06B6D4);
const Color _kAccentAmber = Color(0xFFF59E0B);
const Color _kAccentRed = Color(0xFFEF4444);
const Color _kAccentGreen = Color(0xFF22C55E);
const Color _kAccentRose = Color(0xFFF43F5E);

enum DemoMode { normalDay, spikeDay, fraudEvent }

enum AssetClass { equities, sukuk, fx }

enum Severity { low, medium, high, critical }

class Firm {
  const Firm(this.id, this.name, this.profile);
  final String id;
  final String name;
  final String profile;
}

class TradeRow {
  const TradeRow({
    required this.id,
    required this.firmId,
    required this.accountId,
    required this.assetClass,
    required this.value,
    required this.score,
    required this.timestamp,
  });

  final String id;
  final String firmId;
  final String accountId;
  final AssetClass assetClass;
  final double value;
  final double score;
  final DateTime timestamp;
}

class AlertRow {
  const AlertRow({
    required this.id,
    required this.tradeId,
    required this.firmId,
    required this.accountId,
    required this.score,
    required this.severity,
    required this.reasons,
  });

  final String id;
  final String tradeId;
  final String firmId;
  final String accountId;
  final double score;
  final Severity severity;
  final List<String> reasons;
}

class AppState extends ChangeNotifier {
  AppState() {
    _generate();
  }

  final firms = const [
    Firm('NUC', 'Nucleus Securities Ltd', 'Clean'),
    Firm('ZEN', 'Zenith Crest Capital', 'Borderline'),
    Firm('ATL', 'Atlas Meridian Brokerage', 'Fraud'),
    Firm('CRE', 'Crescent Harbor Markets', 'Cross-border'),
    Firm('BOR', 'Boreal FX Prime Services', 'Microstructure'),
  ];

  DemoMode _demoMode = DemoMode.normalDay;
  String _firmId = 'NUC';
  int _windowDays = 30;
  String _search = '';
  List<TradeRow> _trades = const [];
  List<AlertRow> _alerts = const [];

  DemoMode get demoMode => _demoMode;
  String get firmId => _firmId;
  int get windowDays => _windowDays;
  String get search => _search;
  List<TradeRow> get trades => _trades;
  List<AlertRow> get alerts => _alerts;
  Firm get selectedFirm {
    final dynamic current = _firmId;
    final safeId = current is String && current.isNotEmpty ? current : 'NUC';
    return firms.firstWhere((f) => f.id == safeId, orElse: () => firms.first);
  }

  void setFirm(String value) {
    _firmId = value;
    notifyListeners();
  }

  void setWindow(int value) {
    _windowDays = value;
    notifyListeners();
  }

  void setSearch(String value) {
    _search = value;
    notifyListeners();
  }

  void setMode(DemoMode mode) {
    if (_demoMode == mode) return;
    _demoMode = mode;
    _generate();
    notifyListeners();
  }

  List<TradeRow> get filteredTrades {
    final dynamic firmValue = _firmId;
    final safeFirmId = firmValue is String && firmValue.isNotEmpty
        ? firmValue
        : firms.first.id;
    final dynamic searchValue = _search;
    final safeSearch = searchValue is String ? searchValue : '';
    final cutoff = DateTime.now().toUtc().subtract(Duration(days: _windowDays));
    final q = safeSearch.toLowerCase().trim();
    final safe = <TradeRow>[];
    for (final dynamic item in _trades) {
      if (item is! TradeRow) continue;
      if (item.firmId != safeFirmId) continue;
      if (item.timestamp.isBefore(cutoff)) continue;
      if (q.isNotEmpty &&
          !item.id.toLowerCase().contains(q) &&
          !item.accountId.toLowerCase().contains(q)) {
        continue;
      }
      safe.add(item);
    }
    safe.sort((a, b) => b.timestamp.compareTo(a.timestamp));
    return safe;
  }

  List<AlertRow> get filteredAlerts {
    final dynamic firmValue = _firmId;
    final safeFirmId = firmValue is String && firmValue.isNotEmpty
        ? firmValue
        : firms.first.id;
    final safe = <AlertRow>[];
    for (final dynamic item in _alerts) {
      if (item is! AlertRow) continue;
      if (item.firmId != safeFirmId) continue;
      safe.add(item);
    }
    safe.sort((a, b) => b.score.compareTo(a.score));
    return safe;
  }

  void _generate() {
    final trades = <TradeRow>[];
    final alerts = <AlertRow>[];
    final now = DateTime.now().toUtc();
    for (final firm in firms) {
      final random = Random(firm.id.hashCode);
      final target = switch (firm.id) {
        'NUC' => 2500,
        'ZEN' => 3500,
        'ATL' => 3500,
        'CRE' => 2200,
        'BOR' => 1800,
        _ => 1200,
      };
      for (var i = 0; i < target; i++) {
        final base = random.nextDouble();
        final rawScore = switch (firm.id) {
          'NUC' => 18 + base * 12,
          'ZEN' => i % 9 == 0 ? 58 + base * 20 : 35 + base * 24,
          'ATL' => i % 5 == 0 ? 82 + base * 15 : 64 + base * 24,
          'CRE' => 40 + base * 26,
          'BOR' => 44 + base * 28,
          _ => 30 + base * 20,
        };
        final score = (rawScore * _modeMultiplier()).clamp(0, 99).toDouble();
        final trade = TradeRow(
          id: 'TRD-${firm.id}-${i.toString().padLeft(5, '0')}',
          firmId: firm.id,
          accountId: 'ACC-${firm.id}-${(i % 250).toString().padLeft(3, '0')}',
          assetClass: AssetClass.values[i % AssetClass.values.length],
          value: 70000 + random.nextInt(8000000) + score * 1000,
          score: score,
          timestamp: now.subtract(
            Duration(minutes: random.nextInt(180 * 24 * 60)),
          ),
        );
        trades.add(trade);

        if (score >= 45) {
          final sev = score >= 85
              ? Severity.critical
              : score >= 70
              ? Severity.high
              : score >= 55
              ? Severity.medium
              : Severity.low;
          alerts.add(
            AlertRow(
              id: 'ALT-${firm.id}-${i.toString().padLeft(5, '0')}',
              tradeId: trade.id,
              firmId: firm.id,
              accountId: trade.accountId,
              score: score,
              severity: sev,
              reasons: _reasons(score, firm.id),
            ),
          );
        }
      }
    }
    _trades = trades;
    _alerts = alerts;
  }

  double _modeMultiplier() {
    return switch (_demoMode) {
      DemoMode.normalDay => 0.92,
      DemoMode.spikeDay => 1.12,
      DemoMode.fraudEvent => 1.34,
    };
  }

  List<String> _reasons(double score, String firmId) {
    final r = <String>[];
    if (score >= 80) r.add('VOL_SPIKE_300P');
    if (score >= 70) r.add('CONC_OVER_LIMIT');
    if (firmId == 'ATL' && score >= 65) r.add('LINKED_ACCT_CLUSTER');
    if (firmId == 'BOR' && score >= 60) r.add('MICROSTRUCTURE_DISTORTION');
    if (firmId == 'CRE' && score >= 55) r.add('REPORTING_CONFLICT');
    if (r.isEmpty) r.add('RULE_BREACH_REPEAT');
    return r;
  }
}

class AppScope extends InheritedNotifier<AppState> {
  const AppScope({super.key, required AppState notifier, required super.child})
    : super(notifier: notifier);

  static AppState of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<AppScope>()!.notifier!;
}

class SavvySentinelApp extends StatefulWidget {
  const SavvySentinelApp({super.key});

  @override
  State<SavvySentinelApp> createState() => _SavvySentinelAppState();
}

class _SavvySentinelAppState extends State<SavvySentinelApp> {
  final state = AppState();

  @override
  Widget build(BuildContext context) {
    return AppScope(
      notifier: state,
      child: MaterialApp(
        debugShowCheckedModeBanner: false,
        title: 'Savvy Sentinel',
        theme: ThemeData.dark(useMaterial3: true).copyWith(
          colorScheme: ColorScheme.dark(
            surface: _kSurface,
            primary: _kAccentBlue,
            secondary: _kAccentCyan,
            error: _kAccentRed,
            onSurface: _kTextPrimary,
            onPrimary: Colors.white,
            outline: _kBorder,
          ),
          scaffoldBackgroundColor: _kSurface,
          cardTheme: CardThemeData(
            color: _kSurfaceCard,
            elevation: 0,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
              side: const BorderSide(color: _kBorder, width: 1),
            ),
          ),
          dividerTheme: const DividerThemeData(color: _kBorderLight),
          inputDecorationTheme: InputDecorationTheme(
            filled: true,
            fillColor: _kSurfaceCard,
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(8),
              borderSide: const BorderSide(color: _kBorder),
            ),
            contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          ),
          dataTableTheme: const DataTableThemeData(
            headingTextStyle: TextStyle(
              color: _kTextSecondary,
              fontSize: 10,
              fontWeight: FontWeight.w700,
              letterSpacing: 0.5,
            ),
            dataTextStyle: TextStyle(color: _kTextPrimary, fontSize: 11),
          ),
          textTheme: ThemeData.dark().textTheme.copyWith(
            bodyLarge: const TextStyle(fontSize: 14, color: _kTextPrimary),
            bodyMedium: const TextStyle(fontSize: 12, color: _kTextPrimary),
            bodySmall: const TextStyle(fontSize: 11, color: _kTextSecondary),
            titleMedium: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: _kTextPrimary),
          ),
        ),
        initialRoute: '/dashboard',
        routes: {
          '/': (_) => const DashboardPage(),
          '/dashboard': (_) => const DashboardPage(),
          '/monitor': (_) => const MonitorPage(),
          '/risk': (_) => const RiskPage(),
          '/regulatory': (_) => const RegulatoryPage(),
          '/reports': (_) => const ReportsPage(),
          '/architecture': (_) => const ArchitecturePage(),
        },
        onGenerateRoute: (settings) {
          final name = settings.name ?? '';
          if (name.startsWith('/alerts/')) {
            final id = name.substring('/alerts/'.length);
            return MaterialPageRoute(builder: (_) => AlertPage(alertId: id));
          }
          return null;
        },
      ),
    );
  }
}

class Shell extends StatelessWidget {
  const Shell({
    super.key,
    required this.route,
    required this.title,
    required this.child,
  });

  final String route;
  final String title;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    return Scaffold(
      body: Column(
        children: [
          Container(
            height: 3,
            width: double.infinity,
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                colors: [_kAccentBlue, _kAccentCyan],
                begin: Alignment.centerLeft,
                end: Alignment.centerRight,
              ),
            ),
          ),
          Expanded(
            child: Row(
              children: [
                Container(
                  width: 240,
                  decoration: const BoxDecoration(
                    color: _kSurfaceCard,
                    border: Border(right: BorderSide(color: _kBorder)),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Padding(
                        padding: EdgeInsets.fromLTRB(20, 24, 20, 16),
                        child: Row(
                          children: [
                            Icon(Icons.shield_outlined, color: _kAccentBlue, size: 28),
                            SizedBox(width: 10),
                            Expanded(
                              child: Text(
                                'Savvy Sentinel',
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontSize: 20,
                                  fontWeight: FontWeight.w700,
                                  color: _kTextPrimary,
                                  letterSpacing: -0.3,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const Divider(height: 1, color: _kBorder),
                      const SizedBox(height: 8),
                      ...const [
                        (Icons.dashboard_rounded, 'Executive Dashboard', '/dashboard'),
                        (Icons.monitor_heart_outlined, 'Live Surveillance', '/monitor'),
                        (Icons.analytics_outlined, 'Risk Scoring', '/risk'),
                        (Icons.gavel_rounded, 'Regulatory Intelligence', '/regulatory'),
                        (Icons.summarize_outlined, 'Report Generator', '/reports'),
                        (Icons.account_tree_rounded, 'Architecture Map', '/architecture'),
                      ].map((item) {
                        return _NavTile(
                          icon: item.$1,
                          label: item.$2,
                          target: item.$3,
                          selected: route == item.$3,
                        );
                      }),
                    ],
                  ),
                ),
                Expanded(
                  child: Column(
                    children: [
                      // Aladdin/Bloomberg-style dense header: title, filters, inline KPIs
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                        decoration: const BoxDecoration(
                          color: _kSurface,
                          border: Border(bottom: BorderSide(color: _kBorder)),
                        ),
                        child: SingleChildScrollView(
                          scrollDirection: Axis.horizontal,
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.center,
                            children: [
                              Text(
                                title,
                                style: const TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.w700,
                                  color: _kTextPrimary,
                                  letterSpacing: -0.2,
                                ),
                              ),
                              const SizedBox(width: 20),
                              _FirmSelect(state: state),
                              const SizedBox(width: 8),
                              _WindowSelect(state: state),
                              const SizedBox(width: 8),
                              _DemoSelect(state: state),
                              const SizedBox(width: 12),
                              SizedBox(
                                width: 220,
                                child: TextField(
                                  onChanged: state.setSearch,
                                  style: const TextStyle(fontSize: 12),
                                  decoration: const InputDecoration(
                                    isDense: true,
                                    contentPadding: EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                                    hintText: 'Search',
                                    hintStyle: TextStyle(color: _kTextMuted, fontSize: 12),
                                  ),
                                ),
                              ),
                              const SizedBox(width: 24),
                              _HeaderKpi(
                              label: 'Composite',
                              value: _compositeScore(state).toStringAsFixed(1),
                              accent: _kAccentBlue,
                            ),
                              const SizedBox(width: 16),
                              _HeaderKpi(
                                label: 'Flagged',
                                value: '${state.filteredAlerts.length}',
                                accent: _kAccentAmber,
                              ),
                              const SizedBox(width: 16),
                              _HeaderKpi(
                                label: state.selectedFirm.id,
                                value: state.selectedFirm.profile,
                                accent: _kAccentCyan,
                              ),
                            ],
                          ),
                        ),
                      ),
                      Expanded(
                        child: Padding(
                          padding: const EdgeInsets.all(14),
                          child: child,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _NavTile extends StatelessWidget {
  const _NavTile({
    required this.icon,
    required this.label,
    required this.target,
    required this.selected,
  });

  final IconData icon;
  final String label;
  final String target;
  final bool selected;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 2),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: () => Navigator.of(context).pushReplacementNamed(target),
          borderRadius: BorderRadius.circular(10),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 180),
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(10),
              color: selected ? _kAccentBlue.withValues(alpha: 0.15) : Colors.transparent,
              border: Border(
                left: BorderSide(
                  color: selected ? _kAccentBlue : Colors.transparent,
                  width: 3,
                ),
              ),
            ),
            child: Row(
              children: [
                Icon(
                  icon,
                  size: 20,
                  color: selected ? _kAccentBlue : _kTextMuted,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    label,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: selected ? _kTextPrimary : _kTextSecondary,
                      fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
                      fontSize: 13,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _FirmSelect extends StatelessWidget {
  const _FirmSelect({required this.state});
  final AppState state;

  @override
  Widget build(BuildContext context) {
    return _CommandBox(
      child: DropdownButtonHideUnderline(
        child: DropdownButton<String>(
          value: state.firmId,
          dropdownColor: _kSurfaceCard,
          items: state.firms
              .map((f) => DropdownMenuItem(value: f.id, child: Text(f.name)))
              .toList(),
          onChanged: (value) {
            if (value != null) state.setFirm(value);
          },
        ),
      ),
    );
  }
}

class _WindowSelect extends StatelessWidget {
  const _WindowSelect({required this.state});
  final AppState state;

  @override
  Widget build(BuildContext context) {
    return _CommandBox(
      child: DropdownButtonHideUnderline(
        child: DropdownButton<int>(
          value: state.windowDays,
          dropdownColor: _kSurfaceCard,
          items: const [
            DropdownMenuItem(value: 7, child: Text('7D')),
            DropdownMenuItem(value: 30, child: Text('30D')),
            DropdownMenuItem(value: 90, child: Text('90D')),
            DropdownMenuItem(value: 180, child: Text('180D')),
          ],
          onChanged: (value) {
            if (value != null) state.setWindow(value);
          },
        ),
      ),
    );
  }
}

class _DemoSelect extends StatelessWidget {
  const _DemoSelect({required this.state});
  final AppState state;

  @override
  Widget build(BuildContext context) {
    Widget modeButton(String label, DemoMode mode) {
      final active = state.demoMode == mode;
      return InkWell(
        onTap: () => state.setMode(mode),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(8),
            color: active ? _kAccentBlue.withValues(alpha: 0.2) : _kSurfaceElevated,
            border: Border.all(
              color: active ? _kAccentBlue : _kBorder,
            ),
          ),
          child: Text(
            label,
            style: TextStyle(
              fontSize: 12,
              fontWeight: active ? FontWeight.w600 : FontWeight.w500,
              color: active ? _kAccentBlue : _kTextSecondary,
            ),
          ),
        ),
      );
    }

    return _CommandBox(
      child: Row(
        children: [
          const Text(
            'Scenario',
            style: TextStyle(color: _kTextSecondary, fontSize: 11, fontWeight: FontWeight.w600),
          ),
          const SizedBox(width: 8),
          modeButton('Normal', DemoMode.normalDay),
          const SizedBox(width: 6),
          modeButton('Spike', DemoMode.spikeDay),
          const SizedBox(width: 6),
          modeButton('Fraud', DemoMode.fraudEvent),
        ],
      ),
    );
  }
}

class _CommandBox extends StatelessWidget {
  const _CommandBox({required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(6),
        color: _kSurfaceCard,
        border: Border.all(color: _kBorder),
      ),
      child: child,
    );
  }
}

double _compositeScore(AppState state) {
  final a = state.filteredAlerts;
  if (a.isEmpty) return 0;
  return a.map((e) => e.score).reduce((x, y) => x + y) / a.length;
}

class _HeaderKpi extends StatelessWidget {
  const _HeaderKpi({
    required this.label,
    required this.value,
    required this.accent,
  });
  final String label;
  final String value;
  final Color accent;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: _kSurfaceCard,
        borderRadius: BorderRadius.circular(4),
        border: Border.all(color: _kBorder),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            label,
            style: const TextStyle(
              color: _kTextMuted,
              fontSize: 10,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(width: 6),
          Text(
            value,
            style: TextStyle(
              color: accent,
              fontSize: 12,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}

class SurfacePanel extends StatelessWidget {
  const SurfacePanel({
    super.key,
    required this.child,
    this.accent = _kAccentBlue,
    this.padding = const EdgeInsets.all(16),
  });

  final Widget child;
  final Color accent;
  final EdgeInsets padding;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: _kBorder),
        color: _kSurfaceCard,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.2),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(12),
        child: Stack(
          fit: StackFit.passthrough,
          children: [
            Positioned(
              left: 0,
              right: 0,
              top: 0,
              child: Container(
                height: 3,
                decoration: BoxDecoration(
                  color: accent,
                  boxShadow: [
                    BoxShadow(
                      color: accent.withValues(alpha: 0.4),
                      blurRadius: 6,
                    ),
                  ],
                ),
              ),
            ),
            Padding(padding: padding, child: child),
          ],
        ),
      ),
    );
  }
}

class StatCard extends StatefulWidget {
  const StatCard({
    super.key,
    required this.label,
    required this.value,
    this.subtitle,
    this.icon,
    this.accent = _kAccentBlue,
  });

  final String label;
  final String value;
  final String? subtitle;
  final IconData? icon;
  final Color accent;

  @override
  State<StatCard> createState() => _StatCardState();
}

class _StatCardState extends State<StatCard> with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _scale;
  late Animation<double> _opacity;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      duration: const Duration(milliseconds: 400),
      vsync: this,
    );
    _scale = Tween<double>(begin: 0.96, end: 1.0).animate(
      CurvedAnimation(parent: _controller, curve: Curves.easeOutCubic),
    );
    _opacity = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(parent: _controller, curve: Curves.easeOut),
    );
    _controller.forward();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return SurfacePanel(
      accent: widget.accent,
      padding: const EdgeInsets.all(16),
      child: AnimatedBuilder(
        animation: _controller,
        builder: (context, child) {
          return Opacity(
            opacity: _opacity.value,
            child: Transform.scale(
              scale: _scale.value,
              child: child,
            ),
          );
        },
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    widget.label.toUpperCase(),
                    style: const TextStyle(
                      color: _kTextSecondary,
                      fontSize: 10,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 1.2,
                    ),
                  ),
                  const SizedBox(height: 10),
                  Text(
                    widget.value,
                    style: const TextStyle(
                      fontSize: 28,
                      fontWeight: FontWeight.w700,
                      color: _kTextPrimary,
                      letterSpacing: -0.5,
                    ),
                  ),
                  if (widget.subtitle != null) ...[
                    const SizedBox(height: 6),
                    Text(
                      widget.subtitle!,
                      style: TextStyle(
                        color: widget.accent,
                        fontSize: 12,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ],
              ),
            ),
            if (widget.icon != null)
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: widget.accent.withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(widget.icon, color: widget.accent, size: 24),
              ),
          ],
        ),
      ),
    );
  }
}

Color severityColor(Severity severity) {
  return switch (severity) {
    Severity.low => _kAccentGreen,
    Severity.medium => _kAccentAmber,
    Severity.high => _kAccentRed,
    Severity.critical => _kAccentRose,
  };
}

// ─── MODULAR PAGE BUILDING BLOCKS (every page uses only these) ───

/// One standard section card: optional title bar + body. Same look on every page.
class Section extends StatelessWidget {
  const Section({
    super.key,
    this.title,
    required this.accent,
    required this.child,
    this.padding,
    this.scrollable = false,
  });
  final String? title;
  final Color accent;
  final Widget child;
  final EdgeInsets? padding;
  /// When true, body is wrapped in Expanded + SingleChildScrollView (for table/list in flex layout).
  final bool scrollable;

  @override
  Widget build(BuildContext context) {
    return SurfacePanel(
      accent: accent,
      padding: padding ?? const EdgeInsets.all(14),
      child: Column(
        mainAxisSize: scrollable ? MainAxisSize.max : MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (title != null && title!.isNotEmpty) ...[
            Text(title!, style: _sectionLabelStyle),
            const SizedBox(height: 10),
          ],
          if (scrollable) Expanded(child: SingleChildScrollView(child: child)) else child,
        ],
      ),
    );
  }
}

/// Horizontal strip of KPI tiles. Use for page-level metrics.
class KpiStrip extends StatelessWidget {
  const KpiStrip({super.key, required this.items});
  final List<({String label, String value, String? subtitle, IconData? icon, Color accent})> items;

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: 12,
      runSpacing: 12,
      children: items
          .map((e) => SizedBox(
                width: 200,
                child: StatCard(
                  label: e.label,
                  value: e.value,
                  subtitle: e.subtitle,
                  icon: e.icon,
                  accent: e.accent,
                ),
              ))
          .toList(),
    );
  }
}

/// Section with a chart. Fixed height so layout is predictable.
class ChartSection extends StatelessWidget {
  const ChartSection({
    super.key,
    required this.title,
    required this.accent,
    required this.child,
    this.height = 260,
  });
  final String title;
  final Color accent;
  final Widget child;
  final double height;

  @override
  Widget build(BuildContext context) {
    return Section(
      title: title,
      accent: accent,
      child: SizedBox(height: height, child: child),
    );
  }
}

/// Section with a data table. Scrollable body.
class TableSection extends StatelessWidget {
  const TableSection({
    super.key,
    required this.title,
    required this.accent,
    required this.child,
  });
  final String title;
  final Color accent;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Section(
      title: title,
      accent: accent,
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: child,
      ),
    );
  }
}

/// Section with generic content (list, text, etc.).
class ContentSection extends StatelessWidget {
  const ContentSection({
    super.key,
    this.title,
    required this.accent,
    required this.child,
  });
  final String? title;
  final Color accent;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Section(title: title, accent: accent, child: child);
  }
}

const TextStyle _sectionLabelStyle = TextStyle(
  color: _kTextSecondary,
  fontSize: 10,
  fontWeight: FontWeight.w700,
  letterSpacing: 0.8,
);

/// Line chart for risk/alert score trend (fl_chart).
class _RiskTrendChart extends StatelessWidget {
  const _RiskTrendChart({
    required this.values,
    required this.color,
    this.height = 240,
  });
  final List<double> values;
  final Color color;
  final double height;

  @override
  Widget build(BuildContext context) {
    final effectiveValues = values.length >= 2
        ? values
        : [50.0, 52.0, 48.0, 51.0, 49.0, 53.0]; // fallback so chart always renders
    final spots = <FlSpot>[];
    for (var i = 0; i < effectiveValues.length; i++) {
      spots.add(FlSpot(i.toDouble(), effectiveValues[i]));
    }
    final minY = effectiveValues.reduce(min);
    final maxY = effectiveValues.reduce(max);
    final padding = (maxY - minY) * 0.1 + 1;
    return SizedBox(
      height: height,
      child: LineChart(
        LineChartData(
          minX: 0,
          maxX: (effectiveValues.length - 1).toDouble(),
          minY: (minY - padding).clamp(0, 100),
          maxY: (maxY + padding).clamp(0, 100),
          gridData: FlGridData(
            show: true,
            drawVerticalLine: false,
            horizontalInterval: 25,
            getDrawingHorizontalLine: (value) => FlLine(
              color: _kBorder.withValues(alpha: 0.4),
              strokeWidth: 1,
            ),
          ),
          titlesData: FlTitlesData(
            leftTitles: AxisTitles(
              sideTitles: SideTitles(
                showTitles: true,
                reservedSize: 36,
                interval: 25,
                getTitlesWidget: (v, meta) => Text(
                  v.toInt().toString(),
                  style: const TextStyle(color: _kTextMuted, fontSize: 10),
                ),
              ),
            ),
            rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
            topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
            bottomTitles: AxisTitles(
              sideTitles: SideTitles(
                showTitles: true,
                reservedSize: 24,
                getTitlesWidget: (v, meta) => Text(
                  v.toInt() == 0 ? 'Older' : (v.toInt() == effectiveValues.length - 1 ? 'Now' : ''),
                  style: const TextStyle(color: _kTextMuted, fontSize: 10),
                ),
              ),
            ),
          ),
          borderData: FlBorderData(
            border: Border(
              left: BorderSide(color: _kBorder),
              bottom: BorderSide(color: _kBorder),
            ),
          ),
          lineTouchData: LineTouchData(
            enabled: true,
            touchTooltipData: LineTouchTooltipData(
              getTooltipColor: (_) => _kSurfaceCard,
              tooltipRoundedRadius: 6,
              tooltipPadding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
              getTooltipItems: (touchedSpots) => touchedSpots.map((s) => LineTooltipItem(
                s.y.toStringAsFixed(1),
                TextStyle(color: color, fontWeight: FontWeight.w700, fontSize: 12),
              )).toList(),
            ),
          ),
          lineBarsData: [
            LineChartBarData(
              spots: spots,
              isCurved: true,
              curveSmoothness: 0.25,
              color: color,
              barWidth: 2.5,
              isStrokeCapRound: true,
              dotData: const FlDotData(show: false),
              belowBarData: BarAreaData(
                show: true,
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    color.withValues(alpha: 0.25),
                    color.withValues(alpha: 0.02),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Bar chart for severity (or other counts) distribution.
class _SeverityBarChart extends StatelessWidget {
  const _SeverityBarChart({
    required this.labels,
    required this.counts,
    required this.colors,
    this.height = 200,
  });
  final List<String> labels;
  final List<int> counts;
  final List<Color> colors;
  final double height;

  @override
  Widget build(BuildContext context) {
    final effectiveCounts = counts.isEmpty ? List.filled(labels.length, 0) : counts;
    final maxCount = effectiveCounts.reduce(max).toDouble();
    final displayMax = maxCount > 0 ? maxCount * 1.15 + 1 : 1.0;
    final groups = <BarChartGroupData>[];
    for (var i = 0; i < effectiveCounts.length; i++) {
      groups.add(
        BarChartGroupData(
          x: i,
          barRods: [
            BarChartRodData(
              toY: effectiveCounts[i].toDouble(),
              width: 28,
              borderRadius: const BorderRadius.vertical(top: Radius.circular(6)),
              color: colors[i],
              backDrawRodData: BackgroundBarChartRodData(
                show: true,
                toY: displayMax,
                color: _kBorder.withValues(alpha: 0.15),
              ),
            ),
          ],
          showingTooltipIndicators: [],
        ),
      );
    }
    return SizedBox(
      height: height,
      child: BarChart(
        BarChartData(
          alignment: BarChartAlignment.spaceAround,
          maxY: displayMax,
          minY: 0,
          gridData: FlGridData(
            show: true,
            drawVerticalLine: false,
            getDrawingHorizontalLine: (v) => FlLine(
              color: _kBorder.withValues(alpha: 0.3),
              strokeWidth: 1,
            ),
          ),
          titlesData: FlTitlesData(
            leftTitles: AxisTitles(
              sideTitles: SideTitles(
                showTitles: true,
                reservedSize: 32,
                getTitlesWidget: (v, meta) => Text(
                  v.toInt().toString(),
                  style: const TextStyle(color: _kTextMuted, fontSize: 10),
                ),
              ),
            ),
            rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
            topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
            bottomTitles: AxisTitles(
              sideTitles: SideTitles(
                showTitles: true,
                reservedSize: 28,
                getTitlesWidget: (v, meta) {
                  final i = v.toInt();
                  if (i >= 0 && i < labels.length) {
                    return Padding(
                      padding: const EdgeInsets.only(top: 8),
                      child: Text(
                        labels[i],
                        style: const TextStyle(color: _kTextMuted, fontSize: 10),
                      ),
                    );
                  }
                  return const SizedBox();
                },
              ),
            ),
          ),
          borderData: FlBorderData(
            border: Border(
              left: BorderSide(color: _kBorder),
              bottom: BorderSide(color: _kBorder),
            ),
          ),
          barGroups: groups,
          barTouchData: BarTouchData(enabled: false),
        ),
      ),
    );
  }
}

/// Simple pie chart for asset class (or similar) distribution.
class _AssetPieChart extends StatelessWidget {
  const _AssetPieChart({
    required this.sections,
    this.radius = 80,
  });
  final List<({String label, int value, Color color})> sections;
  final double radius;

  @override
  Widget build(BuildContext context) {
    var total = sections.fold<int>(0, (s, e) => s + e.value);
    final effectiveSections = total == 0 && sections.isNotEmpty
        ? sections.map((s) => (label: s.label, value: 1, color: s.color)).toList()
        : sections;
    total = effectiveSections.fold<int>(0, (s, e) => s + e.value);
    if (total == 0) {
      return SizedBox(height: radius * 2 + 50, child: const SizedBox.shrink());
    }
    final pieSections = effectiveSections
        .map((s) => PieChartSectionData(
              value: s.value.toDouble(),
              color: s.color,
              title: '${(s.value / total * 100).toStringAsFixed(0)}%',
              titleStyle: const TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w600,
                color: Colors.white,
              ),
              radius: radius * 0.7,
            ))
        .toList();
    return SizedBox(
      height: radius * 2 + 50,
      width: double.infinity,
      child: Row(
        children: [
          Expanded(
            child: Center(
              child: PieChart(
                PieChartData(
                  sections: pieSections,
                  sectionsSpace: 2,
                  centerSpaceRadius: radius * 0.35,
                ),
              ),
            ),
          ),
          Column(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: effectiveSections
                .map((s) => Padding(
                      padding: const EdgeInsets.only(bottom: 6),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Container(
                            width: 12,
                            height: 12,
                            decoration: BoxDecoration(
                              color: s.color,
                              borderRadius: BorderRadius.circular(3),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Text(
                            s.label,
                            style: const TextStyle(
                              color: _kTextSecondary,
                              fontSize: 12,
                            ),
                          ),
                        ],
                      ),
                    ))
                .toList(),
          ),
        ],
      ),
    );
  }
}

class DashboardPage extends StatefulWidget {
  const DashboardPage({super.key});

  @override
  State<DashboardPage> createState() => _DashboardPageState();
}

class _DashboardPageState extends State<DashboardPage> {
  int? _top5SortColumnIndex = 1; // default sort by score desc
  bool _top5SortAscending = false;

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    final alerts = state.filteredAlerts;
    final trades = state.filteredTrades;
    final avg = alerts.isEmpty
        ? 0.0
        : alerts.map((a) => a.score).reduce((x, y) => x + y) / alerts.length;
    final high = alerts
        .where((a) => a.severity.index >= Severity.high.index)
        .length;
    final byAsset = <AssetClass, int>{};
    for (final t in trades) {
      byAsset.update(t.assetClass, (v) => v + 1, ifAbsent: () => 1);
    }

    List<AlertRow> sortedTop5 = List.from(alerts);
    if (sortedTop5.isNotEmpty && _top5SortColumnIndex != null) {
      sortedTop5.sort((a, b) {
        final cmp = switch (_top5SortColumnIndex!) {
          0 => a.accountId.compareTo(b.accountId),
          1 => a.score.compareTo(b.score),
          2 => (a.reasons.isNotEmpty ? a.reasons.first : '').compareTo(b.reasons.isNotEmpty ? b.reasons.first : ''),
          _ => 0,
        };
        return _top5SortAscending ? cmp : -cmp;
      });
    }
    final top5 = sortedTop5.take(5).toList();
    final severityCounts = Severity.values.map((s) => alerts.where((a) => a.severity == s).length).toList();
    final assetSections = AssetClass.values.map((a) {
      final total = byAsset[a] ?? 0;
      final color = switch (a) {
        AssetClass.equities => _kAccentBlue,
        AssetClass.sukuk => _kAccentGreen,
        AssetClass.fx => _kAccentAmber,
      };
      return (label: a.name.toUpperCase(), value: total, color: color);
    }).toList();

    return Shell(
      route: '/dashboard',
      title: 'Executive Dashboard',
      child: LayoutBuilder(
        builder: (context, constraints) {
          final compact = constraints.maxWidth < 1100;
          return ListView(
            padding: const EdgeInsets.only(bottom: 24),
            children: [
              ContentSection(
                accent: _kAccentBlue,
                child: Row(
                  children: [
                    const Icon(Icons.info_outline_rounded, color: _kAccentCyan, size: 20),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        'Institutional Risk Posture — Surveillance powered by behavior baselining, explainability, and governance.',
                        style: TextStyle(color: _kTextSecondary, fontSize: 12),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 14),
              KpiStrip(
                items: [
                  (label: 'Composite score', value: avg.toStringAsFixed(1), subtitle: avg >= 70 ? 'elevated' : 'within band', icon: Icons.radar, accent: avg >= 70 ? _kAccentRed : _kAccentBlue),
                  (label: 'Flagged trades', value: '${alerts.length}', subtitle: 'active queue', icon: Icons.warning_amber_rounded, accent: _kAccentAmber),
                  (label: 'High / Critical', value: '$high', subtitle: 'needs review', icon: Icons.priority_high_rounded, accent: _kAccentRed),
                  (label: 'Firm profile', value: state.selectedFirm.profile, subtitle: state.selectedFirm.name, icon: Icons.account_balance_rounded, accent: _kAccentCyan),
                ],
              ),
              const SizedBox(height: 14),
              if (compact) ...[
                ChartSection(title: '30-DAY RISK TREND', accent: _kAccentBlue, height: 260, child: _RiskTrendChart(values: alerts.take(50).map((a) => a.score).toList(), color: _kAccentBlue, height: 260)),
                const SizedBox(height: 14),
                ChartSection(title: 'ALERT SEVERITY DISTRIBUTION', accent: _kAccentAmber, height: 220, child: _SeverityBarChart(labels: Severity.values.map((s) => s.name.toUpperCase()).toList(), counts: severityCounts, colors: Severity.values.map(severityColor).toList(), height: 220)),
                const SizedBox(height: 14),
                ChartSection(title: 'ASSET CLASS EXPOSURE', accent: _kAccentBlue, height: 220, child: _AssetPieChart(sections: assetSections, radius: 72)),
                const SizedBox(height: 14),
                TableSection(
                  title: 'TOP 5 HIGH-RISK ACCOUNTS',
                  accent: _kAccentAmber,
                  child: DataTable(
                    sortColumnIndex: _top5SortColumnIndex,
                    sortAscending: _top5SortAscending,
                    columns: [
                      DataColumn(label: const Text('Account'), onSort: (_, asc) => setState(() { _top5SortColumnIndex = 0; _top5SortAscending = asc; })),
                      DataColumn(label: const Text('Score'), numeric: true, onSort: (_, asc) => setState(() { _top5SortColumnIndex = 1; _top5SortAscending = asc; })),
                      DataColumn(label: const Text('Reason'), onSort: (_, asc) => setState(() { _top5SortColumnIndex = 2; _top5SortAscending = asc; })),
                      const DataColumn(label: Text('Action')),
                    ],
                    rows: alerts.isEmpty
                        ? [DataRow(cells: [DataCell(Text('No high-risk accounts in selected window', style: TextStyle(color: _kTextMuted, fontSize: 11))), const DataCell(Text('—')), const DataCell(Text('—')), const DataCell(SizedBox.shrink())])]
                        : top5.map((a) => DataRow(
                              cells: [
                                DataCell(Text(a.accountId)),
                                DataCell(Text(a.score.toStringAsFixed(1), style: TextStyle(fontWeight: a.severity.index >= Severity.high.index ? FontWeight.w700 : FontWeight.normal, color: a.severity.index >= Severity.high.index ? severityColor(a.severity) : null))),
                                DataCell(Text(a.reasons.first)),
                                DataCell(TextButton(onPressed: () => Navigator.of(context).pushNamed('/alerts/${a.id}'), child: const Text('Open')))],
                            )).toList(),
                  ),
                ),
              ] else ...[
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(child: ChartSection(title: '30-DAY RISK TREND', accent: _kAccentBlue, height: 260, child: _RiskTrendChart(values: alerts.take(50).map((a) => a.score).toList(), color: _kAccentBlue, height: 260))),
                    const SizedBox(width: 14),
                    Expanded(child: ChartSection(title: 'ALERT SEVERITY DISTRIBUTION', accent: _kAccentAmber, height: 260, child: _SeverityBarChart(labels: Severity.values.map((s) => s.name.toUpperCase()).toList(), counts: severityCounts, colors: Severity.values.map(severityColor).toList(), height: 240))),
                  ],
                ),
                const SizedBox(height: 14),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(child: ChartSection(title: 'ASSET CLASS EXPOSURE', accent: _kAccentBlue, height: 220, child: _AssetPieChart(sections: assetSections, radius: 72))),
                    const SizedBox(width: 14),
                    Expanded(
                      child: TableSection(
                        title: 'TOP 5 HIGH-RISK ACCOUNTS',
                        accent: _kAccentAmber,
                        child: DataTable(
                          sortColumnIndex: _top5SortColumnIndex,
                          sortAscending: _top5SortAscending,
                          columns: [
                            DataColumn(label: const Text('Account'), onSort: (_, asc) => setState(() { _top5SortColumnIndex = 0; _top5SortAscending = asc; })),
                            DataColumn(label: const Text('Score'), numeric: true, onSort: (_, asc) => setState(() { _top5SortColumnIndex = 1; _top5SortAscending = asc; })),
                            DataColumn(label: const Text('Reason'), onSort: (_, asc) => setState(() { _top5SortColumnIndex = 2; _top5SortAscending = asc; })),
                            const DataColumn(label: Text('Action')),
                          ],
                          rows: alerts.isEmpty
                              ? [DataRow(cells: [DataCell(Text('No high-risk accounts in selected window', style: TextStyle(color: _kTextMuted, fontSize: 11))), const DataCell(Text('—')), const DataCell(Text('—')), const DataCell(SizedBox.shrink())])]
                              : top5.map((a) => DataRow(
                                    cells: [
                                      DataCell(Text(a.accountId)),
                                      DataCell(Text(a.score.toStringAsFixed(1), style: TextStyle(fontWeight: a.severity.index >= Severity.high.index ? FontWeight.w700 : FontWeight.normal, color: a.severity.index >= Severity.high.index ? severityColor(a.severity) : null))),
                                      DataCell(Text(a.reasons.first)),
                                      DataCell(TextButton(onPressed: () => Navigator.of(context).pushNamed('/alerts/${a.id}'), child: const Text('Open')))],
                                )).toList(),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ],
          );
        },
      ),
    );
  }
}

class MonitorPage extends StatelessWidget {
  const MonitorPage({super.key});

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    final trades = state.filteredTrades.take(220).toList();
    final alerts = state.filteredAlerts;
    final alertsByTrade = {for (final a in alerts) a.tradeId: a};

    final tableSection = Section(
      title: 'ACTIVE FEED · LIVE',
      accent: _kAccentBlue,
      scrollable: true,
      child: DataTable(
        columns: const [
          DataColumn(label: Text('Trade')),
          DataColumn(label: Text('Timestamp')),
          DataColumn(label: Text('Asset')),
          DataColumn(label: Text('Account')),
          DataColumn(label: Text('Value')),
          DataColumn(label: Text('Risk')),
        ],
        rows: trades.map((t) {
          final a = alertsByTrade[t.id];
          final bg = switch (a?.severity) {
            Severity.low => _kAccentGreen.withValues(alpha: 0.12),
            Severity.medium => _kAccentAmber.withValues(alpha: 0.12),
            Severity.high => _kAccentRed.withValues(alpha: 0.12),
            Severity.critical => _kAccentRose.withValues(alpha: 0.15),
            null => Colors.transparent,
          };
          return DataRow(
            color: WidgetStatePropertyAll(bg),
            cells: [
              DataCell(Text(t.id)),
              DataCell(Text(t.timestamp.toIso8601String().substring(0, 19))),
              DataCell(Text(t.assetClass.name.toUpperCase())),
              DataCell(Text(t.accountId)),
              DataCell(Text(t.value.toStringAsFixed(0))),
              DataCell(
                Text(
                  a == null ? '-' : a.score.toStringAsFixed(1),
                  style: TextStyle(
                    color: a == null ? _kTextMuted : severityColor(a.severity),
                    fontWeight: a == null ? FontWeight.normal : (a.severity.index >= Severity.high.index ? FontWeight.w800 : FontWeight.w600),
                  ),
                ),
              ),
            ],
          );
        }).toList(),
      ),
    );

    final sideRail = [
      KpiStrip(
        items: [
          (label: 'Critical', value: '${alerts.where((a) => a.severity == Severity.critical).length}', subtitle: null, icon: null, accent: _kAccentRose),
          (label: 'Warning', value: '${alerts.where((a) => a.severity == Severity.medium || a.severity == Severity.high).length}', subtitle: null, icon: null, accent: _kAccentAmber),
        ],
      ),
      const SizedBox(height: 12),
      ContentSection(
        accent: _kAccentCyan,
        title: 'QUICK FILTERS',
        child: const Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Text('Asset Class: All / Equities / Sukuk / FX', style: TextStyle(fontSize: 11)),
            SizedBox(height: 4),
            Text('Risk Range: 0 — 100', style: TextStyle(fontSize: 11)),
            Text('Client Type: Institutional + Retail', style: TextStyle(fontSize: 11)),
          ],
        ),
      ),
      const SizedBox(height: 12),
      ContentSection(
        title: 'RECENT ACTIVITY',
        accent: _kAccentAmber,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: alerts.take(6).map((a) => Padding(
            padding: const EdgeInsets.only(bottom: 6),
            child: Text('${a.accountId} · ${a.reasons.first}', style: TextStyle(color: severityColor(a.severity), fontSize: 11)),
          )).toList(),
        ),
      ),
    ];

    return Shell(
      route: '/monitor',
      title: 'Live Surveillance Monitor',
      child: LayoutBuilder(
        builder: (context, c) {
          final compact = c.maxWidth < 1220;
          if (compact) {
            return Column(
              children: [
                Expanded(child: tableSection),
                const SizedBox(height: 12),
                Expanded(child: SingleChildScrollView(child: Column(children: sideRail))),
              ],
            );
          }
          return Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(child: tableSection),
              const SizedBox(width: 14),
              SizedBox(
                width: 300,
                child: SingleChildScrollView(child: Column(children: sideRail)),
              ),
            ],
          );
        },
      ),
    );
  }
}

class RiskPage extends StatelessWidget {
  const RiskPage({super.key});

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    final alerts = state.filteredAlerts;
    final avg = alerts.isEmpty ? 0.0 : alerts.map((e) => e.score).reduce((a, b) => a + b) / alerts.length;
    final highRisk = alerts.where((a) => a.score >= 70).length;

    return Shell(
      route: '/risk',
      title: 'Risk Scoring View',
      child: LayoutBuilder(
        builder: (context, c) {
          final compact = c.maxWidth < 1100;
          return ListView(
            padding: const EdgeInsets.only(bottom: 24),
            children: [
              KpiStrip(
                items: [
                  (label: 'Composite', value: avg.toStringAsFixed(1), subtitle: 'institutional score', icon: null, accent: _kAccentBlue),
                  (label: 'High-risk entities', value: '$highRisk', subtitle: 'score >= 70', icon: null, accent: _kAccentRed),
                  (label: 'Confidence', value: '${(100 - alerts.length / 80).clamp(65, 98).toStringAsFixed(0)}%', subtitle: 'model confidence', icon: null, accent: _kAccentGreen),
                ],
              ),
              const SizedBox(height: 14),
              ContentSection(
                accent: _kAccentBlue,
                child: const Text(
                  'Composite Risk = 0.30*Volume + 0.25*Concentration + 0.20*Velocity + 0.15*Correlation + 0.10*BreachHistory',
                  style: TextStyle(fontSize: 11),
                ),
              ),
              const SizedBox(height: 14),
              if (compact) ...[
                ChartSection(title: 'SCORE TREND', accent: _kAccentBlue, height: 300, child: _RiskTrendChart(values: alerts.take(60).map((a) => a.score).toList(), color: _kAccentBlue, height: 300)),
                const SizedBox(height: 14),
                ContentSection(
                  title: 'EXPLAINABILITY TRACE',
                  accent: _kAccentRed,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: alerts.take(8).map((a) => Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: Container(
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(8),
                          color: severityColor(a.severity).withValues(alpha: 0.12),
                          border: Border.all(color: severityColor(a.severity).withValues(alpha: 0.42)),
                        ),
                        child: Text('${a.accountId}: ${a.reasons.join(", ")}', style: TextStyle(color: severityColor(a.severity), fontSize: 11)),
                      ),
                    )).toList(),
                  ),
                ),
              ] else
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: ChartSection(
                        title: 'SCORE TREND',
                        accent: _kAccentBlue,
                        height: 300,
                        child: _RiskTrendChart(values: alerts.take(60).map((a) => a.score).toList(), color: _kAccentBlue, height: 300),
                      ),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: ContentSection(
                        title: 'EXPLAINABILITY TRACE',
                        accent: _kAccentRed,
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: alerts.take(8).map((a) => Padding(
                            padding: const EdgeInsets.only(bottom: 8),
                            child: Container(
                              padding: const EdgeInsets.all(8),
                              decoration: BoxDecoration(
                                borderRadius: BorderRadius.circular(8),
                                color: severityColor(a.severity).withValues(alpha: 0.12),
                                border: Border.all(color: severityColor(a.severity).withValues(alpha: 0.42)),
                              ),
                              child: Text('${a.accountId}: ${a.reasons.join(", ")}', style: TextStyle(color: severityColor(a.severity), fontSize: 11)),
                            ),
                          )).toList(),
                        ),
                      ),
                    ),
                  ],
                ),
            ],
          );
        },
      ),
    );
  }
}

class AlertPage extends StatelessWidget {
  const AlertPage({super.key, required this.alertId});
  final String alertId;

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    final alert = state.alerts.where((a) => a.id == alertId).firstOrNull;
    if (alert == null) {
      return const Scaffold(body: Center(child: Text('Alert not found')));
    }
    final trade = state.trades.firstWhere((t) => t.id == alert.tradeId);
    return Shell(
      route: '/monitor',
      title: 'Alert ${alert.id}',
      child: ListView(
        padding: const EdgeInsets.only(bottom: 24),
        children: [
          KpiStrip(
            items: [
              (label: 'Risk score', value: alert.score.toStringAsFixed(1), subtitle: alert.severity.name.toUpperCase(), icon: Icons.warning_amber_rounded, accent: severityColor(alert.severity)),
              (label: 'Account', value: alert.accountId, subtitle: 'entity under review', icon: Icons.person_rounded, accent: _kAccentCyan),
            ],
          ),
          const SizedBox(height: 14),
          ContentSection(
            title: 'TRADE DETAIL',
            accent: severityColor(alert.severity),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Trade: ${trade.id}', style: const TextStyle(fontSize: 11)),
                Text('Asset: ${trade.assetClass.name.toUpperCase()}', style: const TextStyle(fontSize: 11)),
                Text('Value: ${trade.value.toStringAsFixed(0)}', style: const TextStyle(fontSize: 11)),
                Text('Timestamp: ${trade.timestamp.toIso8601String()}', style: const TextStyle(fontSize: 11)),
              ],
            ),
          ),
          const SizedBox(height: 14),
          ContentSection(
            title: 'WHY FLAGGED',
            accent: _kAccentAmber,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                ...alert.reasons.map((r) => Padding(padding: const EdgeInsets.only(bottom: 6), child: Text('- $r', style: const TextStyle(fontSize: 11)))),
                const SizedBox(height: 10),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    OutlinedButton(onPressed: () {}, child: const Text('Review')),
                    OutlinedButton(onPressed: () {}, child: const Text('Escalate')),
                    FilledButton(onPressed: () {}, child: const Text('Approve')),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class RegulatoryPage extends StatelessWidget {
  const RegulatoryPage({super.key});

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    final audits = state.filteredAlerts.take(18).toList();
    return Shell(
      route: '/regulatory',
      title: 'Regulatory Intelligence',
      child: LayoutBuilder(
        builder: (context, c) {
          final compact = c.maxWidth < 1120;
          return ListView(
            padding: const EdgeInsets.only(bottom: 24),
            children: [
              KpiStrip(
                items: [
                  (label: 'Active breaches', value: '${state.filteredAlerts.length}', subtitle: 'open breach inventory', icon: null, accent: _kAccentRed),
                  (label: 'Compliance health', value: (100 - state.filteredAlerts.length / 50).clamp(0, 100).toStringAsFixed(1), subtitle: 'governance score', icon: null, accent: _kAccentGreen),
                ],
              ),
              const SizedBox(height: 14),
              if (compact) ...[
                TableSection(
                  title: 'RECENT MODEL AUDIT LOGS',
                  accent: _kAccentBlue,
                  child: DataTable(
                    columns: const [DataColumn(label: Text('Alert')), DataColumn(label: Text('Account')), DataColumn(label: Text('Severity')), DataColumn(label: Text('Score'))],
                    rows: audits.map((a) => DataRow(cells: [
                      DataCell(Text(a.id)),
                      DataCell(Text(a.accountId)),
                      DataCell(Text(a.severity.name.toUpperCase(), style: TextStyle(color: severityColor(a.severity)))),
                      DataCell(Text(a.score.toStringAsFixed(1))),
                    ])).toList(),
                  ),
                ),
                const SizedBox(height: 14),
                ContentSection(
                  title: 'REGULATORY CLAUSE MAPPING',
                  accent: _kAccentCyan,
                  child: const Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _RuleTile(code: 'DFSA MAR 5.2', desc: 'Volume deviation surveillance'),
                      _RuleTile(code: 'FCA SYSC 6.1', desc: 'Concentration risk oversight'),
                      _RuleTile(code: 'SEC 15c3-5', desc: 'Coordinated activity controls'),
                      _RuleTile(code: 'MAS SFA04-N13', desc: 'Repeat breach governance'),
                    ],
                  ),
                ),
              ] else
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: TableSection(
                        title: 'RECENT MODEL AUDIT LOGS',
                        accent: _kAccentBlue,
                        child: DataTable(
                          columns: const [DataColumn(label: Text('Alert')), DataColumn(label: Text('Account')), DataColumn(label: Text('Severity')), DataColumn(label: Text('Score'))],
                          rows: audits.map((a) => DataRow(cells: [
                            DataCell(Text(a.id)),
                            DataCell(Text(a.accountId)),
                            DataCell(Text(a.severity.name.toUpperCase(), style: TextStyle(color: severityColor(a.severity)))),
                            DataCell(Text(a.score.toStringAsFixed(1))),
                          ])).toList(),
                        ),
                      ),
                    ),
                    const SizedBox(width: 14),
                    SizedBox(
                      width: 320,
                      child: ContentSection(
                        title: 'REGULATORY CLAUSE MAPPING',
                        accent: _kAccentCyan,
                        child: const Column(
                          mainAxisSize: MainAxisSize.min,
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            _RuleTile(code: 'DFSA MAR 5.2', desc: 'Volume deviation surveillance'),
                            _RuleTile(code: 'FCA SYSC 6.1', desc: 'Concentration risk oversight'),
                            _RuleTile(code: 'SEC 15c3-5', desc: 'Coordinated activity controls'),
                            _RuleTile(code: 'MAS SFA04-N13', desc: 'Repeat breach governance'),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
            ],
          );
        },
      ),
    );
  }
}

class _RuleTile extends StatelessWidget {
  const _RuleTile({required this.code, required this.desc});
  final String code;
  final String desc;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            code,
            style: const TextStyle(
              color: _kAccentBlue,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 2),
          Text(desc),
        ],
      ),
    );
  }
}

class ReportsPage extends StatelessWidget {
  const ReportsPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Shell(
      route: '/reports',
      title: 'Report Generator',
      child: LayoutBuilder(
        builder: (context, c) {
          final compact = c.maxWidth < 1000;
          return ListView(
            padding: const EdgeInsets.only(bottom: 24),
            children: [
              Row(
                children: [
                  KpiStrip(
                    items: [
                      (label: 'Compliance health', value: '98/100', subtitle: 'daily security integrity', icon: Icons.verified, accent: _kAccentGreen),
                    ],
                  ),
                  const SizedBox(width: 16),
                  FilledButton(onPressed: () {}, child: const Text('Export CSV')),
                  const SizedBox(width: 8),
                  FilledButton(onPressed: () {}, child: const Text('Generate PDF')),
                  const SizedBox(width: 8),
                  OutlinedButton(onPressed: () {}, child: const Text('Escalate')),
                ],
              ),
              const SizedBox(height: 14),
              if (compact) ...[
                ContentSection(
                  title: 'SELECT REPORT TYPE',
                  accent: _kAccentBlue,
                  child: const Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      _ReportTypeCard(title: 'Suspicious Activity Report (SAR)', subtitle: 'Case-level suspicious activity filing'),
                      _ReportTypeCard(title: 'Weekly Surveillance Summary', subtitle: 'Weekly monitoring and trend report'),
                      _ReportTypeCard(title: 'Regulatory Breach Report', subtitle: 'Formal breach notification package'),
                      _ReportTypeCard(title: 'Executive Risk Overview', subtitle: 'Board-level institutional risk posture'),
                    ],
                  ),
                ),
                const SizedBox(height: 14),
                ContentSection(
                  title: 'LIVE REPORT PREVIEW',
                  accent: _kAccentCyan,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text('SUSPICIOUS ACTIVITY REPORT (SAR)', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
                      const SizedBox(height: 8),
                      const Text('Automated analysis flags coordinated high-velocity transactions with elevated concentration and linked account clusters.', style: TextStyle(fontSize: 11)),
                      const SizedBox(height: 12),
                      SingleChildScrollView(
                        scrollDirection: Axis.horizontal,
                        child: DataTable(
                          columns: const [DataColumn(label: Text('Timestamp')), DataColumn(label: Text('Entity')), DataColumn(label: Text('Risk')), DataColumn(label: Text('Value'))],
                          rows: [
                            DataRow(cells: [DataCell(Text('11:22')), DataCell(Text('ACC-9921')), DataCell(Text('92')), DataCell(Text('\$820,000'))]),
                            DataRow(cells: [DataCell(Text('11:45')), DataCell(Text('ACC-9921')), DataCell(Text('88')), DataCell(Text('\$450,000'))]),
                            DataRow(cells: [DataCell(Text('09:01')), DataCell(Text('ACC-1044')), DataCell(Text('76')), DataCell(Text('\$1,130,000'))]),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ] else
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: ContentSection(
                        title: 'SELECT REPORT TYPE',
                        accent: _kAccentBlue,
                        child: const Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            _ReportTypeCard(title: 'Suspicious Activity Report (SAR)', subtitle: 'Case-level suspicious activity filing'),
                            _ReportTypeCard(title: 'Weekly Surveillance Summary', subtitle: 'Weekly monitoring and trend report'),
                            _ReportTypeCard(title: 'Regulatory Breach Report', subtitle: 'Formal breach notification package'),
                            _ReportTypeCard(title: 'Executive Risk Overview', subtitle: 'Board-level institutional risk posture'),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: ContentSection(
                        title: 'LIVE REPORT PREVIEW',
                        accent: _kAccentCyan,
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text('SUSPICIOUS ACTIVITY REPORT (SAR)', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
                            const SizedBox(height: 8),
                            const Text('Automated analysis flags coordinated high-velocity transactions with elevated concentration and linked account clusters.', style: TextStyle(fontSize: 11)),
                            const SizedBox(height: 12),
                            SingleChildScrollView(
                              scrollDirection: Axis.horizontal,
                              child: DataTable(
                                columns: const [DataColumn(label: Text('Timestamp')), DataColumn(label: Text('Entity')), DataColumn(label: Text('Risk')), DataColumn(label: Text('Value'))],
                                rows: [
                                  DataRow(cells: [DataCell(Text('11:22')), DataCell(Text('ACC-9921')), DataCell(Text('92')), DataCell(Text('\$820,000'))]),
                                  DataRow(cells: [DataCell(Text('11:45')), DataCell(Text('ACC-9921')), DataCell(Text('88')), DataCell(Text('\$450,000'))]),
                                  DataRow(cells: [DataCell(Text('09:01')), DataCell(Text('ACC-1044')), DataCell(Text('76')), DataCell(Text('\$1,130,000'))]),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
            ],
          );
        },
      ),
    );
  }
}

class _ReportTypeCard extends StatelessWidget {
  const _ReportTypeCard({required this.title, required this.subtitle});
  final String title;
  final String subtitle;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Container(
        decoration: BoxDecoration(
          color: _kSurfaceCard,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: _kBorder),
        ),
        padding: const EdgeInsets.all(10),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(title, style: const TextStyle(fontWeight: FontWeight.w600)),
            const SizedBox(height: 2),
            Text(
              subtitle,
              style: const TextStyle(color: _kTextSecondary, fontSize: 12),
            ),
          ],
        ),
      ),
    );
  }
}

class ArchitecturePage extends StatelessWidget {
  const ArchitecturePage({super.key});

  static Widget _layer(String title, List<String> items) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: ContentSection(
        title: title,
        accent: _kAccentBlue,
        child: Wrap(
          spacing: 8,
          runSpacing: 8,
          children: items.map((x) => Chip(label: Text(x), backgroundColor: _kSurfaceElevated)).toList(),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Shell(
      route: '/architecture',
      title: 'Institutional Intelligence Architecture',
      child: LayoutBuilder(
        builder: (context, c) {
          final compact = c.maxWidth < 1120;
          final main = Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              _layer('Layer 1 — Data Ingestion', const ['Trade Logs', 'Order Book', 'Client Profiles', 'Rules', 'Benchmarks']),
              _layer('Layer 2 — Feature Engineering', const ['Rolling Baselines', 'Velocity', 'Concentration', 'Correlation', 'Deviation', 'Clustering']),
              _layer('Layer 3 — Reasoning Core', const ['Rule Engine', 'Anomaly Engine', 'Scoring Engine', 'Institutional Risk Signal']),
              _layer('Layer 4 — Governance', const ['Rule Mapping', 'Comparison Charts', 'Audit Trail', 'Precision/Recall', 'Drift Monitoring']),
              _layer('Layer 5 — Output', const ['Live Alerts', 'SAR Generator', 'Compliance Export', 'Executive Overview']),
              ContentSection(
                accent: _kAccentCyan,
                child: const Text(
                  'Data Flywheel: More Trades → Better Baselines → Improved Detection → Reduced False Positives → Increased Trust → More Data',
                  style: TextStyle(fontSize: 11),
                ),
              ),
            ],
          );
          final side = ContentSection(
            title: 'HUMAN OVERSIGHT STRIP',
            accent: _kAccentAmber,
            child: const Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('1. Analyst Review', style: TextStyle(fontSize: 11)),
                SizedBox(height: 6),
                Text('2. Escalation Workflow', style: TextStyle(fontSize: 11)),
                SizedBox(height: 6),
                Text('3. Compliance Approval', style: TextStyle(fontSize: 11)),
                SizedBox(height: 6),
                Text('4. Audit Logging', style: TextStyle(fontSize: 11)),
                SizedBox(height: 10),
                Text('All alerts pass through this strip before final report generation.', style: TextStyle(color: _kAccentAmber, fontSize: 11)),
              ],
            ),
          );
          if (compact) {
            return SingleChildScrollView(
              padding: const EdgeInsets.only(bottom: 24),
              child: Column(children: [main, const SizedBox(height: 14), side]),
            );
          }
          return Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(child: SingleChildScrollView(child: main)),
              const SizedBox(width: 14),
              SizedBox(width: 300, child: side),
            ],
          );
        },
      ),
    );
  }
}

extension _FirstOrNull<T> on Iterable<T> {
  T? get firstOrNull => isEmpty ? null : first;
}
