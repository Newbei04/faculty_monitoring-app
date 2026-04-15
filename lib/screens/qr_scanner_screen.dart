import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:mobile_scanner/mobile_scanner.dart';

class QrScannerScreen extends StatefulWidget {
  @override
  State<QrScannerScreen> createState() => _QrScannerScreenState();
}

class _QrScannerScreenState extends State<QrScannerScreen> {
  bool scanned = false;
  final MobileScannerController controller = MobileScannerController();

  // FIX: Parse the scanned value to extract room_id
  // QR codes may encode a plain ID, a JSON string like {"room_id":"123"},
  // or a URL like https://yourapp.com/room/123
  String _parseRoomId(String raw) {
    // Attempt 1: JSON object with room_id key
    try {
      final decoded = jsonDecode(raw);
      if (decoded is Map && decoded.containsKey('room_id')) {
        return decoded['room_id'].toString();
      }
    } catch (_) {}

    // Attempt 2: URL — extract last path segment
    try {
      final uri = Uri.parse(raw);
      if (uri.hasScheme && uri.pathSegments.isNotEmpty) {
        return uri.pathSegments.last;
      }
    } catch (_) {}

    // Attempt 3: Plain string — return as-is
    return raw.trim();
  }

  void _onDetect(BarcodeCapture capture) async {
    if (scanned) return;

    for (final Barcode barcode in capture.barcodes) {
      final String? raw = barcode.rawValue;

      if (raw != null && raw.isNotEmpty) {
        scanned = true;
        await controller.stop();

        if (!mounted) return;

        final roomId = _parseRoomId(raw);
        Navigator.pop(context, roomId);
        return;
      }
    }
  }

  @override
  void dispose() {
    controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: Colors.black,
        foregroundColor: Colors.white,
        title: const Text(
          'Scan QR Code',
          style: TextStyle(color: Colors.white, fontWeight: FontWeight.w600),
        ),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new, color: Colors.white),
          onPressed: () => Navigator.pop(context),
        ),
      ),
      body: Stack(
        children: [
          // Scanner
          MobileScanner(
            controller: controller,
            onDetect: _onDetect,
          ),

          // Overlay with cutout
          CustomPaint(
            painter: _ScannerOverlayPainter(),
            child: const SizedBox.expand(),
          ),

          // Bottom instruction
          Align(
            alignment: Alignment.bottomCenter,
            child: Container(
              margin: const EdgeInsets.only(bottom: 60),
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 14),
              decoration: BoxDecoration(
                color: Colors.black.withOpacity(0.6),
                borderRadius: BorderRadius.circular(30),
              ),
              child: const Text(
                'Point camera at the room QR code',
                style: TextStyle(color: Colors.white, fontSize: 14),
              ),
            ),
          ),

          // Scanning animation label
          Align(
            alignment: const Alignment(0, -0.15),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
              decoration: BoxDecoration(
                color: const Color(0xFF1A73E8).withOpacity(0.85),
                borderRadius: BorderRadius.circular(20),
              ),
              child: const Text(
                'Scanning...',
                style: TextStyle(color: Colors.white, fontSize: 13, fontWeight: FontWeight.w500),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ScannerOverlayPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()..color = Colors.black.withOpacity(0.55);
    const double boxSize = 260;
    final double left = (size.width - boxSize) / 2;
    final double top = (size.height - boxSize) / 2 - 40;
    final Rect scanRect = Rect.fromLTWH(left, top, boxSize, boxSize);

    // Dark overlay around the scan box
    canvas.drawPath(
      Path.combine(
        PathOperation.difference,
        Path()..addRect(Rect.fromLTWH(0, 0, size.width, size.height)),
        Path()..addRRect(RRect.fromRectAndRadius(scanRect, const Radius.circular(16))),
      ),
      paint,
    );

    // Corner borders
    final borderPaint = Paint()
      ..color = const Color(0xFF1A73E8)
      ..strokeWidth = 3
      ..style = PaintingStyle.stroke;

    const double cornerLen = 30;
    const double r = 16;

    // Top-left
    canvas.drawPath(
      Path()
        ..moveTo(left, top + r + cornerLen)
        ..lineTo(left, top + r)
        ..arcToPoint(Offset(left + r, top), radius: const Radius.circular(r))
        ..lineTo(left + r + cornerLen, top),
      borderPaint,
    );
    // Top-right
    canvas.drawPath(
      Path()
        ..moveTo(left + boxSize - r - cornerLen, top)
        ..lineTo(left + boxSize - r, top)
        ..arcToPoint(Offset(left + boxSize, top + r), radius: const Radius.circular(r))
        ..lineTo(left + boxSize, top + r + cornerLen),
      borderPaint,
    );
    // Bottom-left
    canvas.drawPath(
      Path()
        ..moveTo(left, top + boxSize - r - cornerLen)
        ..lineTo(left, top + boxSize - r)
        ..arcToPoint(Offset(left + r, top + boxSize), radius: const Radius.circular(r), clockwise: false)
        ..lineTo(left + r + cornerLen, top + boxSize),
      borderPaint,
    );
    // Bottom-right
    canvas.drawPath(
      Path()
        ..moveTo(left + boxSize - r - cornerLen, top + boxSize)
        ..lineTo(left + boxSize - r, top + boxSize)
        ..arcToPoint(Offset(left + boxSize, top + boxSize - r), radius: const Radius.circular(r), clockwise: false)
        ..lineTo(left + boxSize, top + boxSize - r - cornerLen),
      borderPaint,
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}