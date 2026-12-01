import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_app_check/firebase_app_check.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';

import 'controllers/auth_controller.dart';
import 'controllers/nutrition_controller.dart';
import 'controllers/protein_controller.dart';
import 'firebase_options.dart';
import 'views/diary_view.dart';
import 'views/login_view.dart';
import 'views/nutrition_chat_view.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  AuthController? auth;
  try {
    await Firebase.initializeApp(
      options: DefaultFirebaseOptions.currentPlatform,
    );
    auth = AuthController(FirebaseAuth.instance);
    const siteKey = String.fromEnvironment('APP_CHECK_WEB_SITE_KEY');
    if (!kIsWeb || siteKey.isNotEmpty) {
      try {
        await FirebaseAppCheck.instance.activate(
          providerWeb: kIsWeb ? ReCaptchaEnterpriseProvider(siteKey) : null,
          providerAndroid: kDebugMode
              ? const AndroidDebugProvider()
              : const AndroidPlayIntegrityProvider(),
          providerApple: kDebugMode
              ? const AppleDebugProvider()
              : const AppleAppAttestWithDeviceCheckFallbackProvider(),
        );
      } catch (error) {
        debugPrint('Falha ao iniciar o App Check: $error');
      }
    }
  } catch (error) {
    debugPrint('Falha ao iniciar o Firebase: $error');
  }
  runApp(ProteinApp(auth: auth));
}

class ProteinApp extends StatelessWidget {
  const ProteinApp({super.key, this.auth});
  final AuthController? auth;

  @override
  Widget build(BuildContext context) {
    final controller = auth;
    return MaterialApp(
      title: 'Meu Diário Alimentar',
      debugShowCheckedModeBanner: false,
      locale: const Locale('pt', 'BR'),
      supportedLocales: const [Locale('pt', 'BR')],
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xff27634e)),
        scaffoldBackgroundColor: const Color(0xfff8faf6),
        inputDecorationTheme: const InputDecorationThemeData(
          border: OutlineInputBorder(),
        ),
        filledButtonTheme: FilledButtonThemeData(
          style: FilledButton.styleFrom(minimumSize: const Size(0, 48)),
        ),
      ),
      home: controller == null
          ? const Scaffold(
              body: Center(
                child: Padding(
                  padding: EdgeInsets.all(24),
                  child: Text(
                    'Configure a conexão com o Firebase para usar o Meu Diário Alimentar.',
                    textAlign: TextAlign.center,
                  ),
                ),
              ),
            )
          : SessionView(auth: controller),
    );
  }
}

class SessionView extends StatefulWidget {
  const SessionView({super.key, required this.auth});
  final AuthController auth;

  @override
  State<SessionView> createState() => _SessionViewState();
}

class _SessionViewState extends State<SessionView> {
  late final Stream<User?> _session = widget.auth.session;

  @override
  Widget build(BuildContext context) => StreamBuilder<User?>(
    stream: _session,
    builder: (context, snapshot) {
      if (snapshot.hasError) {
        return const Scaffold(
          body: Center(child: Text('Não foi possível verificar sua sessão.')),
        );
      }
      if (snapshot.connectionState == ConnectionState.waiting) {
        return const Scaffold(body: Center(child: CircularProgressIndicator()));
      }
      final user = snapshot.data;
      if (user == null) return LoginView(auth: widget.auth);
      return NutritionHome(
        key: ValueKey(user.uid),
        diary: ProteinController(FirebaseFirestore.instance, user.uid),
        ai: const NutritionController(),
        signOut: widget.auth.signOut,
      );
    },
  );
}

class NutritionHome extends StatefulWidget {
  const NutritionHome({
    super.key,
    required this.diary,
    required this.ai,
    required this.signOut,
  });

  final ProteinController diary;
  final NutritionController ai;
  final Future<void> Function() signOut;

  @override
  State<NutritionHome> createState() => _NutritionHomeState();
}

class _NutritionHomeState extends State<NutritionHome> {
  int _tab = 0;

  @override
  Widget build(BuildContext context) => Scaffold(
    body: IndexedStack(
      index: _tab,
      children: [
        NutritionChatView(
          diary: widget.diary,
          ai: widget.ai,
          signOut: widget.signOut,
        ),
        DiaryView(controller: widget.diary, signOut: widget.signOut),
      ],
    ),
    bottomNavigationBar: NavigationBar(
      selectedIndex: _tab,
      onDestinationSelected: (tab) => setState(() => _tab = tab),
      destinations: const [
        NavigationDestination(
          icon: Icon(Icons.chat_bubble_outline),
          label: 'Chat',
        ),
        NavigationDestination(icon: Icon(Icons.bar_chart), label: 'Painel'),
      ],
    ),
  );
}
