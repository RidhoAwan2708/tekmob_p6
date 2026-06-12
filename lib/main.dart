import 'dart:io';
import 'package:flutter/material.dart';
import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart' as path;
import 'package:image_picker/image_picker.dart';
import 'package:geolocator/geolocator.dart';
import 'package:flutter/foundation.dart' show kIsWeb;

void main() {
  runApp(const MyApp());
}

// ==============================================================================
// BAGIAN 1: ENTRY POINT (MAIN DART)
// ==============================================================================
class MyApp extends StatelessWidget {
  const MyApp({super.key});
  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Pelaporan Lapangan',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        primarySwatch: Colors.blue,
        scaffoldBackgroundColor: Colors.grey[50],
        useMaterial3: true,
        appBarTheme: const AppBarTheme(
          backgroundColor: Colors.white,
          foregroundColor: Colors.black,
          elevation: 0,
          centerTitle: true,
        ),
      ),
      home: const DashboardScreen(),
    );
  }
}

// ==============================================================================
// BAGIAN 2: HELPERS (DATABASE SQLITE)
// Terpisah sesuai PDF untuk menjaga logika database tetap bersih
// ==============================================================================
class DatabaseHelper {
  static final DatabaseHelper instance = DatabaseHelper._init();
  static Database? _database;

  DatabaseHelper._init();

  Future<Database> get database async {
    if (_database != null) return _database!;
    _database = await _initDB('laporan_db.db');
    return _database!;
  }

  Future<Database> _initDB(String filePath) async {
    final dbPath = await getDatabasesPath();
    final fullPath = path.join(dbPath, filePath);
    return await openDatabase(fullPath, version: 1, onCreate: _createDB);
  }

  Future _createDB(Database db, int version) async {
    await db.execute('''
    CREATE TABLE laporan (
      id INTEGER PRIMARY KEY AUTOINCREMENT,
      judul TEXT NOT NULL,
      deskripsi TEXT NOT NULL,
      latitude REAL,
      longitude REAL,
      imagePath TEXT
    )
    ''');
  }

  Future<int> create(Map<String, dynamic> row) async {
    final db = await instance.database;
    return await db.insert('laporan', row);
  }

  Future<List<Map<String, dynamic>>> readAll() async {
    final db = await instance.database;
    return await db.query('laporan', orderBy: 'id DESC');
  }
}

// ==============================================================================
// BAGIAN 3: SERVICES (HARDWARE SENSOR)
// Terpisah sesuai PDF untuk menangani Kamera dan GPS secara terpisah
// ==============================================================================

// --- Service Kamera ---
class CameraService {
  final ImagePicker _picker = ImagePicker();
  File? imageFile;
  dynamic webImage;

  Future<bool> takePicture() async {
    try {
      final XFile? photo = await _picker.pickImage(source: ImageSource.camera);
      if (photo != null) {
        if (kIsWeb) {
          webImage = await photo.readAsBytes();
        } else {
          imageFile = File(photo.path);
        }
        return true;
      }
      return false;
    } catch (e) {
      rethrow;
    }
  }

  String getImagePath() {
    if (kIsWeb) return 'web_image_${DateTime.now().millisecondsSinceEpoch}';
    return imageFile!.path;
  }
}

// --- Service Lokasi (GPS) ---
class LocationService {
  String? currentLat;
  String? currentLng;

  Future<bool> getCurrentLocation() async {
    try {
      bool serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (!serviceEnabled) return false;

      LocationPermission permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
        if (permission == LocationPermission.denied) return false;
      }

      // Timeout handling sesuai PDF agar tidak stuck
      Position position = await Geolocator.getCurrentPosition(
        desiredAccuracy: LocationAccuracy.high,
        timeLimit: const Duration(seconds: 4),
      ).catchError((e) {
        return Geolocator.getLastKnownPosition();
      });

      currentLat = position.latitude.toString();
      currentLng = position.longitude.toString();
      return true;
    } catch (e) {
      return false;
    }
  }
}

// ==============================================================================
// BAGIAN 4: SCREENS (UI HALAMAN)
// Terpisah sesuai PDF untuk memisahkan tampilan Form dan History
// ==============================================================================

