import 'package:flutter/material.dart';
import '../services/api_service.dart';
import 'login_screen.dart';
import 'qr_scanner_screen.dart';
import 'package:faculty_monitoring/models/user.dart';

class FacultyDashboard extends StatefulWidget {
  final User user;

  const FacultyDashboard({Key? key, required this.user}) : super(key: key);

  @override
  _FacultyDashboardState createState() => _FacultyDashboardState();
}

class _FacultyDashboardState extends State<FacultyDashboard> {
  List<dynamic> _rooms = [];
  List<dynamic> _attendance = [];
  List<dynamic> _schedules = [];
  bool _isLoading = true;
  bool _isScanLoading = false;
  String? _lastScanResult;

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  void _loadData() async {
    setState(() => _isLoading = true);
    try {
      final rooms = await ApiService.getAvailableRooms();
      final attendance = await ApiService.getAttendance();
      final schedules = await ApiService.getFacultySchedules();
      if (!mounted) return;
      setState(() {
        _rooms = rooms;
        _attendance = attendance;
        _schedules = schedules;
        _isLoading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => _isLoading = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
              'Failed to load data: ${e.toString().replaceAll('Exception: ', '')}'),
          backgroundColor: Colors.red.shade700,
        ),
      );
    }
  }

  void _submitRoomId(String roomId) async {
    if (roomId.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please enter or scan a Room ID')),
      );
      return;
    }

    setState(() => _isScanLoading = true);
    try {
      final result = await ApiService.scanQr(roomId.trim());
      if (!mounted) return;
      setState(() {
        _isScanLoading = false;
        _lastScanResult =
            result['message']?.toString() ?? 'Check-in/out successful';
      });
      _showSuccessDialog(result);
      _loadData();
    } catch (e) {
      if (!mounted) return;
      setState(() => _isScanLoading = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
              'Failed: ${e.toString().replaceAll('Exception: ', '')}'),
          backgroundColor: Colors.red.shade700,
        ),
      );
    }
  }

  void _showSuccessDialog(Map<String, dynamic> result) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        shape:
        RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: Colors.green.shade50,
                shape: BoxShape.circle,
              ),
              child: Icon(Icons.check_circle,
                  color: Colors.green.shade600, size: 24),
            ),
            const SizedBox(width: 12),
            const Text('Success',
                style: TextStyle(fontWeight: FontWeight.bold)),
          ],
        ),
        content:
        Text(result['message']?.toString() ?? 'QR scanned successfully'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('OK'),
          ),
        ],
      ),
    );
  }

  void _logout() async {
    await ApiService.removeToken();
    if (!mounted) return;
    Navigator.pushReplacement(
      context,
      MaterialPageRoute(builder: (context) => LoginScreen()),
    );
  }

  void _openScanner() async {
    final scanned = await Navigator.push<String?>(
      context,
      MaterialPageRoute(builder: (context) => QrScannerScreen()),
    );

    if (scanned != null && scanned.isNotEmpty) {
      _submitRoomId(scanned);
    }
  }

  String? _firstNonEmpty(Map map, List<String> keys) {
    for (final key in keys) {
      final val = map[key];
      if (val != null && val.toString().trim().isNotEmpty) {
        return val.toString().trim();
      }
    }
    return null;
  }

  String? _nestedValue(dynamic nested, List<String> keys) {
    if (nested == null) return null;
    if (nested is Map) return _firstNonEmpty(nested, keys);
    final s = nested.toString().trim();
    return s.isNotEmpty ? s : null;
  }

  // FIXED: Added Flexible to prevent overflow in icon+text rows
  Widget _iconText(IconData icon, String text,
      {Color? color, double iconSize = 14}) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: iconSize, color: color ?? Colors.grey.shade600),
        const SizedBox(width: 4),
        Flexible(
          child: Text(
            text,
            style:
            TextStyle(fontSize: 12, color: color ?? Colors.grey.shade600),
            overflow: TextOverflow.ellipsis,
            maxLines: 1,
          ),
        ),
      ],
    );
  }

  List<Widget> _formatRoomWidgets(Map item) {
    final roomNumber = item['room_number']?.toString();
    final buildingNum = item['building_number']?.toString();
    final isOccupied =
        item['is_occupied'] == true || item['is_occupied'] == 1;

    final primary = (roomNumber != null && buildingNum != null)
        ? 'Room $roomNumber · Building $buildingNum'
        : roomNumber != null
        ? 'Room $roomNumber'
        : buildingNum != null
        ? 'Building $buildingNum'
        : 'Unknown Room';

    return [
      Text(primary,
          style: const TextStyle(fontWeight: FontWeight.w500, fontSize: 14),
          overflow: TextOverflow.ellipsis,
          maxLines: 1),
      Row(
        children: [
          Icon(
            isOccupied ? Icons.lock : Icons.lock_open,
            size: 14,
            color:
            isOccupied ? Colors.red.shade600 : Colors.green.shade600,
          ),
          const SizedBox(width: 4),
          Text(
            isOccupied ? 'Occupied' : 'Available',
            style: TextStyle(
              fontSize: 12,
              color: isOccupied
                  ? Colors.red.shade600
                  : Colors.green.shade600,
            ),
          ),
        ],
      ),
    ];
  }

  List<Widget> _formatAttendanceWidgets(Map item) {
    final subjectName =
        _nestedValue(item['subject'], ['name', 'code']) ?? 'No Subject';
    final roomInfo =
    _nestedValue(item['room'], ['room_number', 'building_number']);
    final checkIn = item['check_in']?.toString();
    final checkOut = item['check_out']?.toString();
    final date = item['date']?.toString() ??
        item['created_at']?.toString()?.split('T').first;
    final status = item['status']?.toString() ?? 'Present';

    final timeStr = (checkIn != null && checkOut != null)
        ? '$checkIn – $checkOut'
        : checkIn != null
        ? 'In: $checkIn'
        : checkOut != null
        ? 'Out: $checkOut'
        : '';

    return [
      Text(subjectName,
          style: const TextStyle(fontWeight: FontWeight.w500, fontSize: 14),
          overflow: TextOverflow.ellipsis,
          maxLines: 1),
      Wrap(
        spacing: 12,
        runSpacing: 4,
        children: [
          if (roomInfo != null)
            _iconText(Icons.meeting_room_outlined, roomInfo),
          if (date != null)
            _iconText(Icons.calendar_today_outlined, date),
        ],
      ),
      Wrap(
        spacing: 12,
        runSpacing: 4,
        children: [
          if (timeStr.isNotEmpty) _iconText(Icons.access_time, timeStr),
          _iconText(Icons.check_circle_outline, status,
              color: status == 'Present'
                  ? Colors.green.shade600
                  : Colors.orange.shade600),
        ],
      ),
    ];
  }

  List<Widget> _formatScheduleWidgets(Map item) {
    final subjectName =
        _nestedValue(item['subject'], ['name']) ?? 'No Subject';
    final subjectCode = _nestedValue(item['subject'], ['code']);

    final roomNumber = _nestedValue(item['room'], ['room_number']);
    final buildingNum = _nestedValue(item['room'], ['building_number']);
    final roomDisplay = (roomNumber != null && buildingNum != null)
        ? 'Room $roomNumber · Bldg $buildingNum'
        : roomNumber != null
        ? 'Room $roomNumber'
        : buildingNum != null
        ? 'Bldg $buildingNum'
        : null;

    final day = item['day']?.toString();
    final startTime = item['start_time']?.toString();
    final endTime = item['end_time']?.toString();
    final timeStr = (startTime != null && endTime != null)
        ? '$startTime – $endTime'
        : startTime ?? endTime;

    final year = item['year']?.toString();
    final semester = item['semester']?.toString();
    final termStr = (year != null && semester != null)
        ? 'Y$year · Sem $semester'
        : year != null
        ? 'Year $year'
        : semester != null
        ? 'Sem $semester'
        : null;

    final primary =
    subjectCode != null ? '$subjectName ($subjectCode)' : subjectName;

    return [
      Text(primary,
          style: const TextStyle(fontWeight: FontWeight.w500, fontSize: 14),
          overflow: TextOverflow.ellipsis,
          maxLines: 1),
      Wrap(
        spacing: 12,
        runSpacing: 4,
        children: [
          if (roomDisplay != null)
            _iconText(Icons.meeting_room_outlined, roomDisplay),
        ],
      ),
      Wrap(
        spacing: 12,
        runSpacing: 4,
        children: [
          if (day != null) _iconText(Icons.calendar_today_outlined, day),
          if (timeStr != null) _iconText(Icons.access_time, timeStr),
          if (termStr != null) _iconText(Icons.school_outlined, termStr),
        ],
      ),
    ];
  }

  List<Widget> _formatItemWidgets(dynamic item, String listType) {
    if (item is! Map) return [Text(item.toString())];
    switch (listType) {
      case 'All Rooms':
      case 'Rooms':
        return _formatRoomWidgets(item);
      case 'Attendance':
        return _formatAttendanceWidgets(item);
      case 'Schedules':
      case 'My Schedules':
        return _formatScheduleWidgets(item);
      default:
        return _formatRoomWidgets(item);
    }
  }

  void _showListDialog(
      String title, List<dynamic> items, IconData icon, Color color) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) => DraggableScrollableSheet(
        initialChildSize: 0.6,
        maxChildSize: 0.9,
        minChildSize: 0.3,
        expand: false,
        builder: (context, scrollController) => Column(
          children: [
            Container(
              margin: const EdgeInsets.only(top: 12),
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: Colors.grey.shade300,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 8),
              child: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: color.withOpacity(0.1),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Icon(icon, color: color, size: 20),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(title,
                        style: const TextStyle(
                            fontSize: 18, fontWeight: FontWeight.bold),
                        overflow: TextOverflow.ellipsis),
                  ),
                  const SizedBox(width: 8),
                  Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(
                      color: color.withOpacity(0.1),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(
                      '${items.length}',
                      style: TextStyle(
                          color: color, fontWeight: FontWeight.w600),
                    ),
                  ),
                ],
              ),
            ),
            const Divider(height: 1),
            Expanded(
              child: items.isEmpty
                  ? Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.inbox_outlined,
                        size: 48, color: Colors.grey.shade400),
                    const SizedBox(height: 8),
                    Text('No $title found',
                        style:
                        TextStyle(color: Colors.grey.shade500)),
                  ],
                ),
              )
                  : ListView.separated(
                controller: scrollController,
                padding: const EdgeInsets.symmetric(vertical: 8),
                itemCount: items.length,
                separatorBuilder: (_, __) =>
                const Divider(height: 1, indent: 20),
                itemBuilder: (context, index) {
                  final widgets =
                  _formatItemWidgets(items[index], title);
                  return ListTile(
                    leading: CircleAvatar(
                      backgroundColor: color.withOpacity(0.1),
                      child: Text(
                        '${index + 1}',
                        style: TextStyle(
                          color: color,
                          fontWeight: FontWeight.w600,
                          fontSize: 13,
                        ),
                      ),
                    ),
                    title: widgets[0],
                    subtitle: widgets.length > 1
                        ? Padding(
                      padding: const EdgeInsets.only(top: 4),
                      child: Column(
                        crossAxisAlignment:
                        CrossAxisAlignment.start,
                        children: widgets
                            .sublist(1)
                            .map((w) => Padding(
                          padding: const EdgeInsets.only(
                              bottom: 2),
                          child: w,
                        ))
                            .toList(),
                      ),
                    )
                        : null,
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF5F6FA),
      appBar: AppBar(
        elevation: 0,
        backgroundColor: const Color(0xFF1A73E8),
        foregroundColor: Colors.white,
        title: const Text('Faculty Dashboard',
            style: TextStyle(
                fontWeight: FontWeight.w600, color: Colors.white)),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh_rounded, color: Colors.white),
            onPressed: _loadData,
            tooltip: 'Refresh',
          ),
          IconButton(
            icon: const Icon(Icons.logout_rounded, color: Colors.white),
            onPressed: _logout,
            tooltip: 'Logout',
          ),
        ],
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              "Hello ${widget.user.firstName} ${widget.user.lastName}",
              style: const TextStyle(
                  fontSize: 18, fontWeight: FontWeight.bold),
              overflow: TextOverflow.ellipsis,
              maxLines: 1,
            ),
            const SizedBox(height: 12),

            // FIXED: Stats Row — each card wrapped in Expanded
            LayoutBuilder(
              builder: (context, constraints) {
                return Row(
                  children: [
                    Expanded(
                      child: _StatCard(
                        icon: Icons.meeting_room_outlined,
                        label: 'Rooms',
                        count: _rooms.length,
                        color: const Color(0xFF1A73E8),
                        onTap: () => _showListDialog(
                            'All Rooms',
                            _rooms,
                            Icons.meeting_room_outlined,
                            const Color(0xFF1A73E8)),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: _StatCard(
                        icon: Icons.fact_check_outlined,
                        label: 'Attendance',
                        count: _attendance.length,
                        color: const Color(0xFF0F9D58),
                        onTap: () => _showListDialog(
                            'Attendance',
                            _attendance,
                            Icons.fact_check_outlined,
                            const Color(0xFF0F9D58)),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: _StatCard(
                        icon: Icons.calendar_today_outlined,
                        label: 'Schedules',
                        count: _schedules.length,
                        color: const Color(0xFFF4B400),
                        onTap: () => _showListDialog(
                            'My Schedules',
                            _schedules,
                            Icons.calendar_today_outlined,
                            const Color(0xFFF4B400)),
                      ),
                    ),
                  ],
                );
              },
            ),
            const SizedBox(height: 24),

            // QR Scan Section
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(16),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.06),
                    blurRadius: 16,
                    offset: const Offset(0, 4),
                  ),
                ],
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Room Check-In / Out',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                      color: Color(0xFF1A1A2E),
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Scan the room QR code or enter room ID manually',
                    style: TextStyle(
                        fontSize: 12, color: Colors.grey.shade500),
                  ),
                  const SizedBox(height: 16),

                  // Scan button
                  SizedBox(
                    width: double.infinity,
                    height: 50,
                    child: ElevatedButton.icon(
                      onPressed:
                      _isScanLoading ? null : _openScanner,
                      icon: const Icon(Icons.qr_code_scanner_rounded),
                      label: const Text(
                        'Scan QR Code',
                        style: TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w600),
                      ),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF1A73E8),
                        foregroundColor: Colors.white,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                        elevation: 0,
                      ),
                    ),
                  ),

                  if (_lastScanResult != null) ...[
                    const SizedBox(height: 12),
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 14, vertical: 10),
                      decoration: BoxDecoration(
                        color: Colors.green.shade50,
                        borderRadius: BorderRadius.circular(10),
                        border:
                        Border.all(color: Colors.green.shade200),
                      ),
                      child: Row(
                        children: [
                          Icon(Icons.check_circle_outline,
                              color: Colors.green.shade600, size: 18),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              _lastScanResult!,
                              style: TextStyle(
                                  color: Colors.green.shade700,
                                  fontSize: 13,
                                  fontWeight: FontWeight.w500),
                              overflow: TextOverflow.ellipsis,
                              maxLines: 2,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],

                  if (_isScanLoading) ...[
                    const SizedBox(height: 12),
                    const Center(child: CircularProgressIndicator()),
                  ],
                ],
              ),
            ),
            const SizedBox(height: 24),

            // Quick links
            const Text(
              'Quick Access',
              style: TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.bold,
                color: Color(0xFF1A1A2E),
              ),
            ),
            const SizedBox(height: 12),
            _QuickTile(
              icon: Icons.meeting_room_outlined,
              title: 'All Rooms',
              subtitle: '${_rooms.length} rooms listed',
              color: const Color(0xFF1A73E8),
              onTap: () => _showListDialog(
                  'All Rooms',
                  _rooms,
                  Icons.meeting_room_outlined,
                  const Color(0xFF1A73E8)),
            ),
            const SizedBox(height: 10),
            _QuickTile(
              icon: Icons.fact_check_outlined,
              title: 'My Attendance',
              subtitle: '${_attendance.length} records',
              color: const Color(0xFF0F9D58),
              onTap: () => _showListDialog(
                  'Attendance',
                  _attendance,
                  Icons.fact_check_outlined,
                  const Color(0xFF0F9D58)),
            ),
            const SizedBox(height: 10),
            _QuickTile(
              icon: Icons.calendar_today_outlined,
              title: 'My Schedules',
              subtitle: '${_schedules.length} schedules',
              color: const Color(0xFFF4B400),
              onTap: () => _showListDialog(
                  'My Schedules',
                  _schedules,
                  Icons.calendar_today_outlined,
                  const Color(0xFFF4B400)),
            ),
          ],
        ),
      ),
    );
  }
}

