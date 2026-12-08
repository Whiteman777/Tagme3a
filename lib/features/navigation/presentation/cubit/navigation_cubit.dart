import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';

class NavigationCubit extends Cubit<int> {
  NavigationCubit() : super(0);

  final _reselectedTabs = StreamController<int>.broadcast();

  Stream<int> get reselectedTabs => _reselectedTabs.stream;

  static const int homeTab = 0;
  static const int storeTab = 1;
  static const int buildsTab = 2;
  static const int accountTab = 3;

  void select(int index) {
    if (index < 0 || index > 3) return;
    if (index == state) {
      _reselectedTabs.add(index);
      return;
    }
    emit(index);
  }

  void goHome() => select(homeTab);

  void goToBuilds() => select(buildsTab);

  @override
  Future<void> close() async {
    await _reselectedTabs.close();
    await super.close();
  }
}
