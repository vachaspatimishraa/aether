import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../theme/luxury_theme.dart';
import '../widgets/glowing_badge.dart';

class FinancialScreen extends StatefulWidget {
  const FinancialScreen({super.key});

  @override
  State<FinancialScreen> createState() => _FinancialScreenState();
}

class _FinancialScreenState extends State<FinancialScreen> {
  int _activeTab = 0; // 0 = Compound Interest, 1 = Loan/Mortgage EMI

  // Compound Interest parameters
  double _principal = 10000.0;
  double _annualRate = 7.5;
  double _years = 10.0;
  double _monthlyDeposit = 200.0;
  // Loan EMI parameters
  double _loanAmount = 250000.0;
  double _loanRate = 6.5;
  double _loanYears = 25.0;

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Tabs
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                GlowingBadge(
                  text: 'COMPOUND INTEREST',
                  isActive: _activeTab == 0,
                  activeColor: LuxuryTheme.emeraldPrimary,
                  onTap: () => setState(() => _activeTab = 0),
                ),
                const SizedBox(width: 8),
                GlowingBadge(
                  text: 'LOAN / MORTGAGE EMI',
                  isActive: _activeTab == 1,
                  activeColor: LuxuryTheme.goldPrimary,
                  onTap: () => setState(() => _activeTab = 1),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),

