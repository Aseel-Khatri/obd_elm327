import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'dart:async';
import 'package:syncfusion_flutter_gauges/gauges.dart';
import '../packages/obd/cubit/obd_cubit.dart';
import '../packages/obd/elm327/debug_logger.dart';
import '../platform/spp.dart';
import '../widgets/dtc_inspection_report.dart';
import '../widgets/dynamic_radial_gauge.dart';
import '../widgets/percentage_gauge.dart';
import '../widgets/temperature_linear_gauge.dart';
import '../widgets/voltage_linear_gauge.dart';

class ObdLiveDashboard extends StatefulWidget {
  const ObdLiveDashboard({Key? key}) : super(key: key);

  @override
  State<ObdLiveDashboard> createState() => _ObdLiveDashboardState();
}

class _ObdLiveDashboardState extends State<ObdLiveDashboard> {
  Timer? _readingTimer;

  // Live values
  double _rpm = 0;
  double _speed = 0;
  double _coolantTemp = 40;
  double _throttle = 0;
  double _voltage = 12.0;
  double _engineLoad = 0;
  String? _errorMessage;

  final List<String> _allLogs = [];

  @override
  void initState() {
    super.initState();
    DebugLogger.onLog = (msg) {
      if (mounted) {
        setState(() {
          _allLogs.insert(0, msg);
          if (_allLogs.length > 100) _allLogs.removeLast();
        });
      }
    };

    // Auto-scan DTCs when connected (now safe with command queue)
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final cubit = context.read<ObdCubit>();
      if (cubit.isConnected) {
        cubit.fetchDTCs();
      }
    });
  }

  // Helper to temporarily stop live reading (no longer needed but kept for manual control)
  void _pauseLiveReading() {
    _readingTimer?.cancel();
    _readingTimer = null;
  }

  // Helper to resume live reading
  void _resumeLiveReading() {
    if (mounted && context.read<ObdCubit>().isConnected) {
      _startReading();
    }
  }

  void _startReading() {
    _readingTimer?.cancel();
    _readingTimer = Timer.periodic(const Duration(milliseconds: 1500), (_) async {
      final cubit = context.read<ObdCubit>();
      if (!cubit.isConnected) {
        _readingTimer?.cancel();
        return;
      }

      try {
        // Clear previous error if successful
        if (_errorMessage != null) {
          setState(() => _errorMessage = null);
        }

        // Read multiple PIDs
        final rpmResp = await cubit.sendCommand('010C');
        _rpm = _parseRpm(rpmResp);

        final speedResp = await cubit.sendCommand('010D');
        _speed = _parseSpeed(speedResp);

        final tempResp = await cubit.sendCommand('0105');
        _coolantTemp = _parseTemp(tempResp);

        final throttleResp = await cubit.sendCommand('0111');
        _throttle = _parseThrottle(throttleResp);

        final voltageResp = await cubit.sendCommand('0142');
        _voltage = _parseVoltage(voltageResp);

        final loadResp = await cubit.sendCommand('0104');
        _engineLoad = _parseLoad(loadResp);

        if (mounted) {
          setState(() {});
        }
      } catch (e) {
        print('Read error: $e');
        if (mounted) {
          setState(() {
            _errorMessage = 'Connection error - Reconnecting...';
          });
        }

        // Stop timer on repeated errors
        if (e.toString().contains('TIMEOUT') || e.toString().contains('Connection')) {
          _readingTimer?.cancel();
          // Auto-reconnect attempt
          Future.delayed(const Duration(seconds: 2), () {
            if (mounted && !cubit.isConnected) {
              setState(() => _errorMessage = 'Disconnected. Please reconnect.');
            }
          });
        }
      }
    });
  }

  double _parseRpm(String resp) {
    final clean = resp.replaceAll(' ', '').replaceAll('\n', '');
    final match = RegExp(r'410C([0-9A-F]{2})([0-9A-F]{2})').firstMatch(clean);
    if (match == null) {
      print('⚠️ RPM parse failed: $resp');
      return _rpm;
    }
    final a = int.parse(match.group(1)!, radix: 16);
    final b = int.parse(match.group(2)!, radix: 16);
    final rpm = ((a * 256 + b) / 4).toDouble();
    print('✅ RPM: $rpm');
    return rpm;
  }

  double _parseSpeed(String resp) {
    final clean = resp.replaceAll(' ', '').replaceAll('\n', '');
    final match = RegExp(r'410D([0-9A-F]{2})').firstMatch(clean);
    if (match == null) return _speed;
    return int.parse(match.group(1)!, radix: 16).toDouble();
  }

  double _parseTemp(String resp) {
    final clean = resp.replaceAll(' ', '').replaceAll('\n', '');
    final match = RegExp(r'4105([0-9A-F]{2})').firstMatch(clean);
    if (match == null) return _coolantTemp;
    return (int.parse(match.group(1)!, radix: 16) - 40).toDouble();
  }

  double _parseThrottle(String resp) {
    final clean = resp.replaceAll(' ', '').replaceAll('\n', '');
    final match = RegExp(r'4111([0-9A-F]{2})').firstMatch(clean);
    if (match == null) return _throttle;
    return (int.parse(match.group(1)!, radix: 16) * 100 / 255);
  }

  double _parseVoltage(String resp) {
    final clean = resp.replaceAll(' ', '').replaceAll('\n', '');
    final match = RegExp(r'4142([0-9A-F]{2})([0-9A-F]{2})').firstMatch(clean);
    if (match == null) return _voltage;
    final a = int.parse(match.group(1)!, radix: 16);
    final b = int.parse(match.group(2)!, radix: 16);
    return ((a * 256 + b) / 1000);
  }

  double _parseLoad(String resp) {
    final clean = resp.replaceAll(' ', '').replaceAll('\n', '');
    final match = RegExp(r'4104([0-9A-F]{2})').firstMatch(clean);
    if (match == null) return _engineLoad;
    return (int.parse(match.group(1)!, radix: 16) * 100 / 255);
  }

  @override
  void dispose() {
    _readingTimer?.cancel();
    super.dispose();
  }

  List<GaugeRange> _createRpmRange(double min, double max) {
    return <GaugeRange>[
      GaugeRange(startValue: min, endValue: max * 0.6, color: Colors.green),
      GaugeRange(startValue: max * 0.6, endValue: max * 0.8, color: Colors.orange),
      GaugeRange(startValue: max * 0.8, endValue: max, color: Colors.red),
    ];
  }

  List<GaugeRange> _createSpeedRange(double min, double max) {
    return <GaugeRange>[
      GaugeRange(startValue: min, endValue: max * 0.5, color: Colors.blue),
      GaugeRange(startValue: max * 0.5, endValue: max * 0.75, color: Colors.orange),
      GaugeRange(startValue: max * 0.75, endValue: max, color: Colors.red),
    ];
  }

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 2,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('OBD-II Live Dashboard'),
          actions: [
            // DTC Badge Button
            BlocBuilder<ObdCubit, ObdState>(
              builder: (context, state) {
                if (state.connected) {
                  return IconButton(
                    icon: Badge(
                      isLabelVisible: state.dtcs.isNotEmpty,
                      label: Text('${state.dtcs.length}'),
                      backgroundColor: Colors.red,
                      child: const Icon(Icons.error_outline),
                    ),
                    tooltip: 'Fault Codes',
                    onPressed: () {
                      // Switch to fault codes tab
                      DefaultTabController.of(context).animateTo(1);
                    },
                  );
                }
                return const SizedBox.shrink();
              },
            ),
            // Bluetooth Button
            BlocBuilder<ObdCubit, ObdState>(
              builder: (context, state) {
                if (state.connected) {
                  return IconButton(
                    icon: const Icon(Icons.bluetooth_connected),
                    onPressed: (){
                      _readingTimer?.cancel();
                      context.read<ObdCubit>().disconnect();
                    },
                  );
                }
                return IconButton(
                  icon: const Icon(Icons.bluetooth_disabled),
                  onPressed: () async {
                    await context.read<ObdCubit>().ensureBtPerms();
                    await context.read<ObdCubit>().startScan();
                    _showDeviceList(context);
                  },
                );
              },
            ),
          ],
          bottom: const TabBar(
            tabs: [
              Tab(icon: Icon(Icons.speed), text: 'Live Data'),
              Tab(icon: Icon(Icons.warning), text: 'Fault Codes'),
            ],
          ),
        ),
        body: BlocBuilder<ObdCubit, ObdState>(
          builder: (context, state) {
            if (!state.connected) {
              return Center(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Icon(Icons.bluetooth_disabled, size: 64, color: Colors.grey),
                    const SizedBox(height: 16),
                    const Text('Not Connected', style: TextStyle(fontSize: 20)),
                    const SizedBox(height: 24),
                    ElevatedButton.icon(
                      onPressed: () async {
                        await context.read<ObdCubit>().ensureBtPerms();
                        await context.read<ObdCubit>().startScan();
                        _showDeviceList(context);
                      },
                      icon: const Icon(Icons.search),
                      label: const Text('Scan for Devices'),
                    ),
                  ],
                ),
              );
            }

            // Auto-start reading when connected (now safe with command queue!)
            if (_readingTimer == null || !_readingTimer!.isActive) {
              _startReading();
            }

            // TabBarView for Live Data and Fault Codes
            return TabBarView(
              children: [
                // ===== TAB 1: Live Data =====
                _buildLiveDataTab(state),

                // ===== TAB 2: Fault Codes =====
                const DtcInspectionReport(),
              ],
            );
          },
        ),
      ),
    );
  }

  // Live Data Tab Content
  Widget _buildLiveDataTab(ObdState state) {
    return Column(
      children: [
        if (state.connecting)
          const LinearProgressIndicator()
        else
          Container(height: 4, color: Colors.green),

        if (_errorMessage != null)
          Container(
            color: Colors.red.shade100,
            padding: const EdgeInsets.all(8),
            child: Row(
              children: [
                const Icon(Icons.error_outline, color: Colors.red),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    _errorMessage!,
                    style: const TextStyle(color: Colors.red),
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.close),
                  onPressed: () => setState(() => _errorMessage = null),
                ),
              ],
            ),
          ),

        // Start/Stop Reading Button
        Padding(
          padding: const EdgeInsets.all(8),
          child: ElevatedButton.icon(
            onPressed: () {
              if (_readingTimer?.isActive ?? false) {
                _readingTimer?.cancel();
                setState(() {});
              } else {
                _startReading();
              }
            },
            icon: Icon(_readingTimer?.isActive ?? false ? Icons.stop : Icons.play_arrow),
            label: Text(_readingTimer?.isActive ?? false ? 'Stop Reading' : 'Start Reading'),
            style: ElevatedButton.styleFrom(
              backgroundColor: _readingTimer?.isActive ?? false ? Colors.red : Colors.green,
              foregroundColor: Colors.white,
            ),
          ),
        ),

        // Gauges
        Expanded(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(8),
            child: Column(
              children: [
                // Row 1: RPM & Speed
                Row(
                  children: [
                    Expanded(
                      child: SizedBox(
                        height: 250,
                        child: DynamicRadialGauge(
                          label: 'RPM',
                          actualValue: _rpm,
                          interval: 1000,
                          min: 0,
                          max: 7000,
                          createGaugeRange: _createRpmRange,
                        ),
                      ),
                    ),
                    Expanded(
                      child: SizedBox(
                        height: 250,
                        child: DynamicRadialGauge(
                          label: 'Speed',
                          actualValue: _speed,
                          interval: 20,
                          min: 0,
                          max: 200,
                          createGaugeRange: _createSpeedRange,
                        ),
                      ),
                    ),
                  ],
                ),

                // Row 2: Throttle & Engine Load
                Row(
                  children: [
                    Expanded(
                      child: SizedBox(
                        height: 220,
                        child: PercentageGauge(
                          label: 'Throttle',
                          actualValue: _throttle,
                          interval: 20,
                          min: 0,
                          max: 100,
                        ),
                      ),
                    ),
                    Expanded(
                      child: SizedBox(
                        height: 220,
                        child: PercentageGauge(
                          label: 'Load',
                          actualValue: _engineLoad,
                          interval: 20,
                          min: 0,
                          max: 100,
                        ),
                      ),
                    ),
                  ],
                ),

                // Row 3: Temperature & Voltage
                Row(
                  children: [
                    Expanded(
                      child: SizedBox(
                        height: 280,
                        child: TemperatureLinearGauge(
                          label: 'Coolant',
                          actualValue: _coolantTemp,
                          interval: 20,
                          min: -40,
                          max: 150,
                        ),
                      ),
                    ),
                    Expanded(
                      child: SizedBox(
                        height: 280,
                        child: VoltageLinearGauge(
                          label: 'Battery',
                          actualValue: _voltage,
                          interval: 2,
                          min: 0,
                          max: 16,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),

        // Raw Log
        Container(
          height: 150,
          color: Colors.black,
          child: Column(
            children: [
              Padding(
                padding: EdgeInsets.all(8.0),
                child: Row(
                  children: [
                    const Text('Debug Log (All Events):', style: TextStyle(color: Colors.green, fontWeight: FontWeight.bold, fontSize: 11)),
                    const Spacer(),
                    IconButton(
                      icon: Icon(Icons.copy, color: Colors.green, size: 16),
                      padding: EdgeInsets.zero,
                      onPressed: () {
                        Clipboard.setData(ClipboardData(text: _allLogs.join('\n')));
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(content: Text('Dart Logs copied!'), duration: Duration(seconds: 1)),
                        );
                      },
                    ),
                    const SizedBox(width: 8),
                    // Native logs copy button
                    TextButton.icon(
                      onPressed: () async {
                        final nativeLogs = await Spp.getDebugLogs();
                        Clipboard.setData(ClipboardData(text: nativeLogs));
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(content: Text('Native logs copied!'), duration: Duration(seconds: 1)),
                        );
                      },
                      icon: Icon(Icons.android, color: Colors.green, size: 14),
                      label: Text('Native', style: TextStyle(color: Colors.green, fontSize: 10)),
                      style: TextButton.styleFrom(
                        padding: EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                        minimumSize: Size(0, 0),
                        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                      ),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: ListView.builder(
                  itemCount: _allLogs.length,
                  itemBuilder: (context, index) {
                    final log = _allLogs[index];
                    final color = log.contains('TIMEOUT') ? Colors.red :
                    log.contains('>>>') ? Colors.yellow :
                    log.contains('<<<') ? Colors.greenAccent : Colors.white70;
                    return Padding(
                      padding: EdgeInsets.symmetric(horizontal: 8, vertical: 1),
                      child: Text(log, style: TextStyle(color: color, fontFamily: 'monospace', fontSize: 9)),
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  void _showDeviceList(BuildContext context) {
    showModalBottomSheet(
      context: context,
      isDismissible: true,
      builder: (modalContext) {
        context.read<ObdCubit>().startScan();

        return Column(
          children: [
            Container(
              padding: EdgeInsets.all(16),
              child: Row(
                children: [
                  Text('Nearby Devices'),
                  Spacer(),
                  TextButton(
                    onPressed: () {
                      context.read<ObdCubit>().stopScan();
                      Navigator.pop(modalContext);
                    },
                    child: Text('Stop'),
                  ),
                ],
              ),
            ),
            Expanded(
              child: BlocBuilder<ObdCubit, ObdState>(
                builder: (_, state) {
                  if (state.devices.isEmpty) {
                    return Center(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          CircularProgressIndicator(),
                          SizedBox(height: 16),
                          Text('Searching for devices...'),
                        ],
                      ),
                    );
                  }

                  return ListView.builder(
                    itemCount: state.devices.length,
                    itemBuilder: (context, index) {
                      final device = state.devices[index];
                      return ListTile(
                        leading: Icon(Icons.bluetooth),
                        title: Text(device.name),
                        subtitle: Text(device.id),
                        onTap: () {
                          Navigator.pop(modalContext);
                          context.read<ObdCubit>().connect(device.id);
                        },
                      );
                    },
                  );
                },
              ),
            ),
          ],
        );
      },
    ).whenComplete(() => context.read<ObdCubit>().stopScan());
  }
}