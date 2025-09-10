// import 'package:flutter/material.dart';
// import 'package:firebase_core/firebase_core.dart';
// import 'package:flutter_bloc/flutter_bloc.dart';
// import 'package:my_study_home/features/auth/data/firebase_auth_repo.dart';
// import 'package:my_study_home/features/auth/presentation/cubits/auth_cubit.dart';
// import 'package:my_study_home/features/auth/presentation/cubits/auth_states.dart';
// import 'package:my_study_home/features/auth/presentation/pages/auth_page.dart';
// import 'package:my_study_home/features/currency/presentation/cubits/currency_cubit.dart';
// import 'package:my_study_home/features/home/presentation/pages/home_page.dart';
// import 'package:my_study_home/features/pomodoro/presentation/cubits/pomodoro_cubit.dart';
// import 'package:my_study_home/features/profile/data/firebase_profile_repo.dart';
// import 'package:my_study_home/features/profile/presentation/cubits/profile_cubit.dart';
// import 'package:my_study_home/features/search_repo.dart/data/firebase_search_repo.dart';
// import 'package:my_study_home/features/search_repo.dart/presentation/cubits/search_cubit.dart';
// import 'package:my_study_home/firebase_options.dart';
// import 'package:my_study_home/theme/light_mode.dart';

// void main() async {
//   WidgetsFlutterBinding.ensureInitialized();

//   try {
//     await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
//     runApp(MyApp());
//   } catch (e) {
//     print('Firebase initialization error: $e');
//     // You might want to show an error screen here
//     runApp(MaterialApp(
//       home: Scaffold(
//         body: Center(
//           child: Text('App initialization failed: $e'),
//         ),
//       ),
//     ));
//   }
// }

// class MyApp extends StatelessWidget {
//   MyApp({super.key});

//   // auth repo
//   final firebaseAuthRepo = FirebaseAuthRepo();

//   // profile repo
//   final firebaseProfileRepo = FirebaseProfileRepo();

//   // search repo
//   final firebaseSearchRepo = FirebaseSearchRepo();

//   @override
//   Widget build(BuildContext context) {
//     return MultiBlocProvider(
//       // provides cubits to app
//       providers: [
//         // auth cubit
//         BlocProvider<AuthCubit>(
//           create: (context) =>
//               AuthCubit(authRepo: firebaseAuthRepo)..checkAuth(),
//         ),

//         // profile cubit
//         BlocProvider<ProfileCubit>(
//           create: (context) => ProfileCubit(profileRepo: firebaseProfileRepo),
//         ),

//         // search cubit
//         BlocProvider<SearchCubit>(
//           create: (context) => SearchCubit(searchRepo: firebaseSearchRepo),
//         ),

//         // pomodoro cubit
//         BlocProvider<PomodoroCubit>(create: (context) => PomodoroCubit()),

//         // currency cubit
//         BlocProvider<CurrencyCubit>(create: (context) => CurrencyCubit()),
//       ],
//       child: MaterialApp(
//         debugShowCheckedModeBanner: false,
//         theme: lightMode,
//         home: MainWrapper()
//       ),
//     );
//   }
// }

// class MainWrapper extends StatelessWidget {
//   const MainWrapper({super.key});

//   @override
//   Widget build(BuildContext context) {
//     return BlocConsumer<AuthCubit, AuthState>(
//       builder: (context, state) {
//         if (state is AuthLoading) {
//           return const Scaffold(
//             body: Center(child: CircularProgressIndicator()),
//           );
//         }

//         if (state is Unauthenticated) {
//           return const AuthPage();
//         }

//         if (state is Authenticated) {
//           return const HomePage();
//         }

//         // Default fallback - show loading
//         return const Scaffold(
//           body: Center(child: CircularProgressIndicator()),
//         );
//       },
//       listener: (context, state) {
//         if (state is AuthError) {
//           ScaffoldMessenger.of(context).showSnackBar(
//             SnackBar(
//               content: Text(state.message),
//               backgroundColor: Colors.red,
//               duration: const Duration(seconds: 4),
//             ),
//           );
//         }
//       },
//     );
//   }
// }

import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:my_study_home/features/auth/presentation/pages/auth_page.dart';
import 'package:my_study_home/features/home/presentation/pages/home_page.dart';
import 'package:my_study_home/firebase_options.dart';
import 'package:my_study_home/theme/light_mode.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  try {
    await Firebase.initializeApp(
        options: DefaultFirebaseOptions.currentPlatform);
    runApp(const MyApp());
  } catch (e) {
    runApp(
      MaterialApp(
        home: Scaffold(
          body: Center(child: Text('Initialization failed: $e')),
        ),
      ),
    );
  }
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: lightMode,
      home: const MainWrapper(),
    );
  }
}

class MainWrapper extends StatelessWidget {
  const MainWrapper({super.key});

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<User?>(
      stream: FirebaseAuth.instance.authStateChanges(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Scaffold(
            body: Center(child: CircularProgressIndicator()),
          );
        }

        if (snapshot.hasData) {
          return const HomePage(); // User is logged in
        } else {
          return const AuthPage(); // User not logged in
        }
      },
    );
  }
}

// Wall furniture  placing on floor
// Furniture resizing causing shape distortion
// Furniture overlap prevention not working properly
// Some grid movement issues on second floor
