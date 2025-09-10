// import 'package:flutter/material.dart';
// import 'package:flutter_bloc/flutter_bloc.dart';
// import 'package:my_study_home/features/auth/presentation/components/my_button.dart';
// import 'package:my_study_home/features/auth/presentation/components/my_textfield.dart';
// import 'package:my_study_home/features/auth/presentation/cubits/auth_cubit.dart';

// class RegisterPage extends StatefulWidget {
//   final void Function()? togglePages;
//   const RegisterPage({super.key, required this.togglePages});

//   @override
//   State<RegisterPage> createState() => _RegisterPageState();
// }

// class _RegisterPageState extends State<RegisterPage> {
//   // text controllers
//   final emailController = TextEditingController();
//   final nameController = TextEditingController();
//   final pwController = TextEditingController();
//   final confirmPwController = TextEditingController();

//   // register button pressed
//   void register() {
//     // prepare info
//     final String name = nameController.text;
//     final String email = emailController.text;
//     final String pw = pwController.text;
//     final String confirmPw = confirmPwController.text;

//     // auth cubit
//     final authCubit = context.read<AuthCubit>();

//     // ensure fields are not empty
//     if (name.isNotEmpty &&
//         email.isNotEmpty &&
//         pw.isNotEmpty &&
//         confirmPw.isNotEmpty) {
//       // ensure passwords match
//       if (pw == confirmPw) {
//         // register user
//         authCubit.register(name, email, pw);
//       }
//       // pw doesnt match
//       else {
//         ScaffoldMessenger.of(
//           context,
//         ).showSnackBar(const SnackBar(content: Text('Passwords do not match')));
//       }

//       // fields are empty -> show error
//     } else {
//       ScaffoldMessenger.of(context).showSnackBar(
//         const SnackBar(content: Text('Please fill in all fields')),
//       );
//     }
//   }

//   @override
//   void dispose() {
//     // dispose controllers
//     emailController.dispose();
//     nameController.dispose();
//     pwController.dispose();
//     confirmPwController.dispose();
//     super.dispose();
//   }

//   @override
//   Widget build(BuildContext context) {
//     return Scaffold(
//       body: Center(
//         child: Padding(
//           padding: const EdgeInsets.symmetric(horizontal: 25.0),
//           child: Column(
//             mainAxisAlignment: MainAxisAlignment.center,
//             children: [
//               Icon(
//                 Icons.lock_open,
//                 size: 80,
//                 color: Theme.of(context).colorScheme.primary,
//               ),

//               Text(
//                 "Let's create an account for you",
//                 style: TextStyle(
//                   fontSize: 16,
//                   color: Theme.of(context).colorScheme.inversePrimary,
//                 ),
//               ),

//               const SizedBox(height: 25),
//               // Email text field
//               MyTextField(
//                 hintText: 'Name',
//                 controller: nameController,
//                 obscureText: false,
//               ),

//               const SizedBox(height: 10),
//               // Email text field
//               MyTextField(
//                 hintText: 'Email',
//                 controller: emailController,
//                 obscureText: false,
//               ),

//               const SizedBox(height: 10),

//               // Password text field
//               MyTextField(
//                 hintText: 'Password',
//                 controller: pwController,
//                 obscureText: true,
//               ),

//               const SizedBox(height: 10),

//               // confirm pw text field
//               MyTextField(
//                 hintText: 'Confirm Password',
//                 controller: confirmPwController,
//                 obscureText: true,
//               ),

//               const SizedBox(height: 10),

//               const SizedBox(height: 25),
//               // register button
//               MyButton(text: 'SIGN UP', onTap: register),

//               // oath sign in later..(google + apple)
//               const SizedBox(height: 25),
//               // donnt have an account? register
//               Row(
//                 mainAxisAlignment: MainAxisAlignment.center,
//                 children: [
//                   Text(
//                     "Already have an account? ",
//                     style: TextStyle(
//                       color: Theme.of(context).colorScheme.primary,
//                     ),
//                   ),
//                   GestureDetector(
//                     onTap: () {
//                       // Navigate to register page
//                       // Navigator.push(context, MaterialPageRoute(builder: (context) => RegisterPage()));
//                     },
//                     child: GestureDetector(
//                       onTap: widget.togglePages,
//                       child: Text(
//                         'Login now',
//                         style: TextStyle(
//                           color: Theme.of(context).colorScheme.primary,
//                           fontWeight: FontWeight.bold,
//                         ),
//                       ),
//                     ),
//                   ),
//                 ],
//               ),
//             ],
//           ),
//         ),
//       ),
//     );
//   }
// }

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

class RegisterPage extends StatefulWidget {
  final void Function()? togglePages;
  const RegisterPage({super.key, required this.togglePages});

  @override
  State<RegisterPage> createState() => _RegisterPageState();
}

class _RegisterPageState extends State<RegisterPage> {
  final nameController = TextEditingController();
  final emailController = TextEditingController();
  final pwController = TextEditingController();
  final confirmPwController = TextEditingController();

void registerUser() async {
  final name = nameController.text.trim();
  final email = emailController.text.trim();
  final password = pwController.text.trim();
  final confirmPassword = confirmPwController.text.trim();

  if (name.isEmpty || email.isEmpty || password.isEmpty || confirmPassword.isEmpty) {
    showError("Please fill in all fields");
    return;
  }

  if (password != confirmPassword) {
    showError("Passwords do not match");
    return;
  }

  try {
    // Register with FirebaseAuth
    UserCredential userCredential = await FirebaseAuth.instance
        .createUserWithEmailAndPassword(email: email, password: password);

    // Optional: Update display name
    await userCredential.user?.updateDisplayName(name);

    showSuccess("Account created successfully!");
  } on FirebaseAuthException catch (e) {
    if (e.code == 'email-already-in-use') {
      showError("Email already in use");
    } else if (e.code == 'weak-password') {
      showError("Password is too weak");
    } else {
      showError("Registration error: ${e.message}");
    }
  } catch (e) {
    showError("Something went wrong: $e");
  }
}

  void showError(String message) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message)));
  }

  void showSuccess(String message) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Text(message),
      backgroundColor: Colors.green,
    ));
  }

  @override
  void dispose() {
    nameController.dispose();
    emailController.dispose();
    pwController.dispose();
    confirmPwController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Center(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 25.0),
          child: SingleChildScrollView(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(Icons.lock_open, size: 80, color: Theme.of(context).colorScheme.primary),
                Text(
                  "Let's create an account for you",
                  style: TextStyle(
                    fontSize: 16,
                    color: Theme.of(context).colorScheme.inversePrimary,
                  ),
                ),
                const SizedBox(height: 25),
                _buildTextField("Name", nameController),
                const SizedBox(height: 10),
                _buildTextField("Email", emailController),
                const SizedBox(height: 10),
                _buildTextField("Password", pwController, obscure: true),
                const SizedBox(height: 10),
                _buildTextField("Confirm Password", confirmPwController, obscure: true),
                const SizedBox(height: 25),
                ElevatedButton(
                  onPressed: registerUser,
                  child: const Text("SIGN UP"),
                ),
                const SizedBox(height: 25),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text("Already have an account? "),
                    GestureDetector(
                      onTap: widget.togglePages,
                      child: Text(
                        "Login now",
                        style: TextStyle(
                          color: Theme.of(context).colorScheme.primary,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ],
                )
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildTextField(String hint, TextEditingController controller, {bool obscure = false}) {
    return TextField(
      controller: controller,
      obscureText: obscure,
      decoration: InputDecoration(
        hintText: hint,
        border: const OutlineInputBorder(),
      ),
    );
  }
}
