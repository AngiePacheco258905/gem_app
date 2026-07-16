import 'package:gem_app/firebase_options.dart';
import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:timeago/timeago.dart' as timeago;
import 'package:provider/provider.dart';
import 'package:gem_app/viewmodels/home_viewmodel.dart';
import 'package:gem_app/viewmodels/search_viewmodel.dart';
import 'package:gem_app/viewmodels/user_profile_viewmodel.dart';
import 'package:gem_app/viewmodels/user_search_viewmodel.dart';
import 'package:gem_app/viewmodels/notification_viewmodel.dart';
import 'package:gem_app/viewmodels/new_post_viewmodel.dart';
import 'package:gem_app/viewmodels/register_viewmodel.dart';
import 'package:gem_app/views/login_page.dart';
import 'package:gem_app/widgets/navigation_icons.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );

  timeago.setLocaleMessages('it', timeago.ItMessages());
  runApp(const GEM());
}

class GEM extends StatelessWidget {
  const GEM({super.key});

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        // RegisterViewModel
        ChangeNotifierProvider(create: (_) => RegisterViewModel()),
        
        // altri ViewModels usati dopo il login
        ChangeNotifierProvider(create: (_) => HomeViewModel()),
        ChangeNotifierProvider(create: (_) => SearchViewModel()),
        ChangeNotifierProvider(create: (_) => NotificationViewModel()),
        ChangeNotifierProvider(create: (_) => NewPostViewModel()),
        
        // UserProfileViewModel gestito dal ProxyProvider per l'utente loggato
        ChangeNotifierProxyProvider<User?, UserProfileViewModel>(
          create: (_) => UserProfileViewModel(userId: ''),
          update: (_, user, previous) {
            // Aggiorna UserProfileViewModel solo quando l'utente è disponibile
            if (user != null) {
              return UserProfileViewModel(userId: user.uid);
            }
            return previous ?? UserProfileViewModel(userId: '');
          },
        ),
        // UserSearchViewModel
        ChangeNotifierProvider(create: (_) => UserSearchViewModel()),
      ],
      child: MaterialApp(
        debugShowCheckedModeBanner: false,
        title: 'GEM',
        theme: ThemeData(
          appBarTheme: const AppBarTheme(
            centerTitle: true,
          ),
          primarySwatch: Colors.pink,
          visualDensity: VisualDensity.adaptivePlatformDensity,
        ),
        home: StreamBuilder<User?>(
          stream: FirebaseAuth.instance.authStateChanges(),
          builder: (context, snapshot) {
            if (snapshot.connectionState == ConnectionState.waiting) {
              return const Scaffold(body: Center(child: CircularProgressIndicator()));
            }
            if (snapshot.hasData) {
              return const NavigationIcons();
            }
            return const LoginPage();
          },
        ),
      ),
    );
  }
}