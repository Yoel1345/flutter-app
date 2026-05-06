import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:http/http.dart' as http;
import 'package:image_picker/image_picker.dart';
import 'package:file_picker/file_picker.dart';
import 'package:video_player/video_player.dart';
import 'package:chewie/chewie.dart';
import 'dart:convert';
import 'dart:io';

// ─── Ganti dengan IP / URL server kamu ────────────────────────────────────
const String baseUrl = 'https://tugas9-production-ea16.up.railway.app';
const String apiUrl = '$baseUrl/api.php';
// ──────────────────────────────────────────────────────────────────────────

// ─── Header User-Agent agar tidak diblokir InfinityFree ───────────────────
const Map<String, String> _headers = {
  'User-Agent':
      'Mozilla/5.0 (Linux; Android 10) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/120.0.0.0 Mobile Safari/537.36',
};
// ──────────────────────────────────────────────────────────────────────────

void main() {
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});
  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Media Gallery',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFF1A1A2E),
          brightness: Brightness.dark,
        ),
        useMaterial3: true,
        scaffoldBackgroundColor: const Color(0xFF0F0F1A),
        appBarTheme: const AppBarTheme(
          backgroundColor: Color(0xFF1A1A2E),
          foregroundColor: Colors.white,
          elevation: 0,
        ),
      ),
      home: const HomePage(),
    );
  }
}

// ─── Model ────────────────────────────────────────────────────────────────────

class VideoItem {
  final int id;
  final String title;
  final String thumbnail;
  final String video;

  VideoItem({
    required this.id,
    required this.title,
    required this.thumbnail,
    required this.video,
  });

  factory VideoItem.fromJson(Map<String, dynamic> json) => VideoItem(
        id: int.tryParse(json['id'].toString()) ?? 0,
        title: json['title'] ?? '',
        thumbnail: json['thumbnail'] ?? '',
        video: json['video'] ?? '',
      );

  String get videoUrl {
    final v = video.trim();
    if (v.startsWith('http://') || v.startsWith('https://')) return v;
    final path = v.startsWith('/') ? v : '/$v';
    return '$baseUrl$path';
  }

  String get thumbnailUrl {
    final t = thumbnail.trim();
    if (t.startsWith('http://') || t.startsWith('https://')) return t;
    final path = t.startsWith('/') ? t : '/$t';
    return '$baseUrl$path';
  }
}

// ─── Halaman Utama ────────────────────────────────────────────────────────────

