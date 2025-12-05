// lib/pages/leaderboard_page.dart
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

import '../widgets/custom_appbar.dart';

class LeaderboardPage extends StatefulWidget {
  const LeaderboardPage({super.key});
  @override
  State<LeaderboardPage> createState() => _LeaderboardPageState();
}

class _LeaderboardPageState extends State<LeaderboardPage> {
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: const CustomAppBar(title: "Top 3"),

      body: StreamBuilder<QuerySnapshot>(
        stream: FirebaseFirestore.instance.collection('users')
            .orderBy('points', descending: true)
            .limit(3)
            .snapshots(),
        builder: (context, snap) {
          if (!snap.hasData) return const Center(child: CircularProgressIndicator());
          final docs = snap.data!.docs;
          if (docs.isEmpty) return const Center(child: Text("No users yet"));
          return ListView.builder(
            itemCount: docs.length,
            itemBuilder: (context, i) {
              final d = docs[i].data() as Map<String, dynamic>;
              final name = "${d['firstName'] ?? ''} ${d['lastName'] ?? ''}";
              final pts = d['points'] ?? 0;
              return ListTile(
                leading: CircleAvatar(child: Text("${i+1}")),
                title: Text(name),
                subtitle: Text("Points: $pts"),
                trailing: d['photoUrl'] != null && d['photoUrl'] != '' ? CircleAvatar(backgroundImage: NetworkImage(d['photoUrl'])) : null,
              );
            },
          );
        },
      ),
    );
  }
}
