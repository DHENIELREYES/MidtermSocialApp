import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

// ─────────────────────────────────────────────
// Bad word filter
// ─────────────────────────────────────────────
const List<String> _kBadWords = [
  'fuck', 'shit', 'ass', 'bitch', 'bastard', 'damn', 'crap',
  'piss', 'cock', 'dick', 'pussy', 'whore', 'slut', 'fag',
  'nigger', 'nigga', 'retard', 'idiot', 'stupid', 'moron',
  'kill yourself', 'kys', 'rape', 'molest', 'pakyu',
  'gago', 'pota', 'ulol', 'tanga', 'puta', 'potanginamo',
  'bobo', 'kupal', 'abno', 'putangina',
];

bool _containsBadWord(String text) {
  final lower = text.toLowerCase();
  for (final word in _kBadWords) {
    if (lower.contains(word)) return true;
  }
  return false;
}

String _chatId(String uid1, String uid2) {
  final sorted = [uid1, uid2]..sort();
  return '${sorted[0]}_${sorted[1]}';
}

// ─────────────────────────────────────────────
// MessengerScreen — user list
// ─────────────────────────────────────────────
class MessengerScreen extends StatefulWidget {
  final String avatarUrl;
  const MessengerScreen({super.key, required this.avatarUrl});

  @override
  State<MessengerScreen> createState() => _MessengerScreenState();
}

class _MessengerScreenState extends State<MessengerScreen> {
  final _db = FirebaseFirestore.instance;
  final _auth = FirebaseAuth.instance;
  final _searchCtrl = TextEditingController();
  String _searchQuery = '';

  static const String _kFallback = 'https://i.pravatar.cc/150?img=1';

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final myUid = _auth.currentUser?.uid ?? '';

