import 'dart:convert';
import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:http/http.dart' as http;
import 'package:latlong2/latlong.dart';
import 'package:geolocator/geolocator.dart';
import '../models/cinema.dart';
import '../utils/constants.dart';

// ─── Lớp tile bản đồ ───────────────────────────────────────────────────────
class _TileLayerDef {
  final String name;
  final String icon;
  final String urlTemplate;
  const _TileLayerDef(this.name, this.icon, this.urlTemplate);
}

const _tileLayers = [
  _TileLayerDef(
      'Đường phố', '🗺️', 'https://tile.openstreetmap.org/{z}/{x}/{y}.png'),
  _TileLayerDef(
      'Địa hình', '⛰️', 'https://tile.opentopomap.org/{z}/{x}/{y}.png'),
  _TileLayerDef(
      'HOT', '🔴', 'https://a.tile.openstreetmap.fr/hot/{z}/{x}/{y}.png'),
];

// ─── Màn hình bản đồ rạp chiếu phim ───────────────────────────────────────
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

  // ── GIS state ──
  int _tileLayerIndex = 0;
  double _radiusKm = 0; // 0 = tắt vùng đệm
  bool _showRadiusPanel = false;
  String _searchQuery = '';
  final TextEditingController _searchController = TextEditingController();
  double _currentZoom = 12.5;
  LatLng _mapCenter = const LatLng(10.7769, 106.7009);
  bool _showCoordinates = false;

  static const List<String> _cities = ['Tất cả', 'TP. Hồ Chí Minh', 'Hà Nội'];

  List<Cinema> get _filteredCinemas {
    var list = _selectedCity == 'Tất cả'
        ? List<Cinema>.from(cinemas)
        : cinemas.where((c) => c.city == _selectedCity).toList();

    // Tìm kiếm theo tên / quận / địa chỉ
    if (_searchQuery.isNotEmpty) {
      final q = _searchQuery.toLowerCase();
      list = list
          .where(
            (c) =>
                c.name.toLowerCase().contains(q) ||
                c.district.toLowerCase().contains(q) ||
                c.address.toLowerCase().contains(q),
          )
          .toList();
    }

    // Lọc theo vùng đệm (buffer)
    if (_radiusKm > 0 && _userPosition != null) {
      list = list
          .where((c) =>
              _distanceKm(
                _userPosition!.latitude,
                _userPosition!.longitude,
                c.location.latitude,
                c.location.longitude,
              ) <=
              _radiusKm)
          .toList();
    }

    return list;
  }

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

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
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
      if (response.statusCode != 200) {
        throw Exception('OSRM error ${response.statusCode}');
      }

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
        _mapController.fitCamera(
          CameraFit.bounds(
            bounds: bounds,
            padding: const EdgeInsets.all(60),
          ),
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

  // ── GIS helpers ───────────────────────────────────────────────────────────

  void _zoomIn() {
    final newZoom = (_currentZoom + 1).clamp(1.0, 19.0);
    _mapController.move(_mapCenter, newZoom);
  }

  void _zoomOut() {
    final newZoom = (_currentZoom - 1).clamp(1.0, 19.0);
    _mapController.move(_mapCenter, newZoom);
  }

  /// Thanh tỉ lệ bản đồ (scale bar)
  Widget _buildScaleBar() {
    const barPx = 100.0;
    final metersPerPx = 156543.03392 *
        cos(_mapCenter.latitude * pi / 180) /
        pow(2, _currentZoom);
    final meters = metersPerPx * barPx;
    final label = meters >= 1000
        ? '${(meters / 1000).toStringAsFixed(1)} km'
        : '${meters.toStringAsFixed(0)} m';

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.85),
        borderRadius: BorderRadius.circular(4),
        border: Border.all(color: Colors.black54),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Text(label,
              style: const TextStyle(fontSize: 10, color: Colors.black87)),
          Container(
            width: barPx,
            height: 4,
            decoration: const BoxDecoration(
              border: Border(
                left: BorderSide(color: Colors.black87, width: 2),
                right: BorderSide(color: Colors.black87, width: 2),
                bottom: BorderSide(color: Colors.black87, width: 2),
              ),
            ),
          ),
        ],
      ),
    );
  }

  /// Hiển thị bottom sheet chọn lớp bản đồ
  void _showLayerPicker() {
    showModalBottomSheet(
      context: context,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
      ),
      builder: (_) => Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Chọn lớp bản đồ',
                style: TextStyle(
                    color: AppColors.textPrimary,
                    fontWeight: FontWeight.bold,
                    fontSize: 16)),
            const SizedBox(height: 12),
            ..._tileLayers.asMap().entries.map((e) {
              final idx = e.key;
              final tl = e.value;
              return ListTile(
                leading: Text(tl.icon, style: const TextStyle(fontSize: 22)),
                title: Text(tl.name,
                    style: const TextStyle(color: AppColors.textPrimary)),
                trailing: _tileLayerIndex == idx
                    ? const Icon(Icons.check_circle, color: AppColors.secondary)
                    : null,
                onTap: () {
                  setState(() => _tileLayerIndex = idx);
                  Navigator.pop(context);
                },
              );
            }),
          ],
        ),
      ),
    );
  }

  /// Hiển thị bottom sheet chi tiết rạp
  void _showCinemaDetail(Cinema cinema) {
    final dist = _formatDistance(cinema);
    showModalBottomSheet(
      context: context,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
      ),
      isScrollControlled: true,
      builder: (_) => DraggableScrollableSheet(
        initialChildSize: 0.45,
        minChildSize: 0.3,
        maxChildSize: 0.8,
        expand: false,
        builder: (_, ctrl) => SingleChildScrollView(
          controller: ctrl,
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: AppColors.textSecondary.withOpacity(0.4),
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Row(children: [
                const Icon(Icons.movie, color: AppColors.secondary, size: 24),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(cinema.name,
                      style: const TextStyle(
                          color: AppColors.textPrimary,
                          fontWeight: FontWeight.bold,
                          fontSize: 16)),
                ),
              ]),
              const SizedBox(height: 8),
              Row(children: [
                const Icon(Icons.location_on,
                    color: AppColors.textSecondary, size: 16),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(cinema.address,
                      style: const TextStyle(
                          color: AppColors.textSecondary, fontSize: 13)),
                ),
              ]),
              const SizedBox(height: 4),
              Row(children: [
                const Icon(Icons.location_city,
                    color: AppColors.textSecondary, size: 16),
                const SizedBox(width: 6),
                Text('${cinema.district}, ${cinema.city}',
                    style: const TextStyle(
                        color: AppColors.textSecondary, fontSize: 13)),
              ]),
              if (dist.isNotEmpty) ...[
                const SizedBox(height: 4),
                Row(children: [
                  const Icon(Icons.social_distance,
                      color: AppColors.accentColor, size: 16),
                  const SizedBox(width: 6),
                  Text('Cách bạn $dist',
                      style: const TextStyle(
                          color: AppColors.accentColor, fontSize: 13)),
                ]),
              ],
              const Divider(height: 24, color: AppColors.surface),
              // Tọa độ GPS
              Row(children: [
                const Icon(Icons.gps_fixed,
                    color: AppColors.textSecondary, size: 16),
                const SizedBox(width: 6),
                Text(
                  '${cinema.location.latitude.toStringAsFixed(5)}, ${cinema.location.longitude.toStringAsFixed(5)}',
                  style: const TextStyle(
                      color: AppColors.textSecondary,
                      fontSize: 12,
                      fontFamily: 'monospace'),
                ),
              ]),
              const SizedBox(height: 12),
              // Số phòng chiếu
              Row(children: [
                const Icon(Icons.meeting_room,
                    color: AppColors.secondary, size: 16),
                const SizedBox(width: 6),
                Text('${cinema.roomCount} phòng chiếu',
                    style: const TextStyle(
                        color: AppColors.textPrimary, fontSize: 13)),
              ]),
              const SizedBox(height: 12),
              // Suất chiếu
              const Text('Suất chiếu hôm nay:',
                  style: TextStyle(
                      color: AppColors.textPrimary,
                      fontWeight: FontWeight.bold,
                      fontSize: 13)),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 6,
                children: cinema.timeSlots
                    .map((t) => Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 10, vertical: 5),
                          decoration: BoxDecoration(
                            color: AppColors.secondary.withOpacity(0.15),
                            borderRadius: BorderRadius.circular(6),
                            border: Border.all(
                                color: AppColors.secondary.withOpacity(0.4)),
                          ),
                          child: Text(t,
                              style: const TextStyle(
                                  color: AppColors.secondary,
                                  fontSize: 12,
                                  fontWeight: FontWeight.w600)),
                        ))
                    .toList(),
              ),
              const SizedBox(height: 20),
              Row(children: [
                Expanded(
                  child: ElevatedButton.icon(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.blue.shade700,
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(8)),
                    ),
                    onPressed: () {
                      Navigator.pop(context);
                      _showRoute(cinema);
                    },
                    icon: const Icon(Icons.directions, color: Colors.white),
                    label: const Text('Chỉ đường',
                        style: TextStyle(color: Colors.white)),
                  ),
                ),
              ]),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final initialCenter = _selectedCinema?.location ??
        (_userPosition != null
            ? LatLng(_userPosition!.latitude, _userPosition!.longitude)
            : const LatLng(10.7769, 106.7009));

    final tl = _tileLayers[_tileLayerIndex];

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.primary,
        title: const Text('Bản đồ rạp chiếu phim'),
        actions: [
          // Chọn lớp bản đồ
          IconButton(
            icon: const Icon(Icons.layers, color: AppColors.secondary),
            tooltip: 'Lớp bản đồ',
            onPressed: _showLayerPicker,
          ),
          if (_loadingLocation)
            const Padding(
              padding: EdgeInsets.all(16),
              child: SizedBox(
                  width: 20,
                  height: 20,
                  child: CircularProgressIndicator(
                      color: AppColors.secondary, strokeWidth: 2)),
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
          // ── Thanh tìm kiếm ──────────────────────────────────────────────
          Container(
            color: AppColors.primary,
            padding: const EdgeInsets.fromLTRB(12, 0, 12, 8),
            child: TextField(
              controller: _searchController,
              style:
                  const TextStyle(color: AppColors.textPrimary, fontSize: 13),
              decoration: InputDecoration(
                hintText: 'Tìm kiếm rạp theo tên, quận...',
                hintStyle: const TextStyle(
                    color: AppColors.textSecondary, fontSize: 13),
                prefixIcon:
                    const Icon(Icons.search, color: AppColors.textSecondary),
                suffixIcon: _searchQuery.isNotEmpty
                    ? IconButton(
                        icon: const Icon(Icons.clear,
                            color: AppColors.textSecondary),
                        onPressed: () {
                          _searchController.clear();
                          setState(() => _searchQuery = '');
                        },
                      )
                    : null,
                filled: true,
                fillColor: AppColors.surface,
                contentPadding: const EdgeInsets.symmetric(vertical: 8),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(10),
                  borderSide: BorderSide.none,
                ),
              ),
              onChanged: (v) => setState(() => _searchQuery = v),
            ),
          ),

          // ── Bộ lọc thành phố + nút GIS ──────────────────────────────────
          Container(
            color: AppColors.primary,
            padding: const EdgeInsets.fromLTRB(12, 4, 12, 8),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // ── Dòng 1: Chip thành phố ──────────────────────────────
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: [
                      ..._cities.map((city) {
                        final isActive = city == _selectedCity;
                        return GestureDetector(
                          onTap: () {
                            setState(() {
                              _selectedCity = city;
                              _selectedCinema = null;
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
                            margin: const EdgeInsets.only(right: 6),
                            padding: const EdgeInsets.symmetric(
                                horizontal: 12, vertical: 5),
                            decoration: BoxDecoration(
                              color: isActive
                                  ? AppColors.secondary
                                  : AppColors.surface,
                              borderRadius: BorderRadius.circular(20),
                            ),
                            child: Text(city,
                                style: TextStyle(
                                  color: isActive
                                      ? Colors.white
                                      : AppColors.textSecondary,
                                  fontWeight: isActive
                                      ? FontWeight.bold
                                      : FontWeight.normal,
                                  fontSize: 12,
                                )),
                          ),
                        );
                      }),
                    ],
                  ),
                ),
                const SizedBox(height: 8),
                // ── Dòng 2: Nút GIS (Vùng đệm | Tọa độ) ───────────────
                Row(
                  children: [
                    // Nút vùng đệm
                    GestureDetector(
                      onTap: () =>
                          setState(() => _showRadiusPanel = !_showRadiusPanel),
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 12, vertical: 6),
                        decoration: BoxDecoration(
                          color:
                              _radiusKm > 0 ? Colors.orange : AppColors.surface,
                          borderRadius: BorderRadius.circular(20),
                          border: _radiusKm == 0
                              ? Border.all(
                                  color: Colors.orange.withOpacity(0.5),
                                  width: 1)
                              : null,
                        ),
                        child: Row(mainAxisSize: MainAxisSize.min, children: [
                          Icon(Icons.radio_button_checked,
                              size: 14,
                              color:
                                  _radiusKm > 0 ? Colors.white : Colors.orange),
                          const SizedBox(width: 5),
                          Text(
                            _radiusKm > 0
                                ? 'Bán kính ${_radiusKm.toStringAsFixed(0)} km'
                                : 'Vùng đệm',
                            style: TextStyle(
                              color:
                                  _radiusKm > 0 ? Colors.white : Colors.orange,
                              fontSize: 12,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ]),
                      ),
                    ),
                    const Spacer(),
                    // Nút tọa độ
                    GestureDetector(
                      onTap: () =>
                          setState(() => _showCoordinates = !_showCoordinates),
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 12, vertical: 6),
                        decoration: BoxDecoration(
                          color: _showCoordinates
                              ? Colors.teal
                              : AppColors.surface,
                          borderRadius: BorderRadius.circular(20),
                          border: !_showCoordinates
                              ? Border.all(
                                  color: Colors.teal.withOpacity(0.5), width: 1)
                              : null,
                        ),
                        child: Row(mainAxisSize: MainAxisSize.min, children: [
                          Icon(Icons.gps_fixed,
                              size: 14,
                              color: _showCoordinates
                                  ? Colors.white
                                  : Colors.teal),
                          const SizedBox(width: 5),
                          Text('Tọa độ',
                              style: TextStyle(
                                color: _showCoordinates
                                    ? Colors.white
                                    : Colors.teal,
                                fontSize: 12,
                                fontWeight: FontWeight.w500,
                              )),
                        ]),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),

          // ── Slider vùng đệm ──────────────────────────────────────────────
          if (_showRadiusPanel)
            Container(
              color: AppColors.surface,
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              child: Row(children: [
                const Icon(Icons.radio_button_checked,
                    color: Colors.orange, size: 18),
                const SizedBox(width: 8),
                const Text('Bán kính:',
                    style:
                        TextStyle(color: AppColors.textPrimary, fontSize: 13)),
                Expanded(
                  child: Slider(
                    value: _radiusKm,
                    min: 0,
                    max: 20,
                    divisions: 20,
                    activeColor: Colors.orange,
                    label: _radiusKm == 0
                        ? 'Tắt'
                        : '${_radiusKm.toStringAsFixed(0)} km',
                    onChanged: (v) => setState(() => _radiusKm = v),
                  ),
                ),
                SizedBox(
                  width: 52,
                  child: Text(
                    _radiusKm == 0
                        ? 'Tắt'
                        : '${_radiusKm.toStringAsFixed(0)} km',
                    style: const TextStyle(
                        color: Colors.orange,
                        fontSize: 12,
                        fontWeight: FontWeight.bold),
                    textAlign: TextAlign.right,
                  ),
                ),
              ]),
            ),

          // ── Banner chỉ đường ─────────────────────────────────────────────
          if (_routeTarget != null)
            Container(
              color: Colors.blue.shade700,
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
              child: Row(children: [
                const Icon(Icons.directions, color: Colors.white, size: 18),
                const SizedBox(width: 8),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Đang chỉ đường đến ${_routeTarget!.name}',
                          style: const TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.bold,
                              fontSize: 13),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis),
                      if (_routeInfo != null)
                        Text(_routeInfo!,
                            style: const TextStyle(
                                color: Colors.white70, fontSize: 11)),
                    ],
                  ),
                ),
                if (_routeLoading)
                  const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(
                          color: Colors.white, strokeWidth: 2))
                else
                  IconButton(
                    icon: const Icon(Icons.close, color: Colors.white),
                    onPressed: _clearRoute,
                    padding: EdgeInsets.zero,
                    constraints: const BoxConstraints(),
                  ),
              ]),
            ),

          // ── Banner rạp gần nhất ──────────────────────────────────────────
          if (_nearestCinema != null && _userPosition != null && _radiusKm == 0)
            Container(
              color: AppColors.secondary.withOpacity(0.15),
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              child: Row(children: [
                const Icon(Icons.near_me, color: AppColors.secondary, size: 18),
                const SizedBox(width: 8),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text('Rạp gần bạn nhất',
                          style: TextStyle(
                              color: AppColors.textSecondary, fontSize: 11)),
                      Text(
                          '${_nearestCinema!.name} • ${_formatDistance(_nearestCinema!)}',
                          style: const TextStyle(
                              color: AppColors.secondary,
                              fontWeight: FontWeight.bold,
                              fontSize: 13)),
                    ],
                  ),
                ),
                ElevatedButton.icon(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.secondary,
                    padding:
                        const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(8)),
                  ),
                  onPressed: () => _showRoute(_nearestCinema!),
                  icon: const Icon(Icons.directions,
                      color: Colors.white, size: 16),
                  label: const Text('Chỉ đường',
                      style: TextStyle(color: Colors.white, fontSize: 12)),
                ),
              ]),
            ),

          // ── Bản đồ ──────────────────────────────────────────────────────
          Expanded(
            flex: 3,
            child: Stack(
              children: [
                FlutterMap(
                  mapController: _mapController,
                  options: MapOptions(
                    initialCenter: initialCenter,
                    initialZoom: 12.5,
                    onPositionChanged: (pos, _) {
                      if (pos.center != null) {
                        setState(() {
                          _mapCenter = pos.center!;
                          _currentZoom = pos.zoom ?? _currentZoom;
                        });
                      }
                    },
                  ),
                  children: [
                    TileLayer(
                      urlTemplate: tl.urlTemplate,
                      userAgentPackageName: 'com.example.bai_tap_lon_ung_dung',
                    ),

                    // Vùng đệm (buffer circle)
                    if (_radiusKm > 0 && _userPosition != null)
                      CircleLayer(
                        circles: [
                          CircleMarker(
                            point: LatLng(_userPosition!.latitude,
                                _userPosition!.longitude),
                            radius: _radiusKm * 1000,
                            useRadiusInMeter: true,
                            color: Colors.orange.withOpacity(0.15),
                            borderColor: Colors.orange,
                            borderStrokeWidth: 2,
                          ),
                        ],
                      ),

                    // Tuyến đường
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
                            point: LatLng(_userPosition!.latitude,
                                _userPosition!.longitude),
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
                                        color: Colors.blue.shade300,
                                        width: 1.5),
                                  ),
                                ),
                                Container(
                                  width: 20,
                                  height: 20,
                                  decoration: BoxDecoration(
                                    color: Colors.blue,
                                    shape: BoxShape.circle,
                                    border: Border.all(
                                        color: Colors.white, width: 2.5),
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
                          final isSelected =
                              _selectedCinema?.name == cinema.name;
                          final isNearest = _nearestCinema?.name == cinema.name;
                          return Marker(
                            point: cinema.location,
                            width: isSelected ? 52 : 44,
                            height: isSelected ? 52 : 44,
                            child: GestureDetector(
                              onTap: () {
                                _selectCinema(cinema);
                                _showCinemaDetail(cinema);
                              },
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

                // ── Zoom controls ──────────────────────────────────────────
                Positioned(
                  right: 10,
                  bottom: 80,
                  child: Column(
                    children: [
                      _mapBtn(
                          icon: Icons.add, onTap: _zoomIn, tooltip: 'Phóng to'),
                      const SizedBox(height: 4),
                      _mapBtn(
                          icon: Icons.remove,
                          onTap: _zoomOut,
                          tooltip: 'Thu nhỏ'),
                    ],
                  ),
                ),

                // ── Thanh tỉ lệ ────────────────────────────────────────────
                Positioned(
                  left: 10,
                  bottom: 10,
                  child: _buildScaleBar(),
                ),

                // ── Tọa độ tâm bản đồ ─────────────────────────────────────
                if (_showCoordinates)
                  Positioned(
                    right: 10,
                    top: 10,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 8, vertical: 6),
                      decoration: BoxDecoration(
                        color: Colors.teal.withOpacity(0.9),
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            'Lat: ${_mapCenter.latitude.toStringAsFixed(5)}',
                            style: const TextStyle(
                                color: Colors.white,
                                fontSize: 11,
                                fontFamily: 'monospace'),
                          ),
                          Text(
                            'Lng: ${_mapCenter.longitude.toStringAsFixed(5)}',
                            style: const TextStyle(
                                color: Colors.white,
                                fontSize: 11,
                                fontFamily: 'monospace'),
                          ),
                          Text(
                            'Zoom: ${_currentZoom.toStringAsFixed(1)}',
                            style: const TextStyle(
                                color: Colors.white70,
                                fontSize: 10,
                                fontFamily: 'monospace'),
                          ),
                        ],
                      ),
                    ),
                  ),

                // ── Nhãn lớp bản đồ hiện tại ──────────────────────────────
                Positioned(
                  left: 10,
                  top: 10,
                  child: Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                    decoration: BoxDecoration(
                      color: Colors.black.withOpacity(0.6),
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: Text(
                      '${tl.icon} ${tl.name}',
                      style: const TextStyle(color: Colors.white, fontSize: 11),
                    ),
                  ),
                ),

                // ── Số rạp tìm được (khi tìm kiếm / vùng đệm) ────────────
                if (_searchQuery.isNotEmpty || _radiusKm > 0)
                  Positioned(
                    left: 10,
                    bottom: 56,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 8, vertical: 4),
                      decoration: BoxDecoration(
                        color: AppColors.secondary.withOpacity(0.9),
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: Text(
                        'Tìm thấy: ${_filteredCinemas.length} rạp',
                        style: const TextStyle(
                            color: Colors.white,
                            fontSize: 11,
                            fontWeight: FontWeight.bold),
                      ),
                    ),
                  ),
              ],
            ),
          ),

          // ── Danh sách rạp ────────────────────────────────────────────────
          Expanded(
            flex: 2,
            child: _filteredCinemas.isEmpty
                ? Center(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(Icons.search_off,
                            color: AppColors.textSecondary, size: 40),
                        const SizedBox(height: 8),
                        Text(
                          _radiusKm > 0
                              ? 'Không có rạp trong vòng ${_radiusKm.toStringAsFixed(0)}km'
                              : 'Không tìm thấy rạp',
                          style: const TextStyle(
                              color: AppColors.textSecondary, fontSize: 13),
                        ),
                      ],
                    ),
                  )
                : ListView.builder(
                    padding: const EdgeInsets.symmetric(vertical: 8),
                    itemCount: _filteredCinemas.length,
                    itemBuilder: (_, i) {
                      final cinema = _filteredCinemas[i];
                      final isSelected = _selectedCinema?.name == cinema.name;
                      final isNearest = _nearestCinema?.name == cinema.name;
                      final dist = _formatDistance(cinema);

                      return GestureDetector(
                        onTap: () {
                          _selectCinema(cinema);
                          _showCinemaDetail(cinema);
                        },
                        child: Container(
                          margin: const EdgeInsets.symmetric(
                              horizontal: 12, vertical: 4),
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
                          child: Row(children: [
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
                                  Row(children: [
                                    Expanded(
                                      child: Text(cinema.name,
                                          style: TextStyle(
                                            color: isSelected
                                                ? AppColors.secondary
                                                : AppColors.textPrimary,
                                            fontWeight: FontWeight.bold,
                                            fontSize: 13,
                                          )),
                                    ),
                                    if (isNearest)
                                      Container(
                                        padding: const EdgeInsets.symmetric(
                                            horizontal: 6, vertical: 2),
                                        decoration: BoxDecoration(
                                          color: AppColors.secondary,
                                          borderRadius:
                                              BorderRadius.circular(4),
                                        ),
                                        child: const Text('GẦN NHẤT',
                                            style: TextStyle(
                                                color: Colors.white,
                                                fontSize: 9,
                                                fontWeight: FontWeight.bold)),
                                      ),
                                  ]),
                                  const SizedBox(height: 2),
                                  Text(cinema.address,
                                      style: const TextStyle(
                                          color: AppColors.textSecondary,
                                          fontSize: 11),
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis),
                                  Row(children: [
                                    if (_selectedCity == 'Tất cả')
                                      Text('${cinema.city} • ',
                                          style: const TextStyle(
                                              color: AppColors.accentColor,
                                              fontSize: 11,
                                              fontWeight: FontWeight.w500)),
                                    Text('${cinema.roomCount} phòng',
                                        style: const TextStyle(
                                            color: AppColors.textSecondary,
                                            fontSize: 11)),
                                    if (dist.isNotEmpty)
                                      Text(' • $dist',
                                          style: const TextStyle(
                                              color: AppColors.accentColor,
                                              fontSize: 11)),
                                  ]),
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
                          ]),
                        ),
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }

  Widget _mapBtn(
      {required IconData icon,
      required VoidCallback onTap,
      required String tooltip}) {
    return Tooltip(
      message: tooltip,
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          width: 36,
          height: 36,
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(6),
            boxShadow: [
              BoxShadow(color: Colors.black.withOpacity(0.2), blurRadius: 4)
            ],
          ),
          child: Icon(icon, size: 20, color: Colors.black87),
        ),
      ),
    );
  }
}