// --- Halaman Dashboard (Menu Utama) ---
class DashboardScreen extends StatelessWidget {
  const DashboardScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: Padding(
            padding: const EdgeInsets.all(40.0),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Column(
                  children: [
                    Text('Selamat Datang', style: TextStyle(fontSize: 20, color: Colors.grey)),
                    SizedBox(height: 10),
                    Text('Aplikasi Pelaporan', style: TextStyle(fontSize: 32, fontWeight: FontWeight.bold, color: Colors.black)),
                  ],
                ),
                const SizedBox(height: 60),

                // Layout Horizontal (Mendatar)
                ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 1000),
                  child: Row(
                    children: [
                      // Menu Pelaporan
                      Expanded(
                        child: GestureDetector(
                          onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const FormReportScreen())),
                          child: Container(
                            height: 300,
                            decoration: BoxDecoration(
                              color: Colors.blue,
                              borderRadius: BorderRadius.circular(24),
                              boxShadow: [BoxShadow(color: Colors.blue.withOpacity(0.3), blurRadius: 15, offset: Offset(0, 5))],
                            ),
                            child: const Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Icon(Icons.camera_alt_outlined, size: 60, color: Colors.white),
                                SizedBox(height: 15),
                                Text('Fitur Pelaporan', style: TextStyle(color: Colors.white, fontSize: 22, fontWeight: FontWeight.bold)),
                                SizedBox(height: 5),
                                Text('Buat laporan baru', style: TextStyle(color: Colors.white70, fontSize: 14)),
                              ],
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 30),

                      // Menu Riwayat
                      Expanded(
                        child: GestureDetector(
                          onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const HistoryReportScreen())),
                          child: Container(
                            height: 300,
                            decoration: BoxDecoration(
                              color: Colors.green,
                              borderRadius: BorderRadius.circular(24),
                              boxShadow: [BoxShadow(color: Colors.green.withOpacity(0.3), blurRadius: 15, offset: Offset(0, 5))],
                            ),
                            child: const Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Icon(Icons.history_edu, size: 60, color: Colors.white),
                                SizedBox(height: 15),
                                Text('Fitur Riwayat', style: TextStyle(color: Colors.white, fontSize: 22, fontWeight: FontWeight.bold)),
                                SizedBox(height: 5),
                                Text('Lihat daftar laporan', style: TextStyle(color: Colors.white70, fontSize: 14)),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

// --- Halaman Form Input ---
class FormReportScreen extends StatefulWidget {
  const FormReportScreen({super.key});
  @override
  State<FormReportScreen> createState() => _FormReportScreenState();
}

class _FormReportScreenState extends State<FormReportScreen> {
  final TextEditingController _judulController = TextEditingController();
  final TextEditingController _deskripsiController = TextEditingController();

  final CameraService _cameraService = CameraService();
  final LocationService _locationService = LocationService();
  final DatabaseHelper _dbHelper = DatabaseHelper.instance;

  bool _isLoading = false;

  Future<void> _getSensorData() async {
    setState(() => _isLoading = true);
    try {
      bool photoTaken = await _cameraService.takePicture();
      if (photoTaken) {
        await _locationService.getCurrentLocation();
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Foto & Lokasi berhasil diambil!'), backgroundColor: Colors.green));
      }
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Error: $e')));
    } finally {
      setState(() => _isLoading = false);
    }
  }

  Future<void> _submitReport() async {
    if (_judulController.text.isEmpty || _deskripsiController.text.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Isi Judul & Deskripsi!')));
      return;
    }

    if (_cameraService.webImage == null && _cameraService.imageFile == null) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Ambil foto dulu!')));
      return;
    }
    if (_locationService.currentLat == null) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Ambil lokasi dulu!')));
      return;
    }

    final Map<String, dynamic> row = {
      'judul': _judulController.text,
      'deskripsi': _deskripsiController.text,
      'latitude': _locationService.currentLat,
      'longitude': _locationService.currentLng,
      'imagePath': _cameraService.getImagePath(),
    };

    await _dbHelper.create(row);

    if (!mounted) return;
    Navigator.pushReplacement(context, MaterialPageRoute(builder: (_) => const HistoryReportScreen()));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        leading: IconButton(icon: const Icon(Icons.arrow_back_ios_new), onPressed: () => Navigator.pop(context)),
        title: const Text('Buat Laporan Baru', style: TextStyle(fontWeight: FontWeight.w600)),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20.0),
        child: Column(
          children: [
            Container(
              height: 220,
              decoration: BoxDecoration(
                color: Colors.grey[200],
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: Colors.grey[300]!),
              ),
              child: _buildImagePreview(),
            ),
            const SizedBox(height: 20),
            ElevatedButton.icon(
              onPressed: _isLoading ? null : _getSensorData,
              style: ElevatedButton.styleFrom(
                padding: const EdgeInsets.symmetric(vertical: 14),
                backgroundColor: Colors.black87,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              ),
              icon: _isLoading ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2)) : const Icon(Icons.camera_alt_outlined),
              label: const Text('Ambil Foto & Lokasi', style: TextStyle(fontSize: 16)),
            ),
            if (_locationService.currentLat != null)
              Padding(
                padding: const EdgeInsets.only(top: 12),
                child: Text('Lokasi: ${_locationService.currentLat}, ${_locationService.currentLng}', style: const TextStyle(color: Colors.blueAccent)),
              ),
            const SizedBox(height: 30),
            TextField(
              controller: _judulController,
              decoration: _inputDecoration('Judul Laporan', 'Contoh: Jalan Rusak'),
            ),
            const SizedBox(height: 16),
            TextField(
              controller: _deskripsiController,
              maxLines: 5,
              decoration: _inputDecoration('Deskripsi Kejadian', 'Ceritakan detail kejadian...'),
            ),
            const SizedBox(height: 30),
            ElevatedButton(
              onPressed: _submitReport,
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.green,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(vertical: 16),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                elevation: 2,
              ),
              child: const Text('Simpan Laporan', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildImagePreview() {
    if (kIsWeb) {
      return _cameraService.webImage != null
          ? Image.memory(_cameraService.webImage, fit: BoxFit.cover)
          : const Center(child: Text('Foto Belum Diambil', style: TextStyle(color: Colors.grey)));
    } else {
      return _cameraService.imageFile != null
          ? Image.file(_cameraService.imageFile!, fit: BoxFit.cover)
          : const Center(child: Text('Foto Belum Diambil', style: TextStyle(color: Colors.grey)));
    }
  }

  InputDecoration _inputDecoration(String label, String hint) {
    return InputDecoration(
      labelText: label,
      hintText: hint,
      filled: true,
      fillColor: Colors.white,
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide(color: Colors.grey[300]!),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide(color: Colors.grey[300]!),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: Colors.black, width: 2),
      ),
    );
  }
}

