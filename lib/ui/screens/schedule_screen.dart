import 'package:flutter/material.dart';

class ScheduleScreen extends StatelessWidget {
  const ScheduleScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('My Schedule'),
      ),
      body: const Center(
        child: Text('Schedule Management UI coming soon!'),
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () {
          // TODO: Implement Add/Edit Schedule Dialog
           ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Add/Edit schedule feature coming soon!')),
          );
        },
        child: const Icon(Icons.add),
      ),
    );
  }
}
