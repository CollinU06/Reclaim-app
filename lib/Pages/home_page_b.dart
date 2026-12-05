import 'package:flutter/material.dart';
import 'package:firebase_ui_auth/firebase_ui_auth.dart';
import 'package:image_picker/image_picker.dart';
import 'package:reclaim/Pages/lost_items_screen.dart';
import 'package:reclaim/Pages/post_creator.dart';

// the first screen, with buttons for login, post, and finder
class HomePageB extends StatefulWidget {
  const HomePageB({super.key});

  @override
  State<HomePageB> createState() => _HomePageBState();
}

class _HomePageBState extends State<HomePageB> {
  bool _isUserSignedIn = false;

  // call this after the user signs in to grey out the login button
  void _signedIn() {
    setState(() {
      _isUserSignedIn = true;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color.fromARGB(255, 64, 56, 56),
      appBar: AppBar(
        backgroundColor: const Color.fromARGB(255, 221, 105, 10),
        shape: const Border(bottom: BorderSide(color: Colors.black)),
        title: const Center(
          child: Text('Reclaim', style: TextStyle(color: Colors.black)),
        ),
        centerTitle: false,
        actions: [
          IconButton(
            icon: const Icon(Icons.info_outline, color: Colors.black),
            onPressed: () {
              showDialog(
                context: context,
                builder: (context) => AlertDialog(
                  title: const Text('About Reclaim'),
                  content: const Text(
                    'Reclaim helps you report Hendrix campus lost items and browse posts '
                    'to find what you’re missing.',
                  ),
                  actions: [
                    TextButton(
                      onPressed: () => Navigator.pop(context),
                      child: const Text('Close'),
                    ),
                  ],
                ),
              );
            },
          ),
        ],
      ),
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(Icons.search, size: 72, color: Colors.white),
              const SizedBox(height: 20),
              const Text(
                'Find what you lost',
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 32,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 8),
              const Text(
                'Browse Hendrix  campus lost items or report something missing.',
                textAlign: TextAlign.center,
                style: TextStyle(color: Colors.white, fontSize: 16),
              ),
              const SizedBox(height: 32),
              ElevatedButton.icon(
                onPressed: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(builder: (context) => LostItemsScreen()),
                  );
                },
                icon: const Icon(Icons.search),
                label: const Text('Browse Lost Items'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color.fromARGB(255, 221, 105, 10),
                  foregroundColor: Colors.black,
                  minimumSize: const Size.fromHeight(56),
                ),
              ),
              const SizedBox(height: 12),
              OutlinedButton.icon(
                onPressed: () async {
                  // you have to be logged in to post
                  if (!_isUserSignedIn) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text(
                          'Please log in first',
                          style: TextStyle(color: Colors.orangeAccent),
                        ),
                      ),
                    );
                    return;
                  }
                  // open the phone's camera
                  // the photo is shrunk so it can be saved in firestore
                  final photo = await ImagePicker().pickImage(
                    source: ImageSource.camera,
                    maxWidth: 800,
                    imageQuality: 50,
                  );
                  // stop if the user closed the camera without taking a photo
                  if (photo == null) return;
                  // stop if the user left this screen while the camera was open
                  if (!mounted) return;
                  // open the post screen with the photo
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (context) =>
                          PostCreatorPage(imagePath: photo.path),
                    ),
                  );
                },
                icon: const Icon(Icons.camera_alt_outlined),
                label: const Text('Report a Lost Item'),
                style: OutlinedButton.styleFrom(
                  foregroundColor: Colors.white,
                  side: const BorderSide(color: Colors.white),
                  minimumSize: const Size.fromHeight(56),
                ),
              ),
              const SizedBox(height: 12),
              if (!_isUserSignedIn)
                TextButton(
                  // onPressed is null when signed in, which greys out the button
                  onPressed: _isUserSignedIn
                      ? null
                      : () {
                          // open the firebase sign in screen
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (context) => SignInScreen(
                                providers: [EmailAuthProvider()],
                                actions: [
                                  // go back to the home screen after signing in
                                  AuthStateChangeAction<SignedIn>((
                                    context,
                                    state,
                                  ) {
                                    _signedIn();
                                    Navigator.pop(context);
                                  }),
                                  // go back to the home screen after making an account
                                  AuthStateChangeAction<UserCreated>((
                                    context,
                                    state,
                                  ) {
                                    _signedIn();
                                    Navigator.pop(context);
                                  }),
                                ],
                              ),
                            ),
                          );
                        },
                  child: const Text(
                    'Log In',
                    style: TextStyle(color: Colors.white),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
