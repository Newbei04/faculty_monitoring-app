import 'dart:convert';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:dio/dio.dart';
import 'package:path_provider/path_provider.dart';
import 'package:open_file/open_file.dart';
import '../services/api_service.dart';
import 'login_screen.dart';
import 'package:faculty_monitoring/models/user.dart';

class AdminDashboard extends StatefulWidget {
  final User user;

  const AdminDashboard({Key? key, required this.user}) : super(key: key);

  @override
  _AdminDashboardState createState() => _AdminDashboardState();
}

class _AdminDashboardState extends State<AdminDashboard> {
  List<dynamic> _schedules = [];
  List<dynamic> _users = [];
  List<dynamic> _faculties = [];
  List<dynamic> _subjects = [];
  List<dynamic> _rooms = [];
  List<dynamic> _attendances = [];
  bool _isLoading = true;
  bool _isReportLoading = false;

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  void _loadData() async {
    setState(() => _isLoading = true);
    try {
      final schedules = await ApiService.getSchedules();
      final users = await ApiService.getUsers();
      final faculties = await ApiService.getFaculties();
      final subjects = await ApiService.getSubjects();
      final rooms = await ApiService.getAdminRooms();
      final attendances = await ApiService.getAdminAttendance();
      if (!mounted) return;
      setState(() {
        _schedules = schedules;
        _users = users;
        _faculties = faculties;
        _subjects = subjects;
        _rooms = rooms;
        _attendances = attendances;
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

  void _downloadPDFReport() async {
    setState(() => _isReportLoading = true);
    try {
      await ApiService.downloadAttendancePDF();
      if (!mounted) return;
      setState(() => _isReportLoading = false);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('PDF Report downloaded successfully!'),
          backgroundColor: Colors.green,
          duration: Duration(seconds: 3),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      setState(() => _isReportLoading = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(e.toString().replaceAll('Exception: ', '')),
          backgroundColor: Colors.red.shade700,
        ),
      );
    }
  }

  void _logout() async {
    await ApiService.removeToken();
    if (!mounted) return;
    Navigator.pushReplacement(
      context,
      MaterialPageRoute(builder: (context) => LoginScreen()),
    );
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

  // FIXED: Flexible wrapping to prevent overflow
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

  List<Widget> _formatScheduleWidgets(Map item) {
    final subjectName =
        item['subject']?['name']?.toString() ?? 'No Subject';
    final subjectCode = item['subject']?['code']?.toString() ?? '';
    final firstName = item['user']?['first_name']?.toString() ?? '';
    final lastName = item['user']?['last_name']?.toString() ?? '';
    final userName = '$firstName $lastName'.trim();
    final displayName = userName.isNotEmpty ? userName : 'No User';

    final roomNumber = item['room']?['room_number']?.toString();
    final buildingNum = item['room']?['building_number']?.toString();
    final roomDisplay = (roomNumber != null && buildingNum != null)
        ? 'Room $roomNumber · Bldg $buildingNum'
        : roomNumber != null
        ? 'Room $roomNumber'
        : buildingNum != null
        ? 'Bldg $buildingNum'
        : null;

    final startTime = item['start_booking_time']?.toString() ?? '';
    final endTime = item['end_booking_time']?.toString() ?? '';
    final bookingDate = item['booking_date']?.toString() ?? '';

    String formattedDate = '';
    if (bookingDate.isNotEmpty) {
      try {
        final parsed = DateTime.parse(bookingDate);
        formattedDate = '${parsed.month}/${parsed.day}/${parsed.year}';
      } catch (_) {
        formattedDate = bookingDate;
      }
    }

    final primary = subjectCode.isNotEmpty
        ? '$subjectName ($subjectCode)'
        : subjectName;

    return [
      Text(primary,
          style: const TextStyle(fontWeight: FontWeight.w500, fontSize: 14),
          overflow: TextOverflow.ellipsis,
          maxLines: 1),
      Wrap(
        spacing: 12,
        runSpacing: 4,
        children: [
          _iconText(Icons.person_outline, displayName),
          if (roomDisplay != null)
            _iconText(Icons.meeting_room_outlined, roomDisplay),
        ],
      ),
      Wrap(
        spacing: 12,
        runSpacing: 4,
        children: [
          if (formattedDate.isNotEmpty)
            _iconText(Icons.calendar_today_outlined, formattedDate),
          if (startTime.isNotEmpty && endTime.isNotEmpty)
            _iconText(Icons.access_time, '$startTime – $endTime'),
        ],
      ),
    ];
  }

  List<Widget> _formatUserWidgets(Map item) {
    final firstName = item['first_name']?.toString() ?? '';
    final middleInitial = item['middle_initial']?.toString() ?? '';
    final lastName = item['last_name']?.toString() ?? '';
    final nameExtension = item['name_extension']?.toString() ?? '';
    final middlePart = middleInitial.isNotEmpty
        ? (middleInitial.endsWith('.') ? middleInitial : '$middleInitial.')
        : '';
    final nameParts = [
      firstName,
      if (middlePart.isNotEmpty) middlePart,
      lastName,
      if (nameExtension.isNotEmpty) nameExtension,
    ].where((part) => part.isNotEmpty).join(' ');
    final fullName = nameParts.isNotEmpty ? nameParts : 'Unknown User';
    final email = item['email']?.toString() ?? '';
    final role = item['role']?.toString() ?? '';

    return [
      Text(fullName,
          style: const TextStyle(fontWeight: FontWeight.w500, fontSize: 14),
          overflow: TextOverflow.ellipsis,
          maxLines: 1),
      Wrap(
        spacing: 12,
        children: [
          if (email.isNotEmpty) _iconText(Icons.email_outlined, email),
          if (role.isNotEmpty) _iconText(Icons.badge_outlined, role),
        ],
      ),
    ];
  }

  List<Widget> _formatFacultyWidgets(Map item) {
    final firstName = item['first_name']?.toString() ?? '';
    final middleInitial = item['middle_initial']?.toString() ?? '';
    final lastName = item['last_name']?.toString() ?? '';
    final nameExtension = item['name_extension']?.toString() ?? '';
    final middlePart = middleInitial.isNotEmpty
        ? (middleInitial.endsWith('.') ? middleInitial : '$middleInitial.')
        : '';
    final nameParts = [
      firstName,
      if (middlePart.isNotEmpty) middlePart,
      lastName,
      if (nameExtension.isNotEmpty) nameExtension,
    ].where((part) => part.isNotEmpty).join(' ');
    final fullName = nameParts.isNotEmpty ? nameParts : 'Unknown Faculty';
    final email = item['email']?.toString() ?? '';
    final department = item['department']?.toString() ?? '';

    return [
      Text(fullName,
          style: const TextStyle(fontWeight: FontWeight.w500, fontSize: 14),
          overflow: TextOverflow.ellipsis,
          maxLines: 1),
      Wrap(
        spacing: 12,
        children: [
          if (email.isNotEmpty) _iconText(Icons.email_outlined, email),
          if (department.isNotEmpty)
            _iconText(Icons.business_outlined, department),
        ],
      ),
    ];
  }

  List<Widget> _formatSubjectWidgets(Map item) {
    final name = item['name']?.toString() ?? 'Unknown Subject';
    final code = item['code']?.toString() ?? '';

    return [
      Text(name,
          style: const TextStyle(fontWeight: FontWeight.w500, fontSize: 14),
          overflow: TextOverflow.ellipsis,
          maxLines: 1),
      if (code.isNotEmpty) _iconText(Icons.code, 'Code: $code'),
    ];
  }

  List<Widget> _formatAttendanceWidgets(Map item) {
    final subjectName =
        item['subject']?['name']?.toString() ?? 'No Subject';
    final subjectCode = item['subject']?['code']?.toString() ?? '';
    final displaySubject = subjectCode.isNotEmpty
        ? '$subjectName ($subjectCode)'
        : subjectName;

    final roomNumber = item['room']?['room_number']?.toString();
    final buildingNum = item['room']?['building_number']?.toString();
    final roomInfo = (roomNumber != null && buildingNum != null)
        ? 'Room $roomNumber · Bldg $buildingNum'
        : roomNumber != null
        ? 'Room $roomNumber'
        : buildingNum != null
        ? 'Bldg $buildingNum'
        : 'No Room';

    final checkIn = item['start_booking_time']?.toString();
    final checkOut = item['end_booking_time']?.toString();
    final date = item['booking_date']?.toString();

    String formattedDate = '';
    if (date != null && date.isNotEmpty) {
      try {
        final parsed = DateTime.parse(date);
        formattedDate = '${parsed.month}/${parsed.day}/${parsed.year}';
      } catch (_) {
        formattedDate = date;
      }
    }

    String status = item['status']?.toString() ?? 'Completed';

    final timeStr = (checkIn != null && checkOut != null)
        ? '$checkIn – $checkOut'
        : checkIn != null
        ? 'In: $checkIn'
        : checkOut != null
        ? 'Out: $checkOut'
        : '';

    return [
      Text(displaySubject,
          style: const TextStyle(fontWeight: FontWeight.w500, fontSize: 14),
          overflow: TextOverflow.ellipsis,
          maxLines: 1),
      Wrap(
        spacing: 12,
        runSpacing: 4,
        children: [
          if (roomInfo.isNotEmpty)
            _iconText(Icons.meeting_room_outlined, roomInfo),
          if (formattedDate.isNotEmpty)
            _iconText(Icons.calendar_today_outlined, formattedDate),
        ],
      ),
      Wrap(
        spacing: 12,
        runSpacing: 4,
        children: [
          if (timeStr.isNotEmpty) _iconText(Icons.access_time, timeStr),
          _iconText(Icons.check_circle_outline, status,
              color: status.toLowerCase() == 'completed' ||
                  status.toLowerCase() == 'present'
                  ? Colors.green.shade600
                  : Colors.orange.shade600),
        ],
      ),
    ];
  }

  List<Widget> _formatItemWidgets(dynamic item, String listType) {
    if (item is! Map) return [Text(item.toString())];
    switch (listType) {
      case 'Rooms':
        return _formatRoomWidgets(item);
      case 'Schedules':
        return _formatScheduleWidgets(item);
      case 'Users':
        return _formatUserWidgets(item);
      case 'Faculties':
        return _formatFacultyWidgets(item);
      case 'Subjects':
        return _formatSubjectWidgets(item);
      case 'Attendance':
        return _formatAttendanceWidgets(item);
      default:
        return _formatScheduleWidgets(item);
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
                  // FIXED: Expanded prevents title from pushing badge off screen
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
                        style: TextStyle(
                            color: Colors.grey.shade500)),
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
                          padding:
                          const EdgeInsets.only(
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
        backgroundColor: const Color(0xFF1A1A2E),
        foregroundColor: Colors.white,
        title: const Text('Admin Dashboard',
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
            const Text(
              'Overview',
              style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.bold,
                  color: Color(0xFF1A1A2E)),
            ),
            const SizedBox(height: 12),

            // FIXED: LayoutBuilder makes grid cards responsive
            LayoutBuilder(
              builder: (context, constraints) {
                final spacing = 12.0;
                final cardWidth =
                    (constraints.maxWidth - spacing) / 2;
                final cardHeight = cardWidth / 1.6;
                return GridView.count(
                  crossAxisCount: 2,
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  crossAxisSpacing: spacing,
                  mainAxisSpacing: spacing,
                  childAspectRatio: cardWidth / cardHeight,
                  children: [
                    _SummaryCard(
                      icon: Icons.schedule_rounded,
                      label: 'Schedules',
                      count: _schedules.length,
                      color: const Color(0xFF1A73E8),
                      onTap: () => _showListDialog(
                          'Schedules',
                          _schedules,
                          Icons.schedule_rounded,
                          const Color(0xFF1A73E8)),
                    ),
                    _SummaryCard(
                      icon: Icons.meeting_room_outlined,
                      label: 'Rooms',
                      count: _rooms.length,
                      color: const Color(0xFFE91E63),
                      onTap: () => _showListDialog(
                          'Rooms',
                          _rooms,
                          Icons.meeting_room_outlined,
                          const Color(0xFFE91E63)),
                    ),
                    _SummaryCard(
                      icon: Icons.people_alt_outlined,
                      label: 'Users',
                      count: _users.length,
                      color: const Color(0xFF9334E8),
                      onTap: () => _showListDialog(
                          'Users',
                          _users,
                          Icons.people_alt_outlined,
                          const Color(0xFF9334E8)),
                    ),
                    _SummaryCard(
                      icon: Icons.school_outlined,
                      label: 'Faculties',
                      count: _faculties.length,
                      color: const Color(0xFF0F9D58),
                      onTap: () => _showListDialog(
                          'Faculties',
                          _faculties,
                          Icons.school_outlined,
                          const Color(0xFF0F9D58)),
                    ),
                    // _SummaryCard(
                    //   icon: Icons.book_outlined,
                    //   label: 'Subjects',
                    //   count: _subjects.length,
                    //   color: const Color(0xFFE37400),
                    //   onTap: () => _showListDialog(
                    //       'Subjects',
                    //       _subjects,
                    //       Icons.book_outlined,
                    //       const Color(0xFFE37400)),
                    // ),
                    _SummaryCard(
                      icon: Icons.fact_check_outlined,
                      label: 'Attendance',
                      count: _attendances.length,
                      color: const Color(0xFF00897B),
                      onTap: () => _showListDialog(
                          'Attendance',
                          _attendances,
                          Icons.fact_check_outlined,
                          const Color(0xFF00897B)),
                    ),
                  ],
                );
              },
            ),
            const SizedBox(height: 24),

            const Text(
              'Actions',
              style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.bold,
                  color: Color(0xFF1A1A2E)),
            ),
            const SizedBox(height: 12),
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
                    'Generate Report',
                    style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.bold,
                        color: Color(0xFF1A1A2E)),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Download attendance report as PDF',
                    style: TextStyle(
                        fontSize: 12, color: Colors.grey.shade500),
                  ),
                  const SizedBox(height: 16),
                  SizedBox(
                    width: double.infinity,
                    height: 48,
                    child: ElevatedButton.icon(
                      onPressed: _isReportLoading
                          ? null
                          : _downloadPDFReport,
                      icon: _isReportLoading
                          ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(
                            color: Colors.white,
                            strokeWidth: 2),
                      )
                          : const Icon(Icons.picture_as_pdf),
                      label: Text(
                        _isReportLoading
                            ? 'Downloading...'
                            : 'Download PDF Report',
                        style: const TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w600),
                        overflow: TextOverflow.ellipsis,
                      ),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF1A1A2E),
                        foregroundColor: Colors.white,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                        elevation: 0,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SummaryCard extends StatelessWidget {
  final IconData icon;
  final String label;
  final int count;
  final Color color;
  final VoidCallback onTap;

  const _SummaryCard({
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
        padding: const EdgeInsets.all(14),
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
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Container(
              padding: const EdgeInsets.all(7),
              decoration: BoxDecoration(
                color: color.withOpacity(0.1),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(icon, color: color, size: 18),
            ),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // FIXED: FittedBox prevents count number from overflowing
                FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: Text(
                    '$count',
                    style: TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.bold,
                        color: color),
                  ),
                ),
                // FIXED: ellipsis on label text
                Text(
                  label,
                  style: TextStyle(
                      fontSize: 12, color: Colors.grey.shade600),
                  overflow: TextOverflow.ellipsis,
                  maxLines: 1,
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}