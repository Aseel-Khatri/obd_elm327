import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:obdii_scanner/packages/obd/cubit/obd_cubit.dart';
import 'package:obdii_scanner/packages/obd/transport/android_spp_transport.dart';
import 'package:obdii_scanner/packages/socket_io/repository.dart';
import 'package:obdii_scanner/pages/error_overlay.dart';
import 'package:obdii_scanner/pages/obd_live_dashboard.dart';

class App extends StatelessWidget {
  const App({Key? key, required this.repository}) : super(key: key);

  final Repository repository;

  // static Route route() {
  //   return MaterialPageRoute<void>(builder: (_) => App(repository: Repository()));
  // }

  @override
  Widget build(BuildContext context) {
    // Make sure handlers are active (safe to call multiple times).
    ErrorReporter.I.install();

    return BlocProvider(
      create: (_) => ObdCubit(transport: AndroidSppTransport()),
      child: MaterialApp(
        title: "OBD Scanner",
        theme: ThemeData.dark(),
        home: const Stack(
          children: [
            ObdLiveDashboard(),
            // Sits above your UI and wakes up when any error occurs.
            ErrorOverlay(),
          ],
        ),
      ),
    );
  }
}
