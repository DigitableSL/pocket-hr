import 'package:localstorage/localstorage.dart';

class APIConfig {
  static const String defaultApiBaseUrl =
      'https://api.human.go.digitable.io/human/v2/api';
  final LocalStorage storage = LocalStorage('pocketHR');

  String api() {
    return '$defaultApiBaseUrl/';
  }
}