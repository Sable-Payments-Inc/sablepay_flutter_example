import 'package:flutter/material.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:sablepay_flutter/sablepay_flutter.dart';

import 'src/config/environment.dart';
import 'src/screens/coffee_shop_screen.dart';
import 'src/screens/payment_status_screen.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await dotenv.load(fileName: '.env');
  runApp(const ExampleApp());
}

class ExampleApp extends StatelessWidget {
  const ExampleApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'SablePay Example',
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFF1A1A2E)),
        scaffoldBackgroundColor: const Color(0xFFF8FAFC),
        useMaterial3: true,
      ),
      home: const AppHome(),
    );
  }
}

class AppHome extends StatefulWidget {
  const AppHome({super.key});

  @override
  State<AppHome> createState() => _AppHomeState();
}

class _AppHomeState extends State<AppHome> {
  int _activeTab = 0;
  bool _initialized = false;
  String? _initError;

  @override
  void initState() {
    super.initState();
    _initSdk();
  }

  void _initSdk() {
    final apiKey = Environment.sablepayApiKey;
    final merchantId = Environment.sablepayMerchantId;
    final baseUrl = Environment.sablepayBaseUrl;

    if (apiKey.isEmpty || merchantId.isEmpty) {
      setState(() {
        _initError =
            'Missing configuration. Update example-app/.env with your SablePay API key and merchant ID.';
      });
      return;
    }

    try {
      if (!SablePay.isInitialized()) {
        SablePay.initialize(
          SablePayConfig(
            apiKey: apiKey,
            merchantId: merchantId,
            baseUrl: baseUrl,
            enableLogging: !Environment.production,
          ),
        );
      }
      setState(() {
        _initialized = true;
      });
    } catch (error) {
      setState(() {
        _initError = 'Initialization failed: $error';
      });
    }
  }

  @override
  void dispose() {
    SablePay.release();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final envLabel = Environment.sablepayBaseUrl.contains('sandbox')
        ? 'SANDBOX'
        : 'LIVE';

    return Scaffold(
      appBar: AppBar(
        title: const Text('SablePay'),
        backgroundColor: const Color(0xFF1A1A2E),
        foregroundColor: Colors.white,
        actions: [
          if (_initialized)
            Padding(
              padding: const EdgeInsets.only(right: 12),
              child: Center(
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(
                    color: Colors.white24,
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Text(envLabel),
                ),
              ),
            ),
        ],
      ),
      body: Column(
        children: [
          if (_initError != null)
            Container(
              margin: const EdgeInsets.all(12),
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: const Color(0xFFFEF3C7),
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: const Color(0xFFFBBF24)),
              ),
              child: Text(
                _initError!,
                style: const TextStyle(color: Color(0xFF92400E)),
              ),
            ),
          Expanded(
            child: _activeTab == 0
                ? const CoffeeShopScreen()
                : const PaymentStatusScreen(),
          ),
        ],
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _activeTab,
        onDestinationSelected: (index) {
          setState(() {
            _activeTab = index;
          });
        },
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.home_outlined),
            selectedIcon: Icon(Icons.home),
            label: 'Home',
          ),
          NavigationDestination(
            icon: Icon(Icons.search_outlined),
            selectedIcon: Icon(Icons.search),
            label: 'Status',
          ),
        ],
      ),
    );
  }
}