// --- Halaman Riwayat ---
class HistoryReportScreen extends StatefulWidget {
  const HistoryReportScreen({super.key});
  @override
  State<HistoryReportScreen> createState() => _HistoryReportScreenState();
}

class _HistoryReportScreenState extends State<HistoryReportScreen> {
  final DatabaseHelper _dbHelper = DatabaseHelper.instance;
  List<Map<String, dynamic>> _reports = [];

  @override
  void initState() {
    super.initState();
    _refreshReports();
  }

  Future<void> _refreshReports() async {
    final data = await _dbHelper.readAll();
    setState(() => _reports = data);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        leading: IconButton(icon: const Icon(Icons.arrow_back_ios_new), onPressed: () => Navigator.pop(context)),
        title: const Text('Riwayat Laporan', style: TextStyle(fontWeight: FontWeight.w600)),
        actions: [
          IconButton(icon: const Icon(Icons.refresh), onPressed: _refreshReports)
        ],
      ),
      body: _reports.isEmpty
          ? const Center(child: Text('Belum ada laporan.'))
          : ListView.builder(
              padding: const EdgeInsets.all(16),
              itemCount: _reports.length,
              itemBuilder: (context, index) {
                final item = _reports[index];
                return Card(
                  margin: const EdgeInsets.only(bottom: 16),
                  elevation: 2,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                  child: Padding(
                    padding: const EdgeInsets.all(12),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        ClipRRect(
                          borderRadius: BorderRadius.circular(12),
                          child: SizedBox(
                            width: 90,
                            height: 90,
                            child: _buildHistoryImage(item['imagePath']),
                          ),
                        ),
                        const SizedBox(width: 16),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(item['judul'], style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                              const SizedBox(height: 6),
                              Text(item['deskripsi'], maxLines: 2, overflow: TextOverflow.ellipsis),
                              const SizedBox(height: 10),
                              Row(
                                children: [
                                  const Icon(Icons.place, size: 14, color: Colors.redAccent),
                                  const SizedBox(width: 4),
                                  Text('${item['latitude']}, ${item['longitude']}', style: const TextStyle(fontSize: 11, color: Colors.grey)),
                                ],
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
    );
  }

  Widget _buildHistoryImage(String? imagePath) {
    if (imagePath == null) return const Icon(Icons.broken_image);
    if (kIsWeb) {
      return Image.network(imagePath, fit: BoxFit.cover, errorBuilder: (_, __, ___) => const Icon(Icons.broken_image));
    } else {
      return Image.file(File(imagePath), fit: BoxFit.cover, errorBuilder: (_, __, ___) => const Icon(Icons.broken_image));
    }
  }
}