import 'dart:convert';
import 'dart:developer';

import 'package:fast_quote/Screens/Auth/auth_repository.dart';
import 'package:fast_quote/Utils/common_functions.dart';
import 'package:fast_quote/Utils/local_shared_preferences.dart';
import 'package:fast_quote/Utils/route_names.dart';
import 'package:flutter/material.dart';

class LoginProvider with ChangeNotifier {
  AuthRepository authRepository = AuthRepository();
  final TextEditingController _ctlMobile = TextEditingController();
  TextEditingController get ctlMobile => _ctlMobile;
  final TextEditingController _ctlPassword = TextEditingController();
  TextEditingController get ctlPassword => _ctlPassword;
  bool _showHidePass = true;
  bool get showHidePass => _showHidePass;
  bool _isLoading = false;
  bool get isLoading => _isLoading;

  bool _btnEnable = false;
  bool get btnEnable => _btnEnable;

  String _errorMobileText = "";
  String get errorMobileText => _errorMobileText;
  String _errorPasswordText = "";
  String get errorPasswordText => _errorPasswordText;

  isLoadingFun(bool val) {
    _isLoading = val;
    notifyListeners();
  }

  initData() {
    _btnEnable = false;
    _isLoading = false;
    _ctlMobile.clear();
    _ctlPassword.clear();
    _showHidePass = true;
    _errorMobileText = "";
    _errorPasswordText = "";
  }

  void checkNumberLength(int length) {
    if (length == 10) {
      _btnEnable = true;
      notifyListeners();
    } else {
      _btnEnable = false;
      notifyListeners();
    }
  }

  void changeShowhidePass(bool val) {
    _showHidePass = !val;
    notifyListeners();
  }

  Future<void> login(BuildContext context) async {
    isLoadingFun(true);
    CommonFunctions.hideKeyboard(context);
    var passedData = json.encode({
      "phone": _ctlMobile.text,
      "password": _ctlPassword.text,
      "type": "User"
    });
    var result = await authRepository.loginUser(passedData, context);

    result.fold((error) {
      isLoadingFun(false);
      CommonFunctions.showErrorSnackbar(context, error.message);
    }, (data) {
      _errorMobileText = "";
      _errorPasswordText = "";

      if (data != null) {
        var responseJson = json.decode(data.body);

        if (data.statusCode == 400) {
          if (responseJson['success'] == false) {
            CommonFunctions.showErrorSnackbar(context, responseJson['message']);
            isLoadingFun(false);
          } else {
            responseJson.forEach((k, v) {
              if (k == "mobile") {
                _errorMobileText = v[0];
              }
              if (k == "password") {
                _errorPasswordText = v[0];
              }
            });
            isLoadingFun(false);
          }
        } else if (data.statusCode == 200) {
          if (responseJson['response'] == "true") {
            log('Token : ${responseJson['access_token']}');
            LocalPreferences().setLoginBool(true);
            LocalPreferences().setAuthToken(responseJson['access_token']);
            CommonFunctions.showSuccessSnackbar("Login Successful.");
            Navigator.pushNamedAndRemoveUntil(
                context, RouteNames.homeScreen, (route) => false);
          } else {
            CommonFunctions.showErrorSnackbar(context, responseJson['msg']);
          }
          isLoadingFun(false);
        }
      }
    });
  }
}
