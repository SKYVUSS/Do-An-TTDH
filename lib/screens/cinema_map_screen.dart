import 'dart:convert';
import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:http/http.dart' as http;
import 'package:latlong2/latlong.dart';
import 'package:geolocator/geolocator.dart';
import '../models/cinema.dart';
import '../utils/constants.dart';

/// Màn hình bản đồ rạp chiếu phim
class CinemaMapScreen extends StatefulWidget {
  final String? highlightedCinema;

  const CinemaMapScreen({Key? key, this.highlightedCinema}) : super(key: key);

  @override
  State<CinemaMapScreen> createState() => _CinemaMapScreenState();
}

class _CinemaMapScreenState extends State<CinemaMapScreen> {
  final MapController _mapController = MapController();
  Position? _userPosition;
  Cinema? _selectedCinema;
  bool _loadingLocation = false;
  Cinema? _nearestCinema;
  String _selectedCity = 'Tất cả';

  // Route state
  List<LatLng> _routePoints = [];
  bool _routeLoading = false;
  Cinema? _routeTarget;
  String? _routeInfo;

  static const List<String> _cities = ['Tất cả', 'TP. Hồ Chí Minh', 'Hà Nội'];

  List<Cinema> get _filteredCinemas => _selectedCity == 'Tất cả'
      ? cinemas
      : cinemas.where((c) => c.city == _selectedCity).toList();

  @override
  void initState() {
    super.initState();
    if (widget.highlightedCinema != null) {
      _selectedCinema = cinemas.firstWhere(
        (c) => c.name == widget.highlightedCinema,
        orElse: () => cinemas.first,
      );
    }
    _getUserLocation();
  }

  Future<void> _getUserLocation() async {
    if (!mounted) return;
    setState(() => _loadingLocation = true);
    try {
      final serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (!serviceEnabled) {
        if (mounted) {
          setState(() => _loadingLocation = false);
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
                content: Text('Vui lòng bật GPS'),
                duration: Duration(seconds: 4)),
          );
        }
        return;
      }

