import 'package:flutter/material.dart';
import '../../core/chart_transform.dart';
import '../../core/photo_chart.dart';
import '../../core/photo_import.dart';

class NewSong {
  const NewSong(this.title, this.text, this.photo);
  final String title, text;
  final PhotoScan? photo;
}

class AddSongDialog extends StatefulWidget {
  const AddSongDialog({
    super.key,
    required this.importer,
    this.recovered,
    this.initial,
  });
  final PhotoImporter importer;
  final PhotoScan? recovered;
  final NewSong? initial;
  @override
  State<AddSongDialog> createState() => _AddSongDialogState();
}

class _AddSongDialogState extends State<AddSongDialog> {
  final title = TextEditingController(), lyrics = TextEditingController();
  PhotoScan? photo;
  String? problem;
  bool working = false, reviewed = false;
  @override
  void initState() {
    super.initState();
    photo = widget.initial?.photo ?? widget.recovered;
    title.text = widget.initial?.title ?? '';
    if (widget.initial != null) {
      lyrics.text = widget.initial!.text;
    } else if (photo != null) {
      try {
        lyrics.text = photo!.chart;
      } on FormatException catch (e) {
        problem = e.message;
      }
    }
  }

  Future<void> importPhoto(bool camera) async {
    setState(() {
      working = true;
      problem = null;
    });
    try {
      final scan = await widget.importer.pick(camera: camera);
      if (!mounted || scan == null) return;
      final proposed = scan.chart;
      setState(() {
        photo = scan;
        reviewed = false;
        if (lyrics.text.trim().isEmpty) lyrics.text = proposed;
      });
    } catch (e) {
      if (mounted) {
        setState(
          () => problem = e is FormatException
              ? e.message
              : 'Photo import failed. Check camera/photo access and try a clear JPEG or PNG. $e',
        );
      }
    } finally {
      if (mounted) setState(() => working = false);
    }
  }

  @override
  void dispose() {
    title.dispose();
    lyrics.dispose();
    super.dispose();
  }

  void create() {
    try {
      if (title.text.trim().isEmpty || title.text.length > 120) {
        throw const FormatException('Enter a song title of 1–120 characters.');
      }
      if (lyrics.text.trim().isEmpty) {
        throw const FormatException('Enter lyrics with bracketed chords.');
      }
      if (photo != null && !reviewed) {
        throw const FormatException(
          'Review the photo, chord symbols and positions, then confirm below.',
        );
      }
      const ChartOptions(target: 'C').transform(lyrics.text);
      Navigator.pop(context, NewSong(title.text.trim(), lyrics.text, photo));
    } on FormatException catch (e) {
      setState(() => problem = e.message);
    }
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: const Text('Add a song'),
    content: SizedBox(
      width: 560,
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            TextField(
              controller: title,
              autofocus: true,
              maxLength: 120,
              decoration: const InputDecoration(labelText: 'Song title'),
            ),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                OutlinedButton.icon(
                  onPressed: working ? null : () => importPhoto(true),
                  icon: const Icon(Icons.photo_camera_outlined),
                  label: const Text('Take photo'),
                ),
                OutlinedButton.icon(
                  onPressed: working ? null : () => importPhoto(false),
                  icon: const Icon(Icons.photo_library_outlined),
                  label: const Text('Choose from gallery'),
                ),
              ],
            ),
            const Text(
              'Use a clear, straight photo of one printed song. JPEG/PNG, up to 12 MB and 24 megapixels. Chords and alignment need review.',
            ),
            if (working) ...[
              const SizedBox(height: 12),
              const LinearProgressIndicator(),
              const Text(
                'Selecting image / reading text… First Web use downloads the OCR engine. Your image stays on this device.',
              ),
            ],
            if (photo != null) ...[
              const SizedBox(height: 12),
              Image.memory(
                photo!.bytes,
                height: 220,
                fit: BoxFit.contain,
                cacheWidth: 1200,
                errorBuilder: (_, _, _) =>
                    const Text('Photo preview unavailable.'),
              ),
              OutlinedButton(
                onPressed: working
                    ? null
                    : () {
                        try {
                          lyrics.text = photo!.chart;
                          setState(() {
                            reviewed = false;
                            problem = null;
                          });
                        } on FormatException catch (e) {
                          setState(() => problem = e.message);
                        }
                      },
                child: const Text('Replace draft with extracted text'),
              ),
              ExpansionTile(
                title: const Text('Raw recognized text'),
                children: [SelectableText(photo!.rawText)],
              ),
            ],
            const SizedBox(height: 16),
            TextField(
              controller: lyrics,
              minLines: 5,
              maxLines: 10,
              maxLength: 20000,
              style: const TextStyle(fontFamily: 'monospace'),
              decoration: const InputDecoration(
                labelText: 'Lyrics with chords',
                hintText: '[C]Your first lyric [G]line',
                helperText:
                    'Put chords in brackets before their words. Correct OCR mistakes here.',
              ),
            ),
            if (photo != null)
              CheckboxListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text(
                  'I checked the lyrics, chords and their positions against the photo.',
                ),
                value: reviewed,
                onChanged: working
                    ? null
                    : (value) => setState(() => reviewed = value ?? false),
              ),
            if (problem != null)
              Semantics(liveRegion: true, child: Text(problem!)),
          ],
        ),
      ),
    ),
    actions: [
      TextButton(
        onPressed: () => Navigator.pop(context),
        child: const Text('Cancel'),
      ),
      FilledButton(
        onPressed: working ? null : create,
        child: const Text('Create song'),
      ),
    ],
  );
}
