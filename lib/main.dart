import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:firebase_core/firebase_core.dart';
import 'firebase_options.dart';
import 'providers/auth_provider.dart';
import 'routes/router.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  try {
    // Enhanced Firebase initialization with better error handling
    if (Firebase.apps.isEmpty) {
      await Firebase.initializeApp(
        options: DefaultFirebaseOptions.currentPlatform,
      );
      print('✅ Firebase initialized successfully');
    } else {
      // Use existing app instance
      final existingApp = Firebase.app();
      print('ℹ️ Using existing Firebase app: ${existingApp.name}');
    }

    // Create admin user if not exists with error handling
    try {
      await AuthProvider().createAdminUserIfNotExists();
      print('✅ Admin user check completed');
    } catch (e) {
      print('⚠️ Admin user creation warning: $e');
      // Continue running the app even if admin creation fails
    }
  } catch (e) {
    print('❌ Firebase initialization error: $e');
    // You might want to show an error screen or retry logic here
  }

  runApp(MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider(
      create: (context) => AuthProvider(),
      child: MaterialApp.router(
        title: 'MAMHAS - Maternal Health Assistance System',
        theme: ThemeData(
          primarySwatch: Colors.blue,
          useMaterial3: true,
          visualDensity: VisualDensity.adaptivePlatformDensity,
          // Add responsive text theme
          textTheme: TextTheme(
            displayLarge:
                TextStyle(fontSize: 24.0, fontWeight: FontWeight.bold),
            displayMedium:
                TextStyle(fontSize: 20.0, fontWeight: FontWeight.bold),
            displaySmall:
                TextStyle(fontSize: 18.0, fontWeight: FontWeight.bold),
            bodyLarge: TextStyle(fontSize: 16.0),
            bodyMedium: TextStyle(fontSize: 14.0),
            bodySmall: TextStyle(fontSize: 12.0),
          ),
        ),
        routerConfig: router,
        debugShowCheckedModeBanner: false,
        // Add comprehensive error handling for the entire app
        builder: (context, child) {
          ErrorWidget.builder = (FlutterErrorDetails errorDetails) {
            return ErrorDisplayWidget(errorDetails: errorDetails);
          };

          return MediaQuery(
            data: MediaQuery.of(context).copyWith(
              textScaleFactor: 1.0, // Prevent text scaling issues
            ),
            child: child ?? const SizedBox(),
          );
        },
      ),
    );
  }
}

// Custom error widget for better error display
class ErrorDisplayWidget extends StatelessWidget {
  final FlutterErrorDetails errorDetails;

  const ErrorDisplayWidget({
    Key? key,
    required this.errorDetails,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Material(
      child: Container(
        color: Colors.white,
        padding: const EdgeInsets.all(20.0),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.error_outline,
              color: Colors.red,
              size: 64,
            ),
            SizedBox(height: 20),
            Text(
              'Oops! Something went wrong',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: Colors.red,
              ),
            ),
            SizedBox(height: 10),
            Text(
              'The app encountered an unexpected error.',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 14),
            ),
            SizedBox(height: 20),
            ElevatedButton(
              onPressed: () {
                // You can add restart logic here if needed
              },
              child: Text('Try Again'),
            ),
            SizedBox(height: 10),
            TextButton(
              onPressed: () {
                // Show error details
                showDialog(
                  context: context,
                  builder: (context) => AlertDialog(
                    title: Text('Error Details'),
                    content: SingleChildScrollView(
                      child: Text(errorDetails.toString()),
                    ),
                    actions: [
                      TextButton(
                        onPressed: () => Navigator.of(context).pop(),
                        child: Text('Close'),
                      ),
                    ],
                  ),
                );
              },
              child: Text('Show Details'),
            ),
          ],
        ),
      ),
    );
  }
}

// Optional: Add a splash screen while Firebase initializes
class SplashScreen extends StatelessWidget {
  const SplashScreen({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            // Add your app logo here
            FlutterLogo(size: 100),
            SizedBox(height: 20),
            Text(
              'MAMHAS',
              style: TextStyle(
                fontSize: 24,
                fontWeight: FontWeight.bold,
                color: Colors.blue,
              ),
            ),
            SizedBox(height: 10),
            Text(
              'Maternal Health Assistance System',
              style: TextStyle(
                fontSize: 16,
                color: Colors.grey,
              ),
            ),
            SizedBox(height: 30),
            CircularProgressIndicator(),
            SizedBox(height: 20),
            Text(
              'Initializing...',
              style: TextStyle(
                fontSize: 14,
                color: Colors.grey,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
