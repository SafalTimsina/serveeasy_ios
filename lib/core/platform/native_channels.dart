import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:serveeasy_ios/core/error/failures.dart';

class NativeChannels {
  static const _keychain = MethodChannel('serveeasy/keychain');
  static const _location = MethodChannel('serveeasy/location');
  static const _locationEvents = EventChannel('serveeasy/location/events');
  static const _push = EventChannel('serveeasy/push');
  static const _pushActions = MethodChannel('serveeasy/push');
  static const _deepLinks = EventChannel('serveeasy/deep_links');
  String? _webToken;

  Future<void> saveToken(String token) async {
    if (defaultTargetPlatform != TargetPlatform.iOS) {
      _webToken = token;
      return;
    }
    await _invokeKeychain('saveToken', {'token': token});
  }

  Future<String?> readToken() async {
    if (defaultTargetPlatform != TargetPlatform.iOS) {
      return _webToken;
    }
    try {
      return (await _keychain.invokeMethod<Object?>('readToken')) as String?;
    } on MissingPluginException {
      return null;
    } on PlatformException catch (error) {
      throw PlatformFailure(
          error.code, error.message ?? 'Unable to read Keychain');
    }
  }

  Future<void> deleteToken() async {
    if (defaultTargetPlatform != TargetPlatform.iOS) {
      _webToken = null;
      return;
    }
    await _invokeKeychain('deleteToken');
  }

  Future<Map<String, double>> currentLocation() async {
    if (kIsWeb || defaultTargetPlatform != TargetPlatform.iOS) {
      throw const PlatformFailure(
          'LOCATION_UNAVAILABLE', 'Location is unavailable in this browser');
    }
    final value =
        await _location.invokeMapMethod<Object?, Object?>('currentLocation');
    if (value == null) {
      throw const PlatformFailure(
          'LOCATION_UNAVAILABLE', 'Location unavailable');
    }
    return {
      'latitude': (value['latitude'] as num).toDouble(),
      'longitude': (value['longitude'] as num).toDouble()
    };
  }

  Stream<Map<String, double>> locationUpdates() {
    if (defaultTargetPlatform != TargetPlatform.iOS) {
      return const Stream<Map<String, double>>.empty();
    }
    return _locationEvents.receiveBroadcastStream().map((event) {
      final value = Map<Object?, Object?>.from(event as Map);
      return {
        'latitude': (value['latitude'] as num).toDouble(),
        'longitude': (value['longitude'] as num).toDouble()
      };
    });
  }

  Stream<Map<String, dynamic>> pushNotifications() {
    if (defaultTargetPlatform != TargetPlatform.iOS) {
      return const Stream<Map<String, dynamic>>.empty();
    }
    return _push
        .receiveBroadcastStream()
        .map((event) => Map<String, dynamic>.from(event as Map));
  }

  Stream<String> deepLinks() {
    if (defaultTargetPlatform != TargetPlatform.iOS) {
      return const Stream<String>.empty();
    }
    return _deepLinks.receiveBroadcastStream().map((event) => event.toString());
  }

  Future<void> requestNotificationPermission() {
    if (defaultTargetPlatform != TargetPlatform.iOS) {
      return Future<void>.value();
    }
    return _invoke(_pushActions, 'requestPermission');
  }

  Future<void> requestLocationPermission() {
    if (defaultTargetPlatform != TargetPlatform.iOS) {
      return Future<void>.value();
    }
    return _invoke(_location, 'requestPermission');
  }

  Future<void> stopLocationUpdates() {
    if (defaultTargetPlatform != TargetPlatform.iOS) {
      return Future<void>.value();
    }
    return _invoke(_location, 'stopUpdates');
  }

  Future<void> _invokeKeychain(String method, [dynamic args]) =>
      _invoke(_keychain, method, args);
  Future<void> _invoke(MethodChannel channel, String method,
      [dynamic args]) async {
    try {
      await channel.invokeMethod<void>(method, args);
    } on MissingPluginException {
      return;
    } on PlatformException catch (error) {
      throw PlatformFailure(
          error.code, error.message ?? 'Native operation failed');
    }
  }
}
