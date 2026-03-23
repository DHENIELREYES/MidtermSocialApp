import 'dart:convert';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:image_picker/image_picker.dart';
import 'messenger_transition_screen.dart';

// ─────────────────────────────────────────────
// Bad-word filter (shared with messenger)
// ─────────────────────────────────────────────
const List<String> _kBadWords = [
  'fuck', 'shit', 'ass', 'bitch', 'bastard', 'damn', 'crap',
  'piss', 'cock', 'dick', 'pussy', 'whore', 'slut', 'fag',
  'nigger', 'nigga', 'retard', 'idiot', 'stupid', 'moron',
  'kill yourself', 'kys', 'rape', 'molest', 'pakyu',
  'gago', 'pota', 'ulol', 'tanga', 'puta', 'potanginamo',
  'bobo', 'kupal', 'abno', 'putangina',
];

bool _hasBadWord(String text) {
  final lower = text.toLowerCase();
  return _kBadWords.any((w) => lower.contains(w));
}

// ─────────────────────────────────────────────
// Reaction definitions
// ─────────────────────────────────────────────
const List<Map<String, dynamic>> kReactions = [
  {'emoji': '👍', 'label': 'Like',  'color': Color(0xFF1877F2)},
  {'emoji': '❤️', 'label': 'Love',  'color': Color(0xFFE0245E)},
  {'emoji': '😂', 'label': 'Haha',  'color': Color(0xFFF7B125)},
  {'emoji': '😮', 'label': 'Wow',   'color': Color(0xFFF7B125)},
  {'emoji': '😢', 'label': 'Sad',   'color': Color(0xFFF7B125)},
  {'emoji': '😡', 'label': 'Angry', 'color': Color(0xFFE9710F)},
];

String _reactionEmoji(String label) =>
    kReactions.firstWhere((r) => r['label'] == label,
        orElse: () => kReactions.first)['emoji'] as String;

Color _reactionColor(String label) =>
    kReactions.firstWhere((r) => r['label'] == label,
        orElse: () => kReactions.first)['color'] as Color;

// ─────────────────────────────────────────────
// HomeScreen
// ─────────────────────────────────────────────
class HomeScreen extends StatefulWidget {
  final String username;
  final String avatarUrl;
  final VoidCallback onThemeToggle;

  const HomeScreen({
    super.key,
    required this.username,
    required this.avatarUrl,
    required this.onThemeToggle,
  });

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final _db   = FirebaseFirestore.instance;
  final _auth = FirebaseAuth.instance;

  Future<void> _signOut() async => await _auth.signOut();

  // ── REACT TO POST ────────────────────────────
  Future<void> _reactToPost(String postId, String reactionLabel) async {
    final uid = _auth.currentUser?.uid;
    if (uid == null) return;
    final ref  = _db.collection('posts').doc(postId);
    final snap = await ref.get();
    final reactions = Map<String, dynamic>.from(
        (snap.data() as Map<String, dynamic>?)?['reactions'] ?? {});
    if (reactions[uid] == reactionLabel) {
      reactions.remove(uid);
    } else {
      reactions[uid] = reactionLabel;
    }
    await ref.update({'reactions': reactions});
  }

