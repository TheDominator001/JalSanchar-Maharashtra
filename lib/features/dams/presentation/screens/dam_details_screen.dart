import 'dart:ui' as ui;

import '../../../../core/l10n/strings.dart';

import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../../../app/theme/app_theme.dart';
import '../../data/services/dam_details_service.dart';
import '../../data/services/published_dam_measurement_service.dart';
import '../../data/models/dam_measurement_model.dart';

class DamDetailsScreen extends StatefulWidget {
  final String damId;

  const DamDetailsScreen({super.key, required this.damId});

  @override
  State<DamDetailsScreen> createState() => _DamDetailsScreenState();
}

class _DamDetailsScreenState extends State<DamDetailsScreen> {
  final DamDetailsService _service = DamDetailsService();

  final PublishedDamMeasurementService _measurementService =
      PublishedDamMeasurementService();

  late Future<DamDetailsData?> _detailsFuture;

  @override
  void initState() {
    super.initState();
    _loadDetails();
  }

  void _loadDetails() {
    _detailsFuture = _service.getDamDetails(widget.damId);
  }

  Future<void> _refresh() async {
    setState(_loadDetails);
    await _detailsFuture;
  }

  String _value(double? value, {int decimals = 2}) {
    if (value == null) return 'Unavailable';
    return value.toStringAsFixed(decimals);
  }

