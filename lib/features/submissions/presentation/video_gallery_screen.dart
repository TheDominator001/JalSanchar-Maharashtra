import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../app/theme/app_theme.dart';
import '../../../core/scope/district_scope.dart';
import '../../../shared/services/selected_area_storage.dart';
import 'citizen_submissions_screen.dart';
import '../../../core/l10n/strings.dart';

/// A video that officials approved for public viewing.
class GalleryVideo {
  final String id;
  final Uri url;
  final String scopeId;
  final String place;
  final String? remarks;
  final DateTime? createdAt;

  const GalleryVideo({
    required this.id,
    required this.url,
    required this.scopeId,
    required this.place,
    this.remarks,
    this.createdAt,
  });

  static GalleryVideo? fromJson(String id, Map<String, dynamic> d) {
    final url = Uri.tryParse(d['videoUrl']?.toString() ?? '');
    if (url == null || url.scheme != 'https') return null;
    final created = d['createdAt'];
    return GalleryVideo(
      id: id,
      url: url,
      scopeId: d['scopeId']?.toString() ?? '',
      place: [
        d['village'],
        d['taluka'],
        d['scopeId'],
      ].whereType<String>().where((p) => p.trim().isNotEmpty).join(', '),
      remarks: d['remarks']?.toString(),
      createdAt: created is Timestamp ? created.toDate() : null,
    );
  }

  /// The YouTube video ID, for a thumbnail, when the link is a YouTube one.
  String? get youtubeId {
    final host = url.host.replaceFirst('www.', '').replaceFirst('m.', '');
    if (host == 'youtu.be' && url.pathSegments.isNotEmpty) {
      return url.pathSegments.first;
    }
    if (host == 'youtube.com') {
      if (url.queryParameters['v'] != null) return url.queryParameters['v'];
      final segments = url.pathSegments;
      if (segments.length >= 2 &&
          (segments.first == 'shorts' || segments.first == 'embed')) {
        return segments[1];
      }
    }
    return null;
  }

  String? get thumbnail {
    final id = youtubeId;
    if (id == null || !RegExp(r'^[A-Za-z0-9_-]{6,20}$').hasMatch(id)) {
      return null;
    }
    return 'https://img.youtube.com/vi/$id/hqdefault.jpg';
  }
}

/// Videos of water works and stories sent by citizens and approved by
/// officials (module 34).
class VideoGalleryScreen extends StatefulWidget {
  /// Tests pass videos directly.
  final Stream<List<GalleryVideo>>? videos;

  const VideoGalleryScreen({super.key, this.videos});

  @override
  State<VideoGalleryScreen> createState() => _VideoGalleryScreenState();
}

class _VideoGalleryScreenState extends State<VideoGalleryScreen> {
  late final Stream<List<GalleryVideo>> _videos =
      widget.videos ??
      FirebaseFirestore.instance
          .collection('video_submissions')
          .where('reviewStatus', isEqualTo: 'approved')
          .snapshots()
          .map((s) {
            final list = [
              for (final d in s.docs) ?GalleryVideo.fromJson(d.id, d.data()),
            ];
            list.sort(
              (a, b) => (b.createdAt ?? DateTime(1970)).compareTo(
                a.createdAt ?? DateTime(1970),
              ),
            );
            return list;
          });

  String? _district;
  bool _mineOnly = false;

  @override
  void initState() {
    super.initState();
    if (widget.videos == null) {
      SelectedAreaStorage.getSavedArea().then((a) {
        if (mounted) {
          setState(() => _district = DistrictScope.fromName(a['districtName']));
        }
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(tr('gallery.title')),
        actions: [
          TextButton.icon(
            style: TextButton.styleFrom(foregroundColor: Colors.white),
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute<void>(
                builder: (_) => const CitizenSubmissionsScreen(),
              ),
            ),
            icon: const Icon(Icons.upload_rounded),
            label: Text(tx('Share')),
          ),
        ],
      ),
      body: StreamBuilder<List<GalleryVideo>>(
        stream: _videos,
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return Center(child: Text(tx('Videos could not be loaded.')));
          }
          if (!snapshot.hasData) {
            return const Center(child: CircularProgressIndicator());
          }
          final all = snapshot.data!;
          final videos = _mineOnly && _district != null
              ? all.where((v) => v.scopeId == _district).toList()
              : all;
          return ListView(
            padding: const EdgeInsets.all(12),
            children: [
              if (_district != null)
                Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: Wrap(
                    spacing: 8,
                    children: [
                      ChoiceChip(
                        label: Text(tx('All Maharashtra')),
                        selected: !_mineOnly,
                        onSelected: (_) => setState(() => _mineOnly = false),
                      ),
                      ChoiceChip(
                        label: Text(_district!),
                        selected: _mineOnly,
                        onSelected: (_) => setState(() => _mineOnly = true),
                      ),
                    ],
                  ),
                ),
              if (videos.isEmpty)
                Padding(
                  padding: EdgeInsets.only(top: 60),
                  child: Center(
                    child: Text(
                      tx('No approved videos yet.\nTap Share to send one.'),
                      textAlign: TextAlign.center,
                    ),
                  ),
                )
              else
                GridView.builder(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  itemCount: videos.length,
                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 2,
                    mainAxisSpacing: 12,
                    crossAxisSpacing: 12,
                    childAspectRatio: 0.82,
                  ),
                  itemBuilder: (context, i) => _VideoCard(video: videos[i]),
                ),
            ],
          );
        },
      ),
    );
  }
}

class _VideoCard extends StatelessWidget {
  final GalleryVideo video;

  const _VideoCard({required this.video});

  @override
  Widget build(BuildContext context) {
    final thumb = video.thumbnail;
    return Material(
      color: AppTheme.fill(Colors.white),
      elevation: 2,
      shadowColor: Colors.black26,
      borderRadius: BorderRadius.circular(16),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => launchUrl(video.url, mode: LaunchMode.externalApplication),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            AspectRatio(
              aspectRatio: 16 / 10,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  if (thumb != null)
                    Image.network(
                      thumb,
                      fit: BoxFit.cover,
                      errorBuilder: (_, _, _) => const _ThumbFallback(),
                    )
                  else
                    const _ThumbFallback(),
                  Center(
                    child: CircleAvatar(
                      radius: 20,
                      backgroundColor: AppTheme.fill(AppTheme.muted),
                      child: Icon(
                        Icons.play_arrow_rounded,
                        color: Colors.white,
                        size: 28,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(10),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    video.remarks?.trim().isNotEmpty == true
                        ? video.remarks!
                        : video.place,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontWeight: FontWeight.w600,
                      fontSize: 16,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    [
                      video.place,
                      if (video.createdAt != null)
                        DateFormat('d MMM yyyy').format(video.createdAt!),
                    ].join(' · '),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 15,
                      color: AppTheme.ink(AppTheme.muted),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ThumbFallback extends StatelessWidget {
  const _ThumbFallback();

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(color: AppTheme.fill(AppTheme.primary)),
      child: const Icon(
        Icons.ondemand_video_rounded,
        color: Colors.white54,
        size: 48,
      ),
    );
  }
}
