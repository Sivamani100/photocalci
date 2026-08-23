// lib/features/gallery/person_list_screen.dart

import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'person_grid.dart';

class PersonListScreen extends StatefulWidget {
  const PersonListScreen({super.key});

  @override
  State<PersonListScreen> createState() => _PersonListScreenState();
}

class _PersonListScreenState extends State<PersonListScreen> with SingleTickerProviderStateMixin {
  List<Map<String, dynamic>> _persons = [];
  bool _loading = true;
  late AnimationController _animController;

  @override
  void initState() {
    super.initState();
    _animController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 500),
    );
    _loadPersons();
  }

  @override
  void dispose() {
    _animController.dispose();
    super.dispose();
  }

  Future<void> _loadPersons() async {
    setState(() => _loading = true);
    try {
      final data = await Supabase.instance.client
          .from('persons')
          .select()
          .order('last_seen', ascending: false);
      
      if (mounted) {
        setState(() {
          _persons = List<Map<String, dynamic>>.from(data);
          _loading = false;
        });
        _animController.forward(from: 0.0);
      }
    } catch (e) {
      if (mounted) {
        setState(() => _loading = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Failed to load captures: $e'),
            backgroundColor: Colors.redAccent,
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF0B0F19), // Ultra deep navy/black
      appBar: AppBar(
        backgroundColor: const Color(0xFF0F172A),
        elevation: 0,
        title: const Row(
          children: [
            Icon(Icons.security_rounded, color: Color(0xFF38BDF8), size: 24),
            SizedBox(width: 10),
            Text(
              'PhantomCam Security Hub',
              style: TextStyle(
                color: Colors.white,
                fontSize: 18,
                fontWeight: FontWeight.bold,
                letterSpacing: 0.5,
              ),
            ),
          ],
        ),
        iconTheme: const IconThemeData(color: Colors.white),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh_rounded, color: Color(0xFF38BDF8)),
            onPressed: _loadPersons,
          ),
        ],
      ),
      body: _loading
          ? const Center(
              child: CircularProgressIndicator(
                valueColor: AlwaysStoppedAnimation<Color>(Color(0xFF38BDF8)),
              ),
            )
          : _persons.isEmpty
              ? _buildEmptyState()
              : _buildList(),
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              color: const Color(0xFF1E293B).withAlpha(120),
              shape: BoxShape.circle,
              border: Border.all(color: Colors.white.withAlpha(10), width: 1.5),
            ),
            child: const Icon(
              Icons.visibility_off_rounded,
              size: 48,
              color: Colors.white24,
            ),
          ),
          const SizedBox(height: 24),
          const Text(
            'No captures recorded yet',
            style: TextStyle(color: Colors.white70, fontSize: 16, fontWeight: FontWeight.w600),
          ),
          const SizedBox(height: 8),
          Text(
            'The app will silently capture photos once active.',
            style: TextStyle(color: Colors.white.withAlpha(100), fontSize: 12),
          ),
        ],
      ),
    );
  }

  Widget _buildList() {
    return AnimatedBuilder(
      animation: _animController,
      builder: (context, child) {
        return ListView.builder(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 20),
          itemCount: _persons.length,
          itemBuilder: (context, i) {
            final p = _persons[i];
            
            // Animation values
            final start = i * 0.1;
            final end = start + 0.3;
            final curve = Interval(start.clamp(0.0, 1.0), end.clamp(0.0, 1.0), curve: Curves.easeOut);
            final opacity = curve.transform(_animController.value);
            final slide = (1.0 - curve.transform(_animController.value)) * 30.0;

            final initials = (p['display_name'] ?? p['name'] as String)
                .trim()
                .split(RegExp(r'\s+'))
                .take(2)
                .map((s) => s.isNotEmpty ? s[0].toUpperCase() : '')
                .join();

            return Transform.translate(
              offset: Offset(0, slide),
              child: Opacity(
                opacity: opacity,
                child: Padding(
                  padding: const EdgeInsets.only(bottom: 16),
                  child: Material(
                    color: const Color(0xFF1E293B), // Sleek slate gray
                    borderRadius: BorderRadius.circular(20),
                    child: InkWell(
                      onTap: () => Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => PersonGridScreen(
                            personName: p['name'],
                            displayName: p['display_name'] ?? p['name'],
                          ),
                        ),
                      ).then((_) => _loadPersons()), // Reload count on return
                      borderRadius: BorderRadius.circular(20),
                      child: Container(
                        padding: const EdgeInsets.all(18),
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(color: Colors.white.withAlpha(15), width: 1),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withAlpha(50),
                              blurRadius: 10,
                              offset: const Offset(0, 4),
                            ),
                          ],
                        ),
                        child: Row(
                          children: [
                            // Avatar with glowing ring
                            Container(
                              width: 56,
                              height: 56,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                border: Border.all(
                                  color: const Color(0xFF38BDF8).withAlpha(100),
                                  width: 2,
                                ),
                                color: const Color(0xFF0F172A),
                              ),
                              alignment: Alignment.center,
                              child: Text(
                                initials.isNotEmpty ? initials : '?',
                                style: const TextStyle(
                                  color: Color(0xFF38BDF8),
                                  fontSize: 18,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ),
                            const SizedBox(width: 16),
                            // Details
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    p['display_name'] ?? p['name'],
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontSize: 16,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                  const SizedBox(height: 6),
                                  Row(
                                    children: [
                                      Icon(Icons.image_search_rounded, size: 14, color: Colors.white.withAlpha(100)),
                                      const SizedBox(width: 4),
                                      Text(
                                        '${p['photo_count']} captures',
                                        style: TextStyle(
                                          color: Colors.white.withAlpha(150),
                                          fontSize: 13,
                                        ),
                                      ),
                                      const SizedBox(width: 12),
                                      Icon(Icons.access_time_rounded, size: 14, color: Colors.white.withAlpha(100)),
                                      const SizedBox(width: 4),
                                      Text(
                                        _formatDate(p['last_seen']),
                                        style: TextStyle(
                                          color: Colors.white.withAlpha(150),
                                          fontSize: 13,
                                        ),
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                            ),
                            // Chevron right
                            const Icon(
                              Icons.arrow_forward_ios_rounded,
                              color: Color(0xFF38BDF8),
                              size: 16,
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            );
          },
        );
      },
    );
  }

  String _formatDate(String? iso) {
    if (iso == null) return 'Never';
    final dt = DateTime.tryParse(iso);
    if (dt == null) return 'Unknown';
    final localDt = dt.toLocal();
    final now = DateTime.now();
    final diff = now.difference(localDt);

    if (diff.inSeconds < 60) {
      return 'Just now';
    } else if (diff.inMinutes < 60) {
      return '${diff.inMinutes}m ago';
    } else if (diff.inHours < 24) {
      return '${diff.inHours}h ago';
    } else if (diff.inDays == 1) {
      return 'Yesterday';
    } else {
      return '${localDt.day}/${localDt.month} ${localDt.hour}:${localDt.minute.toString().padLeft(2, "0")}';
    }
  }
}