  String _date(DateTime date) {
    return DateFormat('dd MMM yyyy, hh:mm a').format(date);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(tx('Dam Details')),
        actions: [
          IconButton(
            onPressed: _refresh,
            icon: const Icon(Icons.refresh),
            tooltip: tx('Refresh measurements'),
          ),
        ],
      ),
      body: FutureBuilder<DamDetailsData?>(
        future: _detailsFuture,
        builder: (context, detailsSnapshot) {
          if (detailsSnapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }

          if (detailsSnapshot.hasError) {
            return _messageState(
              icon: Icons.error_outline,
              title: tx('Unable to load dam details'),
              message: detailsSnapshot.error.toString(),
              action: FilledButton(
                onPressed: _refresh,
                child: Text(tx('Try again')),
              ),
            );
          }

          final details = detailsSnapshot.data;

          if (details == null) {
            return _messageState(
              icon: Icons.water_drop_outlined,
              title: tx('Dam not found'),
              message: tx('No dam record was found for this ID.'),
            );
          }

          return StreamBuilder<List<DamMeasurementModel>>(
            stream: _measurementService.watchPublishedMeasurements(
              damId: widget.damId,
            ),
            builder: (context, measurementSnapshot) {
              if (measurementSnapshot.hasError) {
                return _messageState(
                  icon: Icons.error_outline,
                  title: tx('Unable to load measurements'),
                  message: tx(
                    'Published measurement data could not be loaded. '
                    'Please try again.',
                  ),
                  action: FilledButton(
                    onPressed: _refresh,
                    child: Text(tx('Try again')),
                  ),
                );
              }

              if (measurementSnapshot.connectionState ==
                      ConnectionState.waiting &&
                  !measurementSnapshot.hasData) {
                return const Center(child: CircularProgressIndicator());
              }

              final measurements =
                  measurementSnapshot.data ?? <DamMeasurementModel>[];

              final latestMeasurement = measurements.isNotEmpty
                  ? measurements.first
                  : null;

              return RefreshIndicator(
                onRefresh: _refresh,
                child: ListView(
                  physics: const AlwaysScrollableScrollPhysics(),
                  padding: const EdgeInsets.all(16),
                  children: [
                    _buildDamHeader(details),
                    const SizedBox(height: 18),

                    if (latestMeasurement == null)
                      _buildUnavailableState(details.unverifiedMeasurementCount)
                    else ...[
                      _buildLatestMeasurement(latestMeasurement),
                      const SizedBox(height: 18),
                      _buildStorageSection(latestMeasurement),
                      const SizedBox(height: 18),
                      _buildComparisonSection(latestMeasurement),
                      const SizedBox(height: 18),
                      _buildWaterConditionsSection(latestMeasurement),
                      const SizedBox(height: 18),
                      _buildFlowSection(latestMeasurement),
                      const SizedBox(height: 18),
                      _buildHistorySection(measurements),
                      const SizedBox(height: 18),
                      _buildSourceSection(latestMeasurement),
                    ],

                    const SizedBox(height: 24),
                  ],
                ),
              );
            },
          );
        },
      ),
    );
  }

  Widget _buildDamHeader(DamDetailsData details) {
    final dam = details.dam;

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(20),
        gradient: const LinearGradient(
          colors: [Color(0xFF075985), Color(0xFF0E7490)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(Icons.water, color: Colors.white, size: 34),
          const SizedBox(height: 14),
          Text(
            dam.damName,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 25,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 10),
          if (dam.district?.isNotEmpty == true)
            _headerInfo(Icons.location_city, dam.district!),
          if (dam.taluka?.isNotEmpty == true)
            _headerInfo(Icons.location_on, dam.taluka!),
          if (dam.river?.isNotEmpty == true)
            _headerInfo(Icons.waves, 'River: ${dam.river}'),
          if (dam.category?.isNotEmpty == true)
            _headerInfo(Icons.category, dam.category!),
          const Divider(color: Colors.white38, height: 24),
          Text(
            'Directory status: ${dam.verificationStatus}',
            style: const TextStyle(color: Colors.white),
          ),
          Text(
            'Source: ${dam.dataSource}',
            style: const TextStyle(color: Colors.white),
          ),
          if (dam.hasCoordinates)
            Text(
              'GPS: ${dam.latitude}, ${dam.longitude}',
              style: const TextStyle(color: Colors.white),
            ),
        ],
      ),
    );
  }

  Widget _headerInfo(IconData icon, String value) {
    return Padding(
      padding: const EdgeInsets.only(top: 5),
      child: Row(
        children: [
          Icon(icon, color: Colors.white, size: 17),
          const SizedBox(width: 8),
          Expanded(
            child: Text(value, style: const TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );
  }

  Widget _buildUnavailableState(int unverifiedMeasurementCount) {
    final hasPendingRecords = unverifiedMeasurementCount > 0;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(22),
        child: Column(
          children: [
            Icon(
              Icons.cloud_off_outlined,
              size: 48,
              color: AppTheme.ink(Colors.grey),
            ),
            const SizedBox(height: 12),
            Text(
              tx('Measurement data currently unavailable'),
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.titleMedium
                  ?.copyWith(fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            Text(
              hasPendingRecords
                  ? tx(
                      'Measurement records exist but are not verified and '
                      'published. Water levels and storage figures will '
                      'appear here after official publication.',
                    )
                  : 'The dam is listed in the directory, but no published '
                        'measurement records are available yet.',
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 12),
            Chip(
              avatar: Icon(Icons.info_outline, size: 17),
              label: Text(tx('No published readings available')),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildLatestMeasurement(DamMeasurementModel measurement) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              tx('Latest measurement'),
              style: TextStyle(fontSize: 19, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 10),
            Text(
              _date(measurement.measuredAt),
              style: TextStyle(
                color: Theme.of(context).colorScheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                Icon(
                  Icons.verified_outlined,
                  size: 18,
                  color: AppTheme.ink(Colors.green),
                ),
                SizedBox(width: 8),
                Expanded(child: Text(tx('Verified and officially published'))),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildStorageSection(DamMeasurementModel measurement) {
    final percentage = measurement.storagePercentage;

    return _section(
      title: tx('Water storage'),
      icon: Icons.water_drop,
      children: [
        Row(
          children: [
            Expanded(
              child: _metricCard(
                'Live storage',
                _value(measurement.liveStorageMcm),
                'MCM',
                Icons.water,
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: _metricCard(
                'Gross storage',
                _value(measurement.grossStorageMcm),
                'MCM',
                Icons.storage,
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        _metricCard(
          'Storage percentage',
          _value(percentage),
          '%',
          Icons.percent,
        ),
        if (percentage != null && percentage >= 0 && percentage <= 100) ...[
          const SizedBox(height: 12),
          ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: LinearProgressIndicator(
              value: percentage / 100,
              minHeight: 12,
              backgroundColor: AppTheme.fill(
                Theme.of(context).colorScheme.surfaceContainerHighest,
              ),
            ),
          ),
        ],
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              child: _metricCard(
                'Water level',
                _value(measurement.waterLevelMeters),
                'metres',
                Icons.height,
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: _metricCard(
                'Water level',
                _value(measurement.waterLevelFeet),
                'feet',
                Icons.straighten,
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildComparisonSection(DamMeasurementModel measurement) {
    final current = measurement.storagePercentage;
    final previous = measurement.previousYearStoragePercentage;
    final difference = current != null && previous != null
        ? current - previous
        : null;
    final date = DateFormat('d MMM yyyy').format(measurement.measuredAt);

    Widget tile(String label, double? value, String note, Color color) {
      return Expanded(
        child: Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: AppTheme.fill(color),
            borderRadius: BorderRadius.circular(18),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 15,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                value == null
                    ? tx('Not given')
                    : '${value.toStringAsFixed(2)}%',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: value == null ? 16 : 26,
                  fontWeight: FontWeight.w700,
                ),
              ),
              Text(
                note,
                style: const TextStyle(color: Colors.white, fontSize: 15),
              ),
            ],
          ),
        ),
      );
    }

    return _section(
      title: tx('This year and last year'),
      icon: Icons.compare_arrows,
      children: [
        Row(
          children: [
            tile(tx('Storage now'), current, date, AppTheme.teal),
            const SizedBox(width: 10),
            tile(
              tx('Same day last year'),
              previous,
              'As published with this reading',
              const Color(0xFF4F6D8F),
            ),
          ],
        ),
        const SizedBox(height: 10),
        if (difference != null)
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: AppTheme.fill(
                (difference >= 0 ? AppTheme.green : AppTheme.red).withValues(
                  alpha: 0.08,
                ),
              ),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(
                color: AppTheme.line(
                  (difference >= 0 ? AppTheme.green : AppTheme.red).withValues(
                    alpha: 0.4,
                  ),
                ),
              ),
            ),
            child: Text(
              '${difference >= 0 ? '+' : ''}'
              '${difference.toStringAsFixed(2)} percentage points: '
              '${difference >= 0 ? 'more' : 'less'} water than on the same '
              'day last year.',
              style: TextStyle(
                fontWeight: FontWeight.w600,
                color: AppTheme.ink(
                  difference >= 0 ? AppTheme.green : AppTheme.red,
                ),
              ),
            ),
          )
        else
          Text(
            tx('Last year\'s figure was not published with this reading.'),
            style: TextStyle(fontSize: 15, color: AppTheme.ink(AppTheme.muted)),
          ),
        const SizedBox(height: 10),
        _detailRow(
          tx('Last year storage volume'),
          measurement.previousYearStorageMcm,
          'MCM',
        ),
      ],
    );
  }

  Widget _buildWaterConditionsSection(DamMeasurementModel measurement) {
    return _section(
      title: tx('Rainfall and evaporation'),
      icon: Icons.cloud_outlined,
      children: [
        Row(
          children: [
            Expanded(
              child: _metricCard(
                'Daily rainfall',
                _value(measurement.dailyRainfallMm),
                'mm',
                Icons.grain,
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: _metricCard(
                'Cumulative rainfall',
                _value(measurement.cumulativeRainfallMm),
                'mm',
                Icons.water,
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        _metricCard(
          'Evaporation',
          _value(measurement.evaporationMm),
          'mm',
          Icons.wb_sunny_outlined,
        ),
      ],
    );
  }

  Widget _buildFlowSection(DamMeasurementModel measurement) {
    return _section(
      title: tx('Water inflow and discharge'),
      icon: Icons.swap_vert,
      children: [
        _metricCard(
          'Current inflow',
          _value(measurement.inflowCusecs),
          'cusecs',
          Icons.south,
        ),
        const SizedBox(height: 10),
        Row(
          children: [
            Expanded(
              child: _metricCard(
                'Cumulative inflow',
                _value(measurement.cumulativeInflowMcm),
                'MCM',
                Icons.arrow_downward,
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: _metricCard(
                'Cumulative outflow',
                _value(measurement.cumulativeOutflowMcm),
                'MCM',
                Icons.arrow_upward,
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        Text(
          tx('Discharge details'),
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 8),
        _detailRow(
          tx('Right canal'),
          measurement.rightCanalDischargeCusecs,
          'cusecs',
        ),
        _detailRow(
          tx('Left canal'),
          measurement.leftCanalDischargeCusecs,
          'cusecs',
        ),
        _detailRow(
          tx('Hydropower'),
          measurement.hydropowerDischargeCusecs,
          'cusecs',
        ),
        _detailRow(
          tx('Spillway'),
          measurement.spillwayDischargeCusecs,
          'cusecs',
        ),
      ],
    );
  }

  Widget _buildHistorySection(List<DamMeasurementModel> measurements) {
    final history = [...measurements]
      ..sort((a, b) => a.measuredAt.compareTo(b.measuredAt));

    final chartRecords = history
        .where((item) => item.storagePercentage != null)
        .toList();

    return _section(
      title: tx('Storage graph'),
      icon: Icons.show_chart,
      children: [
        if (chartRecords.length >= 2) ...[
          Row(
            children: [
              _ChartKey(color: AppTheme.primary, label: tx('This year')),
              SizedBox(width: 16),
              _ChartKey(color: AppTheme.orange, label: tx('Last year')),
            ],
          ),
          const SizedBox(height: 8),
          SizedBox(
            height: 200,
            width: double.infinity,
            child: CustomPaint(painter: _StorageChartPainter(chartRecords)),
          ),
          const SizedBox(height: 8),
          Text(
            tx('Storage percentage from published measurements'),
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 15),
          ),
          const SizedBox(height: 16),
        ] else
          Text(
            tx(
              'Not enough published storage records to draw a historical '
              'graph. At least two dated readings with storage percentages '
              'are required.',
            ),
          ),
        const Divider(),
        ...history.reversed.take(10).map((item) {
          return ListTile(
            contentPadding: EdgeInsets.zero,
            title: Text(DateFormat('dd MMM yyyy').format(item.measuredAt)),
            subtitle: Text(
              'Storage: ${_value(item.storagePercentage)}%  •  '
              'Level: ${_value(item.waterLevelMeters)} m',
            ),
            trailing: const Icon(Icons.history),
          );
        }),
      ],
    );
  }

  Widget _buildSourceSection(DamMeasurementModel measurement) {
    return _section(
      title: tx('Measurement source'),
      icon: Icons.fact_check_outlined,
      children: [
        _detailText(tx('Data source'), measurement.dataSource),
        _detailText(tx('Verification status'), measurement.verificationStatus),
        _detailText(
          tx('Recorded by'),
          measurement.recordedBy ?? tx('Unavailable'),
        ),
        _detailText(
          tx('Verified at'),
          measurement.verifiedAt == null
              ? tx('Unavailable')
              : _date(measurement.verifiedAt!),
        ),
      ],
    );
  }

  Widget _section({
    required String title,
    required IconData icon,
    required List<Widget> children,
  }) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(icon, color: Theme.of(context).colorScheme.primary),
                const SizedBox(width: 9),
                Expanded(
                  child: Text(
                    title,
                    style: const TextStyle(
                      fontSize: 19,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            ...children,
          ],
        ),
      ),
    );
  }

  Widget _metricCard(String label, String value, String unit, IconData icon) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(13),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(13),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 19),
          const SizedBox(height: 9),
          Text(label, style: Theme.of(context).textTheme.bodySmall),
          const SizedBox(height: 5),
          Text(
            value,
            style: const TextStyle(fontSize: 21, fontWeight: FontWeight.bold),
          ),
          Text(unit, style: Theme.of(context).textTheme.bodySmall),
        ],
      ),
    );
  }

  Widget _detailRow(String label, double? value, String unit) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 7),
      child: Row(
        children: [
          Expanded(child: Text(label)),
          Text(
            value == null ? tx('Unavailable') : '${_value(value)} $unit',
            style: const TextStyle(fontWeight: FontWeight.w600),
          ),
        ],
      ),
    );
  }

  Widget _detailText(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(child: Text(label)),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              value,
              textAlign: TextAlign.end,
              style: const TextStyle(fontWeight: FontWeight.w600),
            ),
          ),
        ],
      ),
    );
  }

  Widget _messageState({
    required IconData icon,
    required String title,
    required String message,
    Widget? action,
  }) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 52, color: AppTheme.ink(Colors.grey)),
            const SizedBox(height: 14),
            Text(
              title,
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            Text(message, textAlign: TextAlign.center),
            if (action != null) ...[const SizedBox(height: 16), action],
          ],
        ),
      ),
    );
  }
}

class _StorageChartPainter extends CustomPainter {
  final List<DamMeasurementModel> records;

  _StorageChartPainter(this.records);

  @override
  void paint(Canvas canvas, Size size) {
    if (records.length < 2) return;

    const left = 38.0;
    const right = 12.0;
    const top = 12.0;
    const bottom = 25.0;

    final chartWidth = size.width - left - right;
    final chartHeight = size.height - top - bottom;

    final gridPaint = Paint()
      ..color = Colors.grey.withValues(alpha: 0.25)
      ..strokeWidth = 1;

    final linePaint = Paint()
      ..color = AppTheme.primary
      ..strokeWidth = 2.5
      ..style = PaintingStyle.stroke;

    final pointPaint = Paint()
      ..color = AppTheme.primary
      ..style = PaintingStyle.fill;

    for (var i = 0; i <= 4; i++) {
      final y = top + chartHeight * i / 4;

      canvas.drawLine(
        Offset(left, y),
        Offset(size.width - right, y),
        gridPaint,
      );

      final label = TextPainter(
        text: TextSpan(
          text: '${100 - i * 25}%',
          style: TextStyle(fontSize: 15, color: AppTheme.ink(AppTheme.muted)),
        ),
        textDirection: ui.TextDirection.ltr,
      )..layout();

      label.paint(canvas, Offset(0, y - 6));
    }

    // Last year's line, from the previous-year figure of each reading.
    final lastYearPaint = Paint()
      ..color = const Color(0xFFF39C1F)
      ..strokeWidth = 2.2
      ..style = PaintingStyle.stroke;
    final lastYear = Path();
    var started = false;
    for (var i = 0; i < records.length; i++) {
      final value = records[i].previousYearStoragePercentage;
      if (value == null) {
        started = false;
        continue;
      }
      final x = left + chartWidth * i / (records.length - 1);
      final y = top + chartHeight * (1 - value.clamp(0.0, 100.0) / 100);
      if (started) {
        lastYear.lineTo(x, y);
      } else {
        lastYear.moveTo(x, y);
        started = true;
      }
    }
    canvas.drawPath(lastYear, lastYearPaint);

    final path = Path();

    for (var i = 0; i < records.length; i++) {
      final value = records[i].storagePercentage!.clamp(0.0, 100.0);
      final x = left + chartWidth * i / (records.length - 1);
      final y = top + chartHeight * (1 - value / 100);

      if (i == 0) {
        path.moveTo(x, y);
      } else {
        path.lineTo(x, y);
      }

      canvas.drawCircle(Offset(x, y), 3.5, pointPaint);
    }

    canvas.drawPath(path, linePaint);

    for (final i in {0, records.length - 1}) {
      final label = TextPainter(
        text: TextSpan(
          text: DateFormat('d MMM').format(records[i].measuredAt),
          style: TextStyle(fontSize: 15, color: AppTheme.ink(AppTheme.muted)),
        ),
        textDirection: ui.TextDirection.ltr,
      )..layout();
      final x = left + chartWidth * i / (records.length - 1);
      label.paint(
        canvas,
        Offset(
          (x - label.width / 2).clamp(0, size.width - label.width),
          size.height - 14,
        ),
      );
    }
  }

  @override
  bool shouldRepaint(covariant _StorageChartPainter oldDelegate) {
    return oldDelegate.records != records;
  }
}

class _ChartKey extends StatelessWidget {
  final Color color;
  final String label;

  const _ChartKey({required this.color, required this.label});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(width: 18, height: 3, color: AppTheme.fill(color)),
        const SizedBox(width: 6),
        Text(label, style: const TextStyle(fontSize: 15)),
      ],
    );
  }
}
