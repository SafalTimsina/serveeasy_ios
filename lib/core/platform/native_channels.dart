import 'dart:async';
import 'package:flutter/services.dart';
import 'package:serveeasy_ios/core/error/failures.dart';

class NativeChannels {
  static const _keychain = MethodChannel('serveeasy/keychain');
  static const _location = MethodChannel('serveeasy/location');
  static const _locationEvents = EventChannel('serveeasy/location/events');
  static const _push = EventChannel('serveeasy/push');
  static const _pushActions = MethodChannel('serveeasy/push');
  static const _deepLinks = EventChannel('serveeasy/deep_links');

  Future<void> saveToken(String token) =>
      _invokeKeychain('saveToken', {'token': token});
  Future<String?> readToken() async =>
      (await _keychain.invokeMethod<Object?>('readToken')) as String?;
  Future<void> deleteToken() => _invokeKeychain('deleteToken');

  Future<Map<String, double>> currentLocation() async {
    final value =
        await _location.invokeMapMethod<Object?, Object?>('currentLocation');
    if (value == null)
      throw const PlatformFailure(
          'LOCATION_UNAVAILABLE', 'Location unavailable');
    return {
      'latitude': (value['latitude'] as num).toDouble(),
      'longitude': (value['longitude'] as num).toDouble()
    };
  }

  Stream<Map<String, double>> locationUpdates() =>
      _locationEvents.receiveBroadcastStream().map((event) {
        final value = Map<Object?, Object?>.from(event as Map);
        return {
          'latitude': (value['latitude'] as num).toDouble(),
          'longitude': (value['longitude'] as num).toDouble()
        };
      });

  Stream<Map<String, dynamic>> pushNotifications() => _push
      .receiveBroadcastStream()
      .map((event) => Map<String, dynamic>.from(event as Map));

  Stream<String> deepLinks() =>
      _deepLinks.receiveBroadcastStream().map((event) => event.toString());

  Future<void> requestNotificationPermission() =>
      _invoke(_pushActions, 'requestPermission');

  Future<void> requestLocationPermission() =>
      _invoke(_location, 'requestPermission');
  Future<void> stopLocationUpdates() => _invoke(_location, 'stopUpdates');

  Future<void> _invokeKeychain(String method, [dynamic args]) =>
      _invoke(_keychain, method, args);
  Future<void> _invoke(MethodChannel channel, String method,
      [dynamic args]) async {
    try {
      await channel.invokeMethod<void>(method, args);
    } on PlatformException catch (error) {
      throw PlatformFailure(
          error.code, error.message ?? 'Native operation failed');
    }
  }
}
