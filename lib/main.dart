import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:obdii_scanner/app.dart';
import 'package:obdii_scanner/packages/socket_io/repository.dart';
import 'package:flutter/services.dart';

import 'observers/simple_bloc_observer.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);

  Bloc.observer = SimpleBlocObserver();

  runApp(App(repository: Repository()));
}
