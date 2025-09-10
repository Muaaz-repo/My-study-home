import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:my_study_home/features/auth/domain/entities/app_user.dart';
import 'package:my_study_home/features/auth/presentation/cubits/auth_cubit.dart';
import 'package:my_study_home/features/profile/presentation/components/bio_box.dart';
import 'package:my_study_home/features/profile/presentation/components/follow_button.dart';
import 'package:my_study_home/features/profile/presentation/components/profile_stats.dart';
import 'package:my_study_home/features/profile/presentation/cubits/profile_cubit.dart';
import 'package:my_study_home/features/profile/presentation/cubits/profile_states.dart';
import 'package:my_study_home/features/profile/presentation/pages/edit_profile_page.dart';
import 'package:my_study_home/features/profile/presentation/pages/follower_page.dart';

class ProfilePage extends StatefulWidget {
  final String uid;

  const ProfilePage({super.key, required this.uid});

  @override
  State<ProfilePage> createState() => _ProfilePageState();
}

class _ProfilePageState extends State<ProfilePage> {
  // cubits
  late final authCubit = context.read<AuthCubit>();
  late final profileCubit = context.read<ProfileCubit>();

  // current user
  late AppUser? currentUser = authCubit.currentUser;

  // on startup
  @override
  void initState() {
    super.initState();

    print('UID: ${widget.uid}'); // Debug: Check UID value

    try {
      profileCubit.fetchUserProfile(widget.uid);
    } catch (e, stack) {
      print('Error fetching profile: $e\n$stack');
    }
  }

  /*
  
  FOLLOW / UNFOLLOW

  */

  void followButtonPressed() {
    final profileState = profileCubit.state;
    if (profileState is! ProfileLoaded) {
      return;
    }

    final profileUser = profileState.profileUser;
    final isFollowing = profileUser.followers.contains(currentUser!.uid);

    // optimistically update UI
    setState(() {
      // unfollow
      if (isFollowing) {
        profileUser.followers.remove(currentUser!.uid);
      }
      // follow
      else {
        profileUser.followers.add(currentUser!.uid);
      }
    });

    // perform actual toggle in cubit
    profileCubit.toggleFollow(currentUser!.uid, widget.uid).catchError((error) {
      // revert update if theres an error
      setState(() {
        // unfollow
        if (isFollowing) {
          profileUser.followers.add(currentUser!.uid);
        }
        // follow
        else {
          profileUser.followers.remove(currentUser!.uid);
        }
      });
    });
  }

  // BUILD UI
  @override
  Widget build(BuildContext context) {
    // is own post
    bool isOwnPost = (widget.uid == currentUser!.uid);

    // SCAFFOLD
    return BlocBuilder<ProfileCubit, ProfileState>(
      builder: (context, state) {
        // loaded
        if (state is ProfileLoaded) {
          // get loaded user
          final user = state.profileUser;

          return Scaffold(
            // APP BAR
            appBar: AppBar(
              title: Text(user.name),
              foregroundColor: Theme.of(context).colorScheme.primary,
              backgroundColor: Theme.of(context).colorScheme.secondary,
              actions: [
                // edit profile button
                if (isOwnPost)
                  IconButton(
                    icon: const Icon(Icons.settings),
                    onPressed: () => Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (context) => EditProfilePage(user: user),
                      ),
                    ),
                  ),
              ],
            ),

            // BODY
            body: Center(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 25.0),
                child: Column(
                  children: [
                    // email
                    if (isOwnPost)
                      Padding(
                        padding: const EdgeInsets.all(8.0),
                        child: Center(
                          child: Text(
                            user.email,
                            style: TextStyle(
                              color: Theme.of(context).colorScheme.primary,
                            ),
                          ),
                        ),
                      ),

                    const SizedBox(height: 25),

                    // profile pic
                    Container(
                      decoration: BoxDecoration(
                        color: Theme.of(context).colorScheme.secondary,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      height: 120,
                      width: 120,
                      padding: const EdgeInsets.all(25),
                      child: Icon(
                        Icons.person,
                        size: 72,
                        color: Theme.of(context).colorScheme.primary,
                      ),
                    ),

                    const SizedBox(height: 25),

                    // profile stats
                    ProfileStats(
                      followerCount: user.followers.length,
                      followingCount: user.following.length,
                      onTap: () => Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (context) => FollowerPage(
                            followers: user.followers,
                            following: user.following,
                          ),
                        ),
                      ),
                    ),

                    // follow button
                    if (!isOwnPost)
                      FollowButton(
                        onPressed: followButtonPressed,
                        isFollowing: user.followers.contains(currentUser!.uid),
                      ),
                    const SizedBox(height: 25),

                    // bio box
                    Text(
                      'Bio',
                      style: TextStyle(
                        color: Theme.of(context).colorScheme.primary,
                      ),
                    ),
                    BioBox(text: user.bio),
                    const SizedBox(height: 25),

                    // logout button
                    IconButton(
                      icon: const Icon(Icons.logout),
                      onPressed: () {
                        final authCubit = context.read<AuthCubit>();
                        authCubit.logout();
                      },
                    ),
                  ],
                ),
              ),
            ),
          );
        }
        // loading..
        else if (state is ProfileLoading) {
          return const Scaffold(
            body: Center(child: CircularProgressIndicator()),
          );
        } else {
          return const Center(child: Text('No profile found..'));
        }
      },
    );
  }
}
