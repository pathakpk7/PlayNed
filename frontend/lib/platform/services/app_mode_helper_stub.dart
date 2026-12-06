import 'dart:io' show Platform;

bool isStandaloneAppImpl() {
  if (Platform.environment.containsKey('FLUTTER_TEST')) {
    return false;
  }
  return true;
}
