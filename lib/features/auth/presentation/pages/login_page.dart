// import 'package:flutter/material.dart';
// import 'package:flutter_bloc/flutter_bloc.dart';
// import 'package:my_study_home/features/auth/presentation/components/apple_sign_in_button.dart';
// import 'package:my_study_home/features/auth/presentation/components/google_sign_in_button.dart';
// import 'package:my_study_home/features/auth/presentation/components/my_button.dart';
// import 'package:my_study_home/features/auth/presentation/components/my_textfield.dart';
// import 'package:my_study_home/features/auth/presentation/cubits/auth_cubit.dart';
// import 'package:my_study_home/features/auth/presentation/cubits/auth_states.dart';

// class LoginPage extends StatefulWidget {
//   final void Function()? togglePages;

//   const LoginPage({super.key, required this.togglePages});

//   @override
//   State<LoginPage> createState() => _LoginPageState();
// }

// class _LoginPageState extends State<LoginPage> {
//   final emailController = TextEditingController();
//   final pwController = TextEditingController();

//   late final authCubit = context.read<AuthCubit>();

//   void login() {
//     final email = emailController.text.trim();
//     final pw = pwController.text;

//     if (email.isNotEmpty && pw.isNotEmpty) {
//       authCubit.login(email, pw);
//     } else {
//       ScaffoldMessenger.of(context).showSnackBar(
//         const SnackBar(content: Text('Please fill in all fields')),
//       );
//     }
//   }

//   void openForgotPasswordBox() {
//     showDialog(
//       context: context,
//       builder: (context) {
//         return AlertDialog(
//           title: const Text('Forgot Password'),
//           content: MyTextField(
//             hintText: "Enter email...",
//             controller: emailController,
//             obscureText: false,
//           ),
//           actions: [
//             TextButton(
//               onPressed: () => Navigator.of(context).pop(),
//               child: const Text('Cancel'),
//             ),
//             TextButton(
//               onPressed: () async {
//                 String message = await authCubit.forgotPassword(
//                   emailController.text,
//                 );

//                 if (message == 'Password reset email! Check your inbox.') {
//                   Navigator.pop(context);
//                   emailController.clear();
//                 }

//                 ScaffoldMessenger.of(context).showSnackBar(
//                   SnackBar(content: Text(message)),
//                 );
//               },
//               child: const Text('Reset Password'),
//             ),
//           ],
//         );
//       },
//     );
//   }

//   @override
//   Widget build(BuildContext context) {
//     return BlocListener<AuthCubit, AuthState>(
//       listener: (context, state) {
//         if (state is Authenticated) {
//           Navigator.pushReplacementNamed(context, '/HomePage');
//         } else if (state is AuthError) {
//           ScaffoldMessenger.of(context).showSnackBar(
//             SnackBar(content: Text(state.message)),
//           );
//         }
//       },
//       child: Scaffold(
//         body: SafeArea(
//           child: Center(
//             child: Padding(
//               padding: const EdgeInsets.symmetric(horizontal: 25.0),
//               child: Column(
//                 mainAxisAlignment: MainAxisAlignment.end,
//                 children: [
//                   Icon(
//                     Icons.lock_open,
//                     size: 80,
//                     color: Theme.of(context).colorScheme.primary,
//                   ),
//                   const SizedBox(height: 25),
//                   Text(
//                     "My Study Home",
//                     style: TextStyle(
//                       fontSize: 16,
//                       color: Theme.of(context).colorScheme.inversePrimary,
//                     ),
//                   ),
//                   const SizedBox(height: 25),
//                   MyTextField(
//                     hintText: 'Email',
//                     controller: emailController,
//                     obscureText: false,
//                   ),
//                   const SizedBox(height: 10),
//                   MyTextField(
//                     hintText: 'Password',
//                     controller: pwController,
//                     obscureText: true,
//                   ),
//                   const SizedBox(height: 10),
//                   Row(
//                     mainAxisAlignment: MainAxisAlignment.end,
//                     children: [
//                       GestureDetector(
//                         onTap: openForgotPasswordBox,
//                         child: Text(
//                           "Forgot password?",
//                           style: TextStyle(
//                             color: Theme.of(context).colorScheme.primary,
//                             fontWeight: FontWeight.bold,
//                           ),
//                         ),
//                       ),
//                     ],
//                   ),
//                   const SizedBox(height: 25),
//                   MyButton(text: 'LOGIN', onTap: login),
//                   const SizedBox(height: 25),
//                   Row(
//                     children: [
//                       Expanded(
//                         child: Divider(
//                           color: Theme.of(context).colorScheme.tertiary,
//                         ),
//                       ),
//                       const Padding(
//                         padding: EdgeInsets.all(8),
//                         child: Text('Or sign in with'),
//                       ),
//                       Expanded(
//                         child: Divider(
//                           color: Theme.of(context).colorScheme.tertiary,
//                         ),
//                       ),
//                     ],
//                   ),
//                   const SizedBox(height: 25),
//                   Row(
//                     mainAxisAlignment: MainAxisAlignment.center,
//                     children: [
//                       MyAppleSignInButton(
//                         onTap: () async {
//                           authCubit.signInWithApple();
//                         },
//                       ),
//                       const SizedBox(width: 10),
//                       MyGoogleSignInButton(
//                         onTap: () async {
//                           authCubit.signInWithGoogle();
//                         },
//                       ),
//                     ],
//                   ),
//                   const SizedBox(height: 25),
//                   Row(
//                     mainAxisAlignment: MainAxisAlignment.center,
//                     children: [
//                       Text(
//                         "Don't have an account? ",
//                         style: TextStyle(
//                           color: Theme.of(context).colorScheme.primary,
//                         ),
//                       ),
//                       GestureDetector(
//                         onTap: widget.togglePages,
//                         child: Text(
//                           'Register Now',
//                           style: TextStyle(
//                             color: Theme.of(context).colorScheme.primary,
//                             fontWeight: FontWeight.bold,
//                           ),
//                         ),
//                       ),
//                     ],
//                   ),
//                   const SizedBox(height: 25),
//                 ],
//               ),
//             ),
//           ),
//         ),
//       ),
//     );
//   }
// }