  // ── OPEN CREATE POST ─────────────────────────
  void _openCreatePost(BuildContext context, {String? initialFeeling}) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => _CreatePostSheet(
        username: widget.username,
        avatarUrl: widget.avatarUrl,
        isDark: isDark,
        initialFeeling: initialFeeling,
        onPost: (caption, imageBase64, imageUrl) async {
          final uid = _auth.currentUser?.uid;
          if (uid == null) return;
          await _db.collection('posts').add({
            'authorName':  widget.username,
            'avatarUrl':   widget.avatarUrl,
            'uid':         uid,
            'caption':     caption,
            'imageBase64': imageBase64,
            'imageUrl':    imageUrl,
            'reactions':   {},
            'createdAt':   FieldValue.serverTimestamp(),
          });
        },
      ),
    );
  }

  // ── OPEN EDIT POST ───────────────────────────
  void _openEditPost(BuildContext context, String postId, String currentCaption) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final ctrl   = TextEditingController(text: currentCaption);

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) {
        bool saving = false;
        return StatefulBuilder(
          builder: (ctx, setModalState) => Padding(
            padding: EdgeInsets.only(
                bottom: MediaQuery.of(ctx).viewInsets.bottom),
            child: Container(
              decoration: BoxDecoration(
                color: isDark ? const Color(0xFF1C1C1C) : Colors.white,
                borderRadius:
                const BorderRadius.vertical(top: Radius.circular(20)),
              ),
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  // Handle
                  Container(
                    width: 40, height: 4,
                    margin: const EdgeInsets.only(bottom: 14),
                    decoration: BoxDecoration(
                        color: Colors.grey.withOpacity(0.4),
                        borderRadius: BorderRadius.circular(10)),
                  ),
                  Row(
                    children: [
                      Text('Edit Post',
                          style: TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 17,
                              color: isDark ? Colors.white : Colors.black)),
                      const Spacer(),
                      IconButton(
                          icon: Icon(Icons.close_rounded,
                              color: isDark ? Colors.white54 : Colors.black45),
                          onPressed: () => Navigator.pop(ctx)),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 14, vertical: 4),
                    decoration: BoxDecoration(
                      color: isDark
                          ? const Color(0xFF2A2A2A)
                          : const Color(0xFFF0F2F5),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: TextField(
                      controller: ctrl,
                      maxLines: null,
                      autofocus: true,
                      style: TextStyle(
                          fontSize: 15,
                          color: isDark ? Colors.white : Colors.black),
                      decoration: InputDecoration(
                        border: InputBorder.none,
                        hintText: 'Edit your post…',
                        hintStyle: TextStyle(
                            color:
                            isDark ? Colors.white38 : Colors.black38),
                      ),
                    ),
                  ),
                  const SizedBox(height: 14),
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton(
                      onPressed: saving
                          ? null
                          : () async {
                        final newCaption = ctrl.text.trim();
                        if (newCaption.isEmpty) return;
                        setModalState(() => saving = true);
                        await _db
                            .collection('posts')
                            .doc(postId)
                            .update({
                          'caption': newCaption,
                          'editedAt':
                          FieldValue.serverTimestamp(),
                        });
                        if (ctx.mounted) Navigator.pop(ctx);
                      },
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF1877F2),
                        foregroundColor: Colors.white,
                        shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12)),
                        padding:
                        const EdgeInsets.symmetric(vertical: 14),
                      ),
                      child: saving
                          ? const SizedBox(
                          width: 18, height: 18,
                          child: CircularProgressIndicator(
                              color: Colors.white, strokeWidth: 2))
                          : const Text('Save Changes',
                          style: TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 15)),
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  // ── SHOW POST OPTIONS (Edit / Delete) ────────
  void _showPostOptions(
      BuildContext context, String postId, String caption, bool isDark) {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (_) => Container(
        decoration: BoxDecoration(
          color: isDark ? const Color(0xFF1C1C1C) : Colors.white,
          borderRadius:
          const BorderRadius.vertical(top: Radius.circular(20)),
        ),
        padding: const EdgeInsets.fromLTRB(0, 12, 0, 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 40, height: 4,
              margin: const EdgeInsets.only(bottom: 8),
              decoration: BoxDecoration(
                  color: Colors.grey.withOpacity(0.4),
                  borderRadius: BorderRadius.circular(10)),
            ),
            // Edit option
            ListTile(
              leading: Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: const Color(0xFF1877F2).withOpacity(0.1),
                  shape: BoxShape.circle,
                ),
                child: const Icon(Icons.edit_outlined,
                    color: Color(0xFF1877F2), size: 20),
              ),
              title: Text('Edit Post',
                  style: TextStyle(
                      fontWeight: FontWeight.w600,
                      color: isDark ? Colors.white : Colors.black)),
              subtitle: Text('Change your post caption',
                  style: TextStyle(
                      fontSize: 12,
                      color: isDark ? Colors.white54 : Colors.black45)),
              onTap: () {
                Navigator.pop(context);
                _openEditPost(context, postId, caption);
              },
            ),
            // Delete option
            ListTile(
              leading: Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: Colors.redAccent.withOpacity(0.1),
                  shape: BoxShape.circle,
                ),
                child: const Icon(Icons.delete_outline_rounded,
                    color: Colors.redAccent, size: 20),
              ),
              title: const Text('Delete Post',
                  style: TextStyle(
                      fontWeight: FontWeight.w600,
                      color: Colors.redAccent)),
              subtitle: Text('This cannot be undone',
                  style: TextStyle(
                      fontSize: 12,
                      color: isDark ? Colors.white54 : Colors.black45)),
              onTap: () {
                Navigator.pop(context);
                _db.collection('posts').doc(postId).delete();
              },
            ),
          ],
        ),
      ),
    );
  }

  // ── OPEN FEELING PICKER ──────────────────────
  void _openFeelingPicker(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (_) => _FeelingPickerSheet(
        isDark: isDark,
        onFeelingSelected: (feeling) {
          Navigator.pop(context);
          _openCreatePost(context, initialFeeling: feeling);
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final uid    = _auth.currentUser?.uid ?? '';

    return Scaffold(
      backgroundColor:
      isDark ? const Color(0xFF111111) : const Color(0xFFF0F2F5),
      appBar: AppBar(
        automaticallyImplyLeading: false,
        centerTitle: false,
        elevation: 0,
        scrolledUnderElevation: 3,
        backgroundColor: isDark ? const Color(0xFF1C1C1C) : Colors.white,
        title: const Text(
          'PeaceBook',
          style: TextStyle(
            color: Color(0xFF1877F2),
            fontWeight: FontWeight.w900,
            fontSize: 28,
            letterSpacing: -1.2,
          ),
        ),
        actions: [
          Padding(
            padding:
            const EdgeInsets.symmetric(vertical: 10, horizontal: 4),
            child: CircleAvatar(
              radius: 16,
              backgroundImage: NetworkImage(widget.avatarUrl),
            ),
          ),
          IconButton(
            icon: Icon(isDark ? Icons.light_mode : Icons.dark_mode,
                color: const Color(0xFF1877F2)),
            onPressed: widget.onThemeToggle,
          ),
          _circleBtn(Icons.bolt_rounded, () {
            Navigator.push(
              context,
              MaterialPageRoute(
                  builder: (_) => MessengerTransitionScreen(
                    avatarUrl: widget.avatarUrl,
                  )),
            );
          }),
          _circleBtn(Icons.logout_rounded, _signOut,
              color: Colors.redAccent),
          const SizedBox(width: 6),
        ],
      ),
      body: Column(
        children: [
          _buildCreatePostBox(context, isDark),
          _buildSectionHeader(isDark),
          Expanded(
            child: StreamBuilder<QuerySnapshot>(
              stream: _db
                  .collection('posts')
                  .orderBy('createdAt', descending: true)
                  .snapshots(),
              builder: (context, snap) {
                if (snap.connectionState == ConnectionState.waiting) {
                  return const Center(
                      child: CircularProgressIndicator(
                          color: Color(0xFF1877F2)));
                }
                if (snap.hasError) {
                  return Center(
                    child: Text(
                      'Error loading posts.\nCheck Firestore rules.',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                          color:
                          isDark ? Colors.white38 : Colors.black38),
                    ),
                  );
                }
                if (!snap.hasData || snap.data!.docs.isEmpty) {
                  return Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(Icons.article_outlined,
                            size: 60,
                            color: isDark
                                ? Colors.white24
                                : Colors.black26),
                        const SizedBox(height: 12),
                        Text(
                          'No posts yet.\nBe the first to share!',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                              color: isDark
                                  ? Colors.white38
                                  : Colors.black38,
                              fontSize: 15),
                        ),
                      ],
                    ),
                  );
                }

                final docs = snap.data!.docs;
                return ListView.builder(
                  physics: const BouncingScrollPhysics(),
                  itemCount: docs.length,
                  itemBuilder: (context, i) {
                    final data   = docs[i].data() as Map<String, dynamic>;
                    final postId = docs[i].id;
                    return _buildPost(
                        context, postId, data, uid, isDark);
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  // ── APP BAR BUTTON ───────────────────────────
  Widget _circleBtn(IconData icon, VoidCallback onTap,
      {Color color = const Color(0xFF1877F2)}) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(8),
        margin: const EdgeInsets.symmetric(horizontal: 3),
        decoration: BoxDecoration(
          color: color.withOpacity(0.1),
          shape: BoxShape.circle,
        ),
        child: Icon(icon, size: 22, color: color),
      ),
    );
  }

  // ── CREATE POST BOX ──────────────────────────
  Widget _buildCreatePostBox(BuildContext context, bool isDark) {
    return GestureDetector(
      onTap: () => _openCreatePost(context),
      child: Container(
        margin: const EdgeInsets.fromLTRB(0, 8, 0, 4),
        padding:
        const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        color: isDark ? const Color(0xFF1C1C1C) : Colors.white,
        child: Column(
          children: [
            Row(
              children: [
                CircleAvatar(
                  radius: 20,
                  backgroundImage: NetworkImage(widget.avatarUrl),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 16, vertical: 10),
                    decoration: BoxDecoration(
                      border: Border.all(
                          color: isDark
                              ? Colors.white24
                              : Colors.grey.shade300),
                      borderRadius: BorderRadius.circular(25),
                    ),
                    child: Text(
                      "What's on your mind, ${widget.username}?",
                      style: TextStyle(
                          color:
                          isDark ? Colors.white54 : Colors.black45,
                          fontSize: 15),
                    ),
                  ),
                ),
              ],
            ),
            const Divider(height: 20),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                GestureDetector(
                  onTap: () => _openFeelingPicker(context),
                  child: _quickAction(Icons.emoji_emotions_rounded,
                      'Feeling', Colors.orangeAccent, isDark),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _quickAction(
      IconData icon, String label, Color color, bool isDark) {
    return Row(
      children: [
        Icon(icon, color: color, size: 20),
        const SizedBox(width: 6),
        Text(label,
            style: TextStyle(
                fontWeight: FontWeight.w600,
                fontSize: 13,
                color: isDark ? Colors.white70 : Colors.black87)),
      ],
    );
  }

  // ── SECTION HEADER ───────────────────────────
  Widget _buildSectionHeader(bool isDark) {
    return Container(
      color: isDark ? const Color(0xFF1C1C1C) : Colors.white,
      margin: const EdgeInsets.only(top: 4, bottom: 4),
      padding:
      const EdgeInsets.symmetric(vertical: 10, horizontal: 16),
      child: Row(
        children: [
          Text('Recent Posts',
              style: TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 17,
                  color: isDark ? Colors.white : Colors.black)),
          const Spacer(),
          const Icon(Icons.tune_rounded,
              color: Color(0xFF1877F2), size: 18),
          const SizedBox(width: 4),
          const Text('Sort',
              style: TextStyle(
                  color: Color(0xFF1877F2),
                  fontWeight: FontWeight.w600,
                  fontSize: 14)),
        ],
      ),
    );
  }

  // ── POST CARD ────────────────────────────────
  Widget _buildPost(
      BuildContext context,
      String postId,
      Map<String, dynamic> data,
      String myUid,
      bool isDark,
      ) {
    final ts          = data['createdAt'] as Timestamp?;
    final editedAt    = data['editedAt']  as Timestamp?;
    final timeAgo     = ts != null ? _formatTime(ts.toDate()) : 'Just now';
    final imageBase64 = data['imageBase64'] as String?;
    final imageUrl    = data['imageUrl']    as String?;
    final reactions   = Map<String, dynamic>.from(data['reactions'] ?? {});
    final myReaction  = reactions[myUid] as String?;
    final caption     = data['caption'] as String? ?? '';
    final isOwner     = data['uid'] == myUid;

    // Tally reactions
    final Map<String, int> tally = {};
    for (final r in reactions.values) {
      tally[r as String] = (tally[r] ?? 0) + 1;
    }
    final totalReactions = tally.values.fold(0, (a, b) => a + b);

    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      color: isDark ? const Color(0xFF1C1C1C) : Colors.white,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // ── Header ───────────────────────────
          Padding(
            padding: const EdgeInsets.symmetric(
                horizontal: 14, vertical: 10),
            child: Row(
              children: [
                CircleAvatar(
                  radius: 21,
                  backgroundImage: NetworkImage(
                      data['avatarUrl'] as String? ??
                          'https://i.pravatar.cc/150?img=1'),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(data['authorName'] as String? ?? 'User',
                          style: const TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 15)),
                      Row(
                        children: [
                          Text('$timeAgo',
                              style: TextStyle(
                                  fontSize: 12,
                                  color: isDark
                                      ? Colors.white54
                                      : Colors.black45)),
                          if (editedAt != null) ...[
                            Text(' · ',
                                style: TextStyle(
                                    fontSize: 12,
                                    color: isDark
                                        ? Colors.white54
                                        : Colors.black45)),
                            Text('Edited',
                                style: TextStyle(
                                    fontSize: 12,
                                    fontStyle: FontStyle.italic,
                                    color: isDark
                                        ? Colors.white38
                                        : Colors.black38)),
                          ],
                          Text(' • ',
                              style: TextStyle(
                                  fontSize: 12,
                                  color: isDark
                                      ? Colors.white54
                                      : Colors.black45)),
                          Icon(Icons.public,
                              size: 13,
                              color: isDark
                                  ? Colors.white54
                                  : Colors.black45),
                        ],
                      ),
                    ],
                  ),
                ),
                // Owner: show options menu; others: show ···
                if (isOwner)
                  GestureDetector(
                    onTap: () => _showPostOptions(
                        context, postId, caption, isDark),
                    child: Container(
                      padding: const EdgeInsets.all(6),
                      decoration: BoxDecoration(
                        color: isDark
                            ? Colors.white.withOpacity(0.08)
                            : Colors.grey.shade100,
                        shape: BoxShape.circle,
                      ),
                      child: Icon(Icons.more_horiz_rounded,
                          color: isDark
                              ? Colors.white70
                              : Colors.black54,
                          size: 20),
                    ),
                  )
                else
                  Icon(Icons.more_horiz_rounded,
                      color: isDark
                          ? Colors.white38
                          : Colors.black38),
              ],
            ),
          ),

          // ── Caption ──────────────────────────
          if (caption.isNotEmpty)
            Padding(
              padding: const EdgeInsets.fromLTRB(14, 0, 14, 10),
              child: Text(caption,
                  style: TextStyle(
                      fontSize: 15,
                      color:
                      isDark ? Colors.white : Colors.black87)),
            ),

          // ── Image ────────────────────────────
          if ((imageUrl != null && imageUrl.isNotEmpty) ||
              (imageBase64 != null && imageBase64.isNotEmpty))
            _PostImage(base64Str: imageBase64, imageUrl: imageUrl),

          // ── Reaction summary ─────────────────
          if (totalReactions > 0)
            Padding(
              padding: const EdgeInsets.symmetric(
                  horizontal: 14, vertical: 6),
              child: Row(
                children: [
                  ...tally.entries.toList().take(3).map((e) => Container(
                    margin: const EdgeInsets.only(right: 2),
                    padding: const EdgeInsets.all(3),
                    decoration: BoxDecoration(
                      color: _reactionColor(e.key),
                      shape: BoxShape.circle,
                    ),
                    child: Text(_reactionEmoji(e.key),
                        style: const TextStyle(fontSize: 10)),
                  )),
                  const SizedBox(width: 4),
                  Text('$totalReactions',
                      style: TextStyle(
                          color: isDark
                              ? Colors.white54
                              : Colors.black45,
                          fontSize: 13)),
                ],
              ),
            ),

          const Divider(height: 1, thickness: 0.5),

          // ── Action bar: React | Comment ───────
          Row(
            children: [
              Expanded(
                child: _ReactButton(
                  isDark: isDark,
                  myReaction: myReaction,
                  onReact: (label) => _reactToPost(postId, label),
                ),
              ),
              Container(
                  width: 0.5,
                  height: 36,
                  color: isDark ? Colors.white12 : Colors.black12),
              Expanded(
                child: GestureDetector(
                  onTap: () =>
                      _openComments(context, postId, isDark),
                  child: Container(
                    padding:
                    const EdgeInsets.symmetric(vertical: 10),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(Icons.chat_bubble_outline_rounded,
                            size: 19,
                            color: isDark
                                ? Colors.white60
                                : Colors.black54),
                        const SizedBox(width: 7),
                        Text('Comment',
                            style: TextStyle(
                                fontWeight: FontWeight.w600,
                                fontSize: 14,
                                color: isDark
                                    ? Colors.white60
                                    : Colors.black54)),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),

          const Divider(height: 1, thickness: 0.5),

          // ── Comment preview ───────────────────
          _CommentPreview(
            postId: postId,
            isDark: isDark,
            onViewAll: () =>
                _openComments(context, postId, isDark),
          ),
        ],
      ),
    );
  }

  void _openComments(
      BuildContext context, String postId, bool isDark) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => _CommentSheet(
        postId:    postId,
        myUid:     _auth.currentUser?.uid ?? '',
        username:  widget.username,
        avatarUrl: widget.avatarUrl,
        isDark:    isDark,
        db:        _db,
      ),
    );
  }

  String _formatTime(DateTime dt) {
    final diff = DateTime.now().difference(dt);
    if (diff.inSeconds < 60) return 'Just now';
    if (diff.inMinutes < 60) return '${diff.inMinutes}m ago';
    if (diff.inHours < 24)   return '${diff.inHours}h ago';
    return '${diff.inDays}d ago';
  }
}

// ─────────────────────────────────────────────
// React Button — tap = Like toggle, long-press = emoji picker
// ─────────────────────────────────────────────
class _ReactButton extends StatefulWidget {
  final bool isDark;
  final String? myReaction;
  final void Function(String label) onReact;

  const _ReactButton(
      {required this.isDark,
        required this.myReaction,
        required this.onReact});

  @override
  State<_ReactButton> createState() => _ReactButtonState();
}

class _ReactButtonState extends State<_ReactButton>
    with SingleTickerProviderStateMixin {
  late AnimationController _ctrl;
  late Animation<double> _scale;
  OverlayEntry? _overlay;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 200));
    _scale = TweenSequence([
      TweenSequenceItem(tween: Tween(begin: 1.0, end: 1.35), weight: 50),
      TweenSequenceItem(tween: Tween(begin: 1.35, end: 1.0), weight: 50),
    ]).animate(_ctrl);
  }

  @override
  void dispose() {
    _overlay?.remove();
    _ctrl.dispose();
    super.dispose();
  }

  void _showPicker(BuildContext context) {
    _overlay?.remove();
    final box = context.findRenderObject() as RenderBox;
    final pos = box.localToGlobal(Offset.zero);

    _overlay = OverlayEntry(
      builder: (_) => GestureDetector(
        behavior: HitTestBehavior.translucent,
        onTap: () {
          _overlay?.remove();
          _overlay = null;
        },
        child: Stack(
          children: [
            Positioned(
              left: pos.dx - 20,
              top:  pos.dy - 72,
              child: Material(
                color: Colors.transparent,
                child: Container(
                  padding: const EdgeInsets.symmetric(
                      horizontal: 10, vertical: 8),
                  decoration: BoxDecoration(
                    color: widget.isDark
                        ? const Color(0xFF2A2A2A)
                        : Colors.white,
                    borderRadius: BorderRadius.circular(30),
                    boxShadow: [
                      BoxShadow(
                          color: Colors.black.withOpacity(0.2),
                          blurRadius: 12,
                          offset: const Offset(0, 4)),
                    ],
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: kReactions.map((r) {
                      return GestureDetector(
                        onTap: () {
                          _overlay?.remove();
                          _overlay = null;
                          _ctrl.forward(from: 0);
                          widget.onReact(r['label'] as String);
                        },
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 5),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(r['emoji'] as String,
                                  style:
                                  const TextStyle(fontSize: 26)),
                              const SizedBox(height: 2),
                              Text(r['label'] as String,
                                  style: TextStyle(
                                      fontSize: 9,
                                      fontWeight: FontWeight.w600,
                                      color: widget.isDark
                                          ? Colors.white70
                                          : Colors.black54)),
                            ],
                          ),
                        ),
                      );
                    }).toList(),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
    Overlay.of(context).insert(_overlay!);
  }

  @override
  Widget build(BuildContext context) {
    final hasReaction = widget.myReaction != null;
    final emoji =
    hasReaction ? _reactionEmoji(widget.myReaction!) : null;
    final color = hasReaction
        ? _reactionColor(widget.myReaction!)
        : (widget.isDark ? Colors.white60 : Colors.black54);
    final label = widget.myReaction ?? 'Like';

    return GestureDetector(
      onTap: () {
        _ctrl.forward(from: 0);
        widget.onReact('Like');
      },
      onLongPress: () => _showPicker(context),
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 10),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            ScaleTransition(
              scale: _scale,
              child: emoji != null
                  ? Text(emoji,
                  style: const TextStyle(fontSize: 20))
                  : Icon(Icons.thumb_up_outlined,
                  size: 20, color: color),
            ),
            const SizedBox(width: 7),
            Text(label,
                style: TextStyle(
                    fontWeight: FontWeight.w600,
                    fontSize: 14,
                    color: color)),
          ],
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────────
// Comment preview inline on each post (last 2)
// ─────────────────────────────────────────────
class _CommentPreview extends StatelessWidget {
  final String postId;
  final bool isDark;
  final VoidCallback onViewAll;

  const _CommentPreview(
      {required this.postId,
        required this.isDark,
        required this.onViewAll});

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<QuerySnapshot>(
      stream: FirebaseFirestore.instance
          .collection('posts')
          .doc(postId)
          .collection('comments')
          .orderBy('createdAt', descending: true)
          .limit(2)
          .snapshots(),
      builder: (context, snap) {
        if (!snap.hasData || snap.data!.docs.isEmpty) {
          return const SizedBox.shrink();
        }
        final docs = snap.data!.docs.reversed.toList();
        return Padding(
          padding: const EdgeInsets.fromLTRB(14, 8, 14, 10),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              ...docs.map((doc) {
                final d       = doc.data() as Map<String, dynamic>;
                final edited  = d['editedAt'] != null;
                return Padding(
                  padding: const EdgeInsets.only(bottom: 6),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      CircleAvatar(
                        radius: 14,
                        backgroundImage: NetworkImage(
                            d['avatarUrl'] as String? ??
                                'https://i.pravatar.cc/150?img=1'),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 12, vertical: 7),
                          decoration: BoxDecoration(
                            color: isDark
                                ? const Color(0xFF2A2A2A)
                                : const Color(0xFFF0F2F5),
                            borderRadius:
                            BorderRadius.circular(14),
                          ),
                          child: Column(
                            crossAxisAlignment:
                            CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Text(
                                      d['authorName']
                                      as String? ??
                                          'User',
                                      style: const TextStyle(
                                          fontWeight:
                                          FontWeight.bold,
                                          fontSize: 12)),
                                  if (edited) ...[
                                    const SizedBox(width: 5),
                                    Text('· edited',
                                        style: TextStyle(
                                            fontSize: 10,
                                            fontStyle:
                                            FontStyle.italic,
                                            color: isDark
                                                ? Colors.white38
                                                : Colors.black38)),
                                  ],
                                ],
                              ),
                              const SizedBox(height: 2),
                              Text(d['text'] as String? ?? '',
                                  style: TextStyle(
                                      fontSize: 13,
                                      color: isDark
                                          ? Colors.white
                                          : Colors.black87)),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                );
              }),
              GestureDetector(
                onTap: onViewAll,
                child: Text('View all comments',
                    style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: isDark
                            ? Colors.white54
                            : Colors.black45)),
              ),
            ],
          ),
        );
      },
    );
  }
}

