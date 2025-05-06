import 'package:flutter/foundation.dart';

class StatusUser extends ChangeNotifier {
  String _name;
  bool _adminStatus;
  bool _userStatus;
  bool _userSignedIn;

  StatusUser({
    String name = 'Anon',
    bool adminStatus = false,
    bool userStatus = false,
    bool userSignedIn = false,
  })  : _name = name,
        _adminStatus = adminStatus,
        _userStatus = userStatus,
        _userSignedIn = userSignedIn;

  String get name => _name;
  bool get adminStatus => _adminStatus;
  bool get userStatus => _userStatus;
  bool get userSignedIn => _userSignedIn;

  set name(String value) {
    if (_name != value) {
      _name = value;
      notifyListeners();
    }
  }

  set adminStatus(bool value) {
    if (_adminStatus != value) {
      _adminStatus = value;
      notifyListeners();
    }
  }

  set userStatus(bool value) {
    if (_userStatus != value) {
      _userStatus = value;
      notifyListeners();
    }
  }

  set userSignedIn(bool value) {
    if (_userSignedIn != value) {
      _userSignedIn = value;
      notifyListeners();
    }
  }

  factory StatusUser.fromJson(Map<String, dynamic> json) {
    return StatusUser(
      name: json['name'] as String? ?? 'Anon',
      adminStatus: json['adminStatus'] as bool? ?? false,
      userStatus: json['userStatus'] as bool? ?? false,
      userSignedIn: json['userSignedIn'] as bool? ?? false,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'name': _name,
      'adminStatus': _adminStatus,
      'userStatus': _userStatus,
      'userSignedIn': _userSignedIn,
    };
  }
}
