import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:flutter/services.dart';
import 'package:flutter/foundation.dart';
import 'providers/document_provider.dart';
import 'providers/theme_provider.dart';
import 'screens/enhanced_home_screen.dart';
import 'screens/camera_screen.dart';
import 'screens/signature_library_screen.dart';
import 'screens/template_library_screen.dart';
import 'screens/gallery_import_screen.dart';
import 'screens/qr_scanner_screen.dart';
import 'screens/image_to_pdf_screen.dart';
import 'screens/pdf_to_word_screen.dart';
import 'screens/id_scan_screen.dart';
import 'services/admob_service.dart';
import 'services/backup_reminder_service.dart';
import 'services/storage_monitor_service.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  
  // Initialize AdMob (skip on web)
  if (!kIsWeb) {
    AdMobService.initialize();
  }
  
  // Initialize services (skip on web)
  if (!kIsWeb) {
    await BackupReminderService.initialize();
    StorageMonitorService.startMonitoring();
  }
  
  // Set portrait orientation only (skip on web)
  if (!kIsWeb) {
    SystemChrome.setPreferredOrientations([
      DeviceOrientation.portraitUp,
      DeviceOrientation.portraitDown,
    ]);
  }
  
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (context) => DocumentProvider()),
        ChangeNotifierProvider(create: (context) => ThemeProvider()),
      ],
      child: Consumer<ThemeProvider>(
        builder: (context, themeProvider, child) {
          return MaterialApp(
            title: 'E-Signature',
            debugShowCheckedModeBanner: false,
            theme: themeProvider.lightTheme,
            darkTheme: themeProvider.darkTheme,
            themeMode: themeProvider.isDarkMode ? ThemeMode.dark : ThemeMode.light,
            home: const EnhancedHomeScreen(),
            routes: {
              '/camera': (context) => const CameraScreen(),
              '/signature-library': (context) => const SignatureLibraryScreen(),
              '/templates': (context) => const TemplateLibraryScreen(),
              '/gallery-import': (context) => const GalleryImportScreen(),
              '/qr-scanner': (context) => const QRScannerScreen(),
              '/image-to-pdf': (context) => const ImageToPdfScreen(),
              '/pdf-to-word': (context) => const PdfToWordScreen(),
              '/id-scan': (context) => const IdScanScreen(),
            },
          );
        },
      ),
    );
  }
}