    return Scaffold(
      backgroundColor:
      isDark ? const Color(0xFF111111) : const Color(0xFFF5F5F5),
      appBar: AppBar(
        elevation: 0,
        backgroundColor: isDark ? const Color(0xFF1C1C1C) : Colors.white,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_rounded,
              color: Color(0xFF1877F2), size: 20),
          onPressed: () => Navigator.pop(context),
        ),
        title: Text(
          'peace-ssenger',
          style: TextStyle(
            color: isDark ? Colors.white : Colors.black,
            fontWeight: FontWeight.bold,
            fontSize: 22,
          ),
        ),
        actions: [
          _iconBtn(Icons.edit_outlined, isDark),
          const SizedBox(width: 8),
        ],
      ),
      body: StreamBuilder<QuerySnapshot>(
        stream: _db.collection('users').snapshots(),
        builder: (context, snap) {
          if (snap.connectionState == ConnectionState.waiting) {
            return const Center(
                child: CircularProgressIndicator(
                    color: Color(0xFF1877F2)));
          }

          final allDocs = snap.data?.docs ?? [];

          String myName = 'You';
          for (final doc in allDocs) {
            if (doc.id == myUid) {
              final d = doc.data() as Map<String, dynamic>;
              myName =
                  (d['username'] as String? ?? 'You').split(' ').first;
              break;
            }
          }

          final others = <Map<String, dynamic>>[];
          for (final doc in allDocs) {
            if (doc.id == myUid) continue;
            final d = doc.data() as Map<String, dynamic>;
            final username = d['username'] as String? ?? 'User';
            if (!username
                .toLowerCase()
                .contains(_searchQuery.toLowerCase())) continue;
            others.add({
              'uid': doc.id,
              'username': username,
              'email': d['email'] as String? ?? '',
              'avatarUrl': d['avatarUrl'] as String? ?? _kFallback,
            });
          }

          final activeAvatars = <Map<String, String>>[];
          activeAvatars.add({'url': widget.avatarUrl, 'name': myName});
          for (final doc in allDocs) {
            if (doc.id == myUid) continue;
            final d = doc.data() as Map<String, dynamic>;
            activeAvatars.add({
              'url': d['avatarUrl'] as String? ?? _kFallback,
              'name':
              (d['username'] as String? ?? 'User').split(' ').first,
            });
          }

          return Column(
            children: [
              // ── SEARCH ──────────────────────
              Container(
                color: isDark ? const Color(0xFF1C1C1C) : Colors.white,
                padding: const EdgeInsets.fromLTRB(16, 6, 16, 14),
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 14),
                  decoration: BoxDecoration(
                    color: isDark
                        ? const Color(0xFF2A2A2A)
                        : const Color(0xFFEFEFF4),
                    borderRadius: BorderRadius.circular(22),
                  ),
                  child: TextField(
                    controller: _searchCtrl,
                    onChanged: (v) => setState(() => _searchQuery = v),
                    decoration: const InputDecoration(
                      hintText: 'Search people',
                      hintStyle:
                      TextStyle(color: Colors.grey, fontSize: 15),
                      border: InputBorder.none,
                      prefixIcon: Icon(Icons.search_rounded,
                          color: Colors.grey, size: 20),
                      contentPadding:
                      EdgeInsets.symmetric(vertical: 11),
                    ),
                  ),
                ),
              ),

              // ── ACTIVE NOW ──────────────────
              Container(
                color: isDark ? const Color(0xFF1C1C1C) : Colors.white,
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 4),
                child: Row(
                  children: [
                    Text('Active now',
                        style: TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 15,
                            color:
                            isDark ? Colors.white : Colors.black)),
                    const Spacer(),
                    const Icon(Icons.info_outline_rounded,
                        size: 18, color: Colors.grey),
                  ],
                ),
              ),
              Container(
                color: isDark ? const Color(0xFF1C1C1C) : Colors.white,
                height: 96,
                child: ListView.builder(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.symmetric(
                      horizontal: 10, vertical: 8),
                  itemCount: activeAvatars.length,
                  itemBuilder: (_, i) => _activeAvatar(
                    activeAvatars[i]['url']!,
                    activeAvatars[i]['name']!,
                    isDark,
                  ),
                ),
              ),

              const SizedBox(height: 6),

              // ── MESSAGES HEADER ─────────────
              Padding(
                padding: const EdgeInsets.symmetric(
                    horizontal: 16, vertical: 6),
                child: Row(
                  children: [
                    Text(
                      others.isEmpty ? 'No users found' : 'Messages',
                      style: TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 17,
                          color:
                          isDark ? Colors.white : Colors.black),
                    ),
                    const Spacer(),
                    Text('${others.length} people',
                        style: const TextStyle(
                            color: Colors.grey, fontSize: 13)),
                  ],
                ),
              ),

              // ── USER LIST ───────────────────
              Expanded(
                child: others.isEmpty
                    ? Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.people_outline,
                          size: 52,
                          color: isDark
                              ? Colors.white24
                              : Colors.black26),
                      const SizedBox(height: 10),
                      Text(
                        'No other users yet.\nInvite friends to join FaceLook!',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                            color: isDark
                                ? Colors.white38
                                : Colors.black38,
                            fontSize: 14),
                      ),
                    ],
                  ),
                )
                    : ListView.builder(
                  physics: const BouncingScrollPhysics(),
                  itemCount: others.length,
                  itemBuilder: (ctx, i) =>
                      _userTile(ctx, others[i], myUid, isDark),
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _iconBtn(IconData icon, bool isDark) {
    return GestureDetector(
      onTap: () {},
      child: Container(
        margin: const EdgeInsets.symmetric(horizontal: 4, vertical: 8),
        padding: const EdgeInsets.all(8),
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: isDark
              ? const Color(0xFF2A2A2A)
              : const Color(0xFFEFEFF4),
        ),
        child: Icon(icon,
            size: 18,
            color: isDark ? Colors.white : Colors.black87),
      ),
    );
  }

  Widget _activeAvatar(String url, String label, bool isDark) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 8),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Stack(
            children: [
              CircleAvatar(
                  radius: 26, backgroundImage: NetworkImage(url)),
              Positioned(
                right: 0,
                bottom: 0,
                child: Container(
                  width: 14,
                  height: 14,
                  decoration: BoxDecoration(
                    color: Colors.greenAccent[400],
                    shape: BoxShape.circle,
                    border: Border.all(
                        color: isDark
                            ? const Color(0xFF1C1C1C)
                            : Colors.white,
                        width: 2),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 5),
          Text(label,
              overflow: TextOverflow.ellipsis,
              style:
              const TextStyle(fontSize: 11, color: Colors.grey)),
        ],
      ),
    );
  }

  Widget _userTile(BuildContext ctx, Map<String, dynamic> user,
      String myUid, bool isDark) {
    final contactUid = user['uid'] as String;
    final chatId = _chatId(myUid, contactUid);

    return StreamBuilder<QuerySnapshot>(
      stream: _db
          .collection('chats')
          .doc(chatId)
          .collection('messages')
          .orderBy('createdAt', descending: true)
          .limit(1)
          .snapshots(),
      builder: (context, msgSnap) {
        String preview = 'Tap to start chatting';
        String timeStr = '';
        bool hasUnread = false;

        if (msgSnap.hasData && msgSnap.data!.docs.isNotEmpty) {
          final last =
          msgSnap.data!.docs.first.data() as Map<String, dynamic>;
          final isMine = last['senderUid'] == myUid;
          preview = isMine
              ? 'You: ${last['text'] ?? ''}'
              : '${last['text'] ?? ''}';
          final ts = last['createdAt'] as Timestamp?;
          if (ts != null) timeStr = _formatTime(ts.toDate());
          final readBy = List<dynamic>.from(last['readBy'] ?? []);
          hasUnread = !isMine && !readBy.contains(myUid);
        }

        return InkWell(
          onTap: () => Navigator.push(
            ctx,
            MaterialPageRoute(
              builder: (_) => _ChatScreen(
                chatId: chatId,
                myUid: myUid,
                myAvatarUrl: widget.avatarUrl,
                contactUid: contactUid,
                contactName: user['username'] as String,
                contactAvatarUrl: user['avatarUrl'] as String,
                isDark: isDark,
              ),
            ),
          ),
          child: Container(
            padding: const EdgeInsets.symmetric(
                horizontal: 16, vertical: 10),
            child: Row(
              children: [
                Stack(
                  children: [
                    CircleAvatar(
                      radius: 28,
                      backgroundImage:
                      NetworkImage(user['avatarUrl'] as String),
                    ),
                    Positioned(
                      right: 1,
                      bottom: 1,
                      child: Container(
                        width: 14,
                        height: 14,
                        decoration: BoxDecoration(
                          color: Colors.greenAccent[400],
                          shape: BoxShape.circle,
                          border: Border.all(
                              color: isDark
                                  ? const Color(0xFF111111)
                                  : const Color(0xFFF5F5F5),
                              width: 2),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(user['username'] as String,
                          style: TextStyle(
                              fontWeight: hasUnread
                                  ? FontWeight.bold
                                  : FontWeight.w500,
                              fontSize: 15.5,
                              color:
                              isDark ? Colors.white : Colors.black)),
                      const SizedBox(height: 2),
                      Text(
                        timeStr.isNotEmpty
                            ? '$preview · $timeStr'
                            : preview,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 13.5,
                          color: hasUnread
                              ? (isDark ? Colors.white : Colors.black87)
                              : Colors.grey,
                          fontWeight: hasUnread
                              ? FontWeight.w600
                              : FontWeight.normal,
                        ),
                      ),
                    ],
                  ),
                ),
                if (hasUnread)
                  Container(
                    width: 11,
                    height: 11,
                    decoration: const BoxDecoration(
                        color: Color(0xFF1877F2),
                        shape: BoxShape.circle),
                  ),
              ],
            ),
          ),
        );
      },
    );
  }

  String _formatTime(DateTime dt) {
    final diff = DateTime.now().difference(dt);
    if (diff.inSeconds < 60) return 'now';
    if (diff.inMinutes < 60) return '${diff.inMinutes}m';
    if (diff.inHours < 24) return '${diff.inHours}h';
    return '${diff.inDays}d';
  }
}

