import 'package:flutter/material.dart';
import 'package:hive/hive.dart';
import 'package:provider/provider.dart';
import 'package:google_fonts/google_fonts.dart';

import '../providers/auth_provider.dart';
import '../services/firestore_service.dart';
import '../services/chat_service.dart';
import '../models/user_model.dart';
import 'chat_screen.dart';
import 'contacts_screen.dart';
import 'blocked_users_screen.dart';
import '../widgets/custom_app_bar.dart';
import 'profile_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  int _currentIndex = 0;

  final List<Widget> _screens = const [
    _HomeChats(),
    ProfileTab(),
    ContactsScreen(),
    BlockedUsersScreen(),
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: _screens[_currentIndex],
      bottomNavigationBar: Container(
        decoration: const BoxDecoration(
          color: Colors.black,
          borderRadius: BorderRadius.only(
            topLeft: Radius.circular(28),
            topRight: Radius.circular(28),
          ),
        ),
        child: ClipRRect(
          borderRadius: const BorderRadius.only(
            topLeft: Radius.circular(28),
            topRight: Radius.circular(28),
          ),
          child: BottomNavigationBar(
            backgroundColor: Colors.black,
            elevation: 0,
            type: BottomNavigationBarType.fixed,
            selectedItemColor: Colors.white,
            unselectedItemColor: Colors.grey,
            currentIndex: _currentIndex,
            onTap: (index) => setState(() => _currentIndex = index),
            items: const [
              BottomNavigationBarItem(
                icon: Icon(Icons.chat_bubble_outline),
                label: "Chats",
              ),
              BottomNavigationBarItem(
                icon: Icon(Icons.person_outline),
                label: "Profile",
              ),
              BottomNavigationBarItem(
                icon: Icon(Icons.contacts_outlined),
                label: "Contacts",
              ),
              BottomNavigationBarItem(
                icon: Icon(Icons.block_outlined),
                label: "Blocked",
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Chats tab widget
class _HomeChats extends StatefulWidget {
  const _HomeChats();

  @override
  State<_HomeChats> createState() => _HomeChatsState();
}

class _HomeChatsState extends State<_HomeChats> {
  final Map<String, UserModel> _userCache = {};
  List<Map<String, dynamic>> _chats = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadInitialData();
  }

  Future<void> _loadInitialData() async {
    final auth = Provider.of<AuthProvider>(context, listen: false);
    final fs = FirestoreService();
    final uid = auth.uid;

    if (uid == null) {
      setState(() => _isLoading = false);
      return;
    }

    // Load cached users first
    final userCacheBox = Hive.box('userCache');
    final allKeys = userCacheBox.keys;

    for (var key in allKeys) {
      if (key is String) {
        final userData = userCacheBox.get(key);
        if (userData is Map<String, dynamic>) {
          try {
            _userCache[key] = UserModel.fromMap(userData);
          } catch (e) {
            print('Error loading cached user $key: $e');
          }
        }
      }
    }

    
    final subscription = fs.chatsStreamForUser(uid).listen((chats) {
      setState(() {
        _chats = chats;
        _isLoading = false;
      });

      
      _preloadMissingUsers(chats);
    });

    
    subscription.onDone(() => subscription.cancel());
  }

  Future<void> _preloadMissingUsers(List<Map<String, dynamic>> chats) async {
    final fs = FirestoreService();
    final userCacheBox = Hive.box('userCache');

    for (final chat in chats) {
      final otherId = chat['otherId'] ?? '';
      if (otherId.isNotEmpty && !_userCache.containsKey(otherId)) {
        try {
          final user = await fs.getUserModel(otherId);
          if (user != null) {
            setState(() {
              _userCache[otherId] = user;
            });
            await userCacheBox.put(otherId, user.toMap());
          }
        } catch (e) {
          print('Error preloading user $otherId: $e');
        }
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final auth = Provider.of<AuthProvider>(context);
    final uid = auth.uid;

    if (_isLoading) {
      return const Scaffold(
        backgroundColor: Colors.white,
        body: Center(child: CircularProgressIndicator()),
      );
    }

    return Scaffold(
      backgroundColor: Colors.white,
      appBar: CustomAppBar(
        title: 'Chats',
        trailing: IconButton(
          icon: const Icon(Icons.search, color: Color.fromARGB(255, 0, 0, 0)),
          onPressed: () {
            Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => SearchScreen(currentUid: uid)),
            );
          },
        ),
      ),
      body: uid == null
          ? const Center(child: Text("Please log in."))
          : _chats.isEmpty
          ? const Center(child: Text("No chats yet."))
          : ListView.builder(
              padding: const EdgeInsets.all(12),
              itemCount: _chats.length,
              itemBuilder: (context, i) {
                final c = _chats[i];
                final otherId = c['otherId'] ?? '';
                final lastMessage = c['lastMessage'] ?? '';
                final unread = c['unread'] ?? 0;

                if (otherId.isEmpty) return const SizedBox.shrink();

                final user = _userCache[otherId];
                final displayName = user != null
                    ? (user.name.isNotEmpty ? user.name : user.email)
                    : "Loading...";

                return Container(
                  margin: const EdgeInsets.symmetric(vertical: 8),
                  height: 70,
                  decoration: BoxDecoration(
                    color: Colors.black,
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: ListTile(
                    contentPadding: const EdgeInsets.symmetric(
                      vertical: 2,
                      horizontal: 16,
                    ),
                    title: Text(
                      displayName,
                      style: GoogleFonts.poppins(
                        fontWeight: FontWeight.w600,
                        color: Colors.white,
                      ),
                    ),
                    subtitle: Text(
                      lastMessage.isNotEmpty ? lastMessage : "No messages yet",
                      style: GoogleFonts.poppins(color: Colors.grey[300]),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    trailing: unread > 0
                        ? CircleAvatar(
                            radius: 12,
                            backgroundColor: Colors.white,
                            child: Text(
                              '$unread',
                              style: const TextStyle(
                                fontSize: 12,
                                color: Colors.black,
                              ),
                            ),
                          )
                        : null,
                    onTap: () async {
                      showDialog(
                        context: context,
                        barrierDismissible: false,
                        builder: (context) => const Center(
                          child: SizedBox(
                            width: 40,
                            height: 40,
                            child: CircularProgressIndicator(
                              strokeWidth: 3,
                              valueColor: AlwaysStoppedAnimation<Color>(
                                Colors.black,
                              ),
                            ),
                          ),
                        ),
                      );

                      final chatService = ChatService();
                      final chatId = await chatService.ensureChat(uid, otherId);

                      Navigator.of(context).pop();
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => ChatScreen(
                            chatId: chatId,
                            otherUserId: otherId,
                            otherUserName: displayName,
                            otherName: '',
                            otherUid: '',
                          ),
                        ),
                      );
                    },
                  ),
                );
              },
            ),
    );
  }
}

/// Custom Search Screen
class SearchScreen extends StatefulWidget {
  final String? currentUid;
  const SearchScreen({super.key, required this.currentUid});

  @override
  State<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends State<SearchScreen> {
  final _fs = FirestoreService();
  String _query = "";
  List<UserModel> _results = [];

  void _searchUsers(String q) async {
    final list = await _fs.searchUsers(q);
    setState(() => _results = list);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color.fromARGB(255, 0, 0, 0),
      appBar: PreferredSize(
        preferredSize: const Size.fromHeight(90),
        child: Container(
          decoration: const BoxDecoration(
            color: Color.fromARGB(255, 255, 255, 255),
            borderRadius: BorderRadius.vertical(bottom: Radius.circular(30)),
          ),
          child: SafeArea(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: TextField(
                autofocus: true,
                style: const TextStyle(color: Color.fromARGB(255, 0, 0, 0)),
                decoration: InputDecoration(
                  hintText: "Search users...",
                  hintStyle: GoogleFonts.poppins(
                    color: const Color.fromARGB(255, 0, 0, 0),
                  ),
                  border: InputBorder.none,
                  suffixIcon: IconButton(
                    icon: const Icon(
                      Icons.close,
                      color: Color.fromARGB(255, 0, 0, 0),
                    ),
                    onPressed: () => Navigator.pop(context),
                  ),
                ),
                onChanged: (val) {
                  setState(() => _query = val);
                  if (val.isNotEmpty) _searchUsers(val);
                },
              ),
            ),
          ),
        ),
      ),
      body: _query.isEmpty
          ? Center(
              child: Text(
                "Start typing to search...",
                style: GoogleFonts.poppins(
                  fontWeight: FontWeight.w600,
                  color: const Color.fromARGB(255, 255, 255, 255),
                ),
              ),
            )
          : _results.isEmpty
          ? const Center(child: Text("No users found."))
          : ListView.builder(
              padding: const EdgeInsets.all(12),
              itemCount: _results.length,
              itemBuilder: (context, i) {
                final u = _results[i];
                return Container(
                  margin: const EdgeInsets.symmetric(vertical: 8),
                  decoration: BoxDecoration(
                    color: const Color.fromARGB(255, 255, 255, 255),
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: ListTile(
                    title: Text(
                      u.name.isNotEmpty ? u.name : u.email,
                      style: GoogleFonts.poppins(
                        fontWeight: FontWeight.w600,
                        color: const Color.fromARGB(255, 0, 0, 0),
                      ),
                    ),
                    subtitle: Text(
                      u.email,
                      style: GoogleFonts.poppins(
                        color: const Color.fromARGB(255, 0, 0, 0),
                      ),
                    ),
                    onTap: () async {
                      if (widget.currentUid == null) return;
                      final chatService = ChatService();
                      final chatId = await chatService.ensureChat(
                        widget.currentUid!,
                        u.uid,
                      );

                      // Preload user data to avoid showing ID
                      final user = await _fs.getUserModel(u.uid);
                      final userName = user?.name.isNotEmpty == true
                          ? user!.name
                          : user?.email ?? "Unknown User";

                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => ChatScreen(
                            chatId: chatId,
                            otherUserId: u.uid,
                            otherUserName: userName,
                            otherName: '',
                            otherUid: '',
                          ),
                        ),
                      );
                    },
                  ),
                );
              },
            ),
    );
  }
}

// Home screen tab alignment

// padding tweak

// delete message function