class HomePage extends StatefulWidget {
  const HomePage({super.key});
  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  List<VideoItem> _items = [];
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _fetchData();
  }

  Future<void> _fetchData() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final res = await http
          .get(Uri.parse('$apiUrl?action=get_video'), headers: _headers)
          .timeout(const Duration(seconds: 15));
      if (res.statusCode == 200) {
        final List list = jsonDecode(res.body);
        setState(() {
          _items = list.map((e) => VideoItem.fromJson(e)).toList();
          _loading = false;
        });
      } else {
        throw Exception('Status ${res.statusCode}');
      }
    } catch (e) {
      setState(() {
        _error = e.toString();
        _loading = false;
      });
    }
  }

  Future<void> _hapus(VideoItem item) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        backgroundColor: const Color(0xFF1A1A2E),
        title: const Text('Hapus Video', style: TextStyle(color: Colors.white)),
        content: Text('Yakin ingin menghapus "${item.title}"?',
            style: const TextStyle(color: Colors.white70)),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Batal')),
          TextButton(
              onPressed: () => Navigator.pop(context, true),
              child: const Text('Hapus',
                  style: TextStyle(color: Colors.redAccent))),
        ],
      ),
    );
    if (confirm != true) return;
    try {
      final res = await http
          .get(Uri.parse('$apiUrl?action=hapus_video&id=${item.id}'),
              headers: _headers)
          .timeout(const Duration(seconds: 15));
      final body = jsonDecode(res.body);
      if (body['success'] == true) {
        _fetchData();
      } else {
        _showSnack(body['message'] ?? 'Gagal menghapus');
      }
    } catch (e) {
      _showSnack('Error: $e');
    }
  }

  void _showSnack(String msg) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
  }

  void _showOptionsPopup(BuildContext context, VideoItem item) {
    showModalBottomSheet(
      context: context,
      backgroundColor: const Color(0xFF1A1A2E),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (_) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 12),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 40,
                height: 4,
                margin: const EdgeInsets.only(bottom: 16),
                decoration: BoxDecoration(
                  color: Colors.white24,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              Padding(
                padding:
                    const EdgeInsets.symmetric(horizontal: 20, vertical: 4),
                child: Text(
                  item.title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(color: Colors.white54, fontSize: 13),
                ),
              ),
              const Divider(color: Colors.white12, height: 20),
              ListTile(
                leading:
                    const Icon(Icons.edit_outlined, color: Color(0xFF6C63FF)),
                title:
                    const Text('Edit', style: TextStyle(color: Colors.white)),
                onTap: () async {
                  Navigator.pop(context);
                  final updated = await Navigator.push<bool>(
                    context,
                    MaterialPageRoute(
                        builder: (_) => EditVideoPage(item: item)),
                  );
                  if (updated == true) _fetchData();
                },
              ),
              ListTile(
                leading:
                    const Icon(Icons.delete_outline, color: Colors.redAccent),
                title: const Text('Hapus',
                    style: TextStyle(color: Colors.redAccent)),
                onTap: () {
                  Navigator.pop(context);
                  _hapus(item);
                },
              ),
              const SizedBox(height: 8),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Media Gallery',
            style: TextStyle(fontWeight: FontWeight.bold, letterSpacing: 1)),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: _fetchData,
            tooltip: 'Refresh',
          ),
        ],
      ),
      body: _buildBody(),
      floatingActionButton: FloatingActionButton(
        onPressed: () async {
          final added = await Navigator.push<bool>(
            context,
            MaterialPageRoute(builder: (_) => const TambahVideoPage()),
          );
          if (added == true) _fetchData();
        },
        backgroundColor: const Color(0xFF6C63FF),
        child: const Icon(Icons.add, color: Colors.white),
      ),
    );
  }

  Widget _buildBody() {
    if (_loading) {
      return const Center(child: CircularProgressIndicator());
    }
    if (_error != null) {
      return Center(
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          const Icon(Icons.wifi_off, size: 64, color: Colors.white30),
          const SizedBox(height: 16),
          Text('Gagal memuat data\n$_error',
              textAlign: TextAlign.center,
              style: const TextStyle(color: Colors.white54)),
          const SizedBox(height: 16),
          ElevatedButton(onPressed: _fetchData, child: const Text('Coba Lagi')),
        ]),
      );
    }
    if (_items.isEmpty) {
      return const Center(
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Icon(Icons.video_library_outlined, size: 80, color: Colors.white24),
          SizedBox(height: 16),
          Text('Belum ada video\nTekan + untuk menambahkan',
              textAlign: TextAlign.center,
              style: TextStyle(color: Colors.white38, fontSize: 16)),
        ]),
      );
    }

    return LayoutBuilder(builder: (context, constraints) {
      final isWide = constraints.maxWidth >= 600;
      final crossCount = isWide ? 2 : 1;
      const padding = 16.0;
      const spacing = 16.0;

      return GridView.builder(
        padding: const EdgeInsets.all(padding),
        gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: crossCount,
          crossAxisSpacing: spacing,
          mainAxisSpacing: spacing,
          childAspectRatio: isWide
              ? (((constraints.maxWidth - padding * 2 - spacing) / 2) /
                  (((constraints.maxWidth - padding * 2 - spacing) / 2) * 0.56 +
                      80))
              : ((constraints.maxWidth - padding * 2) /
                  ((constraints.maxWidth - padding * 2) * 0.56 + 80)),
        ),
        itemCount: _items.length,
        itemBuilder: (context, i) => _VideoCard(
          item: _items[i],
          onDelete: () => _hapus(_items[i]),
          onLongPress: () => _showOptionsPopup(context, _items[i]),
        ),
      );
    });
  }
}

