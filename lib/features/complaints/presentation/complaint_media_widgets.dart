import 'dart:async';
import 'dart:io';

import '../../../core/l10n/strings.dart';

import 'package:flutter/material.dart';
import 'package:path_provider/path_provider.dart';
import 'package:record/record.dart';
import 'package:video_player/video_player.dart';

import '../../../app/theme/app_theme.dart';
import '../data/complaint_repository.dart';

IconData mediaIcon(MediaKind kind) => switch (kind) {
  MediaKind.photo => Icons.photo_camera_rounded,
  MediaKind.audio => Icons.mic_rounded,
};

Color mediaColor(MediaKind kind) => switch (kind) {
  MediaKind.photo => AppTheme.primary,
  MediaKind.audio => AppTheme.orange,
};

String formatBytes(int bytes) {
  if (bytes >= 1024 * 1024) {
    return '${(bytes / (1024 * 1024)).toStringAsFixed(1)} MB';
  }
  return '${(bytes / 1024).ceil()} KB';
}

String formatDuration(Duration d) {
  final m = d.inMinutes.remainder(60).toString().padLeft(2, '0');
  final s = d.inSeconds.remainder(60).toString().padLeft(2, '0');
  return '$m:$s';
}

/// Records a voice note as an AAC (.m4a) file, up to [maxLength].
class VoiceRecorder extends StatefulWidget {
  final ValueChanged<PendingMedia> onRecorded;
  final Duration maxLength;

  const VoiceRecorder({
    super.key,
    required this.onRecorded,
    this.maxLength = const Duration(minutes: 2),
  });

  @override
  State<VoiceRecorder> createState() => _VoiceRecorderState();
}

class _VoiceRecorderState extends State<VoiceRecorder> {
  AudioRecorder? _instance;
  AudioRecorder get _recorder => _instance ??= AudioRecorder();
  Timer? _timer;
  Duration _elapsed = Duration.zero;
  bool _recording = false;

  @override
  void dispose() {
    _timer?.cancel();
    _instance?.dispose();
    super.dispose();
  }

  Future<void> _start() async {
    if (!await _recorder.hasPermission()) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            tx('Allow microphone access to record your complaint.'),
          ),
        ),
      );
      return;
    }
    final dir = await getTemporaryDirectory();
    final path =
        '${dir.path}/complaint_${DateTime.now().millisecondsSinceEpoch}.m4a';
    await _recorder.start(
      const RecordConfig(
        encoder: AudioEncoder.aacLc,
        // About 240 KB a minute, so two minutes fit the free storage
        // limit for one file.
        bitRate: 32000,
        sampleRate: 16000,
        numChannels: 1,
      ),
      path: path,
    );
    setState(() {
      _recording = true;
      _elapsed = Duration.zero;
    });
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      setState(() => _elapsed += const Duration(seconds: 1));
      if (_elapsed >= widget.maxLength) _stop();
    });
  }

  Future<void> _stop() async {
    _timer?.cancel();
    final path = await _recorder.stop();
    if (!mounted) return;
    setState(() => _recording = false);
    if (path == null) return;
    final file = File(path);
    widget.onRecorded(PendingMedia(MediaKind.audio, file, await file.length()));
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: AppTheme.fill(const Color(0xFFFFF5E8)),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppTheme.line(const Color(0xFFF6C98E))),
      ),
      child: Column(
        children: [
          Text(
            _recording ? tx('Recording... speak clearly') : tx('Tap to record'),
            style: TextStyle(
              fontWeight: FontWeight.w600,
              color: AppTheme.ink(AppTheme.terracotta),
            ),
          ),
          const SizedBox(height: 12),
          GestureDetector(
            onTap: _recording ? _stop : _start,
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 250),
              height: 84,
              width: 84,
              decoration: BoxDecoration(
                color: AppTheme.fill(
                  _recording ? AppTheme.red : AppTheme.orange,
                ),
                shape: BoxShape.circle,
                boxShadow: [
                  BoxShadow(
                    color: (_recording ? AppTheme.red : AppTheme.orange)
                        .withValues(alpha: 0.35),
                    blurRadius: _recording ? 24 : 12,
                    spreadRadius: _recording ? 6 : 0,
                  ),
                ],
              ),
              child: Icon(
                _recording ? Icons.stop_rounded : Icons.mic_rounded,
                color: Colors.white,
                size: 40,
              ),
            ),
          ),
          const SizedBox(height: 10),
          Text(
            '${formatDuration(_elapsed)} / ${formatDuration(widget.maxLength)}',
            style: TextStyle(
              fontFeatures: [FontFeature.tabularFigures()],
              color: AppTheme.ink(AppTheme.muted),
            ),
          ),
        ],
      ),
    );
  }
}

/// A row for a picked or recorded file, before it is uploaded.
class PendingMediaTile extends StatelessWidget {
  final PendingMedia media;
  final VoidCallback onRemove;

  const PendingMediaTile({
    super.key,
    required this.media,
    required this.onRemove,
  });

