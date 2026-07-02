import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:movie/screens/video_player_screen.dart';
import 'package:movie/models/movie.dart';
import 'package:movie/models/movie_detail.dart';
import 'package:movie/services/movie_api_service.dart';
import 'package:movie/widgets/movie_info_chip.dart';
import 'package:movie/widgets/category_chip.dart';
import 'package:movie/controllers/movie_controller.dart';
import 'package:provider/provider.dart';

class MovieDetailScreen extends StatefulWidget {
  final Movie movie;

  const MovieDetailScreen({Key? key, required this.movie}) : super(key: key);

  @override
  _MovieDetailScreenState createState() => _MovieDetailScreenState();
}

class _MovieDetailScreenState extends State<MovieDetailScreen> {
  // Chi tiết phim được tải từ API
  MovieDetail? _movieDetail;

  // Trạng thái đang tải dữ liệu
  bool _isLoading = true;

  // Trạng thái đang lưu vào danh sách xem sau
  bool _isSavingToWatchLater = false;

  //Chuyến đến tập phim
  String? selectedEpisodeUrl;

  @override
  void initState() {
    super.initState();
    // Tải chi tiết phim khi khởi tạo màn hình
    _loadMovieDetail();
  }

  // Phương thức tải chi tiết phim từ API
  Future<void> _loadMovieDetail() async {
    try {
      final detail = await MovieApiService.getMovieDetail(widget.movie.slug);
      setState(() {
        _movieDetail = detail;
        _isLoading = false;
      });
    } catch (e) {
      setState(() {
        _isLoading = false;
      });
      _showErrorDialog('Không thể tải chi tiết phim. Vui lòng thử lại sau.');
    }
  }

