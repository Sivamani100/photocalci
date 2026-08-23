// lib/features/gallery/person_grid.dart

import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../core/constants.dart';

class PersonGridScreen extends StatefulWidget {
  final String personName;
  final String displayName;
  const PersonGridScreen({
    super.key,
    required this.personName,
    required this.displayName,
  });

  @override
  State<PersonGridScreen> createState() => _PersonGridScreenState();
}

class _PersonGridScreenState extends State<PersonGridScreen> {
  List<Map<String, dynamic>> _captures = [];
  Map<String, String> _signedUrls = {};
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _loadCaptures();
  }

  Future<void> _loadCaptures() async {
    setState(() => _loading = true);
    try {
      // 1. Fetch capture records from the DB
      final data = await Supabase.instance.client
          .from('captures')
          .select()
          .eq('person_name', widget.personName)
          .order('captured_at', ascending: false);

      final capturesList = List<Map<String, dynamic>>.from(data);

      // 2. Generate signed URLs in parallel (handles private buckets securely)
      Map<String, String> urls = {};
      
      if (capturesList.isNotEmpty) {
        try {
          final futures = capturesList.map((c) async {
            final path = c['storage_path'] as String;
            try {
              final url = await Supabase.instance.client.storage
                  .from(AppConstants.storageBucket)
                  .createSignedUrl(path, 3600);
              urls[path] = url;
            } catch (_) {
              // Fallback to public URL
              urls[path] = Supabase.instance.client.storage
                  .from(AppConstants.storageBucket)
                  .getPublicUrl(path);
            }
          });
          await Future.wait(futures);
        } catch (_) {
          // Fallback to public URLs if signed URL calls fail
          for (var c in capturesList) {
            final path = c['storage_path'] as String;
            urls[path] = Supabase.instance.client.storage
                .from(AppConstants.storageBucket)
                .getPublicUrl(path);
          }
        }
      }

      if (mounted) {
        setState(() {
          _captures = capturesList;
          _signedUrls = urls;
          _loading = false;
        });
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

  String _getImageUrl(String storagePath) {
    return _signedUrls[storagePath] ?? 
        Supabase.instance.client.storage.from(AppConstants.storageBucket).getPublicUrl(storagePath);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF0B0F19), // Ultra deep navy/black
      appBar: AppBar(
        backgroundColor: const Color(0xFF0F172A),
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              widget.displayName,
              style: const TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold),
            ),
            Text(
              '${_captures.length} Photos Captured',
              style: TextStyle(color: Colors.white.withAlpha(120), fontSize: 12),
            ),
          ],
        ),
        iconTheme: const IconThemeData(color: Colors.white),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh_rounded, color: Color(0xFF38BDF8)),
            onPressed: _loadCaptures,
          ),
        ],
      ),
      body: _loading
          ? const Center(
              child: CircularProgressIndicator(
                valueColor: AlwaysStoppedAnimation<Color>(Color(0xFF38BDF8)),
              ),
            )
          : _captures.isEmpty
              ? _buildEmptyState()
              : _buildGrid(),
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
              Icons.no_photography_rounded,
              size: 48,
              color: Colors.white24,
            ),
          ),
          const SizedBox(height: 24),
          const Text(
            'No photos captured yet',
            style: TextStyle(color: Colors.white70, fontSize: 16, fontWeight: FontWeight.w600),
          ),
        ],
      ),
    );
  }

  Widget _buildGrid() {
    return GridView.builder(
      padding: const EdgeInsets.all(8),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 3,
        crossAxisSpacing: 8,
        mainAxisSpacing: 8,
        childAspectRatio: 1.0,
      ),
      itemCount: _captures.length,
      itemBuilder: (context, i) {
        final cap = _captures[i];
        final path = cap['storage_path'];
        final url = _getImageUrl(path);
        final dateText = _formatFullDate(cap['captured_at']);

        return GestureDetector(
          onTap: () => _showFullImage(context, url, dateText, cap['file_name']),
          child: Hero(
            tag: path,
            child: ClipRRect(
              borderRadius: BorderRadius.circular(12),
              child: Container(
                color: const Color(0xFF1E293B),
                child: Image.network(
                  url,
                  fit: BoxFit.cover,
                  loadingBuilder: (context, child, loadingProgress) {
                    if (loadingProgress == null) return child;
                    return const Center(
                      child: SizedBox(
                        width: 24,
                        height: 24,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          valueColor: AlwaysStoppedAnimation<Color>(Color(0xFF38BDF8)),
                        ),
                      ),
                    );
                  },
                  errorBuilder: (context, error, stackTrace) => Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const Icon(Icons.broken_image_rounded, color: Colors.white24, size: 24),
                        const SizedBox(height: 4),
                        Text(
                          'Error',
                          style: TextStyle(color: Colors.white.withAlpha(80), fontSize: 10),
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
  }

  void _showFullImage(BuildContext context, String url, String time, String fileName) {
    showDialog(
      context: context,
      barrierColor: Colors.black.withAlpha(240),
      builder: (_) => Dialog(
        backgroundColor: Colors.transparent,
        insetPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Top action bar
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        fileName,
                        style: const TextStyle(color: Colors.white, fontSize: 14, fontWeight: FontWeight.bold),
                        overflow: TextOverflow.ellipsis,
                      ),
                      Text(
                        time,
                        style: TextStyle(color: Colors.white.withAlpha(150), fontSize: 12),
                      ),
                    ],
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.close_rounded, color: Colors.white),
                  onPressed: () => Navigator.of(context).pop(),
                ),
              ],
            ),
            const SizedBox(height: 16),
            // Image with interactive viewer
            Expanded(
              child: ClipRRect(
                borderRadius: BorderRadius.circular(16),
                child: InteractiveViewer(
                  minScale: 0.5,
                  maxScale: 4.0,
                  child: Image.network(
                    url,
                    fit: BoxFit.contain,
                    errorBuilder: (context, error, stackTrace) => const Center(
                      child: Icon(Icons.broken_image_rounded, color: Colors.white24, size: 64),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  String _formatFullDate(String? iso) {
    if (iso == null) return '';
    final dt = DateTime.tryParse(iso);
    if (dt == null) return '';
    final localDt = dt.toLocal();
    return '${localDt.day}/${localDt.month}/${localDt.year} at ${localDt.hour.toString().padLeft(2, "0")}:${localDt.minute.toString().padLeft(2, "0")}';
  }
}
