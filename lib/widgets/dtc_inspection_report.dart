import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../models/dtc_model.dart';
import '../packages/obd/cubit/obd_cubit.dart';

class DtcInspectionReport extends StatelessWidget {
  const DtcInspectionReport({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Fault Code Inspection Report'),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: () {
              context.read<ObdCubit>().fetchDTCs();
            },
          ),
          IconButton(
            icon: const Icon(Icons.delete_sweep),
            onPressed: () => _showClearDialog(context),
          ),
        ],
      ),
      body: BlocBuilder<ObdCubit, ObdState>(
        builder: (context, state) {
          if (state.loading) {
            return const Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  CircularProgressIndicator(),
                  SizedBox(height: 16),
                  Text('Reading fault codes...'),
                ],
              ),
            );
          }

          if (state.error != null) {
            return Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.error_outline, size: 64, color: Colors.red[300]),
                  const SizedBox(height: 16),
                  Text(
                    'Error: ${state.error}',
                    style: const TextStyle(color: Colors.red),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 16),
                  ElevatedButton(
                    onPressed: () => context.read<ObdCubit>().fetchDTCs(),
                    child: const Text('Retry'),
                  ),
                ],
              ),
            );
          }

          if (state.dtcs.isEmpty) {
            return Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.check_circle_outline, size: 64, color: Colors.green[300]),
                  const SizedBox(height: 16),
                  const Text(
                    'No fault codes detected',
                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 8),
                  const Text(
                    'Vehicle systems are operating normally',
                    style: TextStyle(color: Colors.grey),
                  ),
                  const SizedBox(height: 24),
                  ElevatedButton.icon(
                    onPressed: () => context.read<ObdCubit>().fetchDTCs(),
                    icon: const Icon(Icons.refresh),
                    label: const Text('Scan Again'),
                  ),
                ],
              ),
            );
          }

          return Column(
            children: [
              _buildSummaryCard(state.dtcs),
              Expanded(
                child: ListView(
                  padding: const EdgeInsets.all(16),
                  children: [
                    _buildGroupedDtcs(state.dtcs),
                  ],
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _buildSummaryCard(List<DtcCode> dtcs) {
    final highSeverity = dtcs.where((d) => d.severity == DtcSeverity.high).length;
    final mediumSeverity = dtcs.where((d) => d.severity == DtcSeverity.medium).length;
    final lowSeverity = dtcs.where((d) => d.severity == DtcSeverity.low).length;

    return Card(
      margin: const EdgeInsets.all(16),
      color: highSeverity > 0 ? Colors.red[50] : Colors.orange[50],
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(
                  highSeverity > 0 ? Icons.warning : Icons.info_outline,
                  color: highSeverity > 0 ? Colors.red : Colors.orange,
                  size: 32,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '${dtcs.length} Fault Code${dtcs.length > 1 ? 's' : ''} Detected',
                        style: const TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        highSeverity > 0
                            ? 'Immediate attention recommended'
                            : 'Vehicle inspection recommended',
                        style: TextStyle(
                          color: Colors.grey[700],
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const Divider(height: 24),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: [
                _buildSeverityIndicator('High', highSeverity, Colors.red),
                _buildSeverityIndicator('Medium', mediumSeverity, Colors.orange),
                _buildSeverityIndicator('Low', lowSeverity, Colors.blue),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSeverityIndicator(String label, int count, Color color) {
    return Column(
      children: [
        Text(
          count.toString(),
          style: TextStyle(
            fontSize: 24,
            fontWeight: FontWeight.bold,
            color: color,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          label,
          style: TextStyle(
            fontSize: 12,
            color: Colors.grey[600],
          ),
        ),
      ],
    );
  }

  Widget _buildGroupedDtcs(List<DtcCode> dtcs) {
    // Group by category
    final grouped = <DtcCategory, List<DtcCode>>{};
    for (final dtc in dtcs) {
      grouped.putIfAbsent(dtc.category, () => []).add(dtc);
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Fault Codes by System',
          style: TextStyle(
            fontSize: 20,
            fontWeight: FontWeight.bold,
          ),
        ),
        const SizedBox(height: 16),
        ...grouped.entries.map((entry) {
          return _buildCategorySection(entry.key, entry.value);
        }).toList(),
      ],
    );
  }

  Widget _buildCategorySection(DtcCategory category, List<DtcCode> dtcs) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          decoration: BoxDecoration(
            color: _getCategoryColor(category).withOpacity(0.1),
            borderRadius: BorderRadius.circular(8),
          ),
          child: Row(
            children: [
              Icon(
                _getCategoryIcon(category),
                color: _getCategoryColor(category),
                size: 20,
              ),
              const SizedBox(width: 8),
              Text(
                category.displayName,
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  color: _getCategoryColor(category),
                ),
              ),
              const Spacer(),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: _getCategoryColor(category),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  '${dtcs.length}',
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 8),
        ...dtcs.map((dtc) => _buildDtcCard(dtc)).toList(),
        const SizedBox(height: 16),
      ],
    );
  }

  Widget _buildDtcCard(DtcCode dtc) {
    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Severity indicator
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(
                    color: _getSeverityColor(dtc.severity),
                    borderRadius: BorderRadius.circular(4),
                  ),
                  child: Text(
                    dtc.severity.displayName.toUpperCase(),
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 10,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                // Code
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(
                    color: Colors.grey[200],
                    borderRadius: BorderRadius.circular(4),
                  ),
                  child: Text(
                    dtc.code,
                    style: const TextStyle(
                      fontFamily: 'monospace',
                      fontWeight: FontWeight.bold,
                      fontSize: 14,
                    ),
                  ),
                ),
                if (dtc.isManufacturerSpecific) ...[
                  const SizedBox(width: 8),
                  Chip(
                    label: const Text(
                      'MFR',
                      style: TextStyle(fontSize: 10),
                    ),
                    backgroundColor: Colors.purple[100],
                    materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    padding: EdgeInsets.zero,
                    labelPadding: const EdgeInsets.symmetric(horizontal: 6),
                  ),
                ],
              ],
            ),
            const SizedBox(height: 8),
            Text(
              dtc.description,
              style: const TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w500,
              ),
            ),
            if (dtc.isManufacturerSpecific) ...[
              const SizedBox(height: 8),
              Row(
                children: [
                  Icon(Icons.info_outline, size: 14, color: Colors.grey[600]),
                  const SizedBox(width: 4),
                  Expanded(
                    child: Text(
                      'This is a manufacturer-specific code. Consult your vehicle\'s service manual for detailed information.',
                      style: TextStyle(
                        fontSize: 11,
                        color: Colors.grey[600],
                        fontStyle: FontStyle.italic,
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }

  Color _getCategoryColor(DtcCategory category) {
    switch (category) {
      case DtcCategory.powertrain:
        return Colors.blue;
      case DtcCategory.body:
        return Colors.green;
      case DtcCategory.chassis:
        return Colors.orange;
      case DtcCategory.network:
        return Colors.purple;
      case DtcCategory.unknown:
        return Colors.grey;
    }
  }

  IconData _getCategoryIcon(DtcCategory category) {
    switch (category) {
      case DtcCategory.powertrain:
        return Icons.settings;
      case DtcCategory.body:
        return Icons.directions_car;
      case DtcCategory.chassis:
        return Icons.build;
      case DtcCategory.network:
        return Icons.wifi;
      case DtcCategory.unknown:
        return Icons.help_outline;
    }
  }

  Color _getSeverityColor(DtcSeverity severity) {
    switch (severity) {
      case DtcSeverity.high:
        return Colors.red;
      case DtcSeverity.medium:
        return Colors.orange;
      case DtcSeverity.low:
        return Colors.blue;
    }
  }

  void _showClearDialog(BuildContext context) {
    showDialog(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Clear Fault Codes'),
        content: const Text(
          'Are you sure you want to clear all diagnostic trouble codes? '
          'This action should only be performed after repairs have been completed.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.pop(dialogContext);
              context.read<ObdCubit>().clearDTCs();
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.red,
              foregroundColor: Colors.white,
            ),
            child: const Text('Clear'),
          ),
        ],
      ),
    );
  }
}