//without cubit
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:my_study_home/features/auth/presentation/components/apple_sign_in_button.dart';
import 'package:my_study_home/features/auth/presentation/components/google_sign_in_button.dart';
import 'package:my_study_home/features/auth/presentation/components/my_button.dart';
import 'package:my_study_home/features/auth/presentation/components/my_textfield.dart';
import 'package:my_study_home/features/home/presentation/pages/home_page.dart';

class LoginPage extends StatefulWidget {
  final void Function()? togglePages;

  const LoginPage({super.key, required this.togglePages});

  @override
  State<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends State<LoginPage> {
  final emailController = TextEditingController();
  final pwController = TextEditingController();

  final FirebaseAuth _auth = FirebaseAuth.instance;

  void login() async {
    final email = emailController.text.trim();
    final pw = pwController.text.trim();

    if (email.isEmpty || pw.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please fill in all fields')),
      );
      return;
    }

    try {
      await _auth.signInWithEmailAndPassword(email: email, password: pw);

      // Navigate to home page on success
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(builder: (context) => const HomePage()),
      );
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Login failed: ${e.toString()}')),
      );
    }
  }

  void openForgotPasswordBox() {
    showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: const Text('Forgot Password'),
          content: MyTextField(
            hintText: "Enter email...",
            controller: emailController,
            obscureText: false,
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: const Text('Cancel'),
            ),
            TextButton(
              onPressed: () async {
                try {
                  await _auth.sendPasswordResetEmail(
                    email: emailController.text.trim(),
                  );
                  Navigator.pop(context);
                  emailController.clear();

                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                        content:
                            Text('Password reset email! Check your inbox.')),
                  );
                } catch (e) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text('Error: ${e.toString()}')),
                  );
                }
              },
              child: const Text('Reset Password'),
            ),
          ],
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 25.0),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                Icon(
                  Icons.lock_open,
                  size: 80,
                  color: Theme.of(context).colorScheme.primary,
                ),
                const SizedBox(height: 25),
                Text(
                  "My Study Home",
                  style: TextStyle(
                    fontSize: 16,
                    color: Theme.of(context).colorScheme.inversePrimary,
                  ),
                ),
                const SizedBox(height: 25),
                MyTextField(
                  hintText: 'Email',
                  controller: emailController,
                  obscureText: false,
                ),
                const SizedBox(height: 10),
                MyTextField(
                  hintText: 'Password',
                  controller: pwController,
                  obscureText: true,
                ),
                const SizedBox(height: 10),
                Row(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    GestureDetector(
                      onTap: openForgotPasswordBox,
                      child: Text(
                        "Forgot password?",
                        style: TextStyle(
                          color: Theme.of(context).colorScheme.primary,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 25),
                MyButton(text: 'LOGIN', onTap: login),
                const SizedBox(height: 25),
                Row(
                  children: [
                    Expanded(
                      child: Divider(
                        color: Theme.of(context).colorScheme.tertiary,
                      ),
                    ),
                    const Padding(
                      padding: EdgeInsets.all(8),
                      child: Text('Or sign in with'),
                    ),
                    Expanded(
                      child: Divider(
                        color: Theme.of(context).colorScheme.tertiary,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 25),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    MyAppleSignInButton(onTap: () {
                      // Optional: Implement Apple Sign-In directly here
                    }),
                    const SizedBox(width: 10),
                    MyGoogleSignInButton(onTap: () {
                      // Optional: Implement Google Sign-In directly here
                    }),
                  ],
                ),
                const SizedBox(height: 25),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      "Don't have an account? ",
                      style: TextStyle(
                        color: Theme.of(context).colorScheme.primary,
                      ),
                    ),
                    GestureDetector(
                      onTap: widget.togglePages,
                      child: Text(
                        'Register Now',
                        style: TextStyle(
                          color: Theme.of(context).colorScheme.primary,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 25),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
