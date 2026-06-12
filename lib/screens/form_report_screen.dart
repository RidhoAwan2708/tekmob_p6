import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import '../helpers/database_helper.dart';
import '../services/camera_service.dart';
import '../services/location_service.dart';

class FormReportScreen extends StatefulWidget {
  const FormReportScreen({super.key});
  @override
  State<FormReportScreen> createState() => _FormReportScreenState();
}

class _FormReportScreenState extends State<FormReportScreen> {
  final TextEditingController _judulController = TextEditingController();
  final TextEditingController _deskripsiController = TextEditingController();

  // Instance Services
  final CameraService _cameraService = CameraService();
  final LocationService _locationService = LocationService();
  final DatabaseHelper _dbHelper = DatabaseHelper.instance;

  bool _isLoading = false;

  Future<void> _getSensorData() async {
    setState(() => _isLoading = true);
    try {
      // 1. Ambil Foto
      bool photoTaken = await _cameraService.takePicture();
      
      if (photoTaken) {
        // 2. Ambil Lokasi
        // Cek return value (true/false)
        bool locationTaken = await _locationService.getCurrentLocation();
        
        if (!mounted) return;
        
        if (locationTaken) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Foto & Lokasi berhasil diambil!'), backgroundColor: Colors.green),
          );
        } else {
          // Jika gagal ambil lokasi (misal GPS lemah)
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Gagal ambil lokasi (Sinyal GPS lemah).'), 
              backgroundColor: Colors.orange
            ),
          );
        }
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

    // Validasi Data Sensor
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
    Navigator.pushReplacement(
      context,
      MaterialPageRoute(builder: (_) => const HistoryReportScreen()),
    );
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
            // Preview Foto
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
            
            // Tampilkan Lokasi jika berhasil diambil
            if (_locationService.currentLat != null)
              Padding(
                padding: const EdgeInsets.only(top: 12),
                child: Text(
                  'Lokasi: ${_locationService.currentLat}, ${_locationService.currentLng}', 
                  style: const TextStyle(color: Colors.blueAccent, fontWeight: FontWeight.w500)
                ),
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