  // Hiển thị dialog lỗi
  void _showErrorDialog(String message) {
    showDialog(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          backgroundColor: Color(0xFF1A1A1A),
          title: Text('Lỗi', style: TextStyle(color: Colors.red)),
          content: Text(message, style: TextStyle(color: Colors.white)),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: Text('Đóng', style: TextStyle(color: Colors.red)),
            ),
          ],
        );
      },
    );
  }

  // Hiển thị dialog xem phim
  void _showWatchDialog() {
    if (_movieDetail == null || _movieDetail!.episodes.isEmpty) {
      _showErrorDialog("Không có tập phim nào để xem.");
      return;
    }

    // Kiểm tra có episode data không
    final firstEpisode = _movieDetail!.episodes.first;
    if (firstEpisode.serverData.isEmpty) {
      _showErrorDialog("Không có máy chủ nào khả dụng.");
      return;
    }

    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => VideoPlayerScreen(
          movieDetail: _movieDetail!,
          initialEpisodeIndex: 0,
        ),
      ),
    );
  }

  // Phương thức thêm phim vào danh sách xem sau
  Future<void> _addToWatchLater() async {
    // Hiển thị trạng thái đang lưu
    setState(() {
      _isSavingToWatchLater = true;
    });

    try {
      // Sử dụng MovieController để lưu phim vào danh sách xem sau
      final movieController = Get.find<MovieController>();
      await movieController.addToWatchLater(widget.movie.slug);
      await movieController.loadWatchLater();

      // Hiển thị thông báo thành công
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Row(
            children: [
              Icon(Icons.check_circle, color: Colors.greenAccent),
              SizedBox(width: 10),
              Expanded(
                child: Text(
                  '"${widget.movie.name}" \nđã được thêm vào danh sách xem sau!',
                  style: TextStyle(color: Colors.white, fontSize: 16),
                ),
              ),
            ],
          ),
          backgroundColor: Colors.green[700],
          duration: Duration(seconds: 3),
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(8),
          ),
        ),
      );
    } catch (e) {
      // Hiển thị thông báo lỗi nếu có
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Row(
            children: [
              Icon(Icons.error, color: Colors.red),
              SizedBox(width: 8),
              Expanded(
                child: Text(
                  'Không thể lưu phim vào danh sách xem sau. Vui lòng thử lại.',
                  style: TextStyle(color: Colors.white),
                ),
              ),
            ],
          ),
          backgroundColor: Colors.red[700],
          duration: Duration(seconds: 3),
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(8),
          ),
        ),
      );
    } finally {
      // Ẩn trạng thái đang lưu
      setState(() {
        _isSavingToWatchLater = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: _isLoading
          ? Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            CircularProgressIndicator(color: Colors.red),
            SizedBox(height: 16),
            Text(
              'Đang tải chi tiết phim...',
              style: TextStyle(color: Colors.grey),
            ),
          ],
        ),
      )
          : CustomScrollView(
        slivers: [
          // App bar với poster nền
          _buildSliverAppBar(),

          // Nội dung chi tiết phim
          SliverToBoxAdapter(
            child: _buildMovieContent(),
          ),
        ],
      ),
    );
  }

  // Xây dựng SliverAppBar với nút lưu xem sau
  Widget _buildSliverAppBar() {
    return SliverAppBar(
      expandedHeight: 400,
      pinned: true,
      actions: [
        // Nút thêm vào danh sách xem sau với animation
        Container(
          margin: EdgeInsets.only(right: 8),
          child: _isSavingToWatchLater
              ? Container(
            width: 40,
            height: 40,
            child: Center(
              child: SizedBox(
                width: 20,
                height: 20,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                ),
              ),
            ),
          )
              : IconButton(
            icon: Icon(
              Icons.watch_later_outlined,
              color: Colors.white,
              size: 26,
            ),
            tooltip: 'Thêm vào danh sách xem sau',
            onPressed: _addToWatchLater,
            style: IconButton.styleFrom(
              backgroundColor: Colors.black.withOpacity(0.3),
              shape: CircleBorder(),
            ),
          ),
        ),
      ],
      flexibleSpace: FlexibleSpaceBar(
        title: Text(
          widget.movie.name,
          style: TextStyle(
            fontWeight: FontWeight.bold,
            shadows: [
              Shadow(
                offset: Offset(0, 1),
                blurRadius: 3,
                color: Colors.black54,
              ),
            ],
          ),
        ),
        background: Stack(
          fit: StackFit.expand,
          children: [
            widget.movie.posterUrl.isNotEmpty
                ? Image.network(
              widget.movie.posterUrl,
              fit: BoxFit.cover,
              errorBuilder: (context, error, stackTrace) {
                return Container(
                  color: Color(0xFF2A2A2A),
                  child: Icon(
                    Icons.movie,
                    size: 64,
                    color: Colors.grey,
                  ),
                );
              },
            )
                : Container(
              color: Color(0xFF2A2A2A),
              child: Icon(
                Icons.movie,
                size: 64,
                color: Colors.grey,
              ),
            ),
            Container(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    Colors.transparent,
                    Colors.black.withOpacity(0.7),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildMovieContent() {
    return Padding(
      padding: const EdgeInsets.all(16.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildBasicInfo(),
          SizedBox(height: 16),
          _buildCategoriesSection(),
          SizedBox(height: 16),
          _buildDescriptionSection(),
          SizedBox(height: 16),
          if (_movieDetail != null) ...[
            _buildDetailedInfo(),
            SizedBox(height: 16),
            _buildEpisodesSection(),
          ],
          SizedBox(height: 32),
          _buildWatchButton(),
        ],
      ),
    );
  }

  // Xây dựng thông tin cơ bản
  Widget _buildBasicInfo() {
    return Row(
      children: [
        MovieInfoChip(text: '${widget.movie.year}'),
        SizedBox(width: 10),
        MovieInfoChip(text: '${widget.movie.quality}'),
        SizedBox(width: 10),
        MovieInfoChip(text: '${widget.movie.language}'),
      ],
    );
  }

  // Xây dựng phần thể loại
  Widget _buildCategoriesSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Thể loại',
          style: TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.bold,
            color: Colors.white,
          ),
        ),
        SizedBox(height: 8),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: widget.movie.categories
              .map((category) => CategoryChip(category: category))
              .toList(),
        ),
      ],
    );
  }

  // Xây dựng phần mô tả
  Widget _buildDescriptionSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Mô tả',
          style: TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.bold,
            color: Colors.white,
          ),
        ),
        SizedBox(height: 8),
        Text(
          widget.movie.description.isNotEmpty
              ? widget.movie.description
              : 'Chưa có mô tả cho phim này.',
          style: TextStyle(
            fontSize: 16,
            height: 1.5,
            color: Colors.grey[300],
          ),
        ),
      ],
    );
  }

  // Xây dựng thông tin chi tiết
  Widget _buildDetailedInfo() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (_movieDetail!.director.isNotEmpty) ...[
          Text(
            'Đạo diễn',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
              color: Colors.white,
            ),
          ),
          SizedBox(height: 8),
          Text(
            _movieDetail!.director,
            style: TextStyle(
              fontSize: 16,
              color: Colors.grey[300],
            ),
          ),
          SizedBox(height: 16),
        ],

        if (_movieDetail!.actors.isNotEmpty) ...[
          Text(
            'Diễn viên',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
              color: Colors.white,
            ),
          ),
          SizedBox(height: 8),
          Text(
            _movieDetail!.actors.join(', '),
            style: TextStyle(
              fontSize: 16,
              color: Colors.grey[300],
            ),
          ),
          SizedBox(height: 16),
        ],

        if (_movieDetail!.country.isNotEmpty) ...[
          Text(
            'Quốc gia',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
              color: Colors.white,
            ),
          ),
          SizedBox(height: 8),
          Text(
            _movieDetail!.country,
            style: TextStyle(
              fontSize: 16,
              color: Colors.grey[300],
            ),
          ),
          SizedBox(height: 16),
        ],
      ],
    );
  }

  Widget _buildEpisodesSection() {
    if (_movieDetail == null || _movieDetail!.episodes.isEmpty) {
      return SizedBox.shrink();
    }

    final episodeGroup = _movieDetail!.episodes.first;
    final episodes = episodeGroup.serverData;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Danh sách tập phim (${episodeGroup.serverName})',
          style: TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.bold,
            color: Colors.white,
          ),
        ),
        SizedBox(height: 12),
        GridView.builder(
          shrinkWrap: true,
          physics: NeverScrollableScrollPhysics(),
          itemCount: episodes.length,
          gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: 4, // 4 tập mỗi hàng
            mainAxisSpacing: 8,
            crossAxisSpacing: 8,
            childAspectRatio: 2.2,
          ),
          itemBuilder: (context, index) {
            final episode = episodes[index];
            return ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.grey[900],
                padding: EdgeInsets.symmetric(horizontal: 8),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(8),
                ),
              ),
              onPressed: () {
                print('Xem tập: ${episode.name}');
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (context) => VideoPlayerScreen(
                      movieDetail: _movieDetail!,
                      initialEpisodeIndex: index,
                    ),
                  ),
                );
                print('Xem tập: ${episode.linkM3u8}');
              },
              child: Text(
                episode.name,
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 12,
                  fontWeight: FontWeight.w500,
                ),
                overflow: TextOverflow.ellipsis,
              ),
            );
          },
        ),
      ],
    );
  }

  // Xây dựng nút xem phim
  Widget _buildWatchButton() {
    return Padding(
      padding: const EdgeInsets.only(bottom: 15.0, right: 10.0, left: 10.0),
      child: Container(
        width: double.infinity,
        child: ElevatedButton.icon(
          onPressed: _showWatchDialog,
          icon: Icon(Icons.play_arrow, color: Colors.white, size: 24),
          label: Text(
            'Xem phim',
            style: TextStyle(fontSize: 18, color: Colors.white, fontWeight: FontWeight.bold),
          ),
          style: ElevatedButton.styleFrom(
            backgroundColor: Colors.red,
            foregroundColor: Colors.white,
            padding: EdgeInsets.symmetric(vertical: 16),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
            elevation: 4,
          ),
        ),
      ),
    );
  }
}