import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:http/http.dart' as http;
import 'package:mobile_scanner/mobile_scanner.dart';

class HomePage extends StatefulWidget {
  @override
  _HomePageState createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  String _userName = '';
  // GANTI IP INI JUGA
  final String baseUrl = 'http://192.168.1.5:8000/api';

  @override
  void initState() {
    super.initState();
    _loadUserData();
  }

  Future<void> _loadUserData() async {
    final prefs = await SharedPreferences.getInstance();
    setState(() {
      _userName = prefs.getString('name') ?? 'Mahasiswa';
    });
  }

  // Fungsi untuk memproses Absensi ke Server
  Future<void> _processAttendance(String qrCode) async {
    final prefs = await SharedPreferences.getInstance();
    final token = prefs.getString('token');

    try {
      final response = await http.post(
        Uri.parse('$baseUrl/scan-attendance'),
        headers: {
          'Authorization': 'Bearer $token', // Wajib pakai Token
          'Accept': 'application/json',
        },
        body: {
          'qr_token': qrCode,
        },
      );

      final data = jsonDecode(response.body);

      if (response.statusCode == 200) {
        _showDialog('Berhasil', data['message'] + '\n\nMatkul: ' + data['data']['subject']);
      } else {
        _showDialog('Gagal', data['message']);
      }
    } catch (e) {
      _showDialog('Error', 'Gagal terhubung ke server: $e');
    }
  }

  void _showDialog(String title, String content) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(title),
        content: Text(content),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: Text('OK'))
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('Halo, $_userName'),
        actions: [
          IconButton(
            icon: Icon(Icons.logout),
            onPressed: () async {
              final prefs = await SharedPreferences.getInstance();
              await prefs.clear();
              Navigator.pop(context); // Balik ke login
            },
          )
        ],
      ),
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.qr_code_scanner, size: 100, color: Colors.blue),
            SizedBox(height: 20),
            Text('Silakan Scan QR Dosen', style: TextStyle(fontSize: 18)),
            SizedBox(height: 30),
            ElevatedButton.icon(
              icon: Icon(Icons.camera_alt),
              label: Text('SCAN SEKARANG'),
              style: ElevatedButton.styleFrom(
                padding: EdgeInsets.symmetric(horizontal: 40, vertical: 15),
              ),
              onPressed: () {
                // Buka Kamera Scanner
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (context) => Scaffold(
                      appBar: AppBar(title: Text('Arahkan ke QR Code')),
                      body: MobileScanner(
                        onDetect: (capture) {
                          final List<Barcode> barcodes = capture.barcodes;
                          for (final barcode in barcodes) {
                            if (barcode.rawValue != null) {
                              // QR Ditemukan!
                              final String code = barcode.rawValue!;

                              // Tutup kamera dulu
                              Navigator.pop(context);

                              // Kirim ke Server
                              _processAttendance(code);
                              break; // Ambil satu saja
                            }
                          }
                        },
                      ),
                    ),
                  ),
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}