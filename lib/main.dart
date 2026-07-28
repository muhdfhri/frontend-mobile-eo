import 'dart:async';
import 'package:flutter/material.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import 'package:dio/dio.dart';

// URL API Production - akan diisi setelah hosting online
const String apiBaseUrl = 'https://app.premier-engineering.co.id/api';

void main() {
  runApp(const ScannerApp());
}

class ScannerApp extends StatelessWidget {
  const ScannerApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: ThemeData.dark(useMaterial3: true).copyWith(
        primaryColor: const Color(0xFF3B82F6),
        scaffoldBackgroundColor: const Color(0xFF0F172A),
        colorScheme: const ColorScheme.dark(
          primary: Color(0xFF3B82F6),
          secondary: Color(0xFF10B981),
          surface: Color(0xFF1E293B),
        ),
      ),
      home: const AuthWrapper(),
    );
  }
}

class AuthWrapper extends StatefulWidget {
  const AuthWrapper({super.key});

  @override
  State<AuthWrapper> createState() => _AuthWrapperState();
}

class _AuthWrapperState extends State<AuthWrapper> {
  bool isLoggedIn = false;
  late final Dio dio;

  @override
  void initState() {
    super.initState();
    dio = Dio(BaseOptions(
      baseUrl: apiBaseUrl,
      connectTimeout: const Duration(seconds: 15),
      receiveTimeout: const Duration(seconds: 15),
      headers: {
        'Cache-Control': 'no-cache, no-store, must-revalidate',
        'Pragma': 'no-cache',
        'Expires': '0',
        'Accept': 'application/json',
      },
    ));
  }

  @override
  Widget build(BuildContext context) {
    return isLoggedIn 
      ? MainNavigationScreen(dio: dio, onLogout: () {
          dio.options.headers.remove('Authorization');
          setState(() => isLoggedIn = false);
        })
      : LoginScreen(onLoginSuccess: (token) {
          dio.options.headers['Authorization'] = 'Bearer $token';
          setState(() => isLoggedIn = true);
        });
  }
}

class LoginScreen extends StatefulWidget {
  final Function(String) onLoginSuccess;
  const LoginScreen({super.key, required this.onLoginSuccess});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final TextEditingController emailController = TextEditingController(text: 'admin@eo.com');
  final TextEditingController passwordController = TextEditingController(text: 'password');
  bool isLoading = false;
  final Dio dio = Dio(BaseOptions(baseUrl: apiBaseUrl));

  Future<void> login() async {
    setState(() => isLoading = true);
    try {
      final response = await dio.post('/login', data: {
        'email': emailController.text,
        'password': passwordController.text,
        'device_name': 'mobile_scanner',
      });
      if (mounted) {
        widget.onLoginSuccess(response.data['token']);
      }
    } catch (e) {
      if (!mounted) return;
      String errMsg = 'Login gagal. Periksa kredensial.';
      if (e is DioException && e.response?.data != null) {
        errMsg = e.response?.data['message'] ?? errMsg;
      }
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(errMsg), backgroundColor: Colors.redAccent),
      );
    } finally {
      if (mounted) setState(() => isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Center(
        child: SingleChildScrollView(
          child: Padding(
            padding: const EdgeInsets.all(32.0),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Icon(Icons.qr_code_scanner, size: 80, color: Color(0xFF3B82F6)),
                const SizedBox(height: 32),
                const Text(
                  'SCANNER APP',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 28, fontWeight: FontWeight.bold, letterSpacing: 2),
                ),
                const SizedBox(height: 8),
                Text(
                  'Event Seating Reservation System',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: Colors.white.withOpacity(0.5), fontSize: 14),
                ),
                const SizedBox(height: 48),
                TextField(
                  controller: emailController,
                  decoration: InputDecoration(
                    hintText: 'Email',
                    prefixIcon: const Icon(Icons.email_outlined),
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(16)),
                    filled: true,
                    fillColor: const Color(0xFF1E293B),
                  ),
                ),
                const SizedBox(height: 16),
                TextField(
                  controller: passwordController,
                  obscureText: true,
                  decoration: InputDecoration(
                    hintText: 'Password',
                    prefixIcon: const Icon(Icons.lock_outline),
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(16)),
                    filled: true,
                    fillColor: const Color(0xFF1E293B),
                  ),
                ),
                const SizedBox(height: 32),
                ElevatedButton(
                  onPressed: isLoading ? null : login,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF3B82F6),
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 18),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                  ),
                  child: isLoading 
                    ? const CircularProgressIndicator(color: Colors.white) 
                    : const Text('SIGN IN', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class MainNavigationScreen extends StatefulWidget {
  final Dio dio;
  final VoidCallback onLogout;
  const MainNavigationScreen({super.key, required this.dio, required this.onLogout});

  @override
  State<MainNavigationScreen> createState() => _MainNavigationScreenState();
}

class _MainNavigationScreenState extends State<MainNavigationScreen> {
  int _currentIndex = 0;
  bool _scannerPaused = false;
  late final List<Widget> _tabs;
  final GlobalKey<ScannerTabState> _scannerTabKey = GlobalKey<ScannerTabState>();

  @override
  void initState() {
    super.initState();
    _tabs = [
      ScannerTab(key: _scannerTabKey, dio: widget.dio),
      StatsTab(dio: widget.dio),
    ];
  }

  void _onTabChanged(int index) {
    setState(() {
      if (index == 0 && _scannerPaused) {
        _scannerTabKey.currentState?.resumeScanner();
        _scannerPaused = false;
      } else if (index != 0 && !_scannerPaused) {
        _scannerTabKey.currentState?.pauseScanner();
        _scannerPaused = true;
      }
      _currentIndex = index;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(_currentIndex == 0 ? 'TICKET SCANNER' : 'RESERVATION STATS', style: const TextStyle(fontWeight: FontWeight.bold, letterSpacing: 1)),
        centerTitle: true,
        backgroundColor: const Color(0xFF0F172A),
        actions: [
          IconButton(
            onPressed: widget.onLogout,
            icon: const Icon(Icons.logout, color: Colors.redAccent),
            tooltip: 'Logout',
          )
        ],
      ),
      body: IndexedStack(
        index: _currentIndex,
        children: _tabs,
      ),
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: _currentIndex,
        onTap: _onTabChanged,
        backgroundColor: const Color(0xFF1E293B),
        selectedItemColor: const Color(0xFF3B82F6),
        unselectedItemColor: Colors.white.withOpacity(0.5),
        items: const [
          BottomNavigationBarItem(
            icon: Icon(Icons.qr_code_scanner),
            label: 'Scan QR',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.bar_chart_outlined),
            label: 'Stats & Logs',
          ),
        ],
      ),
    );
  }
}

