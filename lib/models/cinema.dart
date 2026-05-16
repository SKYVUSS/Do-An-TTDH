import 'package:latlong2/latlong.dart';

/// Model rạp chiếu phim với tọa độ GPS
class Cinema {
  final String name;
  final String address;
  final String city;
  final String district;
  final LatLng location;
  final List<String> timeSlots;
  final int roomCount;

  const Cinema({
    required this.name,
    required this.address,
    required this.city,
    required this.district,
    required this.location,
    required this.timeSlots,
    required this.roomCount,
  });
}

/// Danh sách rạp chiếu phim
const List<Cinema> cinemas = [
  // ── TP. Hồ Chí Minh ──
  Cinema(
    name: 'CGV Aeon Tân Phú',
    address: '30 Bờ Bao Tân Thắng, Sơn Kỳ, Tân Phú, TP.HCM',
    city: 'TP. Hồ Chí Minh',
    district: 'Tân Phú',
    location: LatLng(10.7909, 106.6283),
    timeSlots: [
      '09:10',
      '10:20',
      '11:30',
      '14:00',
      '15:15',
      '16:20',
      '18:50',
      '20:10',
      '22:30'
    ],
    roomCount: 7,
  ),
  Cinema(
    name: 'CGV Lý Chính Thắng',
    address: '3 Lý Chính Thắng, Võ Thị Sáu, Quận 3, TP.HCM',
    city: 'TP. Hồ Chí Minh',
    district: 'Quận 3',
    location: LatLng(10.7826, 106.6889),
    timeSlots: [
      '09:10',
      '11:30',
      '13:50',
      '16:10',
      '18:30',
      '20:50',
      '22:35',
      '23:10'
    ],
    roomCount: 7,
  ),
  Cinema(
    name: 'Beta Cinemas Giải Phóng',
    address: '142 Giải Phóng, Phương Liệt, Thanh Xuân, TP.HCM',
    city: 'TP. Hồ Chí Minh',
    district: 'Tân Bình',
    location: LatLng(10.7570, 106.6650),
    timeSlots: ['09:30', '11:45', '14:15', '16:45', '19:00', '21:30'],
    roomCount: 6,
  ),
  Cinema(
    name: 'Galaxy Nguyễn Du',
    address: '116 Nguyễn Du, Bến Thành, Quận 1, TP.HCM',
    city: 'TP. Hồ Chí Minh',
    district: 'Quận 1',
    location: LatLng(10.7769, 106.6980),
    timeSlots: ['10:00', '12:30', '15:00', '17:30', '20:00', '22:15'],
    roomCount: 6,
  ),
  Cinema(
    name: 'Lotte Cinema Gò Vấp',
    address: '242 Nguyễn Văn Lượng, P.17, Gò Vấp, TP.HCM',
    city: 'TP. Hồ Chí Minh',
    district: 'Gò Vấp',
    location: LatLng(10.8380, 106.6730),
    timeSlots: ['09:00', '11:15', '13:30', '15:45', '18:00', '20:30', '22:45'],
    roomCount: 7,
  ),

  // ── Hà Nội ──
  Cinema(
    name: 'CGV Vincom Bà Triệu',
    address: '191 Bà Triệu, Lê Đại Hành, Hai Bà Trưng, Hà Nội',
    city: 'Hà Nội',
    district: 'Hai Bà Trưng',
    location: LatLng(21.0138, 105.8479),
    timeSlots: ['09:15', '11:00', '13:30', '15:45', '18:00', '20:15', '22:30'],
    roomCount: 7,
  ),
  Cinema(
    name: 'CGV Aeon Mall Long Biên',
    address: 'Số 2 Cổ Linh, Long Biên, Hà Nội',
    city: 'Hà Nội',
    district: 'Long Biên',
    location: LatLng(21.0375, 105.8930),
    timeSlots: ['09:00', '10:30', '12:45', '15:00', '17:15', '19:30', '21:45'],
    roomCount: 7,
  ),
  Cinema(
    name: 'Lotte Cinema Hà Nội',
    address: '54 Liễu Giai, Ba Đình, Hà Nội',
    city: 'Hà Nội',
    district: 'Ba Đình',
    location: LatLng(21.0314, 105.8175),
    timeSlots: ['09:30', '11:45', '14:00', '16:15', '18:30', '20:45', '23:00'],
    roomCount: 6,
  ),
  Cinema(
    name: 'BHD Star Phạm Ngọc Thạch',
    address: '275 Phạm Ngọc Thạch, Đống Đa, Hà Nội',
    city: 'Hà Nội',
    district: 'Đống Đa',
    location: LatLng(21.0203, 105.8430),
    timeSlots: ['10:00', '12:15', '14:30', '16:45', '19:00', '21:15'],
    roomCount: 6,
  ),
  Cinema(
    name: 'Galaxy Mipec Long Biên',
    address: '02 Long Biên 1, Long Biên, Hà Nội',
    city: 'Hà Nội',
    district: 'Long Biên',
    location: LatLng(21.0420, 105.8760),
    timeSlots: ['09:45', '12:00', '14:15', '16:30', '18:45', '21:00', '22:30'],
    roomCount: 7,
  ),
  Cinema(
    name: 'Mega GS Cinemas Trần Duy Hưng',
    address: '75 Trần Duy Hưng, Cầu Giấy, Hà Nội',
    city: 'Hà Nội',
    district: 'Cầu Giấy',
    location: LatLng(21.0076, 105.7990),
    timeSlots: ['10:15', '12:30', '14:45', '17:00', '19:15', '21:30'],
    roomCount: 6,
  ),
];