  @override
  Widget build(BuildContext context) {
    final color = mediaColor(media.kind);
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.all(8),
      decoration: BoxDecoration(
        color: AppTheme.fill(Colors.white),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppTheme.line(color.withValues(alpha: 0.4))),
      ),
      child: Row(
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(10),
            child: SizedBox(
              height: 52,
              width: 52,
              child: media.kind == MediaKind.photo
                  ? Image.file(media.file, fit: BoxFit.cover)
                  : ColoredBox(
                      color: AppTheme.fill(color.withValues(alpha: 0.12)),
                      child: Icon(
                        mediaIcon(media.kind),
                        color: AppTheme.ink(color),
                      ),
                    ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  tx(media.kind.label),
                  style: const TextStyle(fontWeight: FontWeight.w600),
                ),
                Text(
                  formatBytes(media.sizeBytes),
                  style: TextStyle(
                    fontSize: 15,
                    color: AppTheme.ink(AppTheme.muted),
                  ),
                ),
              ],
            ),
          ),
          if (media.kind != MediaKind.photo)
            IconButton(
              tooltip: tx('Play'),
              icon: Icon(
                Icons.play_circle_fill_rounded,
                color: AppTheme.ink(color),
              ),
              onPressed: () => showMediaPlayer(context, media.file, media.kind),
            ),
          IconButton(
            tooltip: tx('Remove'),
            icon: const Icon(Icons.delete_outline_rounded),
            onPressed: onRemove,
          ),
        ],
      ),
    );
  }
}

/// Plays a voice recording in a dialog.
Future<void> showMediaPlayer(BuildContext context, File file, MediaKind kind) {
  return showDialog<void>(
    context: context,
    builder: (_) => Dialog(
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      child: _Player(file: file, kind: kind),
    ),
  );
}

class _Player extends StatefulWidget {
  final File file;
  final MediaKind kind;

  const _Player({required this.file, required this.kind});

  @override
  State<_Player> createState() => _PlayerState();
}

class _PlayerState extends State<_Player> {
  late final VideoPlayerController _controller;
  bool _failed = false;

  @override
  void initState() {
    super.initState();
    _controller = VideoPlayerController.file(widget.file);
    _controller
        .initialize()
        .then((_) {
          if (!mounted) return;
          setState(() {});
          _controller.play();
        })
        .catchError((Object _) {
          if (mounted) setState(() => _failed = true);
        });
    _controller.addListener(() {
      if (mounted) setState(() {});
    });
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (_failed) {
      return Padding(
        padding: EdgeInsets.all(24),
        child: Text(tx('This file could not be played.')),
      );
    }
    final value = _controller.value;
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          height: 120,
          color: AppTheme.fill(AppTheme.light),
          alignment: Alignment.center,
          child: Icon(
            mediaIcon(widget.kind),
            size: 54,
            color: AppTheme.ink(mediaColor(widget.kind)),
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(8, 4, 16, 8),
          child: Row(
            children: [
              IconButton(
                icon: Icon(
                  value.isPlaying
                      ? Icons.pause_circle_filled_rounded
                      : Icons.play_circle_fill_rounded,
                  size: 36,
                  color: AppTheme.ink(AppTheme.primary),
                ),
                onPressed: !value.isInitialized
                    ? null
                    : () => value.isPlaying
                          ? _controller.pause()
                          : _controller.play(),
              ),
              Expanded(
                child: value.isInitialized
                    ? VideoProgressIndicator(
                        _controller,
                        allowScrubbing: true,
                        colors: const VideoProgressColors(
                          playedColor: AppTheme.primary,
                        ),
                      )
                    : const LinearProgressIndicator(),
              ),
              const SizedBox(width: 10),
              Text(formatDuration(value.position)),
            ],
          ),
        ),
      ],
    );
  }
}

/// Lists a filed complaint's attachments. Each one is downloaded only
/// when opened; the Firestore rules decide who may open it.
class ComplaintAttachments extends StatelessWidget {
  final Complaint complaint;
  final ComplaintRepository repository;

  const ComplaintAttachments({
    super.key,
    required this.complaint,
    required this.repository,
  });

  List<ComplaintMedia> get attachments => complaint.attachments;

  Future<void> _open(BuildContext context, ComplaintMedia media) async {
    final messenger = ScaffoldMessenger.of(context);
    try {
      final dir = await getTemporaryDirectory();
      final file = await repository.downloadAttachment(complaint, media, dir);
      if (!context.mounted) return;
      if (media.kind == MediaKind.photo) {
        await showDialog<void>(
          context: context,
          builder: (_) => Dialog(
            clipBehavior: Clip.antiAlias,
            child: InteractiveViewer(child: Image.file(file)),
          ),
        );
      } else {
        await showMediaPlayer(context, file, media.kind);
      }
    } catch (_) {
      messenger.showSnackBar(
        SnackBar(content: Text(tx('Could not open this attachment.'))),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    if (attachments.isEmpty) return const SizedBox.shrink();
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [
        for (final media in attachments)
          ActionChip(
            avatar: Icon(
              mediaIcon(media.kind),
              size: 18,
              color: AppTheme.ink(mediaColor(media.kind)),
            ),
            label: Text(tx(media.kind.label)),
            onPressed: () => _open(context, media),
          ),
      ],
    );
  }
}
