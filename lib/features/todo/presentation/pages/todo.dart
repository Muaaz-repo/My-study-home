import 'package:flutter/material.dart';

class TodoPage extends StatelessWidget {
  const TodoPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Todo List')),
      body: SafeArea(
        child: Center(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text('📝 Todo List'),
                  IconButton(
                    icon: const Icon(Icons.add),
                    onPressed: () {
                      // Navigate to add todo page
                    },
                  ),
                ],
              ),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 15.0),
                  child: ListView.builder(
                    itemCount: 10, // Example item count
                    itemBuilder: (context, index) {
                      return ListTile(title: Text('Todo Item ${index + 1}'));
                    },
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