// ─── Card Video ───────────────────────────────────────────────────────────────

class _VideoCard extends StatelessWidget {
  final VideoItem item;
  final VoidCallback onDelete;
  final VoidCallback onLongPress;
  const _VideoCard({
    required this.item,
    required this.onDelete,
    required this.onLongPress,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () => Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => VideoPlayerPage(item: item),
        ),
      ),
      onLongPress: onLongPress,
      child: Card(
        color: const Color(0xFF1A1A2E),
        clipBehavior: Clip.antiAlias,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        elevation: 4,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: Stack(fit: StackFit.expand, children: [
                _ThumbnailImage(url: item.thumbnailUrl),
                Container(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [
                        Colors.transparent,
                        Colors.black.withOpacity(0.5),
                      ],
                    ),
                  ),
                ),
                const Center(
                  child: CircleAvatar(
                    radius: 26,
                    backgroundColor: Colors.black45,
                    child:
                        Icon(Icons.play_arrow, color: Colors.white, size: 32),
                  ),
                ),
                Positioned(
                  top: 6,
                  left: 6,
                  child: Container(
                    decoration: BoxDecoration(
                      color: Colors.black45,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    padding:
                        const EdgeInsets.symmetric(horizontal: 6, vertical: 3),
                    child: const Text(
                      'Tahan untuk opsi',
                      style: TextStyle(color: Colors.white60, fontSize: 9),
                    ),
                  ),
                ),
              ]),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
              child: Text(
                item.title,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                    color: Colors.white,
                    fontSize: 13,
                    fontWeight: FontWeight.w600),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ─── Thumbnail dengan fallback ────────────────────────────────────────────────

class _ThumbnailImage extends StatelessWidget {
  final String url;
  const _ThumbnailImage({required this.url});

  @override
  Widget build(BuildContext context) {
    if (url.isEmpty) {
      return Container(
          color: Colors.grey[850],
          child: const Icon(Icons.image_not_supported,
              color: Colors.white24, size: 40));
    }
    return Image.network(
      url,
      fit: BoxFit.cover,
      headers: _headers,
      loadingBuilder: (_, child, progress) => progress == null
          ? child
          : Container(
              color: Colors.grey[900],
              child: const Center(
                  child: CircularProgressIndicator(strokeWidth: 2))),
      errorBuilder: (_, __, ___) => Container(
        color: Colors.grey[850],
        child: const Icon(Icons.broken_image, color: Colors.white24, size: 40),
      ),
    );
  }
}

// ─── Halaman Player Video ─────────────────────────────────────────────────────

class VideoPlayerPage extends StatefulWidget {
  final VideoItem item;
  const VideoPlayerPage({super.key, required this.item});
  @override
  State<VideoPlayerPage> createState() => _VideoPlayerPageState();
}

class _VideoPlayerPageState extends State<VideoPlayerPage> {
  late VideoPlayerController _vpController;
  ChewieController? _chewieController;
  bool _initialized = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _initPlayer();
  }