// ─────────────────────────────────────────────
// Full Comment Sheet
// ─────────────────────────────────────────────
class _CommentSheet extends StatefulWidget {
  final String postId;
  final String myUid;
  final String username;
  final String avatarUrl;
  final bool isDark;
  final FirebaseFirestore db;

  const _CommentSheet({
    required this.postId,
    required this.myUid,
    required this.username,
    required this.avatarUrl,
    required this.isDark,
    required this.db,
  });

  @override
  State<_CommentSheet> createState() => _CommentSheetState();
}

class _CommentSheetState extends State<_CommentSheet> {
  final _ctrl       = TextEditingController();
  final _scrollCtrl = ScrollController();
  bool   _sending   = false;

  // ── Edit state ───────────────────────────────
  String? _editingCommentId;
  final   _editCtrl = TextEditingController();

  CollectionReference get _comments => widget.db
      .collection('posts')
      .doc(widget.postId)
      .collection('comments');

  // ── SEND new comment ─────────────────────────
  Future<void> _send() async {
    final text = _ctrl.text.trim();
    if (text.isEmpty) return;

    if (_hasBadWord(text)) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            '🚫 Your comment contains inappropriate language.\n'
                'Please keep it respectful and friendly.',
          ),
          backgroundColor: Colors.redAccent,
          duration: Duration(seconds: 3),
        ),
      );
      return;
    }

    if (text.length > 500) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Comments must be 500 characters or fewer.'),
          backgroundColor: Colors.orange,
        ),
      );
      return;
    }

    setState(() => _sending = true);
    await _comments.add({
      'authorName': widget.username,
      'avatarUrl':  widget.avatarUrl,
      'uid':        widget.myUid,
      'text':       text,
      'createdAt':  FieldValue.serverTimestamp(),
    });
    _ctrl.clear();
    setState(() => _sending = false);

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scrollCtrl.hasClients) {
        _scrollCtrl.animateTo(
          _scrollCtrl.position.maxScrollExtent,
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeOut,
        );
      }
    });
  }

  // ── SAVE edited comment ──────────────────────
  Future<void> _saveEdit(String commentId) async {
    final text = _editCtrl.text.trim();
    if (text.isEmpty) return;

    if (_hasBadWord(text)) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('🚫 Inappropriate language is not allowed.'),
          backgroundColor: Colors.redAccent,
          duration: Duration(seconds: 3),
        ),
      );
      return;
    }

    if (text.length > 500) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Comments must be 500 characters or fewer.'),
          backgroundColor: Colors.orange,
        ),
      );
      return;
    }

    await _comments.doc(commentId).update({
      'text':     text,
      'editedAt': FieldValue.serverTimestamp(),
    });
    setState(() {
      _editingCommentId = null;
      _editCtrl.clear();
    });
  }

  Future<void> _deleteComment(String commentId) async =>
      await _comments.doc(commentId).delete();

  String _formatTime(DateTime dt) {
    final diff = DateTime.now().difference(dt);
    if (diff.inSeconds < 60) return 'Just now';
    if (diff.inMinutes < 60) return '${diff.inMinutes}m ago';
    if (diff.inHours < 24)   return '${diff.inHours}h ago';
    return '${diff.inDays}d ago';
  }

  @override
  void dispose() {
    _ctrl.dispose();
    _editCtrl.dispose();
    _scrollCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = widget.isDark;
    final bg     = isDark ? const Color(0xFF1C1C1C) : Colors.white;

    return DraggableScrollableSheet(
      initialChildSize: 0.75,
      minChildSize: 0.4,
      maxChildSize: 0.95,
      builder: (_, __) => Container(
        decoration: BoxDecoration(
          color: bg,
          borderRadius:
          const BorderRadius.vertical(top: Radius.circular(20)),
        ),
        child: Column(
          children: [
            // ── Handle + title + rules ────────
            Container(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
              child: Column(
                children: [
                  Container(
                    width: 40, height: 4,
                    margin: const EdgeInsets.only(bottom: 12),
                    decoration: BoxDecoration(
                        color: Colors.grey.withOpacity(0.4),
                        borderRadius: BorderRadius.circular(10)),
                  ),
                  Row(
                    children: [
                      Text('Comments',
                          style: TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 17,
                              color: isDark
                                  ? Colors.white
                                  : Colors.black)),
                      const Spacer(),
                      IconButton(
                        icon: Icon(Icons.close_rounded,
                            color: isDark
                                ? Colors.white54
                                : Colors.black45),
                        onPressed: () => Navigator.pop(context),
                      ),
                    ],
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 12, vertical: 8),
                    decoration: BoxDecoration(
                      color: const Color(0xFF1877F2).withOpacity(0.08),
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(
                          color: const Color(0xFF1877F2)
                              .withOpacity(0.2)),
                    ),
                    child: Row(
                      children: [
                        const Icon(Icons.shield_outlined,
                            color: Color(0xFF1877F2), size: 16),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            'Be respectful · No hate speech · '
                                'No bad words · Keep it friendly',
                            style: TextStyle(
                                fontSize: 11,
                                color: isDark
                                    ? Colors.white70
                                    : Colors.black54),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const Divider(height: 1),

            // ── Comment list ──────────────────
            Expanded(
              child: StreamBuilder<QuerySnapshot>(
                stream: _comments
                    .orderBy('createdAt', descending: false)
                    .snapshots(),
                builder: (context, snap) {
                  if (snap.connectionState ==
                      ConnectionState.waiting) {
                    return const Center(
                        child: CircularProgressIndicator(
                            color: Color(0xFF1877F2)));
                  }
                  if (!snap.hasData || snap.data!.docs.isEmpty) {
                    return Center(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(Icons.chat_bubble_outline_rounded,
                              size: 48,
                              color: isDark
                                  ? Colors.white24
                                  : Colors.black26),
                          const SizedBox(height: 10),
                          Text('No comments yet. Be the first!',
                              style: TextStyle(
                                  color: isDark
                                      ? Colors.white38
                                      : Colors.black38,
                                  fontSize: 14)),
                        ],
                      ),
                    );
                  }

                  final docs = snap.data!.docs;
                  return ListView.builder(
                    controller: _scrollCtrl,
                    physics: const BouncingScrollPhysics(),
                    padding: const EdgeInsets.symmetric(
                        horizontal: 14, vertical: 10),
                    itemCount: docs.length,
                    itemBuilder: (_, i) {
                      final d =
                      docs[i].data() as Map<String, dynamic>;
                      final cId    = docs[i].id;
                      final isMine = d['uid'] == widget.myUid;
                      final ts     = d['createdAt'] as Timestamp?;
                      final time   = ts != null
                          ? _formatTime(ts.toDate())
                          : 'Just now';
                      final isEdited = d['editedAt'] != null;
                      final isEditingThis =
                          _editingCommentId == cId;

                      return Padding(
                        padding:
                        const EdgeInsets.only(bottom: 10),
                        child: Row(
                          crossAxisAlignment:
                          CrossAxisAlignment.start,
                          children: [
                            CircleAvatar(
                              radius: 16,
                              backgroundImage: NetworkImage(
                                  d['avatarUrl'] as String? ??
                                      'https://i.pravatar.cc/150?img=1'),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Column(
                                crossAxisAlignment:
                                CrossAxisAlignment.start,
                                children: [
                                  // ── Normal or edit mode ──
                                  if (!isEditingThis)
                                    Container(
                                      padding:
                                      const EdgeInsets.symmetric(
                                          horizontal: 12,
                                          vertical: 8),
                                      decoration: BoxDecoration(
                                        color: isDark
                                            ? const Color(0xFF2A2A2A)
                                            : const Color(0xFFF0F2F5),
                                        borderRadius:
                                        BorderRadius.circular(16),
                                      ),
                                      child: Column(
                                        crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                        children: [
                                          Row(
                                            children: [
                                              Text(
                                                  d['authorName']
                                                  as String? ??
                                                      'User',
                                                  style: const TextStyle(
                                                      fontWeight:
                                                      FontWeight
                                                          .bold,
                                                      fontSize: 13)),
                                              if (isEdited) ...[
                                                const SizedBox(
                                                    width: 5),
                                                Text('· edited',
                                                    style: TextStyle(
                                                        fontSize: 10,
                                                        fontStyle:
                                                        FontStyle
                                                            .italic,
                                                        color: isDark
                                                            ? Colors
                                                            .white38
                                                            : Colors
                                                            .black38)),
                                              ],
                                            ],
                                          ),
                                          const SizedBox(height: 3),
                                          Text(
                                              d['text']
                                              as String? ??
                                                  '',
                                              style: TextStyle(
                                                  fontSize: 14,
                                                  color: isDark
                                                      ? Colors.white
                                                      : Colors
                                                      .black87)),
                                        ],
                                      ),
                                    )
                                  else
                                  // ── Inline edit field ────
                                    Container(
                                      padding:
                                      const EdgeInsets.symmetric(
                                          horizontal: 12,
                                          vertical: 6),
                                      decoration: BoxDecoration(
                                        color: isDark
                                            ? const Color(0xFF2A2A2A)
                                            : const Color(0xFFF0F2F5),
                                        borderRadius:
                                        BorderRadius.circular(16),
                                        border: Border.all(
                                            color:
                                            const Color(0xFF1877F2),
                                            width: 1.5),
                                      ),
                                      child: TextField(
                                        controller: _editCtrl,
                                        autofocus: true,
                                        maxLines: null,
                                        style: TextStyle(
                                            fontSize: 14,
                                            color: isDark
                                                ? Colors.white
                                                : Colors.black),
                                        decoration:
                                        const InputDecoration(
                                          border: InputBorder.none,
                                          isDense: true,
                                          contentPadding:
                                          EdgeInsets.zero,
                                        ),
                                      ),
                                    ),

                                  // ── Meta row ────────────
                                  Padding(
                                    padding: const EdgeInsets.only(
                                        left: 10, top: 4),
                                    child: Row(
                                      children: [
                                        Text(time,
                                            style: TextStyle(
                                                fontSize: 11,
                                                color: isDark
                                                    ? Colors.white38
                                                    : Colors
                                                    .black38)),
                                        if (isMine) ...[
                                          const SizedBox(width: 10),
                                          if (!isEditingThis) ...[
                                            // Edit link
                                            GestureDetector(
                                              onTap: () {
                                                _editCtrl.text =
                                                    d['text']
                                                    as String? ??
                                                        '';
                                                setState(() =>
                                                _editingCommentId =
                                                    cId);
                                              },
                                              child: const Text(
                                                  'Edit',
                                                  style: TextStyle(
                                                      fontSize: 11,
                                                      color: Color(
                                                          0xFF1877F2),
                                                      fontWeight:
                                                      FontWeight
                                                          .w600)),
                                            ),
                                            const SizedBox(width: 10),
                                            // Delete link
                                            GestureDetector(
                                              onTap: () =>
                                                  _deleteComment(cId),
                                              child: const Text(
                                                  'Delete',
                                                  style: TextStyle(
                                                      fontSize: 11,
                                                      color: Colors
                                                          .redAccent,
                                                      fontWeight:
                                                      FontWeight
                                                          .w600)),
                                            ),
                                          ] else ...[
                                            // Save link
                                            GestureDetector(
                                              onTap: () =>
                                                  _saveEdit(cId),
                                              child: const Text(
                                                  'Save',
                                                  style: TextStyle(
                                                      fontSize: 11,
                                                      color: Color(
                                                          0xFF1877F2),
                                                      fontWeight:
                                                      FontWeight
                                                          .w700)),
                                            ),
                                            const SizedBox(width: 10),
                                            // Cancel link
                                            GestureDetector(
                                              onTap: () => setState(
                                                      () =>
                                                  _editingCommentId =
                                                  null),
                                              child: Text('Cancel',
                                                  style: TextStyle(
                                                      fontSize: 11,
                                                      color: isDark
                                                          ? Colors
                                                          .white54
                                                          : Colors
                                                          .black45,
                                                      fontWeight:
                                                      FontWeight
                                                          .w600)),
                                            ),
                                          ],
                                        ],
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      );
                    },
                  );
                },
              ),
            ),

            // ── Input bar ─────────────────────
            const Divider(height: 1),
            SafeArea(
              child: Padding(
                padding: EdgeInsets.only(
                  left: 12,
                  right: 12,
                  top: 8,
                  bottom:
                  MediaQuery.of(context).viewInsets.bottom + 8,
                ),
                child: Row(
                  children: [
                    CircleAvatar(
                        radius: 16,
                        backgroundImage:
                        NetworkImage(widget.avatarUrl)),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 14, vertical: 8),
                        decoration: BoxDecoration(
                          color: isDark
                              ? const Color(0xFF2A2A2A)
                              : const Color(0xFFF0F2F5),
                          borderRadius: BorderRadius.circular(22),
                        ),
                        child: TextField(
                          controller: _ctrl,
                          maxLines: null,
                          maxLength: 500,
                          style: TextStyle(
                              color: isDark
                                  ? Colors.white
                                  : Colors.black,
                              fontSize: 14),
                          decoration: InputDecoration(
                            border: InputBorder.none,
                            hintText: 'Write a comment…',
                            hintStyle: TextStyle(
                                color: isDark
                                    ? Colors.white38
                                    : Colors.black38,
                                fontSize: 14),
                            isDense: true,
                            contentPadding: EdgeInsets.zero,
                            counterText: '',
                          ),
                          onSubmitted: (_) => _send(),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    GestureDetector(
                      onTap: _sending ? null : _send,
                      child: Container(
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: const Color(0xFF1877F2)
                              .withOpacity(_sending ? 0.4 : 1.0),
                          shape: BoxShape.circle,
                        ),
                        child: _sending
                            ? const SizedBox(
                            width: 16, height: 16,
                            child: CircularProgressIndicator(
                                color: Colors.white,
                                strokeWidth: 2))
                            : const Icon(Icons.send_rounded,
                            color: Colors.white, size: 18),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────────
// Feeling Picker Bottom Sheet
// ─────────────────────────────────────────────
class _FeelingPickerSheet extends StatelessWidget {
  final bool isDark;
  final void Function(String feeling) onFeelingSelected;

  const _FeelingPickerSheet(
      {required this.isDark, required this.onFeelingSelected});

  static const List<Map<String, String>> _feelings = [
    {'emoji': '😊', 'label': 'Happy'},
    {'emoji': '😢', 'label': 'Sad'},
    {'emoji': '😡', 'label': 'Angry'},
    {'emoji': '😍', 'label': 'Loved'},
    {'emoji': '😂', 'label': 'Amused'},
    {'emoji': '😴', 'label': 'Tired'},
    {'emoji': '🤩', 'label': 'Excited'},
    {'emoji': '😎', 'label': 'Cool'},
    {'emoji': '🥺', 'label': 'Emotional'},
    {'emoji': '🤒', 'label': 'Sick'},
    {'emoji': '🙏', 'label': 'Grateful'},
    {'emoji': '😤', 'label': 'Frustrated'},
  ];

  @override
  Widget build(BuildContext context) {
    final bg        = isDark ? const Color(0xFF1C1C1C) : Colors.white;
    final textColor = isDark ? Colors.white : Colors.black87;
    final subColor  = isDark ? Colors.white54 : Colors.black45;

    return Container(
      decoration: BoxDecoration(
          color: bg,
          borderRadius:
          const BorderRadius.vertical(top: Radius.circular(20))),
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 40, height: 4,
            margin: const EdgeInsets.only(bottom: 16),
            decoration: BoxDecoration(
                color: Colors.grey.withOpacity(0.4),
                borderRadius: BorderRadius.circular(10)),
          ),
          Row(
            children: [
              Text('How are you feeling?',
                  style: TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 18,
                      color: textColor)),
              const Spacer(),
              IconButton(
                  icon: Icon(Icons.close_rounded, color: subColor),
                  onPressed: () => Navigator.pop(context)),
            ],
          ),
          const SizedBox(height: 12),
          GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            gridDelegate:
            const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 4,
              mainAxisSpacing: 10,
              crossAxisSpacing: 10,
              childAspectRatio: 1,
            ),
            itemCount: _feelings.length,
            itemBuilder: (context, i) {
              final f = _feelings[i];
              return GestureDetector(
                onTap: () =>
                    onFeelingSelected('${f['emoji']} ${f['label']}'),
                child: Container(
                  decoration: BoxDecoration(
                    color: isDark
                        ? Colors.white.withOpacity(0.06)
                        : Colors.grey.shade100,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(
                        color: isDark
                            ? Colors.white12
                            : Colors.grey.shade200),
                  ),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(f['emoji']!,
                          style: const TextStyle(fontSize: 28)),
                      const SizedBox(height: 4),
                      Text(f['label']!,
                          style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w600,
                              color: subColor)),
                    ],
                  ),
                ),
              );
            },
          ),
        ],
      ),
    );
  }
}

// ─────────────────────────────────────────────
// Post image: renders base64 OR network URL
// ─────────────────────────────────────────────
class _PostImage extends StatelessWidget {
  final String? base64Str;
  final String? imageUrl;
  const _PostImage({this.base64Str, this.imageUrl});

  @override
  Widget build(BuildContext context) {
    // Network URL takes priority
    if (imageUrl != null && imageUrl!.isNotEmpty) {
      return Image.network(
        imageUrl!,
        width: double.infinity,
        fit: BoxFit.cover,
        loadingBuilder: (_, child, progress) {
          if (progress == null) return child;
          return Container(
            height: 200,
            color: Colors.grey.withOpacity(0.1),
            child: Center(
              child: CircularProgressIndicator(
                value: progress.expectedTotalBytes != null
                    ? progress.cumulativeBytesLoaded /
                    progress.expectedTotalBytes!
                    : null,
                color: const Color(0xFF1877F2),
                strokeWidth: 2,
              ),
            ),
          );
        },
        errorBuilder: (_, __, ___) => Container(
          height: 120,
          color: Colors.grey.withOpacity(0.1),
          child: const Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(Icons.broken_image_outlined,
                  color: Colors.grey, size: 36),
              SizedBox(height: 6),
              Text('Could not load image',
                  style: TextStyle(color: Colors.grey, fontSize: 12)),
            ],
          ),
        ),
      );
    }
    // Fall back to base64
    if (base64Str != null && base64Str!.isNotEmpty) {
      try {
        final bytes = base64Decode(base64Str!);
        return Image.memory(bytes,
            width: double.infinity, fit: BoxFit.cover);
      } catch (_) {}
    }
    return const SizedBox.shrink();
  }
}

// ─────────────────────────────────────────────
// Create Post Bottom Sheet
// ─────────────────────────────────────────────
class _CreatePostSheet extends StatefulWidget {
  final String username;
  final String avatarUrl;
  final bool isDark;
  final String? initialFeeling;
  final Future<void> Function(String caption, String? imageBase64, String? imageUrl)
  onPost;

  const _CreatePostSheet({
    required this.username,
    required this.avatarUrl,
    required this.isDark,
    required this.onPost,
    this.initialFeeling,
  });

  @override
  State<_CreatePostSheet> createState() => _CreatePostSheetState();
}

class _CreatePostSheetState extends State<_CreatePostSheet> {
  final _captionCtrl = TextEditingController();
  File?   _selectedImage;
  bool    _posting         = false;
  String? _selectedFeeling;
  String? _imageUrl;          // ← new: photo URL from link

  // ── Pick image from URL link ─────────────────
  void _pickImageFromUrl(BuildContext context) {
    final isDark  = widget.isDark;
    final urlCtrl = TextEditingController();
    bool  previewing = false;
    bool  urlError   = false;

    showDialog(
      context: context,
      builder: (_) => StatefulBuilder(
        builder: (ctx, setDlg) => AlertDialog(
          backgroundColor: isDark ? const Color(0xFF1C1C1C) : Colors.white,
          shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16)),
          title: Row(
            children: [
              const Icon(Icons.link_rounded,
                  color: Color(0xFF1877F2), size: 22),
              const SizedBox(width: 8),
              Text('Add Photo via Link',
                  style: TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 16,
                      color: isDark ? Colors.white : Colors.black)),
            ],
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: urlCtrl,
                style: TextStyle(
                    color: isDark ? Colors.white : Colors.black,
                    fontSize: 14),
                decoration: InputDecoration(
                  hintText: 'https://example.com/photo.jpg',
                  hintStyle: TextStyle(
                      color: isDark ? Colors.white38 : Colors.black38,
                      fontSize: 13),
                  filled: true,
                  fillColor: isDark
                      ? const Color(0xFF2A2A2A)
                      : const Color(0xFFF0F2F5),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(10),
                    borderSide: BorderSide.none,
                  ),
                  prefixIcon: const Icon(Icons.image_outlined,
                      color: Color(0xFF1877F2), size: 20),
                  errorText: urlError ? 'Please enter a valid image URL' : null,
                ),
                onChanged: (_) {
                  if (urlError) setDlg(() => urlError = false);
                  setDlg(() => previewing = false);
                },
              ),
              const SizedBox(height: 12),
              // Preview
              if (previewing && urlCtrl.text.trim().isNotEmpty)
                ClipRRect(
                  borderRadius: BorderRadius.circular(10),
                  child: Image.network(
                    urlCtrl.text.trim(),
                    height: 160,
                    width: double.infinity,
                    fit: BoxFit.cover,
                    errorBuilder: (_, __, ___) {
                      WidgetsBinding.instance.addPostFrameCallback(
                              (_) => setDlg(() => urlError = true));
                      return const SizedBox.shrink();
                    },
                  ),
                ),
              if (!previewing)
                TextButton.icon(
                  onPressed: () {
                    final url = urlCtrl.text.trim();
                    if (url.isEmpty ||
                        (!url.startsWith('http://') &&
                            !url.startsWith('https://'))) {
                      setDlg(() => urlError = true);
                      return;
                    }
                    setDlg(() {
                      urlError    = false;
                      previewing  = true;
                    });
                  },
                  icon: const Icon(Icons.visibility_outlined,
                      size: 18, color: Color(0xFF1877F2)),
                  label: const Text('Preview',
                      style: TextStyle(
                          color: Color(0xFF1877F2),
                          fontWeight: FontWeight.w600)),
                ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: Text('Cancel',
                  style: TextStyle(
                      color: isDark ? Colors.white54 : Colors.black45)),
            ),
            ElevatedButton(
              onPressed: () {
                final url = urlCtrl.text.trim();
                if (url.isEmpty ||
                    (!url.startsWith('http://') &&
                        !url.startsWith('https://'))) {
                  setDlg(() => urlError = true);
                  return;
                }
                setState(() {
                  _imageUrl      = url;
                  _selectedImage = null; // clear file pick if any
                });
                Navigator.pop(ctx);
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF1877F2),
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10)),
              ),
              child: const Text('Use This Photo',
                  style: TextStyle(fontWeight: FontWeight.bold)),
            ),
          ],
        ),
      ),
    );
  }

  @override
  void initState() {
    super.initState();
    if (widget.initialFeeling != null) {
      _selectedFeeling = widget.initialFeeling;
    }
  }

  Future<void> _pickImage(ImageSource source) async {
    final p = await ImagePicker()
        .pickImage(source: source, imageQuality: 75);
    if (p != null) setState(() {
      _selectedImage = File(p.path);
      _imageUrl = null; // clear URL pick if any
    });
  }

  void _submit() async {
    final typed      = _captionCtrl.text.trim();
    final feelingTag = _selectedFeeling != null
        ? 'is feeling $_selectedFeeling'
        : null;
    final caption = [
      if (feelingTag != null) feelingTag,
      if (typed.isNotEmpty) typed,
    ].join('\n');

    if (caption.isEmpty && _selectedImage == null && (_imageUrl == null || _imageUrl!.isEmpty)) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
          content: Text('Write something or add a photo.'),
          backgroundColor: Colors.redAccent));
      return;
    }
    setState(() => _posting = true);

    String? base64Str;
    if (_selectedImage != null) {
      try {
        final bytes = await _selectedImage!.readAsBytes();
        base64Str = base64Encode(bytes);
      } catch (_) {
        base64Str = null;
      }
    }

    await widget.onPost(caption, base64Str, _imageUrl);
    if (mounted) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final isDark = widget.isDark;
    return DraggableScrollableSheet(
      initialChildSize: 0.92,
      minChildSize: 0.6,
      maxChildSize: 0.97,
      builder: (_, scroll) => Container(
        decoration: BoxDecoration(
          color: isDark ? const Color(0xFF1C1C1C) : Colors.white,
          borderRadius:
          const BorderRadius.vertical(top: Radius.circular(20)),
        ),
        child: Column(
          children: [
            Container(
              margin: const EdgeInsets.symmetric(vertical: 10),
              width: 40, height: 4,
              decoration: BoxDecoration(
                  color: Colors.grey.withOpacity(0.4),
                  borderRadius: BorderRadius.circular(10)),
            ),
            Padding(
              padding:
              const EdgeInsets.symmetric(horizontal: 12),
              child: Row(
                children: [
                  IconButton(
                      icon: const Icon(Icons.close_rounded),
                      onPressed: () => Navigator.pop(context)),
                  const Expanded(
                    child: Center(
                        child: Text('Create Post',
                            style: TextStyle(
                                fontWeight: FontWeight.bold,
                                fontSize: 18))),
                  ),
                  ElevatedButton(
                    onPressed: _posting ? null : _submit,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF1877F2),
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(20)),
                      padding: const EdgeInsets.symmetric(
                          horizontal: 20, vertical: 8),
                    ),
                    child: _posting
                        ? const SizedBox(
                        width: 16, height: 16,
                        child: CircularProgressIndicator(
                            color: Colors.white,
                            strokeWidth: 2))
                        : const Text('Post',
                        style: TextStyle(
                            fontWeight: FontWeight.bold)),
                  ),
                ],
              ),
            ),
            const Divider(height: 1),
            Padding(
              padding: const EdgeInsets.all(16),
              child: Row(
                children: [
                  CircleAvatar(
                      radius: 22,
                      backgroundImage:
                      NetworkImage(widget.avatarUrl)),
                  const SizedBox(width: 12),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        _selectedFeeling != null
                            ? '${widget.username} is feeling $_selectedFeeling'
                            : widget.username,
                        style: const TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 16),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 10, vertical: 2),
                        decoration: BoxDecoration(
                          color: isDark
                              ? Colors.white12
                              : Colors.grey.shade200,
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: const Row(
                          children: [
                            Icon(Icons.public, size: 13),
                            SizedBox(width: 4),
                            Text('Public',
                                style: TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w600)),
                            Icon(Icons.arrow_drop_down, size: 16),
                          ],
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            Expanded(
              child: SingleChildScrollView(
                controller: scroll,
                child: Column(
                  children: [
                    Padding(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 16),
                      child: TextField(
                        controller: _captionCtrl,
                        maxLines: null,
                        autofocus: _selectedFeeling == null,
                        style: TextStyle(
                            fontSize: 18,
                            color: isDark
                                ? Colors.white
                                : Colors.black),
                        decoration: InputDecoration(
                          border: InputBorder.none,
                          hintText:
                          "What's on your mind, ${widget.username}?",
                          hintStyle: TextStyle(
                              color: isDark
                                  ? Colors.white38
                                  : Colors.black38,
                              fontSize: 18),
                        ),
                      ),
                    ),
                    if (_selectedImage != null) ...[
                      const SizedBox(height: 12),
                      Padding(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 16),
                        child: Stack(
                          children: [
                            ClipRRect(
                              borderRadius:
                              BorderRadius.circular(12),
                              child: Image.file(_selectedImage!,
                                  width: double.infinity,
                                  fit: BoxFit.cover),
                            ),
                            Positioned(
                              top: 8, right: 8,
                              child: GestureDetector(
                                onTap: () => setState(
                                        () => _selectedImage = null),
                                child: Container(
                                  padding:
                                  const EdgeInsets.all(6),
                                  decoration: const BoxDecoration(
                                      color: Colors.black54,
                                      shape: BoxShape.circle),
                                  child: const Icon(Icons.close,
                                      color: Colors.white,
                                      size: 18),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                    // ── URL image preview ────────
                    if (_imageUrl != null && _imageUrl!.isNotEmpty) ...[
                      const SizedBox(height: 12),
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 16),
                        child: Stack(
                          children: [
                            ClipRRect(
                              borderRadius: BorderRadius.circular(12),
                              child: Image.network(
                                _imageUrl!,
                                width: double.infinity,
                                fit: BoxFit.cover,
                                loadingBuilder: (_, child, progress) {
                                  if (progress == null) return child;
                                  return Container(
                                    height: 180,
                                    decoration: BoxDecoration(
                                      color: isDark
                                          ? Colors.white.withOpacity(0.05)
                                          : Colors.grey.shade100,
                                      borderRadius: BorderRadius.circular(12),
                                    ),
                                    child: const Center(
                                      child: CircularProgressIndicator(
                                          color: Color(0xFF1877F2),
                                          strokeWidth: 2),
                                    ),
                                  );
                                },
                                errorBuilder: (_, __, ___) => Container(
                                  height: 100,
                                  decoration: BoxDecoration(
                                    color: isDark
                                        ? Colors.white.withOpacity(0.05)
                                        : Colors.grey.shade100,
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                  child: const Column(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    children: [
                                      Icon(Icons.broken_image_outlined,
                                          color: Colors.grey, size: 32),
                                      SizedBox(height: 6),
                                      Text('Invalid image URL',
                                          style: TextStyle(
                                              color: Colors.grey,
                                              fontSize: 12)),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                            Positioned(
                              top: 8, right: 8,
                              child: GestureDetector(
                                onTap: () =>
                                    setState(() => _imageUrl = null),
                                child: Container(
                                  padding: const EdgeInsets.all(6),
                                  decoration: const BoxDecoration(
                                      color: Colors.black54,
                                      shape: BoxShape.circle),
                                  child: const Icon(Icons.close,
                                      color: Colors.white, size: 18),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
            const Divider(height: 1),
            SafeArea(
              child: Padding(
                padding: const EdgeInsets.symmetric(
                    horizontal: 16, vertical: 10),
                child: Row(
                  children: [
                    Text('Add to post:',
                        style: TextStyle(
                            fontWeight: FontWeight.w600,
                            fontSize: 14,
                            color: isDark
                                ? Colors.white70
                                : Colors.black87)),
                    const Spacer(),
                    IconButton(
                        icon: Icon(
                          Icons.link_rounded,
                          color: _imageUrl != null
                              ? const Color(0xFF1877F2)
                              : Colors.blueGrey,
                          size: 26,
                        ),
                        onPressed: () => _pickImageFromUrl(context)),
                    IconButton(
                        icon: const Icon(
                            Icons.photo_library_rounded,
                            color: Colors.green,
                            size: 26),
                        onPressed: () =>
                            _pickImage(ImageSource.gallery)),
                    IconButton(
                        icon: const Icon(
                            Icons.camera_alt_rounded,
                            color: Colors.purple,
                            size: 26),
                        onPressed: () =>
                            _pickImage(ImageSource.camera)),
                    IconButton(
                        icon: Icon(
                          Icons.emoji_emotions_rounded,
                          color: _selectedFeeling != null
                              ? Colors.orangeAccent
                              : Colors.amber,
                          size: 26,
                        ),
                        onPressed: () async {
                          final result =
                          await showModalBottomSheet<String>(
                            context: context,
                            backgroundColor: Colors.transparent,
                            builder: (_) => _FeelingPickerSheet(
                              isDark: isDark,
                              onFeelingSelected: (f) =>
                                  Navigator.pop(context, f),
                            ),
                          );
                          if (result != null) {
                            setState(
                                    () => _selectedFeeling = result);
                          }
                        }),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