      LocationPermission permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }
      if (permission == LocationPermission.deniedForever ||
          permission == LocationPermission.denied) {
        if (mounted) setState(() => _loadingLocation = false);
        return;
      }

      // Dùng LocationAccuracy.high để lấy GPS thật từ thiết bị
      Position? pos;
      try {
        pos = await Geolocator.getCurrentPosition(
          desiredAccuracy: LocationAccuracy.high,
          forceAndroidLocationManager: false,
          timeLimit: const Duration(seconds: 30),
        );
      } catch (_) {
        // Fallback: stream lấy vị trí đầu tiên
        try {
          pos = await Geolocator.getPositionStream(
            locationSettings: const LocationSettings(
              accuracy: LocationAccuracy.high,
            ),
          ).first.timeout(const Duration(seconds: 15));
        } catch (_) {}
      }

      if (!mounted) return;
      if (pos != null) {
        setState(() {
          _userPosition = pos;
          _loadingLocation = false;
          _nearestCinema = _findNearest(pos!);
        });
        _mapController.move(LatLng(pos.latitude, pos.longitude), 13.0);
      } else {
        // Fallback: dùng vị trí mặc định Nguyên Xá Nhổn khi không lấy được GPS (emulator)
        const defaultLat = 21.0535;
        const defaultLng = 105.7665;
        final fallbackPos = Position(
          latitude: defaultLat,
          longitude: defaultLng,
          timestamp: DateTime.now(),
          accuracy: 0,
          altitude: 0,
          altitudeAccuracy: 0,
          heading: 0,
          headingAccuracy: 0,
          speed: 0,
          speedAccuracy: 0,
        );
        setState(() {
          _userPosition = fallbackPos;
          _loadingLocation = false;
          _nearestCinema = _findNearest(fallbackPos);
        });
        _mapController.move(const LatLng(defaultLat, defaultLng), 13.0);
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
                content: Text('Dùng vị trí mặc định: Nguyên Xá Nhổn'),
                duration: Duration(seconds: 3)),
          );
        }
      }
    } catch (e) {
      if (mounted) setState(() => _loadingLocation = false);
    }
  }

  Cinema _findNearest(Position pos) {
    Cinema nearest = cinemas.first;
    double minDist = double.infinity;
    for (final c in cinemas) {
      final d = _distanceKm(pos.latitude, pos.longitude, c.location.latitude,
          c.location.longitude);
      if (d < minDist) {
        minDist = d;
        nearest = c;
      }
    }
    return nearest;
  }

  double _distanceKm(double lat1, double lon1, double lat2, double lon2) {
    const r = 6371.0;
    final dLat = _deg2rad(lat2 - lat1);
    final dLon = _deg2rad(lon2 - lon1);
    final a = sin(dLat / 2) * sin(dLat / 2) +
        cos(_deg2rad(lat1)) *
            cos(_deg2rad(lat2)) *
            sin(dLon / 2) *
            sin(dLon / 2);
    return r * 2 * atan2(sqrt(a), sqrt(1 - a));
  }

  double _deg2rad(double deg) => deg * pi / 180;

  String _formatDistance(Cinema cinema) {
    if (_userPosition == null) return '';
    final d = _distanceKm(
      _userPosition!.latitude,
      _userPosition!.longitude,
      cinema.location.latitude,
      cinema.location.longitude,
    );
    return d < 1
        ? '${(d * 1000).toStringAsFixed(0)}m'
        : '${d.toStringAsFixed(1)}km';
  }

  Future<void> _showRoute(Cinema cinema) async {
    if (_userPosition == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
            content: Text('Chưa xác định vị trí của bạn. Nhấn nút 📍 trước.')),
      );
      return;
    }
    setState(() {
      _routeLoading = true;
      _routeTarget = cinema;
      _routePoints = [];
      _routeInfo = null;
    });
    try {
      final uLat = _userPosition!.latitude;
      final uLng = _userPosition!.longitude;
      final cLat = cinema.location.latitude;
      final cLng = cinema.location.longitude;

      final uri = Uri.parse(
        'http://router.project-osrm.org/route/v1/driving/$uLng,$uLat;$cLng,$cLat?overview=full&geometries=geojson',
      );
      final response = await http.get(uri).timeout(const Duration(seconds: 15));
      if (response.statusCode != 200)
        throw Exception('OSRM error ${response.statusCode}');

      final data = jsonDecode(response.body);
      final route = data['routes'][0];
      final coords = route['geometry']['coordinates'] as List;
      final points = coords
          .map<LatLng>(
              (c) => LatLng((c[1] as num).toDouble(), (c[0] as num).toDouble()))
          .toList();

      final distKm = ((route['distance'] as num) / 1000).toStringAsFixed(1);
      final mins = ((route['duration'] as num) / 60).round();

      if (!mounted) return;
      setState(() {
        _routePoints = points;
        _routeLoading = false;
        _routeInfo = '${distKm}km • $mins phút lái xe';
      });

      // Zoom bản đồ để thấy toàn tuyến đường
      if (points.isNotEmpty) {
        final lats = points.map((p) => p.latitude).toList();
        final lngs = points.map((p) => p.longitude).toList();
        final bounds = LatLngBounds(
          LatLng(lats.reduce(min), lngs.reduce(min)),
          LatLng(lats.reduce(max), lngs.reduce(max)),
        );
        _mapController.fitBounds(
          bounds,
          options: const FitBoundsOptions(padding: EdgeInsets.all(60)),
        );
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _routeLoading = false;
          _routeTarget = null;
        });
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Không tải được đường đi: $e')),
        );
      }
    }
  }

  void _clearRoute() {
    setState(() {
      _routePoints = [];
      _routeTarget = null;
      _routeInfo = null;
    });
  }

  void _selectCinema(Cinema cinema) {
    setState(() => _selectedCinema = cinema);
    _mapController.move(cinema.location, 15.0);
  }

  @override
  Widget build(BuildContext context) {
    final center = _selectedCinema?.location ??
        (_userPosition != null
            ? LatLng(_userPosition!.latitude, _userPosition!.longitude)
            : const LatLng(10.7769, 106.7009));

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.primary,
        title: const Text('Bản đồ rạp chiếu phim'),
        actions: [
          if (_loadingLocation)
            const Padding(
              padding: EdgeInsets.all(16),
              child: SizedBox(
                width: 20,
                height: 20,
                child: CircularProgressIndicator(
                  color: AppColors.secondary,
                  strokeWidth: 2,
                ),
              ),
            )
          else
            IconButton(
              icon: const Icon(Icons.my_location, color: AppColors.secondary),
              tooltip: 'Vị trí của tôi',
              onPressed: _getUserLocation,
            ),
        ],
      ),
      body: Column(
        children: [
          // Bộ lọc thành phố
          Container(
            color: AppColors.primary,
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            child: Row(
              children: _cities.map((city) {
                final isActive = city == _selectedCity;
                return GestureDetector(
                  onTap: () {
                    setState(() {
                      _selectedCity = city;
                      _selectedCinema = null;
                      // Di chuyển bản đồ về trung tâm thành phố
                      if (city == 'Hà Nội') {
                        _mapController.move(
                            const LatLng(21.0245, 105.8412), 12.0);
                      } else if (city == 'TP. Hồ Chí Minh') {
                        _mapController.move(
                            const LatLng(10.7769, 106.7009), 12.0);
                      }
                    });
                  },
                  child: Container(
                    margin: const EdgeInsets.only(right: 8),
                    padding:
                        const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                    decoration: BoxDecoration(
                      color: isActive ? AppColors.secondary : AppColors.surface,
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(
                      city,
                      style: TextStyle(
                        color:
                            isActive ? Colors.white : AppColors.textSecondary,
                        fontWeight:
                            isActive ? FontWeight.bold : FontWeight.normal,
                        fontSize: 13,
                      ),
                    ),
                  ),
                );
              }).toList(),
            ),
          ),

          // Banner chỉ đường (khi đang có route)
          if (_routeTarget != null)
            Container(
              color: Colors.blue.shade700,
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
              child: Row(
                children: [
                  const Icon(Icons.directions, color: Colors.white, size: 18),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Đang chỉ đường đến ${_routeTarget!.name}',
                          style: const TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.bold,
                              fontSize: 13),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        if (_routeInfo != null)
                          Text(
                            _routeInfo!,
                            style: const TextStyle(
                                color: Colors.white70, fontSize: 11),
                          ),
                      ],
                    ),
                  ),
                  if (_routeLoading)
                    const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(
                          color: Colors.white, strokeWidth: 2),
                    )
                  else
                    IconButton(
                      icon: const Icon(Icons.close, color: Colors.white),
                      onPressed: _clearRoute,
                      padding: EdgeInsets.zero,
                      constraints: const BoxConstraints(),
                    ),
                ],
              ),
            ),

          // Rạp gần nhất
          if (_nearestCinema != null && _userPosition != null)
            Container(
              color: AppColors.secondary.withOpacity(0.15),
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
              child: Row(
                children: [
                  const Icon(Icons.near_me,
                      color: AppColors.secondary, size: 18),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Rạp gần bạn nhất',
                          style: TextStyle(
                            color: AppColors.textSecondary,
                            fontSize: 11,
                          ),
                        ),
                        Text(
                          '${_nearestCinema!.name} • ${_formatDistance(_nearestCinema!)}',
                          style: const TextStyle(
                            color: AppColors.secondary,
                            fontWeight: FontWeight.bold,
                            fontSize: 13,
                          ),
                        ),
                      ],
                    ),
                  ),
                  ElevatedButton.icon(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.secondary,
                      padding: const EdgeInsets.symmetric(
                          horizontal: 12, vertical: 8),
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(8)),
                    ),
                    onPressed: () => _showRoute(_nearestCinema!),
                    icon: const Icon(Icons.directions,
                        color: Colors.white, size: 16),
                    label: const Text('Chỉ đường',
                        style: TextStyle(color: Colors.white, fontSize: 12)),
                  ),
                ],
              ),
            ),

          // Bản đồ
          Expanded(
            flex: 3,
            child: FlutterMap(
              mapController: _mapController,
              options: MapOptions(
                initialCenter: center,
                initialZoom: 12.5,
              ),
              children: [
                TileLayer(
                  urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                  userAgentPackageName: 'com.example.bai_tap_lon_ung_dung',
                ),
                // Tuyến đường chỉ đường
                if (_routePoints.isNotEmpty)
                  PolylineLayer(
                    polylines: [
                      Polyline(
                        points: _routePoints,
                        strokeWidth: 5.0,
                        color: Colors.blue.shade600,
                      ),
                    ],
                  ),
                MarkerLayer(
                  markers: [
                    // Vị trí người dùng
                    if (_userPosition != null)
                      Marker(
                        point: LatLng(
                            _userPosition!.latitude, _userPosition!.longitude),
                        width: 50,
                        height: 50,
                        child: Stack(
                          alignment: Alignment.center,
                          children: [
                            Container(
                              width: 50,
                              height: 50,
                              decoration: BoxDecoration(
                                color: Colors.blue.withOpacity(0.25),
                                shape: BoxShape.circle,
                                border: Border.all(
                                    color: Colors.blue.shade300, width: 1.5),
                              ),
                            ),
                            Container(
                              width: 20,
                              height: 20,
                              decoration: BoxDecoration(
                                color: Colors.blue,
                                shape: BoxShape.circle,
                                border:
                                    Border.all(color: Colors.white, width: 2.5),
                                boxShadow: [
                                  BoxShadow(
                                      color: Colors.blue.withOpacity(0.4),
                                      blurRadius: 6)
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    // Các rạp
                    ..._filteredCinemas.map((cinema) {
                      final isSelected = _selectedCinema?.name == cinema.name;
                      final isNearest = _nearestCinema?.name == cinema.name;
                      return Marker(
                        point: cinema.location,
                        width: isSelected ? 52 : 44,
                        height: isSelected ? 52 : 44,
                        child: GestureDetector(
                          onTap: () => _selectCinema(cinema),
                          child: Container(
                            decoration: BoxDecoration(
                              color: isSelected
                                  ? AppColors.secondary
                                  : isNearest
                                      ? AppColors.secondary.withOpacity(0.7)
                                      : AppColors.surface,
                              shape: BoxShape.circle,
                              border: Border.all(
                                color: isSelected
                                    ? Colors.white
                                    : AppColors.secondary,
                                width: 2,
                              ),
                              boxShadow: [
                                BoxShadow(
                                  color: Colors.black.withOpacity(0.3),
                                  blurRadius: 4,
                                  offset: const Offset(0, 2),
                                ),
                              ],
                            ),
                            child: Icon(
                              Icons.movie,
                              color: isSelected
                                  ? Colors.white
                                  : AppColors.secondary,
                              size: isSelected ? 28 : 22,
                            ),
                          ),
                        ),
                      );
                    }),
                  ],
                ),
              ],
            ),
          ),

          // Danh sách rạp
          Expanded(
            flex: 2,
            child: ListView.builder(
              padding: const EdgeInsets.symmetric(vertical: 8),
              itemCount: _filteredCinemas.length,
              itemBuilder: (_, i) {
                final cinema = _filteredCinemas[i];
                final isSelected = _selectedCinema?.name == cinema.name;
                final isNearest = _nearestCinema?.name == cinema.name;
                final dist = _formatDistance(cinema);

                return GestureDetector(
                  onTap: () => _selectCinema(cinema),
                  child: Container(
                    margin:
                        const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                    padding: const EdgeInsets.symmetric(
                        horizontal: 14, vertical: 10),
                    decoration: BoxDecoration(
                      color: isSelected
                          ? AppColors.secondary.withOpacity(0.15)
                          : AppColors.surface,
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(
                        color: isSelected
                            ? AppColors.secondary
                            : Colors.transparent,
                        width: 1.5,
                      ),
                    ),
                    child: Row(
                      children: [
                        Icon(
                          Icons.movie_outlined,
                          color: isSelected
                              ? AppColors.secondary
                              : AppColors.textSecondary,
                          size: 22,
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Expanded(
                                    child: Text(
                                      cinema.name,
                                      style: TextStyle(
                                        color: isSelected
                                            ? AppColors.secondary
                                            : AppColors.textPrimary,
                                        fontWeight: FontWeight.bold,
                                        fontSize: 13,
                                      ),
                                    ),
                                  ),
                                  if (isNearest)
                                    Container(
                                      padding: const EdgeInsets.symmetric(
                                          horizontal: 6, vertical: 2),
                                      decoration: BoxDecoration(
                                        color: AppColors.secondary,
                                        borderRadius: BorderRadius.circular(4),
                                      ),
                                      child: const Text(
                                        'GẦN NHẤT',
                                        style: TextStyle(
                                            color: Colors.white,
                                            fontSize: 9,
                                            fontWeight: FontWeight.bold),
                                      ),
                                    ),
                                ],
                              ),
                              const SizedBox(height: 2),
                              Text(
                                cinema.address,
                                style: const TextStyle(
                                    color: AppColors.textSecondary,
                                    fontSize: 11),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                              if (_selectedCity == 'Tất cả')
                                Text(
                                  cinema.city,
                                  style: const TextStyle(
                                      color: AppColors.accentColor,
                                      fontSize: 11,
                                      fontWeight: FontWeight.w500),
                                ),
                              if (dist.isNotEmpty)
                                Text(
                                  'Cách bạn $dist',
                                  style: const TextStyle(
                                      color: AppColors.accentColor,
                                      fontSize: 11),
                                ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 8),
                        IconButton(
                          onPressed: () => _showRoute(cinema),
                          icon: Icon(
                            _routeTarget?.name == cinema.name
                                ? Icons.directions
                                : Icons.directions_outlined,
                            color: _routeTarget?.name == cinema.name
                                ? Colors.blue
                                : AppColors.secondary,
                          ),
                          tooltip: 'Chỉ đường',
                          padding: EdgeInsets.zero,
                          constraints: const BoxConstraints(),
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