  Future<void> _initPlayer() async {
    try {
      final url = widget.item.videoUrl;
      debugPrint('▶ Memutar video dari: $url');

      _vpController = VideoPlayerController.networkUrl(
        Uri.parse(url),
        httpHeaders: _headers,
      );
      await _vpController.initialize();

      _chewieController = ChewieController(
        videoPlayerController: _vpController,
        autoPlay: true,
        looping: false,
        allowFullScreen: true,
        allowMuting: true,
        showControls: true,
        placeholder: Container(color: Colors.black),
        errorBuilder: (context, errorMessage) => Center(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Text(
              'Gagal memuat video:\n$errorMessage',
              textAlign: TextAlign.center,
              style: const TextStyle(color: Colors.white70),
            ),
          ),
        ),
      );

      if (mounted) setState(() => _initialized = true);
    } catch (e) {
      if (mounted) setState(() => _error = e.toString());
    }
  }

  @override
  void dispose() {
    _chewieController?.dispose();
    _vpController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: Colors.black,
        foregroundColor: Colors.white,
        title: Text(widget.item.title,
            maxLines: 1, overflow: TextOverflow.ellipsis),
        centerTitle: true,
      ),
      body: Column(children: [
        LayoutBuilder(builder: (context, constraints) {
          final h = (constraints.maxWidth * 9 / 16)
              .clamp(0.0, MediaQuery.of(context).size.height * 0.55);
          return SizedBox(
            width: double.infinity,
            height: h,
            child: _buildPlayer(),
          );
        }),
        Expanded(
          child: Container(
            width: double.infinity,
            padding: const EdgeInsets.all(16),
            color: const Color(0xFF0F0F1A),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(widget.item.title,
                    style: const TextStyle(
                        color: Colors.white,
                        fontSize: 18,
                        fontWeight: FontWeight.bold)),
                const SizedBox(height: 8),
                Text(
                  widget.item.videoUrl,
                  style: const TextStyle(color: Colors.white38, fontSize: 12),
                ),
              ],
            ),
          ),
        ),
      ]),
    );
  }

  Widget _buildPlayer() {
    if (_error != null) {
      return Container(
        color: Colors.black,
        child: Center(
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(Icons.error_outline,
                    color: Colors.redAccent, size: 48),
                const SizedBox(height: 12),
                const Text('Gagal memuat video',
                    style: TextStyle(
                        color: Colors.white,
                        fontSize: 16,
                        fontWeight: FontWeight.bold)),
                const SizedBox(height: 8),
                Text(_error!,
                    textAlign: TextAlign.center,
                    style:
                        const TextStyle(color: Colors.white54, fontSize: 12)),
                const SizedBox(height: 16),
                ElevatedButton.icon(
                  onPressed: () {
                    setState(() {
                      _initialized = false;
                      _error = null;
                    });
                    _initPlayer();
                  },
                  icon: const Icon(Icons.refresh),
                  label: const Text('Coba Lagi'),
                  style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF6C63FF)),
                ),
              ],
            ),
          ),
        ),
      );
    }

    if (!_initialized) {
      return Container(
        color: Colors.black,
        child: const Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              CircularProgressIndicator(color: Color(0xFF6C63FF)),
              SizedBox(height: 12),
              Text('Memuat video...',
                  style: TextStyle(color: Colors.white54, fontSize: 13)),
            ],
          ),
        ),
      );
    }

    return Chewie(controller: _chewieController!);
  }
}

// ─── Halaman Tambah Video ─────────────────────────────────────────────────────

class TambahVideoPage extends StatefulWidget {
  const TambahVideoPage({super.key});
  @override
  State<TambahVideoPage> createState() => _TambahVideoPageState();
}

class _TambahVideoPageState extends State<TambahVideoPage> {
  final _formKey = GlobalKey<FormState>();
  final _titleCtrl = TextEditingController();

  XFile? _pickedThumbnail;
  PlatformFile? _pickedVideo;
  bool _saving = false;

  Future<void> _pickThumbnail() async {
    final picker = ImagePicker();
    final file =
        await picker.pickImage(source: ImageSource.gallery, imageQuality: 85);
    if (file != null) setState(() => _pickedThumbnail = file);
  }

  Future<void> _pickVideo() async {
    final result = await FilePicker.platform.pickFiles(
      type: FileType.video,
      withData: kIsWeb,
    );
    if (result != null && result.files.isNotEmpty) {
      setState(() => _pickedVideo = result.files.first);
    }
  }

