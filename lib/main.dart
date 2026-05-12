import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:local_auth/local_auth.dart';
import 'package:local_auth/error_codes.dart' as auth_error;
import 'package:http/http.dart' as http;

void main() {
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'WiFi Authenticator',
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.redAccent),
        useMaterial3: true,
      ),
      home: const WifiFingerprintPage(),
    );
  }
}

class WifiFingerprintPage extends StatefulWidget {
  const WifiFingerprintPage({super.key});

  @override
  State<WifiFingerprintPage> createState() => _WifiFingerprintPageState();
}

class _WifiFingerprintPageState extends State<WifiFingerprintPage> {
  final LocalAuthentication auth = LocalAuthentication();
  String _status = 'LOCKED';
  Color _statusColor = Colors.grey;
  bool _isProcessing = false;
  String _serverIp = '192.168.1.135';
  final String _serverPort = '5001';

  String get _baseUrl => 'http://$_serverIp:$_serverPort';

  Future<void> _scanAndSignal() async {
    bool authenticated = false;
    
    try {
      setState(() {
        _isProcessing = true;
        _status = 'Scanning...';
        _statusColor = Colors.blue;
      });

      //  Authenticate part
      authenticated = await auth.authenticate(
        localizedReason: 'Scan fingerprint to signal the mainframe.',
        options: const AuthenticationOptions(
          stickyAuth: true,
          biometricOnly: true,
        ),
      );

      if (authenticated) {
      
        setState(() {
          _status = 'Authorized. Transmitting...';
          _statusColor = Colors.green;
        });
        await _sendSignal('/alert', 'SUCCESS: COMPUTER ALERTED', const Color.fromARGB(255, 22, 23, 22)!);

      } else {
      
        setState(() {
          _status = 'WRONG FINGERPRINT\nREPORTING BREACH...';
          _statusColor = Colors.red;
        });
        await _sendSignal('/breach', 'BREACH REPORTED TO SERVER', Colors.red);
      }

    } on PlatformException catch (e) {
      // Hardware Errors
      setState(() {
        _status = "Error: ${e.message}";
        _statusColor = Colors.orange;
      });
    } finally {
      if (mounted) {
        setState(() => _isProcessing = false);
      }
    }
  }

 
  Future<void> _sendSignal(String endpoint, String successMessage, Color successColor) async {
    try {
      final response = await http.get(Uri.parse('$_baseUrl$endpoint')).timeout(
        const Duration(seconds: 5),
      );

      if (response.statusCode == 200) {
        setState(() {
           _status = successMessage;
           _statusColor = successColor;
        });
      } else {
        setState(() {
           _status = 'Server Error: ${response.statusCode}';
           _statusColor = Colors.orange;
        });
      }
    } catch (e) {
      setState(() {
        _status = 'Connection Failed.\nCheck IP & Firewall.';
        _statusColor = Colors.orange;
      });
      print("Error sending signal: $e");
    }
  }
  void _showConfigDialog() {
    final TextEditingController ipController = TextEditingController(text: _serverIp);

    showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: const Text('Target Configuration'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text('Enter the IP address of the Python server:'),
              const SizedBox(height: 10),
              TextField(
                controller: ipController,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(
                  border: OutlineInputBorder(),
                  labelText: 'IP Address',
                  hintText: '192.168.1.X',
                ),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('CANCEL'),
            ),
            ElevatedButton(
              onPressed: () {
                setState(() {
                  _serverIp = ipController.text.trim();
                });
                Navigator.pop(context);
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(content: Text('Target IP set to $_serverIp')),
                );
              },
              child: const Text('UPDATE'),
            ),
          ],
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        
        leading: GestureDetector(
          onTap: _showConfigDialog,
          behavior: HitTestBehavior.translucent,
          child: Container(
            color: Colors.transparent, // Completely invisible
            width: 56,
            height: 56,
          ),
        ),
        title: const Text('Security Console'),
        backgroundColor: Colors.black87,
        foregroundColor: Colors.white,
      ),
      body: Padding(
        padding: const EdgeInsets.all(30.0),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            // Visual Indicator
            AnimatedContainer(
              duration: const Duration(milliseconds: 300),
              padding: const EdgeInsets.all(30),
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: _statusColor.withOpacity(0.2),
                border: Border.all(color: _statusColor, width: 5),
              ),
              child: Icon(
                _status.contains('SUCCESS') ? Icons.check : 
                _status.contains('BREACH') ? Icons.warning : Icons.fingerprint,
                size: 80,
                color: _statusColor,
              ),
            ),
            const SizedBox(height: 40),
            
            // Status Text
            Text(
              _status,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 22, 
                fontWeight: FontWeight.bold,
                color: _statusColor,
              ),
            ),

            const SizedBox(height: 60),


            SizedBox(
              width: double.infinity,
              height: 60,
              child: _isProcessing
                ? const Center(
                    child: CircularProgressIndicator(color: Colors.black87),
                  )
                : ElevatedButton.icon(
                      onPressed: _scanAndSignal,
                      icon: const Icon(Icons.fingerprint, size: 30),
                      label: const Text(
                        "SCAN FINGER",
                        style: TextStyle(fontSize: 18),
                      ),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.black87,
                        foregroundColor: Colors.white,
                      ),
                    ),
            ),
          ],
        ),
      ),
    );
  }
}