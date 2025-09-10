import 'package:flutter/material.dart';
import 'package:my_study_home/features/profile/domain/entities/profile_user.dart';
import 'package:my_study_home/features/profile/presentation/pages/profile_page.dart';

class FriendTile extends StatelessWidget {
  final ProfileUser user;

  const FriendTile({super.key, required this.user});

  @override
  Widget build(BuildContext context) {
    return ListTile(
      title: Text(user.name),
      subtitle: Text('Studied Today for: 3 hours 10 mins'),

      // subtitle: hours studied,
      // subtitleTextStyle:
      // TextStyle(color: Theme.of(context).colorScheme.primary),
      leading: Icon(Icons.person, color: Theme.of(context).colorScheme.primary),
      trailing: Icon(
        Icons.arrow_forward,
        color: Theme.of(context).colorScheme.primary,
      ),
      onTap: () => Navigator.push(
        context,
        MaterialPageRoute(builder: (context) => ProfilePage(uid: user.uid)),
      ),
    );
  }
}