  Future<void> _simpan() async {
    if (!_formKey.currentState!.validate()) return;
    if (_pickedThumbnail == null) {
      _showError('Pilih thumbnail terlebih dahulu');
      return;
    }
    if (_pickedVideo == null) {
      _showError('Pilih video terlebih dahulu');
      return;
    }

    setState(() => _saving = true);

    try {
      final uri = Uri.parse('$apiUrl?action=tambah_video');
      final request = http.MultipartRequest('POST', uri);
      request.headers.addAll(_headers); // ← User-Agent header

      request.fields['title'] = _titleCtrl.text.trim();

      if (kIsWeb) {
        final bytes = await _pickedThumbnail!.readAsBytes();
        request.files.add(http.MultipartFile.fromBytes('thumbnail', bytes,
            filename: _pickedThumbnail!.name));
      } else {
        request.files.add(await http.MultipartFile.fromPath(
            'thumbnail', _pickedThumbnail!.path));
      }

      if (kIsWeb && _pickedVideo!.bytes != null) {
        request.files.add(http.MultipartFile.fromBytes(
            'video', _pickedVideo!.bytes!,
            filename: _pickedVideo!.name));
      } else if (!kIsWeb && _pickedVideo!.path != null) {
        request.files.add(
            await http.MultipartFile.fromPath('video', _pickedVideo!.path!));
      }

      final streamed =
          await request.send().timeout(const Duration(seconds: 120));
      final res = await http.Response.fromStream(streamed);
      final body = jsonDecode(res.body);

      if (body['success'] == true) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(content: Text('Video berhasil disimpan!')));
          Navigator.pop(context, true);
        }
      } else {
        _showError(body['message'] ?? 'Gagal menyimpan');
      }
    } catch (e) {
      _showError('Error: $e');
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  void _showError(String msg) {
    ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(msg), backgroundColor: Colors.red));
  }

  @override
  void dispose() {
    _titleCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Tambah Video'),
        leading: IconButton(
            icon: const Icon(Icons.arrow_back),
            onPressed: () => Navigator.pop(context)),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Form(
          key: _formKey,
          child:
              Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            _label('Title'),
            const SizedBox(height: 8),
            TextFormField(
              controller: _titleCtrl,
              style: const TextStyle(color: Colors.white),
              decoration: _inputDecor('Masukkan judul video'),
              validator: (v) =>
                  (v == null || v.trim().isEmpty) ? 'Title wajib diisi' : null,
            ),
            const SizedBox(height: 24),
            _label('Thumbnail'),
            const SizedBox(height: 8),
            GestureDetector(
              onTap: _pickThumbnail,
              child: Container(
                width: double.infinity,
                height: 180,
                decoration: BoxDecoration(
                  color: const Color(0xFF1A1A2E),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: _pickedThumbnail != null
                        ? const Color(0xFF6C63FF)
                        : Colors.white24,
                    width: _pickedThumbnail != null ? 2 : 1,
                  ),
                ),
                child: _pickedThumbnail != null
                    ? ClipRRect(
                        borderRadius: BorderRadius.circular(11),
                        child: kIsWeb
                            ? Image.network(_pickedThumbnail!.path,
                                fit: BoxFit.cover)
                            : Image.file(File(_pickedThumbnail!.path),
                                fit: BoxFit.cover),
                      )
                    : const Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(Icons.add_photo_alternate_outlined,
                              size: 48, color: Colors.white30),
                          SizedBox(height: 10),
                          Text('Tap untuk pilih thumbnail',
                              style: TextStyle(
                                  color: Colors.white54, fontSize: 14)),
                          SizedBox(height: 4),
                          Text('JPG, PNG, WEBP',
                              style: TextStyle(
                                  color: Colors.white30, fontSize: 11)),
                        ],
                      ),
              ),
            ),
            if (_pickedThumbnail != null) ...[
              const SizedBox(height: 6),
              Row(children: [
                const Icon(Icons.check_circle,
                    color: Colors.greenAccent, size: 14),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(_pickedThumbnail!.name,
                      style:
                          const TextStyle(color: Colors.white54, fontSize: 12),
                      overflow: TextOverflow.ellipsis),
                ),
                GestureDetector(
                  onTap: () => setState(() => _pickedThumbnail = null),
                  child:
                      const Icon(Icons.close, color: Colors.white38, size: 16),
                ),
              ]),
            ],
            const SizedBox(height: 24),
            _label('Video'),
            const SizedBox(height: 8),
            GestureDetector(
              onTap: _pickVideo,
              child: Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(vertical: 24),
                decoration: BoxDecoration(
                  color: const Color(0xFF1A1A2E),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: _pickedVideo != null
                        ? const Color(0xFF6C63FF)
                        : Colors.white24,
                    width: _pickedVideo != null ? 2 : 1,
                  ),
                ),
                child: _pickedVideo != null
                    ? Column(children: [
                        const Icon(Icons.video_file,
                            size: 48, color: Color(0xFF6C63FF)),
                        const SizedBox(height: 10),
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 16),
                          child: Text(_pickedVideo!.name,
                              textAlign: TextAlign.center,
                              style: const TextStyle(
                                  color: Colors.white70, fontSize: 13),
                              overflow: TextOverflow.ellipsis,
                              maxLines: 2),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          _pickedVideo!.size > 0
                              ? '${(_pickedVideo!.size / (1024 * 1024)).toStringAsFixed(1)} MB'
                              : '',
                          style: const TextStyle(
                              color: Colors.white38, fontSize: 11),
                        ),
                      ])
                    : const Column(children: [
                        Icon(Icons.video_call_outlined,
                            size: 48, color: Colors.white30),
                        SizedBox(height: 10),
                        Text('Tap untuk pilih video',
                            style:
                                TextStyle(color: Colors.white54, fontSize: 14)),
                        SizedBox(height: 4),
                        Text('MP4, MKV, AVI, MOV, WEBM',
                            style:
                                TextStyle(color: Colors.white30, fontSize: 11)),
                      ]),
              ),
            ),
            if (_pickedVideo != null) ...[
              const SizedBox(height: 6),
              GestureDetector(
                onTap: () => setState(() => _pickedVideo = null),
                child: const Row(children: [
                  Icon(Icons.close, color: Colors.white38, size: 14),
                  SizedBox(width: 4),
                  Text('Hapus pilihan',
                      style: TextStyle(color: Colors.white38, fontSize: 12)),
                ]),
              ),
            ],
            const SizedBox(height: 36),
            SizedBox(
              width: double.infinity,
              height: 52,
              child: ElevatedButton(
                onPressed: _saving ? null : _simpan,
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF6C63FF),
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12)),
                ),
                child: _saving
                    ? const SizedBox(
                        width: 24,
                        height: 24,
                        child: CircularProgressIndicator(
                            color: Colors.white, strokeWidth: 2))
                    : const Text('Simpan',
                        style: TextStyle(
                            fontSize: 16, fontWeight: FontWeight.bold)),
              ),
            ),
            const SizedBox(height: 20),
          ]),
        ),
      ),
    );
  }

  Widget _label(String text) => Text(text,
      style: const TextStyle(
          color: Colors.white70, fontWeight: FontWeight.w600, fontSize: 14));

  InputDecoration _inputDecor(String hint) => InputDecoration(
        hintText: hint,
        hintStyle: const TextStyle(color: Colors.white24),
        filled: true,
        fillColor: const Color(0xFF1A1A2E),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: Colors.white24),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: Colors.white24),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: Color(0xFF6C63FF), width: 2),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: Colors.redAccent),
        ),
      );
}

