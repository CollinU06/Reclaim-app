import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

import 'dart:convert';

import 'package:firebase_auth/firebase_auth.dart';

class LostItemsScreen extends StatefulWidget {
  const LostItemsScreen({super.key});

  @override
  State<LostItemsScreen> createState() => _LostItemsScreenState(); //object tosae the state
}

enum ItemsSorted {
  alphabetical,
  oldest,
  newest,
  notFound,
  found,
} // 3 options asked in the issue

class _LostItemsScreenState extends State<LostItemsScreen> {
  //to save the options and to build the screen

  ItemsSorted _selectedSort = ItemsSorted.newest; //save it
  String _searchText = '';
  String _selectedStatus = 'All';

  final Stream<QuerySnapshot> _itemsStream = FirebaseFirestore
      .instance //save it outside the build and receive updated from Firestore
      .collection('lost_items')
      .orderBy('timestamp', descending: true)
      .snapshots();

  Future<void> _markAsFound(DocumentReference item) async {
    // ask first, since the post disappears from the list
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Mark this item as found?'),
        content: const Text('It will be removed from the list.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Mark as Found'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;

    try {
      await item.update({'isFound': true});
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text('Failed to update post: $e')));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Color.fromARGB(255, 64, 56, 56),
      appBar: AppBar(
        title: const Text("Lost Items"),
        centerTitle: true,
        backgroundColor: const Color.fromARGB(255, 221, 105, 10),

        actions: [
          //added the action and the popupMenuButton

          PopupMenuButton<ItemsSorted>(
            icon: const Icon(Icons.sort),
            initialValue: _selectedSort,
            onSelected: (value) {
              setState(() {
                if (value == ItemsSorted.notFound) {
                  _selectedStatus = 'Not Found';
                } else if (value == ItemsSorted.found) {
                  _selectedStatus = 'Found';
                } else {
                  _selectedSort = value;
                }
              });
            },
            itemBuilder: (context) => const [
              PopupMenuItem(
                value: ItemsSorted.alphabetical,
                child: Text('Alphabetical (A–Z)'),
              ),
              PopupMenuItem(
                value: ItemsSorted.oldest,
                child: Text('Oldest first'),
              ),
              PopupMenuItem(
                value: ItemsSorted.newest,
                child: Text('Most recent'),
              ),
              PopupMenuDivider(),
              PopupMenuItem(
                value: ItemsSorted.notFound,
                child: Text('Not Found'),
              ),
              PopupMenuItem(value: ItemsSorted.found, child: Text('Found')),
            ],
          ),
        ],
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(64),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
            child: TextField(
              onChanged: (value) {
                setState(() {
                  _searchText = value.trim().toLowerCase();
                });
              },
              decoration: const InputDecoration(
                hintText: 'Search by item name',
                prefixIcon: Icon(Icons.search),
                filled: true,
                fillColor: Colors.white,
                border: OutlineInputBorder(),
                isDense: true,
              ),
            ),
          ),
        ),
      ),
      body: StreamBuilder<QuerySnapshot>(
        stream: _itemsStream,
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return const Center(child: Text('Error loading posts'));
          }

          if (!snapshot.hasData) {
            return const Center(child: CircularProgressIndicator());
          }

          // Basically copy the doc from FireSStore to a list where I can sort it

          final docs = snapshot.data!.docs.where((doc) {
            final item = doc.data() as Map<String, dynamic>;
            return _selectedStatus == 'Found' || item['isFound'] != true;
          }).toList();

          if (_searchText.isNotEmpty) {
            docs.removeWhere((doc) {
              final data = doc.data() as Map<String, dynamic>;
              final name = (data['itemName'] as String? ?? '').toLowerCase();

              return !name.contains(_searchText);
            });
          }

          if (_selectedStatus != 'All') {
            docs.removeWhere((doc) {
              final data = doc.data() as Map<String, dynamic>;
              final isFound = data['isFound'] == true;
              final status = isFound ? 'Found' : 'Not Found';

              return status != _selectedStatus;
            });
          }

          if (docs.isEmpty &&
              (_searchText.isNotEmpty || _selectedStatus != 'All')) {
            return const Center(
              child: Text(
                'No matching items',
                style: TextStyle(color: Colors.white),
              ),
            );
          }

          if (_selectedSort == ItemsSorted.alphabetical) {
            //verifying if user selected the alphabetical order
            docs.sort((a, b) {
              final itemA = a.data() as Map<String, dynamic>;
              final itemB = b.data() as Map<String, dynamic>;

              String nameA = itemA['itemName'];
              String nameB = itemB['itemName'];

              return nameA.toLowerCase().compareTo(
                nameB.toLowerCase(),
              ); //to avoid issues
            });
          } else if (_selectedSort == ItemsSorted.oldest) {
            final reversedDocs = docs.reversed
                .toList(); //because firestore already shows the most recent
            docs.clear();
            docs.addAll(reversedDocs);
          }

          return ListView.builder(
            itemCount: docs.length,
            itemBuilder: (context, index) {
              final data = docs[index].data() as Map<String, dynamic>;

              final imageBytes = data['imageData'] != null
                  ? base64Decode(data['imageData'])
                  : null;

              return Card(
                color: const Color.fromARGB(255, 155, 135, 135),
                margin: const EdgeInsets.all(8),
                child: Padding(
                  padding: const EdgeInsets.all(12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          imageBytes != null
                              ? Image.memory(
                                  imageBytes,
                                  width: 80,
                                  height: 80,
                                  fit: BoxFit.cover,
                                )
                              : const Icon(Icons.image_not_supported, size: 80),

                          const SizedBox(width: 12),

                          Expanded(
                            child: Text(
                              data['itemName'] ?? 'Unnamed Item',
                              style: const TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),

                          Icon(
                            (data['isFound'] ?? false)
                                ? Icons.check_circle
                                : Icons.help_outline,
                            color: (data['isFound'] ?? false)
                                ? Colors.green
                                : Colors.orange,
                          ),
                        ],
                      ),

                      Container(
                        decoration: BoxDecoration(
                          color: const Color.fromRGBO(221, 105, 10, 0.7),
                          borderRadius: BorderRadius.circular(6),
                          border: Border.all(color: Colors.black),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Posted By: ${data['poster'] ?? 'Unknown User'}',
                            ),
                            Text('Category: ${data['category'] ?? 'Unknown'}'),
                            Text('Location: ${data['location'] ?? 'Unknown'}'),
                            Text('Contact: ${data['contact'] ?? 'No Contact'}'),
                            Text(
                              'Status: ${(data['isFound'] ?? false) ? "Found" : "Not Found"}',
                            ),
                            const SizedBox(height: 10),
                            const Text(
                              'Description:',
                              style: TextStyle(fontWeight: FontWeight.bold),
                            ),
                            Text(data['description'] ?? ''),

                            // only the person who posted it sees this
                            if (data['posterId'] != null &&
                                data['posterId'] ==
                                    FirebaseAuth.instance.currentUser?.uid)
                              TextButton.icon(
                                onPressed: () =>
                                    _markAsFound(docs[index].reference),
                                icon: const Icon(Icons.check),
                                label: const Text('Mark as Found'),
                                style: TextButton.styleFrom(
                                  foregroundColor: Colors.black,
                                ),
                              ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              );
            },
          );
        },
      ),
    );
  }
}
