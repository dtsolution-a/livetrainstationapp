import 'package:hive_flutter/hive_flutter.dart';

class HistoryService {
  final Box _pnrBox = Hive.box('pnr_history');
  final Box _trainBox = Hive.box('train_history');
  final Box _stationBox = Hive.box('station_history');
  final Box _routeBox = Hive.box('route_history');

  // PNR History
  List<String> get pnrHistory => _pnrBox.values.cast<String>().toList().reversed.toList();
  
  Future<void> addPnr(String pnr) async {
    // Remove if already exists so we can move it to the top
    if (_pnrBox.values.contains(pnr)) {
      final key = _pnrBox.keys.firstWhere((k) => _pnrBox.get(k) == pnr);
      await _pnrBox.delete(key);
    }
    await _pnrBox.add(pnr);
    if (_pnrBox.length > 10) await _pnrBox.deleteAt(0);
  }

  Future<void> removePnr(String pnr) async {
    final key = _pnrBox.keys.firstWhere((k) => _pnrBox.get(k) == pnr, orElse: () => null);
    if (key != null) await _pnrBox.delete(key);
  }

  // Train History
  List<String> get trainHistory => _trainBox.values.cast<String>().toList().reversed.toList();
  
  Future<void> addTrain(String trainNo, String trainName, String date) async {
    final String entry = '$trainNo|$trainName|$date';
    
    // Find if the trainNo already exists in history and delete it to move it to the top
    final existingKeys = _trainBox.keys.where((k) {
      final val = _trainBox.get(k) as String;
      return val == trainNo || val.startsWith('$trainNo|');
    }).toList();
    
    for (var key in existingKeys) {
      await _trainBox.delete(key);
    }
    
    await _trainBox.add(entry);
    if (_trainBox.length > 100) await _trainBox.deleteAt(0);
  }

  Future<void> removeTrain(String train) async {
    final existingKey = _trainBox.keys.firstWhere((k) {
      final val = _trainBox.get(k) as String;
      return val == train || val.startsWith('$train|');
    }, orElse: () => null);
    if (existingKey != null) await _trainBox.delete(existingKey);
  }

  // Station History
  List<String> get stationHistory => _stationBox.values.cast<String>().toList().reversed.toList();
  
  Future<void> addStation(String station) async {
    if (_stationBox.values.contains(station)) {
      final key = _stationBox.keys.firstWhere((k) => _stationBox.get(k) == station);
      await _stationBox.delete(key);
    }
    await _stationBox.add(station);
    if (_stationBox.length > 10) await _stationBox.deleteAt(0);
  }

  Future<void> removeStation(String station) async {
    final key = _stationBox.keys.firstWhere((k) => _stationBox.get(k) == station, orElse: () => null);
    if (key != null) await _stationBox.delete(key);
  }

  // Route History
  List<String> get routeHistory => _routeBox.values.cast<String>().toList().reversed.toList();
  
  Future<void> addRoute(String fromCode, String toCode) async {
    final routeStr = '$fromCode|$toCode';
    if (_routeBox.values.contains(routeStr)) {
      final key = _routeBox.keys.firstWhere((k) => _routeBox.get(k) == routeStr);
      await _routeBox.delete(key);
    }
    await _routeBox.add(routeStr);
    if (_routeBox.length > 15) await _routeBox.deleteAt(0);
  }

  Future<void> removeRoute(String routeStr) async {
    final key = _routeBox.keys.firstWhere((k) => _routeBox.get(k) == routeStr, orElse: () => null);
    if (key != null) await _routeBox.delete(key);
  }

  // Clear everything
  Future<void> clearAll() async {
    await _pnrBox.clear();
    await _trainBox.clear();
    await _stationBox.clear();
    await _routeBox.clear();
  }
}
