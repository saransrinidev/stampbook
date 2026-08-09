import 'dart:async';

import 'package:flutter/services.dart';
import 'package:geocoding/geocoding.dart';
import 'package:geolocator/geolocator.dart';

import '../models/stamp.dart';

class LocationService {
  static const Duration _fixTimeout = Duration(seconds: 20);

  Future<Stamp> captureCurrentCountry() async {
    final isEnabled = await Geolocator.isLocationServiceEnabled();
    if (!isEnabled) {
      throw const LocationException('Turn on location services to capture a stamp.');
    }

    var permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
    }
    if (permission == LocationPermission.denied) {
      throw const LocationException('Location permission was not granted.');
    }
    if (permission == LocationPermission.deniedForever) {
      throw const LocationException(
        'Location permission is permanently denied. Enable it in Settings.',
      );
    }

    final Position position;
    try {
      position = await Geolocator.getCurrentPosition(
        locationSettings: LocationSettings(
          accuracy: LocationAccuracy.high,
          timeLimit: _fixTimeout,
        ),
      );
    } on TimeoutException {
      throw const LocationException(
        'Could not get your location. Try again in a moment.',
      );
    } on LocationServiceDisabledException {
      throw const LocationException('Turn on location services to capture a stamp.');
    } on PermissionDeniedException {
      throw const LocationException('Location permission was not granted.');
    }

    final List<Placemark> places;
    try {
      places = await placemarkFromCoordinates(
        position.latitude,
        position.longitude,
      );
    } on PlatformException {
      throw const LocationException('Could not determine your country.');
    }

    if (places.isEmpty || (places.first.country?.isEmpty ?? true)) {
      throw const LocationException('We could not determine your country.');
    }

    final place = places.first;
    return Stamp(
      country: place.country!,
      city: place.locality?.isNotEmpty == true ? place.locality : null,
      region: place.subAdministrativeArea?.isNotEmpty == true
          ? place.subAdministrativeArea
          : (place.administrativeArea?.isNotEmpty == true
              ? place.administrativeArea
              : null),
      countryCode: place.isoCountryCode?.isNotEmpty == true
          ? place.isoCountryCode
          : null,
      latitude: position.latitude,
      longitude: position.longitude,
      capturedAt: DateTime.now(),
    );
  }
}

class LocationException implements Exception {
  const LocationException(this.message);

  final String message;

  @override
  String toString() => message;
}