// ─── Halaman Edit Video ───────────────────────────────────────────────────────

class EditVideoPage extends StatefulWidget {
  final VideoItem item;
  const EditVideoPage({super.key, required this.item});
  @override
  State<EditVideoPage> createState() => _EditVideoPageState();
}

class _EditVideoPageState extends State<EditVideoPage> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _titleCtrl;

  XFile? _pickedThumbnail;
  PlatformFile? _pickedVideo;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _titleCtrl = TextEditingController(text: widget.item.title);
  }

  Future<void> _pickThumbnail() async {
    final picker = ImagePicker();
    final file =
        await picker.pickImage(source: ImageSource.gallery, imageQuality: 85);
    if (file != null) setState(() => _pickedThumbnail = file);
  }

  Future<void> _pickVideo() async {
    final result = await FilePicker.platform.pickFiles(
      type: FileType.video,
      withData: kIsWeb,
    );
    if (result != null && result.files.isNotEmpty) {
      setState(() => _pickedVideo = result.files.first);
    }
  }

  Future<void> _simpan() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _saving = true);

    try {
      final uri = Uri.parse('$apiUrl?action=edit_video');
      final request = http.MultipartRequest('POST', uri);
      request.headers.addAll(_headers); // ← User-Agent header

      request.fields['id'] = widget.item.id.toString();
      request.fields['title'] = _titleCtrl.text.trim();

      if (_pickedThumbnail != null) {
        if (kIsWeb) {
          final bytes = await _pickedThumbnail!.readAsBytes();
          request.files.add(http.MultipartFile.fromBytes('thumbnail', bytes,
              filename: _pickedThumbnail!.name));
        } else {
          request.files.add(await http.MultipartFile.fromPath(
              'thumbnail', _pickedThumbnail!.path));
        }
      } else {
        request.fields['thumbnail_url'] = widget.item.thumbnail;
      }

      if (_pickedVideo != null) {
        if (kIsWeb && _pickedVideo!.bytes != null) {
          request.files.add(http.MultipartFile.fromBytes(
              'video', _pickedVideo!.bytes!,
              filename: _pickedVideo!.name));
        } else if (!kIsWeb && _pickedVideo!.path != null) {
          request.files.add(
              await http.MultipartFile.fromPath('video', _pickedVideo!.path!));
        }
      } else {
        request.fields['video_url'] = widget.item.video;
      }

      final streamed =
          await request.send().timeout(const Duration(seconds: 120));
      final res = await http.Response.fromStream(streamed);
      final body = jsonDecode(res.body);

      if (body['success'] == true) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(content: Text('Video berhasil diupdate!')));
          Navigator.pop(context, true);
        }
      } else {
        _showError(body['message'] ?? 'Gagal mengupdate');
      }
    } catch (e) {
      _showError('Error: $e');
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  void _showError(String msg) {
    ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(msg), backgroundColor: Colors.red));
  }

  @override
  void dispose() {
    _titleCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Edit Video'),
        leading: IconButton(
            icon: const Icon(Icons.arrow_back),
            onPressed: () => Navigator.pop(context)),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Form(
          key: _formKey,
          child:
              Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            _label('Title'),
            const SizedBox(height: 8),
            TextFormField(
              controller: _titleCtrl,
              style: const TextStyle(color: Colors.white),
              decoration: _inputDecor('Masukkan judul video'),
              validator: (v) =>
                  (v == null || v.trim().isEmpty) ? 'Title wajib diisi' : null,
            ),
            const SizedBox(height: 24),
            _label('Thumbnail'),
            const SizedBox(height: 4),
            const Text('Kosongkan jika tidak ingin mengubah thumbnail',
                style: TextStyle(color: Colors.white30, fontSize: 11)),
            const SizedBox(height: 8),
            GestureDetector(
              onTap: _pickThumbnail,
              child: Container(
                width: double.infinity,
                height: 180,
                decoration: BoxDecoration(
                  color: const Color(0xFF1A1A2E),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: _pickedThumbnail != null
                        ? const Color(0xFF6C63FF)
                        : Colors.white24,
                    width: _pickedThumbnail != null ? 2 : 1,
                  ),
                ),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(11),
                  child: _pickedThumbnail != null
                      ? (kIsWeb
                          ? Image.network(_pickedThumbnail!.path,
                              fit: BoxFit.cover)
                          : Image.file(File(_pickedThumbnail!.path),
                              fit: BoxFit.cover))
                      : Stack(fit: StackFit.expand, children: [
                          _ThumbnailImage(url: widget.item.thumbnailUrl),
                          Container(
                            color: Colors.black45,
                            child: const Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Icon(Icons.edit,
                                    size: 36, color: Colors.white70),
                                SizedBox(height: 8),
                                Text('Tap untuk ganti thumbnail',
                                    style: TextStyle(
                                        color: Colors.white70, fontSize: 13)),
                              ],
                            ),
                          ),
                        ]),
                ),
              ),
            ),
            if (_pickedThumbnail != null) ...[
              const SizedBox(height: 6),
              Row(children: [
                const Icon(Icons.check_circle,
                    color: Colors.greenAccent, size: 14),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(_pickedThumbnail!.name,
                      style:
                          const TextStyle(color: Colors.white54, fontSize: 12),
                      overflow: TextOverflow.ellipsis),
                ),
                GestureDetector(
                  onTap: () => setState(() => _pickedThumbnail = null),
                  child:
                      const Icon(Icons.close, color: Colors.white38, size: 16),
                ),
              ]),
            ],
            const SizedBox(height: 24),
            _label('Video'),
            const SizedBox(height: 4),
            const Text('Kosongkan jika tidak ingin mengubah video',
                style: TextStyle(color: Colors.white30, fontSize: 11)),
            const SizedBox(height: 8),
            GestureDetector(
              onTap: _pickVideo,
              child: Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(vertical: 24),
                decoration: BoxDecoration(
                  color: const Color(0xFF1A1A2E),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: _pickedVideo != null
                        ? const Color(0xFF6C63FF)
                        : Colors.white24,
                    width: _pickedVideo != null ? 2 : 1,
                  ),
                ),
                child: _pickedVideo != null
                    ? Column(children: [
                        const Icon(Icons.video_file,
                            size: 48, color: Color(0xFF6C63FF)),
                        const SizedBox(height: 10),
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 16),
                          child: Text(_pickedVideo!.name,
                              textAlign: TextAlign.center,
                              style: const TextStyle(
                                  color: Colors.white70, fontSize: 13),
                              overflow: TextOverflow.ellipsis,
                              maxLines: 2),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          _pickedVideo!.size > 0
                              ? '${(_pickedVideo!.size / (1024 * 1024)).toStringAsFixed(1)} MB'
                              : '',
                          style: const TextStyle(
                              color: Colors.white38, fontSize: 11),
                        ),
                      ])
                    : Column(children: [
                        const Icon(Icons.video_library_outlined,
                            size: 48, color: Colors.white30),
                        const SizedBox(height: 10),
                        const Text('Tap untuk ganti video',
                            style:
                                TextStyle(color: Colors.white54, fontSize: 14)),
                        const SizedBox(height: 4),
                        Text(
                          widget.item.video.split('/').last,
                          style: const TextStyle(
                              color: Colors.white30, fontSize: 11),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ]),
              ),
            ),
            if (_pickedVideo != null) ...[
              const SizedBox(height: 6),
              GestureDetector(
                onTap: () => setState(() => _pickedVideo = null),
                child: const Row(children: [
                  Icon(Icons.close, color: Colors.white38, size: 14),
                  SizedBox(width: 4),
                  Text('Batal ganti video',
                      style: TextStyle(color: Colors.white38, fontSize: 12)),
                ]),
              ),
            ],
            const SizedBox(height: 36),
            SizedBox(
              width: double.infinity,
              height: 52,
              child: ElevatedButton(
                onPressed: _saving ? null : _simpan,
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF6C63FF),
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12)),
                ),
                child: _saving
                    ? const SizedBox(
                        width: 24,
                        height: 24,
                        child: CircularProgressIndicator(
                            color: Colors.white, strokeWidth: 2))
                    : const Text('Simpan',
                        style: TextStyle(
                            fontSize: 16, fontWeight: FontWeight.bold)),
              ),
            ),
            const SizedBox(height: 20),
          ]),
        ),
      ),
    );
  }

  Widget _label(String text) => Text(text,
      style: const TextStyle(
          color: Colors.white70, fontWeight: FontWeight.w600, fontSize: 14));

  InputDecoration _inputDecor(String hint) => InputDecoration(
        hintText: hint,
        hintStyle: const TextStyle(color: Colors.white24),
        filled: true,
        fillColor: const Color(0xFF1A1A2E),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: Colors.white24),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: Colors.white24),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: Color(0xFF6C63FF), width: 2),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: Colors.redAccent),
        ),
      );
}
