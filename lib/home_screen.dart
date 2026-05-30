import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final _noteController = TextEditingController();

  final user = FirebaseAuth.instance.currentUser;

  final CollectionReference notes =
      FirebaseFirestore.instance.collection('notes');

  // ➕ CREATE DATA
  Future<void> addNote() async {
    if (_noteController.text.isEmpty) return;

    await notes.add({
      'text': _noteController.text,
      'email': user?.email,
      'createdAt': Timestamp.now(),
    });

    _noteController.clear();
  }

  // ❌ DELETE DATA
  Future<void> deleteNote(String id) async {
    await notes.doc(id).delete();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Firestore Demo'),
        actions: [
          IconButton(
            onPressed: () {
              FirebaseAuth.instance.signOut();
            },
            icon: const Icon(Icons.logout),
          )
        ],
      ),

      body: Column(
        children: [
          // INPUT
          Padding(
            padding: const EdgeInsets.all(10),
            child: Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _noteController,
                    decoration:
                        const InputDecoration(labelText: 'Tulis catatan'),
                  ),
                ),
                IconButton(
                  onPressed: addNote,
                  icon: const Icon(Icons.add),
                )
              ],
            ),
          ),

          // LIST DATA (REALTIME)
          Expanded(
            child: StreamBuilder<QuerySnapshot>(
              stream: notes
                  .orderBy('createdAt', descending: true)
                  .snapshots(),
              builder: (context, snapshot) {
                if (snapshot.hasError) {
                  return const Center(child: Text('Terjadi error'));
                }

                if (snapshot.connectionState ==
                    ConnectionState.waiting) {
                  return const Center(child: CircularProgressIndicator());
                }

                final data = snapshot.data!.docs;

                return ListView.builder(
                  itemCount: data.length,
                  itemBuilder: (context, index) {
                    final doc = data[index];

                    return ListTile(
                      title: Text(doc['text']),
                      subtitle: Text(doc['email'] ?? ''),
                      trailing: IconButton(
                        icon: const Icon(Icons.delete),
                        onPressed: () => deleteNote(doc.id),
                      ),
                    );
                  },
                );
              },
            ),
          )
        ],
      ),
    );
  }
}