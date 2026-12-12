import 'package:flutter/material.dart';

/// State management untuk navigasi tab utama (Beranda, Tanaman, Pindai, Riwayat, Monitor)
/// Menyimpan riwayat tab agar tombol kembali dapat kembali ke tab sebelumnya.
class NavigationProvider extends ChangeNotifier {
  int _currentIndex = 0;
  final List<int> _tabHistory = [0];

  int get currentIndex => _currentIndex;
  bool get canGoBackTab => _tabHistory.length > 1;

  void setIndex(int index) {
    if (_currentIndex != index) {
      _currentIndex = index;
      _tabHistory.add(index);
      notifyListeners();
    }
  }

  /// Kembali ke tab sebelumnya jika ada, atau ke Beranda (0).
  bool goBackTab() {
    if (_tabHistory.length > 1) {
      _tabHistory.removeLast();
      _currentIndex = _tabHistory.last;
      notifyListeners();
      return true;
    }
    if (_currentIndex != 0) {
      _currentIndex = 0;
      _tabHistory
        ..clear()
        ..add(0);
      notifyListeners();
      return true;
    }
    return false;
  }
}
