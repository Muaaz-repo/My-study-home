import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:my_study_home/features/auth/presentation/components/my_textfield.dart';
import 'package:my_study_home/features/profile/domain/entities/profile_user.dart';
import 'package:my_study_home/features/profile/presentation/cubits/profile_cubit.dart';
import 'package:my_study_home/features/profile/presentation/cubits/profile_states.dart';

class EditProfilePage extends StatefulWidget {
  final ProfileUser user;

  const EditProfilePage({super.key, required this.user});

  @override
  State<EditProfilePage> createState() => _EditProfilePageState();
}

class _EditProfilePageState extends State<EditProfilePage> {
  final nameTextController = TextEditingController();
  final bioTextController = TextEditingController();

  @override
  void initState() {
    super.initState();
    // Initialize controllers with current user data
    nameTextController.text = widget.user.name;
    bioTextController.text = widget.user.bio;
  }

  // update profile button pressed
  void updateProfile() async {
    // profile cubit
    final profileCubit = context.read<ProfileCubit>();

    // Update if either field has content
    if (nameTextController.text.isNotEmpty ||
        bioTextController.text.isNotEmpty) {
      profileCubit.updateProfile(
        uid: widget.user.uid,
        newName: nameTextController.text.isNotEmpty
            ? nameTextController.text
            : null,
        newBio: bioTextController.text.isNotEmpty
            ? bioTextController.text
            : null,
      );
    }
  }

  @override
  void dispose() {
    nameTextController.dispose();
    bioTextController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<ProfileCubit, ProfileState>(
      builder: (context, state) {
        // profile loading..
        if (state is ProfileLoading) {
          return const Scaffold(
            body: Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [CircularProgressIndicator(), Text('Uploading...')],
              ),
            ),
          );
        } else {
          // edit form
          return buildEditPage();
        }
      },
      listener: (context, state) {
        if (state is ProfileLoaded) {
          Navigator.pop(context);
        }
      },
    );
  }

  Widget buildEditPage({double uploadProgress = 0.0}) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Edit Profile'),
        foregroundColor: Theme.of(context).colorScheme.primary,
        actions: [
          IconButton(
            icon: const Icon(Icons.check),
            onPressed: () {
              context.read<ProfileCubit>().updateProfile(
                uid: widget.user.uid,
                newName: nameTextController.text.isNotEmpty
                    ? nameTextController.text
                    : null,
                newBio: bioTextController.text.isNotEmpty
                    ? bioTextController.text
                    : null,
              );
              Navigator.pop(context);
            },
          ),
        ],
      ),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          children: [
            // profile picture

            // name
            const Text('Name'),
            const SizedBox(height: 10),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 25.0),
              child: MyTextField(
                controller: nameTextController,
                hintText: widget.user.name,
                obscureText: false,
              ),
            ),

            const SizedBox(height: 20),

            // bio
            const Text('Bio'),

            const SizedBox(height: 10),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 25.0),
              child: MyTextField(
                controller: bioTextController,
                hintText: widget.user.bio,
                obscureText: false,
              ),
            ),

            const SizedBox(height: 20),

            ElevatedButton(
              onPressed: () {
                context.read<ProfileCubit>().updateProfile(
                  uid: widget.user.uid,
                  newName: nameTextController.text.isNotEmpty
                      ? nameTextController.text
                      : null,
                  newBio: bioTextController.text.isNotEmpty
                      ? bioTextController.text
                      : null,
                );
              },
              child: const Text('Update Profile'),
            ),
          ],
        ),
      ),
    );
  }
}
