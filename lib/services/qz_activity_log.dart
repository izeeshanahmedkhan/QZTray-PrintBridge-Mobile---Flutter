import 'package:flutter/foundation.dart';

/// QZ Activity Log - simple in-memory log with ChangeNotifier updates
class QZActivityLog with ChangeNotifier {
  static final QZActivityLog instance = QZActivityLog._internal();

  final List<String> _entries = <String>[];

  QZActivityLog._internal();

  List<String> get entries => List.unmodifiable(_entries);

  void add(String message) {
    final now = DateTime.now();
    final ts = _two(now.hour) + ':' + _two(now.minute) + ':' + _two(now.second);
    _entries.add('[$ts] ' + message);
    if (_entries.length > 2000) {
      _entries.removeRange(0, _entries.length - 2000);
    }
    notifyListeners();
  }

  void addError(String message) {
    add('ERROR: ' + message);
  }

  void addMap(String title, Map<String, Object?> data) {
    add(title + ': ' + data.toString());
  }

  void clear() {
    _entries.clear();
    notifyListeners();
  }

  String _two(int n) => n < 10 ? '0' + n.toString() : n.toString();
}


