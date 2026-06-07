import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:intl/intl.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final _noteController = TextEditingController();
  final _nominalController = TextEditingController();

  String tipe = 'pengeluaran';

  final user = FirebaseAuth.instance.currentUser;

  final CollectionReference keuangan =
      FirebaseFirestore.instance.collection('keuangan');

  final formatter = NumberFormat.currency(
    locale: 'id_ID',
    symbol: '',
    decimalDigits: 0,
  );

  // 🔥 FORMAT INPUT NOMINAL
  void formatInput(String value) {
    if (value.isEmpty) return;

    String newValue = value.replaceAll('.', '');
    int number = int.tryParse(newValue) ?? 0;

    String formatted = formatter.format(number);

    _nominalController.value = TextEditingValue(
      text: formatted,
      selection: TextSelection.collapsed(offset: formatted.length),
    );
  }

  // ➕ CREATE
  Future<void> addNote() async {
    if (_noteController.text.isEmpty ||
        _nominalController.text.isEmpty) {
      return;
    }

    await keuangan.add({
      'judul': _noteController.text,
      'nominal': int.tryParse(
              _nominalController.text.replaceAll('.', '')) ??
          0,
      'tipe': tipe,
      'email': user?.email,
      'createdAt': Timestamp.now(),
    });

    _noteController.clear();
    _nominalController.clear();
  }

  // ❌ DELETE
  Future<void> deleteNote(String id) async {
    await keuangan.doc(id).delete();
  }

  // ✏️ UPDATE
  Future<void> updateNote(
      String id, String judul, int nominal, String tipe) async {
    await keuangan.doc(id).update({
      'judul': judul,
      'nominal': nominal,
      'tipe': tipe,
    });
  }

  // ✏️ DIALOG EDIT
  void showEditDialog(DocumentSnapshot doc) {
    final editJudul =
        TextEditingController(text: doc['judul']);
    final editNominal =
        TextEditingController(text: formatter.format(doc['nominal']));

    String editTipe = doc['tipe'];

    showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: const Text("Edit Data"),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: editJudul,
                decoration: const InputDecoration(labelText: 'Judul'),
              ),
              TextField(
                controller: editNominal,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(labelText: 'Nominal'),
                onChanged: (value) {
                  String newValue = value.replaceAll('.', '');
                  int number = int.tryParse(newValue) ?? 0;

                  String formatted = formatter.format(number);

                  editNominal.value = TextEditingValue(
                    text: formatted,
                    selection: TextSelection.collapsed(
                        offset: formatted.length),
                  );
                },
              ),
              DropdownButton<String>(
                value: editTipe,
                isExpanded: true,
                items: ['pemasukan', 'pengeluaran']
                    .map((e) => DropdownMenuItem(
                        value: e, child: Text(e)))
                    .toList(),
                onChanged: (val) {
                  editTipe = val!;
                },
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text("Batal"),
            ),
            ElevatedButton(
              onPressed: () {
                updateNote(
                  doc.id,
                  editJudul.text,
                  int.tryParse(
                          editNominal.text.replaceAll('.', '')) ??
                      0,
                  editTipe,
                );
                Navigator.pop(context);
              },
              child: const Text("Simpan"),
            ),
          ],
        );
      },
    );
  }

  @override
  void dispose() {
    _noteController.dispose();
    _nominalController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Aplikasi Keuangan'),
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
            child: Column(
              children: [
                TextField(
                  controller: _noteController,
                  decoration:
                      const InputDecoration(labelText: 'Judul'),
                ),
                const SizedBox(height: 8),
                TextField(
                  controller: _nominalController,
                  keyboardType: TextInputType.number,
                  decoration:
                      const InputDecoration(labelText: 'Nominal'),
                  onChanged: formatInput,
                ),
                const SizedBox(height: 8),
                DropdownButton<String>(
                  value: tipe,
                  isExpanded: true,
                  items: ['pemasukan', 'pengeluaran']
                      .map((e) => DropdownMenuItem(
                          value: e, child: Text(e)))
                      .toList(),
                  onChanged: (val) {
                    setState(() {
                      tipe = val!;
                    });
                  },
                ),
                const SizedBox(height: 8),
                ElevatedButton(
                  onPressed: addNote,
                  child: const Text('Tambah Data'),
                ),
              ],
            ),
          ),

          // DATA + SALDO
          Expanded(
            child: StreamBuilder<QuerySnapshot>(
              stream: keuangan
                  .orderBy('createdAt', descending: true)
                  .snapshots(),
              builder: (context, snapshot) {
                if (snapshot.hasError) {
                  return const Center(child: Text('Error'));
                }

                if (!snapshot.hasData) {
                  return const Center(
                      child: CircularProgressIndicator());
                }

                final data = snapshot.data!.docs;

                int totalPemasukan = 0;
                int totalPengeluaran = 0;

                for (var doc in data) {
                  if (doc['tipe'] == 'pemasukan') {
                    totalPemasukan += doc['nominal'] as int;
                  } else {
                    totalPengeluaran += doc['nominal'] as int;
                  }
                }

                int saldo = totalPemasukan - totalPengeluaran;

                return Column(
                  children: [
                    // 💰 SUMMARY
                    Container(
                      padding: const EdgeInsets.all(10),
                      color: Colors.grey[200],
                      child: Column(
                        children: [
                          Text("Saldo: Rp ${formatter.format(saldo)}",
                              style: const TextStyle(
                                  fontSize: 18,
                                  fontWeight: FontWeight.bold)),
                          Text(
                              "Pemasukan: Rp ${formatter.format(totalPemasukan)}",
                              style: const TextStyle(
                                  color: Colors.green)),
                          Text(
                              "Pengeluaran: Rp ${formatter.format(totalPengeluaran)}",
                              style:
                                  const TextStyle(color: Colors.red)),
                        ],
                      ),
                    ),

                    // LIST
                    Expanded(
                      child: ListView.builder(
                        itemCount: data.length,
                        itemBuilder: (context, index) {
                          final doc = data[index];

                          final isPengeluaran =
                              doc['tipe'] == 'pengeluaran';

                          return ListTile(
                            title: Text(doc['judul']),
                            subtitle: Text(
                              "Rp ${formatter.format(doc['nominal'])} - ${doc['tipe']}",
                              style: TextStyle(
                                color: isPengeluaran
                                    ? Colors.red
                                    : Colors.green,
                              ),
                            ),
                            trailing: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                IconButton(
                                  icon: const Icon(Icons.edit,
                                      color: Colors.blue),
                                  onPressed: () =>
                                      showEditDialog(doc),
                                ),
                                IconButton(
                                  icon: const Icon(Icons.delete,
                                      color: Colors.red),
                                  onPressed: () =>
                                      deleteNote(doc.id),
                                ),
                              ],
                            ),
                          );
                        },
                      ),
                    )
                  ],
                );
              },
            ),
          )
        ],
      ),
    );
  }
}