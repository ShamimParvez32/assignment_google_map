import 'dart:async';
import 'package:flutter/material.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:geolocator/geolocator.dart';

void main() {
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Real-Time Location Tracker',
      theme: ThemeData(colorScheme: ColorScheme.fromSeed(seedColor: Colors.blue)),
      home: const RealTimeLocationTracker(),
    );
  }
}

class RealTimeLocationTracker extends StatefulWidget {
  const RealTimeLocationTracker({super.key});

  @override
  State<RealTimeLocationTracker> createState() => _RealTimeLocationTrackerState();
}

class _RealTimeLocationTrackerState extends State<RealTimeLocationTracker> {
  GoogleMapController? _mapController;
  final Set<Marker> _markers = {};
  final Set<Polyline> _polylines = {};
  final List<LatLng> _polylinePoints = [];
  Timer? _timer;
  LatLng? _lastLatLng;
  static const LatLng _fallback = LatLng(23.777176, 90.399452);

  @override
  void initState() {
    super.initState();
    _initialize();
  }


  Future<void> _initialize() async {
    final serviceEnabled = await Geolocator.isLocationServiceEnabled();
    if (!serviceEnabled) {
      await Geolocator.openLocationSettings();
    }
    var permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
    }
    if (permission == LocationPermission.deniedForever || permission == LocationPermission.denied) {
      return;
    }
    final pos = await Geolocator.getCurrentPosition(desiredAccuracy: LocationAccuracy.high);
    final latLng = LatLng(pos.latitude, pos.longitude);
    _updateMarker(latLng);
    _appendPolyline(latLng);
    _animateCamera(latLng);
    _lastLatLng = latLng;
    _timer = Timer.periodic(const Duration(seconds: 10), (_) => _tick());
  }


  Future<void> _tick() async {
    final pos = await Geolocator.getCurrentPosition(desiredAccuracy: LocationAccuracy.best);
    final latLng = LatLng(pos.latitude, pos.longitude);
    _updateMarker(latLng);
    _appendPolyline(latLng);
    _animateCamera(latLng);
    _lastLatLng = latLng;
  }


  void _updateMarker(LatLng latLng) {
    final marker = Marker(
      markerId: const MarkerId('me'),
      position: latLng,
      infoWindow: InfoWindow(title: 'My Current Location', snippet: '${latLng.latitude},${latLng.longitude}'),
    );
    setState(() {
      _markers
        ..removeWhere((m) => m.markerId == const MarkerId('me'))
        ..add(marker);
    });
  }


  void _appendPolyline(LatLng latLng) {
    if (_polylinePoints.isEmpty) {
      _polylinePoints.add(latLng);
    } else {
      if (_lastLatLng != null) {
        _polylinePoints.add(latLng);
      }
    }
    final polyline = Polyline(
      polylineId: const PolylineId('route'),
      points: List<LatLng>.from(_polylinePoints),
      color: Colors.blue,
      width: 5,
    );
    setState(() {
      _polylines
        ..removeWhere((p) => p.polylineId == const PolylineId('route'))
        ..add(polyline);
    });
  }


  Future<void> _animateCamera(LatLng latLng) async {
    await _mapController?.animateCamera(
      CameraUpdate.newCameraPosition(CameraPosition(target: latLng, zoom: 17)),
    );
  }



  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Real-Time Location Tracker')),
      body: GoogleMap(
        initialCameraPosition: const CameraPosition(target: _fallback, zoom: 14),
        onMapCreated: (c) => _mapController = c,
        markers: _markers,
        polylines: _polylines,
        myLocationEnabled: true,
        myLocationButtonEnabled: true,
        compassEnabled: true,
      ),
    );
  }

  @override
  void dispose() {
    _timer?.cancel();
    _mapController?.dispose();
    super.dispose();
  }
}