          if (_activeTab == 0) _buildCompoundInterestSection() else _buildLoanSection(),
        ],
      ),
    );
  }

  Widget _buildCompoundInterestSection() {
    // Formula: FV = P*(1 + r/n)^(nt) + PMT * [((1 + r/n)^(nt) - 1) / (r/n)]
    final r = _annualRate / 100.0;
    final yearsInt = _years.round();
    final totalMonths = yearsInt * 12;
    final principalVal = _principal.roundToDouble();
    final monthlyVal = _monthlyDeposit.roundToDouble();

    // Direct monthly simulation for precise recurring deposits
    double balance = principalVal;
    double totalDeposited = principalVal;
    for (int m = 1; m <= totalMonths; m++) {
      balance += monthlyVal;
      totalDeposited += monthlyVal;
      balance += balance * (r / 12.0);
    }
    final totalInterest = balance - totalDeposited;

    return Column(
      children: [
        // Inputs card
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: LuxuryTheme.surfaceCard,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: LuxuryTheme.borderGlowing),
          ),
          child: Column(
            children: [
              _buildSliderInput(
                title: 'Initial Principal',
                valueStr: '\$${principalVal.toInt()}',
                value: _principal,
                min: 0,
                max: 100000,
                accent: LuxuryTheme.emeraldPrimary,
                onChanged: (v) => setState(() => _principal = v.roundToDouble()),
              ),
              _buildSliderInput(
                title: 'Monthly Contribution',
                valueStr: '\$${monthlyVal.toInt()}/mo',
                value: _monthlyDeposit,
                min: 0,
                max: 2000,
                accent: LuxuryTheme.goldPrimary,
                onChanged: (v) => setState(() => _monthlyDeposit = v.roundToDouble()),
              ),
              _buildSliderInput(
                title: 'Annual Interest Rate',
                valueStr: '${_annualRate.toStringAsFixed(1)}%',
                value: _annualRate,
                min: 0.5,
                max: 25.0,
                accent: LuxuryTheme.emeraldPrimary,
                onChanged: (v) => setState(() => _annualRate = (v * 10).roundToDouble() / 10),
              ),
              _buildSliderInput(
                title: 'Investment Horizon',
                valueStr: '$yearsInt Years',
                value: _years,
                min: 1,
                max: 40,
                accent: LuxuryTheme.goldPrimary,
                onChanged: (v) => setState(() => _years = v.roundToDouble()),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),

        // Financial Growth Output Card
        Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: LuxuryTheme.surfaceDark,
            borderRadius: BorderRadius.circular(22),
            border: Border.all(color: LuxuryTheme.emeraldPrimary, width: 1.5),
            boxShadow: [
              BoxShadow(color: LuxuryTheme.emeraldSubtle, blurRadius: 18),
            ],
          ),
          child: Column(
            children: [
              Text(
                'PROJECTED FUTURE WEALTH',
                style: TextStyle(
                  color: LuxuryTheme.textMuted,
                  fontSize: 12,
                  fontWeight: FontWeight.bold,
                  letterSpacing: 1.2,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                '\$${balance.toStringAsFixed(2).replaceAllMapped(RegExp(r'(\d{1,3})(?=(\d{3})+(?!\d))'), (m) => '${m[1]},')}',
                style: TextStyle(
                  fontSize: 32,
                  fontWeight: FontWeight.w800,
                  color: LuxuryTheme.emeraldBright,
                  letterSpacing: 0.5,
                ),
              ),
              Divider(color: LuxuryTheme.borderMuted, height: 26),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceAround,
                children: [
                  _buildStatColumn(
                    'Total Invested',
                    '\$${totalDeposited.toStringAsFixed(0)}',
                    LuxuryTheme.goldWarm,
                  ),
                  _buildStatColumn(
                    'Total Compound Interest',
                    '\$${totalInterest.toStringAsFixed(0)}',
                    LuxuryTheme.emeraldPrimary,
                  ),
                ],
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildLoanSection() {
    // EMI = P * r * (1 + r)^n / ((1 + r)^n - 1)
    final p = _loanAmount.roundToDouble();
    final r = (_loanRate / 100.0) / 12.0;
    final loanYearsInt = _loanYears.round();
    final n = loanYearsInt * 12.0;

    double monthlyEMI = 0.0;
    if (r > 0) {
      final powRN = math.pow(1 + r, n);
      monthlyEMI = (p * r * powRN) / (powRN - 1);
    } else {
      monthlyEMI = p / n;
    }

    final totalPayment = monthlyEMI * n;
    final totalInterest = totalPayment - p;

    return Column(
      children: [
        // Loan Inputs Card
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: LuxuryTheme.surfaceCard,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: LuxuryTheme.borderGlowing),
          ),
          child: Column(
            children: [
              _buildSliderInput(
                title: 'Loan Principal Amount',
                valueStr: '\$${p.toInt()}',
                value: _loanAmount,
                min: 5000,
                max: 1000000,
                accent: LuxuryTheme.goldPrimary,
                onChanged: (v) => setState(() => _loanAmount = v.roundToDouble()),
              ),
              _buildSliderInput(
                title: 'Annual Interest Rate',
                valueStr: '${_loanRate.toStringAsFixed(2)}%',
                value: _loanRate,
                min: 1.0,
                max: 20.0,
                accent: LuxuryTheme.emeraldPrimary,
                onChanged: (v) => setState(() => _loanRate = (v * 100).roundToDouble() / 100),
              ),
              _buildSliderInput(
                title: 'Loan Term',
                valueStr: '$loanYearsInt Years',
                value: _loanYears,
                min: 1,
                max: 30,
                accent: LuxuryTheme.goldPrimary,
                onChanged: (v) => setState(() => _loanYears = v.roundToDouble()),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),

        // EMI Output Card
        Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: LuxuryTheme.surfaceDark,
            borderRadius: BorderRadius.circular(22),
            border: Border.all(color: LuxuryTheme.goldWarm, width: 1.5),
            boxShadow: [
              BoxShadow(color: LuxuryTheme.goldSubtle, blurRadius: 18),
            ],
          ),
          child: Column(
            children: [
              Text(
                'MONTHLY PAYMENT (EMI)',
                style: TextStyle(
                  color: LuxuryTheme.textMuted,
                  fontSize: 12,
                  fontWeight: FontWeight.bold,
                  letterSpacing: 1.2,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                '\$${monthlyEMI.toStringAsFixed(2).replaceAllMapped(RegExp(r'(\d{1,3})(?=(\d{3})+(?!\d))'), (m) => '${m[1]},')}',
                style: TextStyle(
                  fontSize: 32,
                  fontWeight: FontWeight.w800,
                  color: LuxuryTheme.goldPrimary,
                  letterSpacing: 0.5,
                ),
              ),
              Divider(color: LuxuryTheme.borderMuted, height: 26),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceAround,
                children: [
                  _buildStatColumn(
                    'Principal',
                    '\$${p.toStringAsFixed(0)}',
                    LuxuryTheme.textBright,
                  ),
                  _buildStatColumn(
                    'Total Interest',
                    '\$${totalInterest.toStringAsFixed(0)}',
                    LuxuryTheme.ochreWarm, // Orange-ochre, NO RED
                  ),
                  _buildStatColumn(
                    'Total Repayment',
                    '\$${totalPayment.toStringAsFixed(0)}',
                    LuxuryTheme.emeraldBright,
                  ),
                ],
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildSliderInput({
    required String title,
    required String valueStr,
    required double value,
    required double min,
    required double max,
    required Color accent,
    required ValueChanged<double> onChanged,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Text(
                  title,
                  style: TextStyle(color: LuxuryTheme.textMuted, fontSize: 13),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              const SizedBox(width: 8),
              Text(
                valueStr,
                style: TextStyle(color: accent, fontWeight: FontWeight.bold, fontSize: 15),
              ),
            ],
          ),
          SliderTheme(
            data: SliderTheme.of(context).copyWith(
              activeTrackColor: accent,
              inactiveTrackColor: LuxuryTheme.borderMuted,
              thumbColor: accent,
              overlayColor: accent.withValues(alpha: 0.2),
              trackHeight: 3,
            ),
            child: Slider(
              value: value.clamp(min, max),
              min: min,
              max: max,
              onChanged: onChanged,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStatColumn(String label, String value, Color color) {
    return Expanded(
      child: Column(
        children: [
          Text(
            label,
            textAlign: TextAlign.center,
            style: TextStyle(color: LuxuryTheme.textMuted, fontSize: 11),
          ),
          const SizedBox(height: 4),
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              value,
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.bold,
                color: color,
                fontFamily: 'monospace',
              ),
            ),
          ),
        ],
      ),
    );
  }
}
