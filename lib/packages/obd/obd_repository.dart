import 'dart:io' show Platform;
import 'transport/obd_transport.dart';
import 'transport/android_spp_transport.dart';
import 'transport/ble_reactive_transport.dart';
import 'cubit/obd_cubit.dart';
import 'package:flutter_reactive_ble/flutter_reactive_ble.dart';

class ObdRepository {
  static ObdCubit createCubit() {
    final ObdTransport transport;
    if (Platform.isAndroid) {
      transport = AndroidSppTransport();               // Veepeak: Android = SPP
    } else {
      transport = BleReactiveTransport(                 // iOS = BLE
        serviceUuid: Uuid.parse("XXXXXXXX-XXXX-XXXX-XXXX-XXXXXXXXXXXX"),   // TODO
        txCharacteristic: Uuid.parse("YYYYYYYY-YYYY-YYYY-YYYY-YYYYYYYYYYYY"),
        rxCharacteristic: Uuid.parse("ZZZZZZZZ-ZZZZ-ZZZZ-ZZZZ-ZZZZZZZZZZZZ"),
      );
    }
    return ObdCubit(transport: transport);
  }
}