// ─────────────────────────────────────────────
// Chat Screen — text only, no call/image
// ─────────────────────────────────────────────
class _ChatScreen extends StatefulWidget {
  final String chatId;
  final String myUid;
  final String myAvatarUrl;
  final String contactUid;
  final String contactName;
  final String contactAvatarUrl;
  final bool isDark;

  const _ChatScreen({
    required this.chatId,
    required this.myUid,
    required this.myAvatarUrl,
    required this.contactUid,
    required this.contactName,
    required this.contactAvatarUrl,
    required this.isDark,
  });

  @override
  State<_ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends State<_ChatScreen> {
  final _db = FirebaseFirestore.instance;
  final _msgCtrl = TextEditingController();
  final _scrollCtrl = ScrollController();
  bool _hasText = false;

  CollectionReference get _messages =>
      _db.collection('chats').doc(widget.chatId).collection('messages');

  @override
  void initState() {
    super.initState();
    _msgCtrl.addListener(
            () => setState(() => _hasText = _msgCtrl.text.trim().isNotEmpty));
    _markRead();
  }

  @override
  void dispose() {
    _msgCtrl.dispose();
    _scrollCtrl.dispose();
    super.dispose();
  }

  Future<void> _markRead() async {
    final snap = await _messages
        .orderBy('createdAt', descending: true)
        .limit(20)
        .get();
    for (final doc in snap.docs) {
      final data = doc.data() as Map<String, dynamic>;
      final readBy = List<dynamic>.from(data['readBy'] ?? []);
      if (!readBy.contains(widget.myUid)) {
        doc.reference.update({
          'readBy': FieldValue.arrayUnion([widget.myUid])
        });
      }
    }
  }

  void _scrollToBottom() {
    Future.delayed(const Duration(milliseconds: 150), () {
      if (_scrollCtrl.hasClients) {
        _scrollCtrl.animateTo(
          _scrollCtrl.position.maxScrollExtent,
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeOut,
        );
      }
    });
  }

  Future<void> _sendText() async {
    final text = _msgCtrl.text.trim();
    if (text.isEmpty) return;

    // Bad word check
    if (_containsBadWord(text)) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: const Row(
            children: [
              Icon(Icons.block_rounded, color: Colors.white),
              SizedBox(width: 10),
              Expanded(
                child: Text(
                  '⚠️ Message blocked: inappropriate language is not allowed.',
                  style: TextStyle(fontSize: 13),
                ),
              ),
            ],
          ),
          backgroundColor: Colors.redAccent,
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12)),
          duration: const Duration(seconds: 3),
        ),
      );
      return;
    }

    _msgCtrl.clear();
    await _messages.add({
      'text': text,
      'type': 'text',
      'senderUid': widget.myUid,
      'senderAvatar': widget.myAvatarUrl,
      'createdAt': FieldValue.serverTimestamp(),
      'readBy': [widget.myUid],
    });
    _scrollToBottom();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = widget.isDark;

    return Scaffold(
      backgroundColor:
      isDark ? const Color(0xFF111111) : const Color(0xFFF0F2F5),
      appBar: AppBar(
        elevation: 0,
        backgroundColor:
        isDark ? const Color(0xFF1C1C1C) : Colors.white,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_rounded,
              color: Color(0xFF1877F2), size: 20),
          onPressed: () => Navigator.pop(context),
        ),
        // ── AppBar: contact info only, no call/video buttons ──
        title: Row(
          children: [
            Stack(
              children: [
                CircleAvatar(
                    radius: 20,
                    backgroundImage:
                    NetworkImage(widget.contactAvatarUrl)),
                Positioned(
                  right: 0,
                  bottom: 0,
                  child: Container(
                    width: 11,
                    height: 11,
                    decoration: BoxDecoration(
                      color: Colors.greenAccent[400],
                      shape: BoxShape.circle,
                      border: Border.all(
                          color: isDark
                              ? const Color(0xFF1C1C1C)
                              : Colors.white,
                          width: 2),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(width: 10),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(widget.contactName,
                    style: TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 16,
                        color:
                        isDark ? Colors.white : Colors.black)),
                Text('Active now',
                    style: TextStyle(
                        fontSize: 12,
                        color: Colors.greenAccent[400])),
              ],
            ),
          ],
        ),
        // ── NO actions (call / video removed) ──
      ),
      body: Column(
        children: [
          // ── Rules banner ─────────────────────
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(
                horizontal: 14, vertical: 6),
            color: const Color(0xFF1877F2).withOpacity(0.08),
            child: Row(
              children: [
                const Icon(Icons.shield_outlined,
                    color: Color(0xFF1877F2), size: 15),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    'Be respectful. Bad language is not allowed in peace-ssenger.',
                    style: TextStyle(
                      fontSize: 11.5,
                      color: isDark
                          ? Colors.white60
                          : const Color(0xFF1877F2),
                    ),
                  ),
                ),
              ],
            ),
          ),

          // ── Messages ─────────────────────────
          Expanded(
            child: StreamBuilder<QuerySnapshot>(
              stream: _messages
                  .orderBy('createdAt', descending: false)
                  .snapshots(),
              builder: (context, snap) {
                if (snap.connectionState == ConnectionState.waiting) {
                  return const Center(
                      child: CircularProgressIndicator(
                          color: Color(0xFF1877F2)));
                }

                final docs = snap.data?.docs ?? [];

                WidgetsBinding.instance.addPostFrameCallback((_) {
                  _scrollToBottom();
                  _markRead();
                });

                if (docs.isEmpty) {
                  return Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        CircleAvatar(
                          radius: 36,
                          backgroundImage:
                          NetworkImage(widget.contactAvatarUrl),
                        ),
                        const SizedBox(height: 12),
                        Text(
                          'Say hi to ${widget.contactName}! 👋',
                          style: TextStyle(
                              fontSize: 15,
                              color: isDark
                                  ? Colors.white54
                                  : Colors.black45),
                        ),
                      ],
                    ),
                  );
                }

                return ListView.builder(
                  controller: _scrollCtrl,
                  physics: const BouncingScrollPhysics(),
                  padding: const EdgeInsets.symmetric(
                      horizontal: 12, vertical: 16),
                  itemCount: docs.length,
                  itemBuilder: (_, i) {
                    final data =
                    docs[i].data() as Map<String, dynamic>;
                    final isMine = data['senderUid'] == widget.myUid;
                    return _buildBubble(data, isMine, isDark);
                  },
                );
              },
            ),
          ),

          // ── Input bar (text + send only) ─────
          Container(
            color: isDark ? const Color(0xFF1C1C1C) : Colors.white,
            padding: const EdgeInsets.symmetric(
                horizontal: 12, vertical: 8),
            child: SafeArea(
              child: Row(
                children: [
                  // Text field
                  Expanded(
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 16, vertical: 10),
                      decoration: BoxDecoration(
                        color: isDark
                            ? const Color(0xFF2A2A2A)
                            : const Color(0xFFEFEFF4),
                        borderRadius: BorderRadius.circular(25),
                      ),
                      child: TextField(
                        controller: _msgCtrl,
                        maxLines: null,
                        style: TextStyle(
                            color: isDark ? Colors.white : Colors.black,
                            fontSize: 15),
                        decoration: const InputDecoration(
                          border: InputBorder.none,
                          hintText: 'Aa',
                          hintStyle: TextStyle(
                              color: Colors.grey, fontSize: 15),
                          isDense: true,
                          contentPadding: EdgeInsets.zero,
                        ),
                        onSubmitted: (_) => _sendText(),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  // Send / thumb button
                  GestureDetector(
                    onTap: _hasText ? _sendText : () {},
                    child: Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: const Color(0xFF1877F2)
                            .withOpacity(_hasText ? 1.0 : 0.15),
                        shape: BoxShape.circle,
                      ),
                      child: Icon(
                        _hasText
                            ? Icons.send_rounded
                            : Icons.thumb_up_rounded,
                        color: _hasText
                            ? Colors.white
                            : const Color(0xFF1877F2),
                        size: 20,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBubble(
      Map<String, dynamic> data, bool isMine, bool isDark) {
    final ts = data['createdAt'] as Timestamp?;
    final timeStr = ts != null ? _bubbleTime(ts.toDate()) : '';

    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        mainAxisAlignment:
        isMine ? MainAxisAlignment.end : MainAxisAlignment.start,
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          if (!isMine) ...[
            CircleAvatar(
                radius: 14,
                backgroundImage:
                NetworkImage(widget.contactAvatarUrl)),
            const SizedBox(width: 6),
          ],
          Flexible(
            child: Column(
              crossAxisAlignment: isMine
                  ? CrossAxisAlignment.end
                  : CrossAxisAlignment.start,
              children: [
                Container(
                  constraints: BoxConstraints(
                      maxWidth:
                      MediaQuery.of(context).size.width * 0.68),
                  padding: const EdgeInsets.symmetric(
                      horizontal: 14, vertical: 10),
                  decoration: BoxDecoration(
                    color: isMine
                        ? const Color(0xFF1877F2)
                        : (isDark
                        ? const Color(0xFF2A2A2A)
                        : const Color(0xFFE4E6EB)),
                    borderRadius: BorderRadius.only(
                      topLeft: const Radius.circular(18),
                      topRight: const Radius.circular(18),
                      bottomLeft: Radius.circular(isMine ? 18 : 4),
                      bottomRight: Radius.circular(isMine ? 4 : 18),
                    ),
                  ),
                  child: Text(
                    data['text'] as String? ?? '',
                    style: TextStyle(
                      color: isMine
                          ? Colors.white
                          : (isDark ? Colors.white : Colors.black),
                      fontSize: 15,
                    ),
                  ),
                ),
                if (timeStr.isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.only(
                        top: 3, left: 4, right: 4),
                    child: Text(timeStr,
                        style: const TextStyle(
                            fontSize: 10, color: Colors.grey)),
                  ),
              ],
            ),
          ),
          if (isMine) ...[
            const SizedBox(width: 6),
            CircleAvatar(
                radius: 14,
                backgroundImage: NetworkImage(widget.myAvatarUrl)),
          ],
        ],
      ),
    );
  }

  String _bubbleTime(DateTime dt) {
    final now = DateTime.now();
    if (now.difference(dt).inDays == 0) {
      return '${dt.hour.toString().padLeft(2, '0')}:${dt.minute.toString().padLeft(2, '0')}';
    }
    return '${dt.month}/${dt.day} ${dt.hour.toString().padLeft(2, '0')}:${dt.minute.toString().padLeft(2, '0')}';
  }
}