class _StatCard extends StatelessWidget {
  final IconData icon;
  final String label;
  final int count;
  final Color color;
  final VoidCallback onTap;

  const _StatCard({
    required this.icon,
    required this.label,
    required this.count,
    required this.color,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 8),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(14),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.05),
              blurRadius: 10,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: color.withOpacity(0.1),
                shape: BoxShape.circle,
              ),
              child: Icon(icon, color: color, size: 18),
            ),
            const SizedBox(height: 6),
            // FIXED: FittedBox prevents number overflow
            FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                '$count',
                style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                    color: color),
              ),
            ),
            const SizedBox(height: 2),
            // FIXED: ellipsis on label
            Text(
              label,
              style:
              TextStyle(fontSize: 10, color: Colors.grey.shade600),
              overflow: TextOverflow.ellipsis,
              maxLines: 1,
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }
}

class _QuickTile extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final Color color;
  final VoidCallback onTap;

  const _QuickTile({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.color,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding:
        const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(14),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.05),
              blurRadius: 10,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: color.withOpacity(0.1),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(icon, color: color, size: 22),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title,
                      style: const TextStyle(
                          fontWeight: FontWeight.w600, fontSize: 14),
                      overflow: TextOverflow.ellipsis,
                      maxLines: 1),
                  Text(subtitle,
                      style: TextStyle(
                          fontSize: 12, color: Colors.grey.shade500),
                      overflow: TextOverflow.ellipsis,
                      maxLines: 1),
                ],
              ),
            ),
            Icon(Icons.chevron_right_rounded,
                color: Colors.grey.shade400),
          ],
        ),
      ),
    );
  }
}