class ScannerTab extends StatefulWidget {
  final Dio dio;
  const ScannerTab({super.key, required this.dio});

  @override
  State<ScannerTab> createState() => ScannerTabState();
}

class ScannerTabState extends State<ScannerTab> with WidgetsBindingObserver {
  bool isScanning = true;
  bool _isProcessing = false;
  MobileScannerController controller = MobileScannerController();
  bool _isPausedExternally = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    controller.start();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    controller.dispose();
    super.dispose();
  }

  void pauseScanner() {
    _isPausedExternally = true;
    controller.stop();
  }

  void resumeScanner() {
    _isPausedExternally = false;
    if (isScanning) {
      controller.start();
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (_isPausedExternally) return;
    if (state == AppLifecycleState.resumed) {
      controller.start();
    } else {
      controller.stop();
    }
  }

  void _handleCapture(BarcodeCapture capture) async {
    if (!isScanning || _isProcessing) return;
    final List<Barcode> barcodes = capture.barcodes;
    for (final barcode in barcodes) {
      if (barcode.rawValue != null) {
        setState(() {
          isScanning = false;
          _isProcessing = true;
        });
        await _validateTicket(barcode.rawValue!);
        break;
      }
    }
  }

  Future<void> _validateTicket(String token) async {
    try {
      final response = await widget.dio.post('/scanner/validate', data: {'qr_token': token});
      if (mounted) {
        setState(() => _isProcessing = false);
        _showResultSheet(response.data, token);
      }
    } on DioException catch (e) {
      _showError(e.response?.data['message'] ?? 'QR Code tidak valid');
    }
  }

  void _showResultSheet(Map<String, dynamic> data, String token) {
    final int totalSeats = data['total_seats'] ?? 1;
    final int checkedInSeats = data['checked_in_seats'] ?? 0;
    final int remainingSeats = data['remaining_seats'] ?? 1;
    final bool isTableBooking = (data['table_name'] ?? '').toString().toUpperCase() != 'ECERAN';
    
    int selectedCount = 1;
    final int maxSelect = isTableBooking ? remainingSeats : 1;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => StatefulBuilder(
        builder: (context, setModalState) {
          final bool isInvalid = selectedCount > maxSelect;
          
          return Container(
            padding: const EdgeInsets.only(left: 32, right: 32, top: 32, bottom: 48),
            decoration: const BoxDecoration(
              color: Color(0xFF1E293B),
              borderRadius: BorderRadius.vertical(top: Radius.circular(32)),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 80, height: 80,
                  decoration: BoxDecoration(
                    color: isInvalid ? Colors.red.withOpacity(0.1) : Colors.green.withOpacity(0.1), 
                    shape: BoxShape.circle
                  ),
                  child: Icon(
                    isInvalid ? Icons.error : Icons.check_circle, 
                    color: isInvalid ? Colors.red : Colors.green, 
                    size: 48
                  ),
                ),
                const SizedBox(height: 24),
                Text(
                  data['guest_name'] ?? 'Unknown Guest', 
                  textAlign: TextAlign.center,
                  style: const TextStyle(fontSize: 28, fontWeight: FontWeight.bold)
                ),
                const SizedBox(height: 8),
                Text(
                  '${data['table_name']} • ${data['seat_no']}', 
                  textAlign: TextAlign.center,
                  style: TextStyle(color: Colors.white.withOpacity(0.6), fontSize: 16, fontWeight: FontWeight.w500)
                ),
                if (data['event_name'] != null) ...[
                  const SizedBox(height: 8),
                  Text(
                    data['event_name'],
                    style: const TextStyle(color: Color(0xFF3B82F6), fontWeight: FontWeight.bold)
                  ),
                ],
                const SizedBox(height: 20),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                  decoration: BoxDecoration(
                    color: Colors.black.withOpacity(0.2),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    'Checked-in: $checkedInSeats / $totalSeats',
                    style: TextStyle(
                      fontWeight: FontWeight.bold, 
                      color: isTableBooking ? const Color(0xFF3B82F6) : const Color(0xFF10B981), 
                      fontSize: 14
                    ),
                  ),
                ),
                const SizedBox(height: 24),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                  decoration: BoxDecoration(
                    color: isTableBooking ? const Color(0xFF3B82F6).withOpacity(0.1) : Colors.blueGrey.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        isTableBooking ? Icons.people : Icons.person,
                        color: isTableBooking ? const Color(0xFF3B82F6) : Colors.white70,
                        size: 20,
                      ),
                      const SizedBox(width: 8),
                      Text(
                        isTableBooking 
                          ? 'TABLE BOOKING - Select number of guests entering'
                          : 'INDIVIDUAL SEAT - 1 guest per ticket',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.bold,
                          color: isTableBooking ? const Color(0xFF3B82F6) : Colors.white70,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    IconButton(
                      onPressed: selectedCount > 1 
                        ? () => setModalState(() => selectedCount--) 
                        : null,
                      icon: Icon(
                        Icons.remove_circle_outline, 
                        size: 44, 
                        color: selectedCount > 1 ? const Color(0xFF3B82F6) : Colors.white.withOpacity(0.2)
                      ),
                    ),
                    const SizedBox(width: 16),
                    Container(
                      width: 80,
                      padding: const EdgeInsets.symmetric(vertical: 8),
                      decoration: BoxDecoration(
                        color: Colors.black.withOpacity(0.3),
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(
                          color: isInvalid 
                            ? Colors.redAccent.withOpacity(0.5) 
                            : Colors.white.withOpacity(0.1),
                        ),
                      ),
                      child: Text(
                        '$selectedCount',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 32, 
                          fontWeight: FontWeight.bold,
                          color: isInvalid ? Colors.redAccent : Colors.white,
                        ),
                      ),
                    ),
                    const SizedBox(width: 16),
                    IconButton(
                      onPressed: selectedCount < maxSelect 
                        ? () => setModalState(() => selectedCount++) 
                        : null,
                      icon: Icon(
                        Icons.add_circle_outline, 
                        size: 44, 
                        color: selectedCount < maxSelect ? const Color(0xFF3B82F6) : Colors.white.withOpacity(0.2)
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Text(
                  'Max: $maxSelect guest${maxSelect > 1 ? 's' : ''} can check in',
                  style: TextStyle(
                    fontSize: 12,
                    color: isInvalid ? Colors.redAccent : Colors.white.withOpacity(0.4),
                    fontWeight: isInvalid ? FontWeight.bold : FontWeight.normal,
                  ),
                ),
                if (isInvalid)
                  Padding(
                    padding: const EdgeInsets.only(top: 4),
                    child: Text(
                      'This ticket only allows 1 guest!',
                      style: TextStyle(fontSize: 11, color: Colors.redAccent.withOpacity(0.8)),
                    ),
                  ),
                const SizedBox(height: 24),
                SizedBox(
                  width: double.infinity, height: 60,
                  child: ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: isInvalid ? Colors.red : const Color(0xFF3B82F6), 
                      foregroundColor: Colors.white, 
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16))
                    ),
                    onPressed: isInvalid ? null : () => _checkIn(token, selectedCount),
                    child: Text(
                      isInvalid 
                        ? 'INVALID SELECTION'
                        : (isTableBooking
                            ? 'CHECK-IN $selectedCount GUEST${selectedCount > 1 ? 'S' : ''}'
                            : 'CONFIRM CHECK-IN'),
                      style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                    ),
                  ),
                ),
              ],
            ),
          );
        }
      ),
    ).then((_) {
      if (mounted) {
        setState(() {
          isScanning = true;
          _isProcessing = false;
        });
        if (!_isPausedExternally) {
          controller.start();
        }
      }
    });
  }

  Future<void> _checkIn(String token, int count) async {
    try {
      await widget.dio.post('/scanner/checkin', data: {
        'qr_token': token,
        'check_in_count': count,
      });
      if (mounted) {
        Navigator.pop(context); // Menutup Modal Bottom Sheet langsung agar siap scan tiket berikutnya
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Check-in berhasil ($count tamu)'), 
            backgroundColor: Colors.green,
            duration: const Duration(seconds: 2),
          )
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Gagal: ${e is DioException ? (e.response?.data?['message'] ?? e.message) : e}'), 
            backgroundColor: Colors.redAccent
          )
        );
      }
    }
  }

  void _showError(String msg) {
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(msg), backgroundColor: Colors.redAccent)
      );
      setState(() {
        isScanning = true;
        _isProcessing = false;
      });
      if (!_isPausedExternally) {
        controller.start();
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        MobileScanner(controller: controller, onDetect: _handleCapture),
        Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                width: 250, height: 250,
                decoration: BoxDecoration(
                  border: Border.all(color: const Color(0xFF3B82F6), width: 4), 
                  borderRadius: BorderRadius.circular(40)
                ),
              ),
              const SizedBox(height: 24),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 8),
                decoration: BoxDecoration(
                  color: Colors.black.withOpacity(0.6),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: const Text(
                  'Arahkan kamera ke QR Code tiket',
                  style: TextStyle(color: Colors.white, fontSize: 14),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class StatsTab extends StatefulWidget {
  final Dio dio;
  const StatsTab({super.key, required this.dio});

  @override
  State<StatsTab> createState() => _StatsTabState();
}

class _StatsTabState extends State<StatsTab> {
  bool _isLoading = true;
  bool _isRetrying = false;
  String? _errorMessage;
  List<dynamic> _events = [];
  List<dynamic> _recentCheckins = [];
  String _tableSearchQuery = '';
  String _selectedCategory = 'ALL';
  final TextEditingController _tableSearchController = TextEditingController();
  Timer? _autoRefreshTimer;

  String _getTableCategory(dynamic table) {
    if (table == null) return 'LAINNYA';
    final map = table is Map ? table : {};
    final String? cat = map['category'] ?? map['category_name'] ?? map['seating_category'] ?? map['type'];
    if (cat != null && cat.toString().trim().isNotEmpty) {
      return cat.toString().trim().toUpperCase();
    }
    final String name = (map['name'] ?? '').toString().toUpperCase();
    if (name.contains('VVIP')) return 'VVIP';
    if (name.contains('VIP')) return 'VIP';
    if (name.contains('SPONSOR')) return 'SPONSOR';
    if (name.contains('KURSI') || name.contains('CHAIR') || name.contains('ECERAN')) return 'KURSI';
    return 'LAINNYA';
  }

  @override
  void initState() {
    super.initState();
    _loadStats();
    _startAutoRefresh();
  }

  void _startAutoRefresh() {
    _autoRefreshTimer?.cancel();
    _autoRefreshTimer = Timer.periodic(const Duration(seconds: 5), (_) {
      if (mounted && !_isLoading) {
        _loadStats(isSilent: true);
      }
    });
  }

  @override
  void dispose() {
    _autoRefreshTimer?.cancel();
    _tableSearchController.dispose();
    super.dispose();
  }

  Future<void> _loadStats({bool isSilent = false}) async {
    if (!mounted) return;
    if (!isSilent) {
      setState(() {
        _isLoading = true;
        _errorMessage = null;
        _isRetrying = false;
      });
    }

    try {
      // Cache-busting timestamp parameter & Headers to prevent GET response caching
      final timestamp = DateTime.now().millisecondsSinceEpoch;
      final response = await widget.dio.get(
        '/scanner/stats',
        queryParameters: {'_t': timestamp},
        options: Options(
          headers: {
            'Cache-Control': 'no-cache, no-store, must-revalidate',
            'Pragma': 'no-cache',
            'Expires': '0',
          },
        ),
      );
      if (mounted) {
        final List<dynamic> events = List<dynamic>.from(response.data['events'] ?? []);
        final List<dynamic> backendCheckins = List<dynamic>.from(response.data['recent_checkins'] ?? []);
        List<dynamic> recentCheckins = backendCheckins;

        // Jika backend tidak mengirim recent_checkins (atau kosong), derive dari data tables
        if (recentCheckins.isEmpty && events.isNotEmpty) {
          try {
            final List<Map<String, dynamic>> derivedLogs = [];
            for (final dynamic rawEvent in events) {
              if (rawEvent == null) continue;
              final Map<dynamic, dynamic> event = rawEvent as Map;
              final dynamic rawTables = event['tables'];
              if (rawTables == null) continue;
              final List<dynamic> tables = rawTables is List ? rawTables : [];
              for (final dynamic rawTable in tables) {
                if (rawTable == null) continue;
                final Map<dynamic, dynamic> table = rawTable as Map;
                final dynamic rawCheckedIn = table['checked_in_count'];
                final dynamic rawCapacity = table['capacity'];
                final dynamic rawSold = table['sold_count'];
                final dynamic rawName = table['name'];
                final int checkedIn = _parseInt(rawCheckedIn, 0);
                final int capacity = _parseInt(rawCapacity, 0);
                final int soldCount = _parseInt(rawSold, 0);
                if (checkedIn > 0) {
                  derivedLogs.add(<String, dynamic>{
                    'guest_name': rawName?.toString() ?? '-',
                    'seat_info': 'Kapasitas: $capacity | Terisi: $soldCount | Cek-in: $checkedIn',
                    'checked_in_at': null,
                    'checked_in_seats': checkedIn,
                    'total_seats': capacity,
                  });
                }
              }
            }
            // Urutkan: yang paling banyak checked_in tampil di atas
            derivedLogs.sort((Map<String, dynamic> a, Map<String, dynamic> b) {
              return _parseInt(b['checked_in_seats'], 0).compareTo(_parseInt(a['checked_in_seats'], 0));
            });
            recentCheckins = derivedLogs;
          } catch (deriveError) {
            // Jika derive gagal, tetap tampilkan data yang ada (tidak crash)
            debugPrint('[Log Cek-In] Derive error: $deriveError');
          }
        }

        setState(() {
          _events = events;
          _recentCheckins = recentCheckins;
          _isLoading = false;
          _errorMessage = null;
        });
      }
    } catch (e) {
      if (!mounted) return;
      if (!isSilent) {
        String details = e.toString();
        if (e is DioException) {
          if (e.response != null) {
            details = 'HTTP ${e.response?.statusCode}';
          } else if (e.type == DioExceptionType.connectionTimeout) {
            details = 'Connection timeout';
          } else if (e.type == DioExceptionType.connectionError) {
            details = 'Cannot connect to server';
          } else {
            details = e.message ?? e.toString();
          }
        }
        setState(() {
          _errorMessage = 'Failed to load stats.\n$details';
          _isLoading = false;
        });
      }
    }
  }

  Future<void> _retryLoad() async {
    setState(() => _isRetrying = true);
    await _loadStats();
    if (mounted) setState(() => _isRetrying = false);
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return const Center(child: CircularProgressIndicator());
    }

    if (_errorMessage != null) {
      return Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24.0),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(Icons.error_outline, size: 64, color: Colors.redAccent),
              const SizedBox(height: 16),
              Text(
                _errorMessage!, 
                textAlign: TextAlign.center, 
                style: TextStyle(fontSize: 14, color: Colors.white.withOpacity(0.8))
              ),
              const SizedBox(height: 24),
              ElevatedButton.icon(
                onPressed: _isRetrying ? null : _retryLoad,
                icon: _isRetrying 
                  ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                  : const Icon(Icons.refresh, color: Colors.white),
                label: Text(_isRetrying ? 'Loading...' : 'Try Again', style: const TextStyle(color: Colors.white)),
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF3B82F6),
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                ),
              ),
            ],
          ),
        ),
      );
    }

    return RefreshIndicator(
      onRefresh: _loadStats,
      child: SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        child: Padding(
          padding: const EdgeInsets.all(16.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              ..._events.map((event) => _buildEventStatsCard(event)),
              const SizedBox(height: 24),
              _buildRecentCheckinsSection(),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildEventStatsCard(dynamic event) {
    final stats = event['stats'];
    final int total = _parseInt(stats['total_seats'], 0);
    final int sold = _parseInt(stats['sold_seats'], 0);
    final int checkedIn = _parseInt(stats['checked_in_seats'], 0);
    final int available = _parseInt(stats['available_seats'], 0);
    final double checkinRate = (stats['checkin_rate'] as num?)?.toDouble() ?? 0.0;
    final int soldTotal = _parseInt(stats['sold_total'], 0);
    final String checkinRateDisplay = soldTotal > 0 ? '$checkinRate%' : '0%';

    return Card(
      margin: const EdgeInsets.only(bottom: 20),
      color: const Color(0xFF1E293B),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      elevation: 4,
      child: Padding(
        padding: const EdgeInsets.all(20.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              event['name'] ?? 'Event',
              style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: Colors.white),
            ),
            if (event['event_date'] != null) ...[
              const SizedBox(height: 4),
              Text(
                _formatDate(event['event_date']),
                style: TextStyle(color: Colors.white.withOpacity(0.5), fontSize: 13),
              ),
            ],
            const SizedBox(height: 20),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text('Check-in Progress', style: TextStyle(fontWeight: FontWeight.bold)),
                Text('$checkedIn / $soldTotal Sold ($checkinRateDisplay)', 
                  style: const TextStyle(color: Color(0xFF10B981), fontWeight: FontWeight.bold)),
              ],
            ),
            const SizedBox(height: 8),
            ClipRRect(
              borderRadius: BorderRadius.circular(10),
              child: LinearProgressIndicator(
                value: soldTotal > 0 ? (checkedIn / soldTotal) : 0,
                minHeight: 12,
                backgroundColor: Colors.white.withOpacity(0.1),
                valueColor: const AlwaysStoppedAnimation<Color>(Color(0xFF10B981)),
              ),
            ),
            const SizedBox(height: 24),
            GridView.count(
              crossAxisCount: 2,
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              mainAxisSpacing: 12,
              crossAxisSpacing: 12,
              childAspectRatio: 1.7,
              children: [
                _buildStatGridItem('TOTAL KURSI', total.toString(), Icons.event_seat, const Color(0xFF3B82F6)),
                _buildStatGridItem('BELUM TERJUAL', available.toString(), Icons.event_seat_outlined, Colors.blueGrey),
                _buildStatGridItem('TERJUAL', sold.toString(), Icons.confirmation_number_outlined, const Color(0xFFF59E0B)),
                _buildStatGridItem('CEK-IN', checkedIn.toString(), Icons.check_circle_outline, const Color(0xFF10B981)),
              ],
            ),
            const SizedBox(height: 20),
            Builder(
              builder: (context) {
                final rawTables = (event['tables'] as List?) ?? [];

                // Collect categories dynamically
                final Set<String> categoriesSet = {'ALL'};
                for (var t in rawTables) {
                  categoriesSet.add(_getTableCategory(t));
                }
                final List<String> availableCategories = categoriesSet.toList();
                final String activeCategory = availableCategories.contains(_selectedCategory) ? _selectedCategory : 'ALL';

                final filteredTables = rawTables.where((table) {
                  // Search query filter
                  if (_tableSearchQuery.trim().isNotEmpty) {
                    final String name = (table['name'] ?? '').toString().toLowerCase();
                    if (!name.contains(_tableSearchQuery.trim().toLowerCase())) {
                      return false;
                    }
                  }
                  // Category filter
                  if (activeCategory != 'ALL') {
                    final String cat = _getTableCategory(table);
                    if (cat != activeCategory) {
                      return false;
                    }
                  }
                  return true;
                }).toList();

                return Theme(
                  data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
                  child: ExpansionTile(
                    title: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text(
                          'DETAIL KUOTA MEJA / KURSI', 
                          style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, letterSpacing: 1, color: Color(0xFF3B82F6))
                        ),
                        if (rawTables.isNotEmpty)
                          Text(
                            '${filteredTables.length}/${rawTables.length}',
                            style: TextStyle(fontSize: 11, color: Colors.white.withOpacity(0.5)),
                          ),
                      ],
                    ),
                    tilePadding: EdgeInsets.zero,
                    childrenPadding: EdgeInsets.zero,
                    children: [
                      const SizedBox(height: 8),
                      if (rawTables.isNotEmpty)
                        Padding(
                          padding: const EdgeInsets.only(bottom: 12.0),
                          child: Row(
                            children: [
                              Expanded(
                                flex: 3,
                                child: TextField(
                                  controller: _tableSearchController,
                                  onChanged: (val) {
                                    setState(() {
                                      _tableSearchQuery = val;
                                    });
                                  },
                                  decoration: InputDecoration(
                                    hintText: 'Cari meja...',
                                    hintStyle: TextStyle(color: Colors.white.withOpacity(0.4), fontSize: 11),
                                    prefixIcon: const Icon(Icons.search, size: 16, color: Color(0xFF3B82F6)),
                                    suffixIcon: _tableSearchQuery.isNotEmpty
                                        ? IconButton(
                                            icon: const Icon(Icons.clear, size: 14, color: Colors.white54),
                                            onPressed: () {
                                              _tableSearchController.clear();
                                              setState(() {
                                                _tableSearchQuery = '';
                                              });
                                            },
                                          )
                                        : null,
                                    filled: true,
                                    fillColor: Colors.black.withOpacity(0.3),
                                    contentPadding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                                    border: OutlineInputBorder(
                                      borderRadius: BorderRadius.circular(10),
                                      borderSide: BorderSide(color: Colors.white.withOpacity(0.1)),
                                    ),
                                    enabledBorder: OutlineInputBorder(
                                      borderRadius: BorderRadius.circular(10),
                                      borderSide: BorderSide(color: Colors.white.withOpacity(0.1)),
                                    ),
                                    focusedBorder: OutlineInputBorder(
                                      borderRadius: BorderRadius.circular(10),
                                      borderSide: const BorderSide(color: Color(0xFF3B82F6)),
                                    ),
                                  ),
                                  style: const TextStyle(fontSize: 12, color: Colors.white),
                                ),
                              ),
                              const SizedBox(width: 8),
                              InkWell(
                                borderRadius: BorderRadius.circular(10),
                                onTap: null,
                                child: Container(
                                  height: 44,
                                  padding: const EdgeInsets.symmetric(horizontal: 10),
                                  decoration: BoxDecoration(
                                    color: Colors.black.withOpacity(0.3),
                                    borderRadius: BorderRadius.circular(10),
                                    border: Border.all(
                                      color: activeCategory != 'ALL' ? const Color(0xFF3B82F6) : Colors.white.withOpacity(0.1),
                                    ),
                                  ),
                                  child: DropdownButtonHideUnderline(
                                    child: DropdownButton<String>(
                                      value: activeCategory,
                                      dropdownColor: const Color(0xFF1E293B),
                                      isDense: false,
                                      alignment: Alignment.centerLeft,
                                      icon: const Icon(Icons.arrow_drop_down, color: Color(0xFF3B82F6), size: 22),
                                      style: const TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.bold),
                                      onChanged: (String? newValue) {
                                        if (newValue != null) {
                                          setState(() {
                                            _selectedCategory = newValue;
                                          });
                                        }
                                      },
                                      items: availableCategories.map<DropdownMenuItem<String>>((String cat) {
                                        return DropdownMenuItem<String>(
                                          value: cat,
                                          child: Padding(
                                            padding: const EdgeInsets.symmetric(vertical: 4),
                                            child: Text(
                                              cat == 'ALL' ? 'ALL CATEGORY' : cat,
                                              style: TextStyle(
                                                fontSize: 11,
                                                fontWeight: cat == activeCategory ? FontWeight.bold : FontWeight.normal,
                                                color: cat == activeCategory ? const Color(0xFF3B82F6) : Colors.white,
                                              ),
                                            ),
                                          ),
                                        );
                                      }).toList(),
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      if (rawTables.isEmpty)
                        const Padding(
                          padding: EdgeInsets.symmetric(vertical: 8.0),
                          child: Text('Tidak ada data meja/kursi.', style: TextStyle(color: Colors.grey, fontSize: 13)),
                        )
                      else if (filteredTables.isEmpty)
                        const Padding(
                          padding: EdgeInsets.symmetric(vertical: 12.0),
                          child: Text('Meja / kursi tidak ditemukan.', style: TextStyle(color: Colors.grey, fontSize: 13)),
                        )
                      else
                        ListView.separated(
                          shrinkWrap: true,
                          physics: const NeverScrollableScrollPhysics(),
                          itemCount: filteredTables.length,
                          separatorBuilder: (context, index) => const SizedBox(height: 8),
                          itemBuilder: (context, index) {
                            final table = filteredTables[index];
                            final String name = table['name'] ?? '';
                            final String bookingMode = table['booking_mode'] ?? 'seat';
                            final int capacity = _parseInt(table['capacity'], 0);
                            final int soldCount = _parseInt(table['sold_count'], 0);
                            final int checkedInCount = _parseInt(table['checked_in_count'], 0);
                            final int availableCount = capacity - soldCount;
                            final double fillRatio = capacity > 0 ? (soldCount / capacity) : 0;
                            final bool isFull = soldCount >= capacity;

                            Color barColor;
                            if (isFull) {
                              barColor = Colors.redAccent;
                            } else if (fillRatio > 0.7) {
                              barColor = const Color(0xFFF59E0B);
                            } else if (fillRatio > 0) {
                              barColor = const Color(0xFF3B82F6);
                            } else {
                              barColor = Colors.blueGrey;
                            }

                            return Container(
                              decoration: BoxDecoration(
                                color: Colors.black.withOpacity(0.25),
                                borderRadius: BorderRadius.circular(10),
                                border: Border.all(
                                  color: isFull
                                      ? Colors.redAccent.withOpacity(0.3)
                                      : (soldCount > 0 ? barColor.withOpacity(0.3) : Colors.white.withOpacity(0.05)),
                                  width: 1,
                                ),
                              ),
                              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Row(
                                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                    children: [
                                      Expanded(
                                        child: Row(
                                          children: [
                                            Icon(
                                              bookingMode == 'table' ? Icons.table_bar : Icons.chair,
                                              size: 14,
                                              color: barColor.withOpacity(0.7),
                                            ),
                                            const SizedBox(width: 4),
                                            Expanded(
                                              child: Text(
                                                name,
                                                style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 12, color: Colors.white),
                                                overflow: TextOverflow.ellipsis,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                      Container(
                                        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                        decoration: BoxDecoration(
                                          color: barColor.withOpacity(0.15),
                                          borderRadius: BorderRadius.circular(6),
                                        ),
                                        child: Text(
                                          '$soldCount / $capacity',
                                          style: TextStyle(fontWeight: FontWeight.bold, fontSize: 11, color: barColor),
                                        ),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 4),
                                  ClipRRect(
                                    borderRadius: BorderRadius.circular(4),
                                    child: LinearProgressIndicator(
                                      value: fillRatio,
                                      minHeight: 5,
                                      backgroundColor: Colors.white.withOpacity(0.08),
                                      valueColor: AlwaysStoppedAnimation<Color>(barColor),
                                    ),
                                  ),
                                  const SizedBox(height: 6),
                                  Row(
                                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                    children: [
                                      Row(
                                        children: [
                                          Text('Terisi: $soldCount | ', style: TextStyle(fontSize: 10, color: Colors.white.withOpacity(0.6))),
                                          Text('Sisa Kuota: $availableCount', style: TextStyle(fontSize: 10, color: Colors.white.withOpacity(0.6))),
                                        ],
                                      ),
                                      Container(
                                        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                        decoration: BoxDecoration(
                                          color: checkedInCount > 0 
                                            ? const Color(0xFF10B981).withOpacity(0.2) 
                                            : Colors.grey.withOpacity(0.15),
                                          borderRadius: BorderRadius.circular(6),
                                          border: Border.all(
                                            color: checkedInCount > 0 ? const Color(0xFF10B981) : Colors.transparent,
                                            width: 0.8,
                                          ),
                                        ),
                                        child: Text(
                                          '✓ $checkedInCount Cek-in',
                                          style: TextStyle(
                                            fontSize: 10, 
                                            fontWeight: FontWeight.bold,
                                            color: checkedInCount > 0 ? const Color(0xFF10B981) : Colors.white38,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                            );
                          },
                        ),
                    ],
                  ),
                );
              },
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildStatGridItem(String title, String value, IconData icon, Color color) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.black.withOpacity(0.2),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: color.withOpacity(0.3), width: 1),
      ),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      child: Row(
        children: [
          Icon(icon, color: color, size: 22),
          const SizedBox(width: 8),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(value, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Colors.white)),
                Text(title, maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 9, fontWeight: FontWeight.bold, color: Colors.white.withOpacity(0.4))),
              ],
            ),
          ),
        ],
      ),
    );
  }

  String _formatDate(String dateStr) {
    try {
      final dt = DateTime.parse(dateStr);
      final months = ['Jan', 'Feb', 'Mar', 'Apr', 'Mei', 'Jun', 'Jul', 'Agu', 'Sep', 'Okt', 'Nov', 'Des'];
      return '${dt.day} ${months[dt.month - 1]} ${dt.year}';
    } catch (_) {
      return dateStr;
    }
  }

  Widget _buildRecentCheckinsSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Padding(
          padding: EdgeInsets.symmetric(horizontal: 4.0),
          child: Text('LOG CEK-IN TERBARU', style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold, letterSpacing: 1, color: Color(0xFF3B82F6))),
        ),
        const SizedBox(height: 12),
        if (_recentCheckins.isEmpty)
          Card(
            color: const Color(0xFF1E293B),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
            child: const Padding(
              padding: EdgeInsets.all(24.0),
              child: Center(child: Text('Belum ada tiket yang dicek-in.', style: TextStyle(color: Colors.grey))),
            ),
          )
        else
          Card(
            color: const Color(0xFF1E293B),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
            child: ListView.separated(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: _recentCheckins.length,
              separatorBuilder: (context, index) => Divider(color: Colors.white.withOpacity(0.05), height: 1),
              itemBuilder: (context, index) {
                final log = _recentCheckins[index];
                final String timeStr = log['checked_in_at'] != null ? _formatIsoTime(log['checked_in_at']) : '-';
                
                final int checkedIn = _parseInt(log['checked_in_seats'] ?? log['checked_in_count'] ?? log['checked_in'] ?? log['check_in_count'], 0);
                int total = _parseInt(log['total_seats'] ?? log['capacity'] ?? log['seats_count'], 0);
                
                // Fallback: parse total & checked-in seats from seat_info string (e.g. "Table VIP A (5/10 seats)")
                if (total == 0 && log['seat_info'] != null) {
                  final RegExp matchPattern = RegExp(r'\((\d+)/(\d+)');
                  final match = matchPattern.firstMatch(log['seat_info'].toString());
                  if (match != null) {
                    total = int.tryParse(match.group(2) ?? '0') ?? 0;
                  }
                }

                final int remainingToCheckIn = total > checkedIn ? (total - checkedIn) : 0;
                final bool isPartial = total > 0 && remainingToCheckIn > 0;
                final bool isFullyCheckedIn = total > 0 && remainingToCheckIn == 0;

                String badgeLabel;
                Color badgeColor;
                if (total > 0) {
                  if (isFullyCheckedIn) {
                    badgeLabel = '✓ LENGKAP ($checkedIn/$total)';
                    badgeColor = const Color(0xFF10B981);
                  } else {
                    badgeLabel = 'SISA $remainingToCheckIn KURSI';
                    badgeColor = const Color(0xFFF59E0B);
                  }
                } else if (checkedIn > 0) {
                  badgeLabel = '✓ $checkedIn CEK-IN';
                  badgeColor = const Color(0xFF10B981);
                } else {
                  badgeLabel = '✓ BARU CEK-IN';
                  badgeColor = const Color(0xFF10B981);
                }

                return ListTile(
                  contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
                  leading: Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: badgeColor.withOpacity(0.15), 
                      shape: BoxShape.circle,
                    ),
                    child: Icon(
                      isPartial ? Icons.group : Icons.person, 
                      color: badgeColor, 
                      size: 20
                    ),
                  ),
                  title: Row(
                    children: [
                      Expanded(
                        child: Text(
                          log['guest_name'] ?? '-', 
                          style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                        decoration: BoxDecoration(
                          color: badgeColor.withOpacity(0.15),
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(
                            color: badgeColor.withOpacity(0.6),
                            width: 0.8,
                          ),
                        ),
                        child: Text(
                          badgeLabel,
                          style: TextStyle(
                            fontSize: 10, 
                            fontWeight: FontWeight.bold, 
                            color: badgeColor,
                          ),
                        ),
                      ),
                    ],
                  ),
                  subtitle: Padding(
                    padding: const EdgeInsets.only(top: 4.0),
                    child: Text(
                      log['seat_info'] ?? '-', 
                      style: TextStyle(color: Colors.white.withOpacity(0.5), fontSize: 13)
                    ),
                  ),
                  trailing: Text(timeStr, style: const TextStyle(fontSize: 12, color: Colors.grey)),
                );
              },
            ),
          ),
      ],
    );
  }

  String _formatIsoTime(String isoString) {
    try {
      final dateTime = DateTime.parse(isoString).toLocal();
      return '${dateTime.hour.toString().padLeft(2, '0')}:${dateTime.minute.toString().padLeft(2, '0')}';
    } catch (e) {
      return isoString;
    }
  }

  int _parseInt(dynamic value, int fallback) {
    if (value == null) return fallback;
    if (value is int) return value;
    if (value is double) return value.toInt();
    if (value is num) return value.toInt();
    if (value is String) {
      final parsed = int.tryParse(value.trim());
      if (parsed != null) return parsed;
      final parsedDouble = double.tryParse(value.trim());
      if (parsedDouble != null) return parsedDouble.toInt();
    }
    return fallback;
  }
}
