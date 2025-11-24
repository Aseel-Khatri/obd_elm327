// import 'dart:async';
//
// import 'package:flutter/material.dart';
// import 'package:flutter_bloc/flutter_bloc.dart';
// import 'package:getwidget/getwidget.dart';
// import 'package:obdii_scanner/packages/socket_io/cubit/socket_cubit.dart';
// import 'package:syncfusion_flutter_gauges/gauges.dart';
//
// import '../packages/obd/cubit/obd_cubit.dart';
//
// class Dashboard extends StatelessWidget {
//   const Dashboard({Key? key}) : super(key: key);
//
//   @override
//   Widget build(BuildContext context) {
//     bool _timersStarted = false;
//     late Timer _executionTimer;
//     final cubit = context.read<ObdCubit>();
//     cubit.startScan(filter: null);
//
//     void _startScanTimer(int milliseconds) {
//       _executionTimer = Timer.periodic(
//         Duration(milliseconds: milliseconds),
//         (timer) async {
//           await context.read<SocketCubit>().refreshInstrumentCluster();
//         },
//       );
//       _timersStarted = true;
//     }
//
//     void _stopScanTimer() {
//       if (_timersStarted) {
//         _executionTimer.cancel();
//         _timersStarted = false;
//       }
//     }
//
//     MaterialColor _getColor(double startValue, double endValue, double max) {
//       double greenValue = max * 0.25; // 25%
//       double orageValue = max * 0.75; // 75%
//       MaterialColor color = Colors.red; // 100%
//
//       if (startValue < greenValue) {
//         color = Colors.green;
//       } else if (endValue > greenValue && endValue < orageValue) {
//         color = Colors.orange;
//       }
//
//       return color;
//     }
//
//     List<GaugeRange> _createGaugeRange(double min, double max) {
//       double start = 0, increment = max < 1000 ? 50 : 500;
//       dynamic ranges = max / increment;
//       List<GaugeRange> gaugeRange = [];
//
//       for (int gr = 0; gr < ranges; gr++) {
//         double endVal = start < increment ? increment : start + increment;
//         gaugeRange.add(
//           GaugeRange(
//               startValue: start,
//               endValue: endVal,
//               color: _getColor(start, endVal, max),
//               startWidth: 3,
//               endWidth: 3),
//         );
//         start += increment;
//       }
//
//       return gaugeRange;
//     }
//
//     Widget _getActionableButton(
//         {required String label, required IconData iconData}) {
//       return GFButton(
//         onPressed: () {},
//         icon: Icon(iconData, size: 46),
//         buttonBoxShadow: false,
//         text: label,
//         size: GFSize.SMALL,
//         type: GFButtonType.transparent,
//         shape: GFButtonShape.pills,
//       );
//     }
//
//     return BlocBuilder<ObdCubit, ObdState>(
//       builder: (context, state) {
//         final connected = state.connected;
//         final connectionIcon = connected
//             ? const Icon(Icons.bluetooth_connected, color: Colors.green)
//             : const Icon(Icons.bluetooth_disabled, color: Colors.red);
//
//         // Example actions in AppBar:
//         return Scaffold(
//           appBar: AppBar(
//             leading: connectionIcon,
//             backgroundColor: Colors.black87,
//             actions: [
//               if (!connected) IconButton(
//                 icon: const Icon(Icons.search),
//                 onPressed: state.scanning || state.connected
//                     ? null
//                     : () => context.read<ObdCubit>().startScan(filter: null),
//               ),
//               if (!connected && state.devices.isNotEmpty) PopupMenuButton<String>(
//                 icon: const Icon(Icons.bluetooth),
//                 itemBuilder: (_) => state.devices
//                     .map((d) => PopupMenuItem(value: d.id, child: Text(d.name)))
//                     .toList(),
//                 onSelected: (id) => cubit.connect(id,context),
//               ),
//               if (connected) IconButton(
//                 icon: const Icon(Icons.cloud_download),
//                 onPressed: cubit.fetchDTCs,
//               ),
//               if (connected) IconButton(
//                 icon: const Icon(Icons.delete_forever),
//                 onPressed: cubit.clearDTCs,
//               ),
//             ],
//           ),
//           body: _DashboardBody(state: state),
//         );
//       },
//     );
//   }
// }
// class _DashboardBody extends StatelessWidget {
//   final ObdState state;
//   const _DashboardBody({required this.state});
//
//   @override
//   Widget build(BuildContext context) {
//     if (state.loading) {
//       return const Center(child: CircularProgressIndicator());
//     }
//
//     // 1) Connected → DTCs view
//     if (state.connected) {
//       if (state.dtcs.isEmpty) {
//         return const Center(child: Text('No DTCs yet. Tap the download icon to read.'));
//       }
//       return ListView.separated(
//         itemCount: state.dtcs.length,
//         itemBuilder: (_, i) => ListTile(
//           leading: const Icon(Icons.warning_amber),
//           title: Text(state.dtcs[i]),
//         ),
//         separatorBuilder: (_, __) => const Divider(height: 1),
//       );
//     }
//
//     // 2) Not connected but we HAVE devices → show device list (highest priority)
//     if (state.devices.isNotEmpty) {
//       return Column(
//         children: [
//           if (state.scanning) // subtle scanning indicator without blocking the list
//             const LinearProgressIndicator(minHeight: 2),
//           Expanded(
//             child: ListView.separated(
//               itemCount: state.devices.length,
//               itemBuilder: (_, i) {
//                 final d = state.devices[i];
//                 return ListTile(
//                   leading: const Icon(Icons.bluetooth),
//                   title: Text(d.name),
//                   subtitle: Text(d.id),
//                   trailing: TextButton.icon(
//                     onPressed: state.connecting ? null : () => context.read<ObdCubit>().connect(d.id,context),
//                     icon: const Icon(Icons.link),
//                     label: state.connecting ? const Text('Connecting...') : const Text('Connect'),
//                   ),
//                   onTap: () => context.read<ObdCubit>().connect(d.id,context),
//                 );
//               },
//               separatorBuilder: (_, __) => const Divider(height: 1),
//             ),
//           ),
//         ],
//       );
//     }
//
//     // 3) No devices yet → simple status text
//     return Center(
//       child: Text(
//         state.scanning
//             ? 'Scanning...'
//             : 'Tap the search icon to scan',
//       ),
//     );
//   }
//
// }
//
