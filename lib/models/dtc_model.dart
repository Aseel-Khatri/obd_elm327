class DtcCode {
  final String code;
  final String description;
  final DtcCategory category;
  final DtcSeverity severity;
  final bool isManufacturerSpecific;

  DtcCode({
    required this.code,
    required this.description,
    required this.category,
    required this.severity,
    required this.isManufacturerSpecific,
  });

  factory DtcCode.fromCode(String code) {
    final category = _getCategoryFromCode(code);
    final isManufacturerSpecific = _isManufacturerSpecific(code);
    final description = _getDescriptionForCode(code);
    final severity = _getSeverity(code);

    return DtcCode(
      code: code,
      description: description,
      category: category,
      severity: severity,
      isManufacturerSpecific: isManufacturerSpecific,
    );
  }

  static DtcCategory _getCategoryFromCode(String code) {
    if (code.isEmpty) return DtcCategory.unknown;
    
    switch (code[0].toUpperCase()) {
      case 'P':
        return DtcCategory.powertrain;
      case 'B':
        return DtcCategory.body;
      case 'C':
        return DtcCategory.chassis;
      case 'U':
        return DtcCategory.network;
      default:
        return DtcCategory.unknown;
    }
  }

  static bool _isManufacturerSpecific(String code) {
    if (code.length < 2) return false;
    return code[1] == '1' || code[1] == '3';
  }

  static DtcSeverity _getSeverity(String code) {
    // Basic severity detection based on code patterns
    if (code.startsWith('P03')) return DtcSeverity.high; // Misfire codes
    if (code.startsWith('P04')) return DtcSeverity.medium; // Emissions
    if (code.startsWith('P06')) return DtcSeverity.high; // Computer issues
    if (code.startsWith('P07')) return DtcSeverity.high; // Transmission
    return DtcSeverity.medium;
  }

  static String _getDescriptionForCode(String code) {
    // Return manufacturer-specific message if applicable
    if (_isManufacturerSpecific(code)) {
      return 'Manufacturer-specific code - consult vehicle manual';
    }

    // Common generic codes database
    final descriptions = _getCommonDtcDescriptions();
    return descriptions[code] ?? 'Unknown diagnostic trouble code';
  }

  static Map<String, String> _getCommonDtcDescriptions() {
    return {
      // P0xxx - Powertrain Generic Codes
      'P0100': 'Mass or Volume Air Flow Circuit Malfunction',
      'P0101': 'Mass or Volume Air Flow Circuit Range/Performance Problem',
      'P0102': 'Mass or Volume Air Flow Circuit Low Input',
      'P0103': 'Mass or Volume Air Flow Circuit High Input',
      'P0104': 'Mass or Volume Air Flow Circuit Intermittent',
      'P0105': 'Manifold Absolute Pressure/Barometric Pressure Circuit Malfunction',
      'P0106': 'Manifold Absolute Pressure/Barometric Pressure Circuit Range/Performance Problem',
      'P0107': 'Manifold Absolute Pressure/Barometric Pressure Circuit Low Input',
      'P0108': 'Manifold Absolute Pressure/Barometric Pressure Circuit High Input',
      'P0109': 'Manifold Absolute Pressure/Barometric Pressure Circuit Intermittent',
      'P0110': 'Intake Air Temperature Circuit Malfunction',
      'P0111': 'Intake Air Temperature Circuit Range/Performance Problem',
      'P0112': 'Intake Air Temperature Circuit Low Input',
      'P0113': 'Intake Air Temperature Circuit High Input',
      'P0114': 'Intake Air Temperature Circuit Intermittent',
      'P0115': 'Engine Coolant Temperature Circuit Malfunction',
      'P0116': 'Engine Coolant Temperature Circuit Range/Performance Problem',
      'P0117': 'Engine Coolant Temperature Circuit Low Input',
      'P0118': 'Engine Coolant Temperature Circuit High Input',
      'P0119': 'Engine Coolant Temperature Circuit Intermittent',
      'P0120': 'Throttle/Pedal Position Sensor/Switch A Circuit Malfunction',
      'P0121': 'Throttle/Pedal Position Sensor/Switch A Circuit Range/Performance Problem',
      'P0122': 'Throttle/Pedal Position Sensor/Switch A Circuit Low Input',
      'P0123': 'Throttle/Pedal Position Sensor/Switch A Circuit High Input',
      'P0124': 'Throttle/Pedal Position Sensor/Switch A Circuit Intermittent',
      'P0125': 'Insufficient Coolant Temperature for Closed Loop Fuel Control',
      'P0126': 'Insufficient Coolant Temperature for Stable Operation',
      'P0130': 'O2 Sensor Circuit Malfunction (Bank 1, Sensor 1)',
      'P0131': 'O2 Sensor Circuit Low Voltage (Bank 1, Sensor 1)',
      'P0132': 'O2 Sensor Circuit High Voltage (Bank 1, Sensor 1)',
      'P0133': 'O2 Sensor Circuit Slow Response (Bank 1, Sensor 1)',
      'P0134': 'O2 Sensor Circuit No Activity Detected (Bank 1, Sensor 1)',
      'P0135': 'O2 Sensor Heater Circuit Malfunction (Bank 1, Sensor 1)',
      'P0136': 'O2 Sensor Circuit Malfunction (Bank 1, Sensor 2)',
      'P0137': 'O2 Sensor Circuit Low Voltage (Bank 1, Sensor 2)',
      'P0138': 'O2 Sensor Circuit High Voltage (Bank 1, Sensor 2)',
      'P0139': 'O2 Sensor Circuit Slow Response (Bank 1, Sensor 2)',
      'P0140': 'O2 Sensor Circuit No Activity Detected (Bank 1, Sensor 2)',
      'P0141': 'O2 Sensor Heater Circuit Malfunction (Bank 1, Sensor 2)',
      'P0142': 'O2 Sensor Circuit Malfunction (Bank 1, Sensor 3)',
      'P0143': 'O2 Sensor Circuit Low Voltage (Bank 1, Sensor 3)',
      'P0144': 'O2 Sensor Circuit High Voltage (Bank 1, Sensor 3)',
      'P0145': 'O2 Sensor Circuit Slow Response (Bank 1, Sensor 3)',
      'P0146': 'O2 Sensor Circuit No Activity Detected (Bank 1, Sensor 3)',
      'P0147': 'O2 Sensor Heater Circuit Malfunction (Bank 1, Sensor 3)',
      'P0150': 'O2 Sensor Circuit Malfunction (Bank 2, Sensor 1)',
      'P0151': 'O2 Sensor Circuit Low Voltage (Bank 2, Sensor 1)',
      'P0152': 'O2 Sensor Circuit High Voltage (Bank 2, Sensor 1)',
      'P0153': 'O2 Sensor Circuit Slow Response (Bank 2, Sensor 1)',
      'P0154': 'O2 Sensor Circuit No Activity Detected (Bank 2, Sensor 1)',
      'P0155': 'O2 Sensor Heater Circuit Malfunction (Bank 2, Sensor 1)',
      'P0156': 'O2 Sensor Circuit Malfunction (Bank 2, Sensor 2)',
      'P0157': 'O2 Sensor Circuit Low Voltage (Bank 2, Sensor 2)',
      'P0158': 'O2 Sensor Circuit High Voltage (Bank 2, Sensor 2)',
      'P0159': 'O2 Sensor Circuit Slow Response (Bank 2, Sensor 2)',
      'P0160': 'O2 Sensor Circuit No Activity Detected (Bank 2, Sensor 2)',
      'P0161': 'O2 Sensor Heater Circuit Malfunction (Bank 2, Sensor 2)',
      'P0162': 'O2 Sensor Circuit Malfunction (Bank 2, Sensor 3)',
      'P0163': 'O2 Sensor Circuit Low Voltage (Bank 2, Sensor 3)',
      'P0164': 'O2 Sensor Circuit High Voltage (Bank 2, Sensor 3)',
      'P0165': 'O2 Sensor Circuit Slow Response (Bank 2, Sensor 3)',
      'P0166': 'O2 Sensor Circuit No Activity Detected (Bank 2, Sensor 3)',
      'P0167': 'O2 Sensor Heater Circuit Malfunction (Bank 2, Sensor 3)',
      'P0170': 'Fuel Trim Malfunction (Bank 1)',
      'P0171': 'System Too Lean (Bank 1)',
      'P0172': 'System Too Rich (Bank 1)',
      'P0173': 'Fuel Trim Malfunction (Bank 2)',
      'P0174': 'System Too Lean (Bank 2)',
      'P0175': 'System Too Rich (Bank 2)',
      'P0176': 'Fuel Composition Sensor Circuit Malfunction',
      'P0177': 'Fuel Composition Sensor Circuit Range/Performance',
      'P0178': 'Fuel Composition Sensor Circuit Low Input',
      'P0179': 'Fuel Composition Sensor Circuit High Input',
      'P0180': 'Fuel Temperature Sensor A Circuit Malfunction',
      'P0181': 'Fuel Temperature Sensor A Circuit Range/Performance',
      'P0182': 'Fuel Temperature Sensor A Circuit Low Input',
      'P0183': 'Fuel Temperature Sensor A Circuit High Input',
      'P0184': 'Fuel Temperature Sensor A Circuit Intermittent',
      
      // P02xx - Fuel Injector Codes
      'P0200': 'Injector Circuit Malfunction',
      'P0201': 'Injector Circuit Malfunction - Cylinder 1',
      'P0202': 'Injector Circuit Malfunction - Cylinder 2',
      'P0203': 'Injector Circuit Malfunction - Cylinder 3',
      'P0204': 'Injector Circuit Malfunction - Cylinder 4',
      'P0205': 'Injector Circuit Malfunction - Cylinder 5',
      'P0206': 'Injector Circuit Malfunction - Cylinder 6',
      'P0207': 'Injector Circuit Malfunction - Cylinder 7',
      'P0208': 'Injector Circuit Malfunction - Cylinder 8',
      'P0209': 'Injector Circuit Malfunction - Cylinder 9',
      'P0210': 'Injector Circuit Malfunction - Cylinder 10',
      'P0211': 'Injector Circuit Malfunction - Cylinder 11',
      'P0212': 'Injector Circuit Malfunction - Cylinder 12',
      
      // P03xx - Ignition/Misfire Codes
      'P0300': 'Random/Multiple Cylinder Misfire Detected',
      'P0301': 'Cylinder 1 Misfire Detected',
      'P0302': 'Cylinder 2 Misfire Detected',
      'P0303': 'Cylinder 3 Misfire Detected',
      'P0304': 'Cylinder 4 Misfire Detected',
      'P0305': 'Cylinder 5 Misfire Detected',
      'P0306': 'Cylinder 6 Misfire Detected',
      'P0307': 'Cylinder 7 Misfire Detected',
      'P0308': 'Cylinder 8 Misfire Detected',
      'P0309': 'Cylinder 9 Misfire Detected',
      'P0310': 'Cylinder 10 Misfire Detected',
      'P0311': 'Cylinder 11 Misfire Detected',
      'P0312': 'Cylinder 12 Misfire Detected',
      'P0320': 'Ignition/Distributor Engine Speed Input Circuit Malfunction',
      'P0321': 'Ignition/Distributor Engine Speed Input Circuit Range/Performance',
      'P0322': 'Ignition/Distributor Engine Speed Input Circuit No Signal',
      'P0323': 'Ignition/Distributor Engine Speed Input Circuit Intermittent',
      'P0325': 'Knock Sensor 1 Circuit Malfunction (Bank 1)',
      'P0326': 'Knock Sensor 1 Circuit Range/Performance (Bank 1)',
      'P0327': 'Knock Sensor 1 Circuit Low Input (Bank 1)',
      'P0328': 'Knock Sensor 1 Circuit High Input (Bank 1)',
      'P0329': 'Knock Sensor 1 Circuit Input Intermittent (Bank 1)',
      'P0330': 'Knock Sensor 2 Circuit Malfunction (Bank 2)',
      'P0331': 'Knock Sensor 2 Circuit Range/Performance (Bank 2)',
      'P0332': 'Knock Sensor 2 Circuit Low Input (Bank 2)',
      'P0333': 'Knock Sensor 2 Circuit High Input (Bank 2)',
      'P0334': 'Knock Sensor 2 Circuit Input Intermittent (Bank 2)',
      'P0335': 'Crankshaft Position Sensor A Circuit Malfunction',
      'P0336': 'Crankshaft Position Sensor A Circuit Range/Performance',
      'P0337': 'Crankshaft Position Sensor A Circuit Low Input',
      'P0338': 'Crankshaft Position Sensor A Circuit High Input',
      'P0339': 'Crankshaft Position Sensor A Circuit Intermittent',
      'P0340': 'Camshaft Position Sensor Circuit Malfunction',
      'P0341': 'Camshaft Position Sensor Circuit Range/Performance',
      'P0342': 'Camshaft Position Sensor Circuit Low Input',
      'P0343': 'Camshaft Position Sensor Circuit High Input',
      'P0344': 'Camshaft Position Sensor Circuit Intermittent',
      'P0350': 'Ignition Coil Primary/Secondary Circuit Malfunction',
      'P0351': 'Ignition Coil A Primary/Secondary Circuit Malfunction',
      'P0352': 'Ignition Coil B Primary/Secondary Circuit Malfunction',
      'P0353': 'Ignition Coil C Primary/Secondary Circuit Malfunction',
      'P0354': 'Ignition Coil D Primary/Secondary Circuit Malfunction',
      'P0355': 'Ignition Coil E Primary/Secondary Circuit Malfunction',
      'P0356': 'Ignition Coil F Primary/Secondary Circuit Malfunction',
      'P0357': 'Ignition Coil G Primary/Secondary Circuit Malfunction',
      'P0358': 'Ignition Coil H Primary/Secondary Circuit Malfunction',
      
      // P04xx - Emission Control Codes
      'P0400': 'Exhaust Gas Recirculation Flow Malfunction',
      'P0401': 'Exhaust Gas Recirculation Flow Insufficient Detected',
      'P0402': 'Exhaust Gas Recirculation Flow Excessive Detected',
      'P0403': 'Exhaust Gas Recirculation Circuit Malfunction',
      'P0404': 'Exhaust Gas Recirculation Circuit Range/Performance',
      'P0405': 'Exhaust Gas Recirculation Sensor A Circuit Low',
      'P0406': 'Exhaust Gas Recirculation Sensor A Circuit High',
      'P0410': 'Secondary Air Injection System Malfunction',
      'P0411': 'Secondary Air Injection System Incorrect Flow Detected',
      'P0412': 'Secondary Air Injection System Switching Valve A Circuit Malfunction',
      'P0413': 'Secondary Air Injection System Switching Valve A Circuit Open',
      'P0414': 'Secondary Air Injection System Switching Valve A Circuit Shorted',
      'P0420': 'Catalyst System Efficiency Below Threshold (Bank 1)',
      'P0421': 'Warm Up Catalyst Efficiency Below Threshold (Bank 1)',
      'P0422': 'Main Catalyst Efficiency Below Threshold (Bank 1)',
      'P0423': 'Heated Catalyst Efficiency Below Threshold (Bank 1)',
      'P0424': 'Heated Catalyst Temperature Below Threshold (Bank 1)',
      'P0430': 'Catalyst System Efficiency Below Threshold (Bank 2)',
      'P0431': 'Warm Up Catalyst Efficiency Below Threshold (Bank 2)',
      'P0432': 'Main Catalyst Efficiency Below Threshold (Bank 2)',
      'P0433': 'Heated Catalyst Efficiency Below Threshold (Bank 2)',
      'P0434': 'Heated Catalyst Temperature Below Threshold (Bank 2)',
      'P0440': 'Evaporative Emission Control System Malfunction',
      'P0441': 'Evaporative Emission Control System Incorrect Purge Flow',
      'P0442': 'Evaporative Emission Control System Leak Detected (Small Leak)',
      'P0443': 'Evaporative Emission Control System Purge Control Valve Circuit Malfunction',
      'P0444': 'Evaporative Emission Control System Purge Control Valve Circuit Open',
      'P0445': 'Evaporative Emission Control System Purge Control Valve Circuit Shorted',
      'P0446': 'Evaporative Emission Control System Vent Control Circuit Malfunction',
      'P0447': 'Evaporative Emission Control System Vent Control Circuit Open',
      'P0448': 'Evaporative Emission Control System Vent Control Circuit Shorted',
      'P0449': 'Evaporative Emission Control System Vent Valve/Solenoid Circuit Malfunction',
      'P0450': 'Evaporative Emission Control System Pressure Sensor Malfunction',
      'P0451': 'Evaporative Emission Control System Pressure Sensor Range/Performance',
      'P0452': 'Evaporative Emission Control System Pressure Sensor Low Input',
      'P0453': 'Evaporative Emission Control System Pressure Sensor High Input',
      'P0454': 'Evaporative Emission Control System Pressure Sensor Intermittent',
      'P0455': 'Evaporative Emission Control System Leak Detected (Large Leak)',
      'P0460': 'Fuel Level Sensor Circuit Malfunction',
      'P0461': 'Fuel Level Sensor Circuit Range/Performance',
      'P0462': 'Fuel Level Sensor Circuit Low Input',
      'P0463': 'Fuel Level Sensor Circuit High Input',
      'P0464': 'Fuel Level Sensor Circuit Intermittent',
      
      // P05xx - Speed Control & Idle Codes
      'P0500': 'Vehicle Speed Sensor Malfunction',
      'P0501': 'Vehicle Speed Sensor Range/Performance',
      'P0502': 'Vehicle Speed Sensor Circuit Low Input',
      'P0503': 'Vehicle Speed Sensor Intermittent/Erratic/High',
      'P0505': 'Idle Control System Malfunction',
      'P0506': 'Idle Control System RPM Lower Than Expected',
      'P0507': 'Idle Control System RPM Higher Than Expected',
      'P0508': 'Idle Control System Circuit Low',
      'P0509': 'Idle Control System Circuit High',
      'P0510': 'Closed Throttle Position Switch Malfunction',
      
      // P06xx - Computer Output Circuit Codes
      'P0600': 'Serial Communication Link Malfunction',
      'P0601': 'Internal Control Module Memory Check Sum Error',
      'P0602': 'Control Module Programming Error',
      'P0603': 'Internal Control Module Keep Alive Memory (KAM) Error',
      'P0604': 'Internal Control Module Random Access Memory (RAM) Error',
      'P0605': 'Internal Control Module Read Only Memory (ROM) Error',
      'P0606': 'PCM Processor Fault',
      'P0607': 'Control Module Performance',
      'P0608': 'Control Module VSS Output A Malfunction',
      'P0609': 'Control Module VSS Output B Malfunction',
      'P0610': 'Control Module Vehicle Options Error',
      'P0620': 'Generator Control Circuit Malfunction',
      'P0621': 'Generator Lamp L Control Circuit Malfunction',
      'P0622': 'Generator Field F Control Circuit Malfunction',
      'P0630': 'VIN Not Programmed or Mismatch - ECM/PCM',
      'P0631': 'VIN Not Programmed or Mismatch - TCM',
      'P0650': 'Malfunction Indicator Lamp (MIL) Control Circuit Malfunction',
      
      // P07xx - Transmission Codes
      'P0700': 'Transmission Control System Malfunction',
      'P0701': 'Transmission Control System Range/Performance',
      'P0702': 'Transmission Control System Electrical',
      'P0703': 'Torque Converter/Brake Switch B Circuit Malfunction',
      'P0704': 'Clutch Switch Input Circuit Malfunction',
      'P0705': 'Transmission Range Sensor Circuit Malfunction (PRNDL Input)',
      'P0706': 'Transmission Range Sensor Circuit Range/Performance',
      'P0707': 'Transmission Range Sensor Circuit Low Input',
      'P0708': 'Transmission Range Sensor Circuit High Input',
      'P0709': 'Transmission Range Sensor Circuit Intermittent',
      'P0710': 'Transmission Fluid Temperature Sensor Circuit Malfunction',
      'P0711': 'Transmission Fluid Temperature Sensor Circuit Range/Performance',
      'P0712': 'Transmission Fluid Temperature Sensor Circuit Low Input',
      'P0713': 'Transmission Fluid Temperature Sensor Circuit High Input',
      'P0714': 'Transmission Fluid Temperature Sensor Circuit Intermittent',
      'P0715': 'Input/Turbine Speed Sensor Circuit Malfunction',
      'P0716': 'Input/Turbine Speed Sensor Circuit Range/Performance',
      'P0717': 'Input/Turbine Speed Sensor Circuit No Signal',
      'P0718': 'Input/Turbine Speed Sensor Circuit Intermittent',
      'P0719': 'Torque Converter/Brake Switch B Circuit Low',
      'P0720': 'Output Speed Sensor Circuit Malfunction',
      'P0721': 'Output Speed Sensor Circuit Range/Performance',
      'P0722': 'Output Speed Sensor Circuit No Signal',
      'P0723': 'Output Speed Sensor Circuit Intermittent',
      'P0724': 'Torque Converter/Brake Switch B Circuit High',
      'P0730': 'Incorrect Gear Ratio',
      'P0731': 'Gear 1 Incorrect Ratio',
      'P0732': 'Gear 2 Incorrect Ratio',
      'P0733': 'Gear 3 Incorrect Ratio',
      'P0734': 'Gear 4 Incorrect Ratio',
      'P0735': 'Gear 5 Incorrect Ratio',
      'P0736': 'Reverse Incorrect Ratio',
      'P0740': 'Torque Converter Clutch Circuit Malfunction',
      'P0741': 'Torque Converter Clutch Circuit Performance or Stuck Off',
      'P0742': 'Torque Converter Clutch Circuit Stuck On',
      'P0743': 'Torque Converter Clutch Circuit Electrical',
      'P0744': 'Torque Converter Clutch Circuit Intermittent',
      'P0745': 'Pressure Control Solenoid Malfunction',
      'P0746': 'Pressure Control Solenoid Performance or Stuck Off',
      'P0747': 'Pressure Control Solenoid Stuck On',
      'P0748': 'Pressure Control Solenoid Electrical',
      'P0749': 'Pressure Control Solenoid Intermittent',
      'P0750': 'Shift Solenoid A Malfunction',
      'P0751': 'Shift Solenoid A Performance or Stuck Off',
      'P0752': 'Shift Solenoid A Stuck On',
      'P0753': 'Shift Solenoid A Electrical',
      'P0754': 'Shift Solenoid A Intermittent',
      'P0755': 'Shift Solenoid B Malfunction',
      'P0756': 'Shift Solenoid B Performance or Stuck Off',
      'P0757': 'Shift Solenoid B Stuck On',
      'P0758': 'Shift Solenoid B Electrical',
      'P0759': 'Shift Solenoid B Intermittent',
      'P0760': 'Shift Solenoid C Malfunction',
      'P0761': 'Shift Solenoid C Performance Or Stuck Off',
      'P0762': 'Shift Solenoid C Stuck On',
      'P0763': 'Shift Solenoid C Electrical',
      'P0764': 'Shift Solenoid C Intermittent',
      'P0765': 'Shift Solenoid D Malfunction',
      'P0766': 'Shift Solenoid D Performance Or Stuck Off',
      'P0767': 'Shift Solenoid D Stuck On',
      'P0768': 'Shift Solenoid D Electrical',
      'P0769': 'Shift Solenoid D Intermittent',
      'P0770': 'Shift Solenoid E Malfunction',
      'P0771': 'Shift Solenoid E Performance Or Stuck Off',
      'P0772': 'Shift Solenoid E Stuck On',
      'P0773': 'Shift Solenoid E Electrical',
      'P0774': 'Shift Solenoid E Intermittent',
      
      // Common U, B, C codes
      'U0001': 'High Speed CAN Communication Bus',
      'U0100': 'Lost Communication With ECM/PCM',
      'U0101': 'Lost Communication With TCM',
      'U0121': 'Lost Communication With ABS Control Module',
      'U0140': 'Lost Communication With Body Control Module',
      'U0155': 'Lost Communication With Instrument Cluster Control Module',
      
      'C0035': 'Left Front Wheel Speed Circuit Malfunction',
      'C0040': 'Right Front Wheel Speed Circuit Malfunction',
      'C0045': 'Left Rear Wheel Speed Circuit Malfunction',
      'C0050': 'Right Rear Wheel Speed Circuit Malfunction',
      'C0060': 'ABS Valve Circuit Malfunction',
      
      'B0001': 'Driver Airbag Circuit Malfunction',
      'B0002': 'Passenger Airbag Circuit Malfunction',
      'B0015': 'Side Airbag Circuit Malfunction',
      'B0016': 'Curtain Airbag Circuit Malfunction',
      'B1000': 'HVAC Blend Door Circuit Malfunction',
      'B1001': 'HVAC Mode Door Circuit Malfunction',
    };
  }

  Map<String, dynamic> toJson() {
    return {
      'code': code,
      'description': description,
      'category': category.toString(),
      'severity': severity.toString(),
      'isManufacturerSpecific': isManufacturerSpecific,
    };
  }
}

enum DtcCategory {
  powertrain,
  body,
  chassis,
  network,
  unknown,
}

enum DtcSeverity {
  low,
  medium,
  high,
}

extension DtcCategoryExtension on DtcCategory {
  String get displayName {
    switch (this) {
      case DtcCategory.powertrain:
        return 'Powertrain (Engine/Transmission)';
      case DtcCategory.body:
        return 'Body (Interior/Comfort)';
      case DtcCategory.chassis:
        return 'Chassis (Brakes/Suspension)';
      case DtcCategory.network:
        return 'Network (Communication)';
      case DtcCategory.unknown:
        return 'Unknown';
    }
  }

  String get shortName {
    switch (this) {
      case DtcCategory.powertrain:
        return 'Powertrain';
      case DtcCategory.body:
        return 'Body';
      case DtcCategory.chassis:
        return 'Chassis';
      case DtcCategory.network:
        return 'Network';
      case DtcCategory.unknown:
        return 'Unknown';
    }
  }
}

extension DtcSeverityExtension on DtcSeverity {
  String get displayName {
    switch (this) {
      case DtcSeverity.low:
        return 'Low';
      case DtcSeverity.medium:
        return 'Medium';
      case DtcSeverity.high:
        return 'High';
    }
  }
}
