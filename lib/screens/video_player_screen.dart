import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:video_player/video_player.dart';
import 'package:movie/models/movie_detail.dart';

class VideoPlayerScreen extends StatefulWidget {
  final MovieDetail movieDetail;
  final int initialEpisodeIndex;

  const VideoPlayerScreen({
    Key? key,
    required this.movieDetail,
    this.initialEpisodeIndex = 0,
  }) : super(key: key);

  @override
  _VideoPlayerScreenState createState() => _VideoPlayerScreenState();
}

class _VideoPlayerScreenState extends State<VideoPlayerScreen> {
  VideoPlayerController? _controller;
  bool _isLoading = true;
  bool _hasError = false;
  String _errorMessage = '';
  int _currentEpisodeIndex = 0;
  bool _showControls = true;
  bool _isPlaying = false;
  bool _isFullScreen = false;
  Timer? _hideControlsTimer;
  double _playbackSpeed = 1.0;

  // Danh sách tốc độ phát có sẵn
  final List<double> _speedOptions = [
    0.25, 0.5, 0.75, 1.0, 1.25, 1.5, 1.75, 2.0
  ];

  @override
  void initState() {
    super.initState();
    _currentEpisodeIndex = widget.initialEpisodeIndex;
    _initializeVideo();

    // Ẩn status bar khi xem video
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);
  }

  @override
  void dispose() {
    _controller?.dispose();
    // Khôi phục status bar và orientation về mặc định
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
    SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);
    super.dispose();
  }

  Future<void> _initializeVideo() async {
    if (widget.movieDetail.episodes.isNotEmpty) {
      final episodeData = widget.movieDetail.episodes[0].serverData[_currentEpisodeIndex];

      // Ưu tiên link m3u8
      String videoUrl = episodeData.linkM3u8;

      if (videoUrl.isNotEmpty) {
        try {
          _controller?.dispose();
          _controller = VideoPlayerController.networkUrl(Uri.parse(videoUrl));

          await _controller!.initialize();

          setState(() {
            _isLoading = false;
            _hasError = false;
          });

          // Tự động phát video
          _controller!.play();
          _isPlaying = true;

          // Đặt tốc độ phát hiện tại
          _controller!.setPlaybackSpeed(_playbackSpeed);

          // Lắng nghe thay đổi trạng thái
          _controller!.addListener(_videoListener);

        } catch (e) {
          setState(() {
            _isLoading = false;
            _hasError = true;
            _errorMessage = 'Không thể phát video: ${e.toString()}';
          });
        }
      } else {
        setState(() {
          _isLoading = false;
          _hasError = true;
          _errorMessage = 'Không tìm thấy link video cho tập này';
        });
      }
    }
  }

  void _toggleFullScreen() async {
    if (_isFullScreen) {
      await SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
      await SystemChrome.setPreferredOrientations(DeviceOrientation.values);
    } else {
      await SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);
      await SystemChrome.setPreferredOrientations([
        DeviceOrientation.landscapeLeft,
        DeviceOrientation.landscapeRight,
      ]);
    }

    setState(() {
      _isFullScreen = !_isFullScreen;
    });
  }

  void _videoListener() {
    if (_controller != null && _controller!.value.isInitialized) {
      final isPlaying = _controller!.value.isPlaying;
      final isCompleted = _controller!.value.position >= _controller!.value.duration;

      if (_isPlaying != isPlaying) {
        setState(() {
          _isPlaying = isPlaying;
        });
      }

      if (isCompleted) {
        // Tránh gọi nhiều lần
        _controller!.removeListener(_videoListener);
        _goToNextEpisode();
      }
    }
  }

  void _goToNextEpisode() {
    final nextIndex = _currentEpisodeIndex + 1;
    if (widget.movieDetail.episodes[0].serverData.length > nextIndex) {
      setState(() {
        _currentEpisodeIndex = nextIndex;
        _isLoading = true;
        _hasError = false;
        _errorMessage = '';
      });
      _initializeVideo();
    } else {
      // Không còn tập nào để phát tiếp
      setState(() {
        _showControls = true;
      });
    }
  }

  void _togglePlayPause() {
    if (_controller != null) {
      if (_controller!.value.isPlaying) {
        _controller!.pause();
      } else {
        _controller!.play();
      }
    }
  }

  void _startHideControlsTimer() {
    _hideControlsTimer?.cancel();
    _hideControlsTimer = Timer(Duration(seconds: 3), () {
      setState(() {
        _showControls = false;
      });
    });
  }

  void _toggleControls() {
    setState(() {
      _showControls = !_showControls;
    });
    if (_showControls) {
      _startHideControlsTimer();
    }
  }

  void _changePlaybackSpeed() {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (BuildContext context) {
        return Container(
          margin: EdgeInsets.only(top: 200),
          padding: EdgeInsets.symmetric(horizontal: 12, vertical: 12),
          decoration: BoxDecoration(color: Colors.black.withOpacity(0.75)),
          child: SafeArea(
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text('Tốc độ phát', style: TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.bold),
                  ),
                  SizedBox(height: 8),
                  ListView.builder(
                    shrinkWrap: true,
                    physics: NeverScrollableScrollPhysics(),
                    itemCount: _speedOptions.length,
                    itemBuilder: (context, index) {
                      final speed = _speedOptions[index];
                      final isSelected = _playbackSpeed == speed;

                      return Center(
                        child: ConstrainedBox(
                          constraints: BoxConstraints(maxWidth: MediaQuery.of(context).size.width * 0.75),
                          child: InkWell(
                            onTap: () {
                              setState(() {
                                _playbackSpeed = speed;
                              });
                              _controller?.setPlaybackSpeed(speed);
                              Navigator.of(context).pop();
                            },
                            borderRadius: BorderRadius.circular(12),
                            child: Container(
                              padding: EdgeInsets.symmetric(vertical: 10, horizontal: 10),
                              margin: EdgeInsets.symmetric(vertical: 4),
                              decoration: BoxDecoration(
                                color: isSelected ? Colors.red[700] : Colors.grey[850],
                                borderRadius: BorderRadius.circular(10),
                              ),
                              child: Row(
                                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                children: [
                                  Text(
                                    '${speed}x',
                                    style: TextStyle(
                                      color: Colors.white,
                                      fontSize: 16,
                                    ),
                                  ),
                                  if (isSelected)
                                    Icon(Icons.check, color: Colors.white, size: 20),
                                ],
                              ),
                            ),
                          ),
                        ),
                      );
                    },
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  String _formatDuration(Duration duration) {
    String twoDigits(int n) => n.toString().padLeft(2, '0');
    String twoDigitMinutes = twoDigits(duration.inMinutes.remainder(60));
    String twoDigitSeconds = twoDigits(duration.inSeconds.remainder(60));
    return '${twoDigits(duration.inHours)}:$twoDigitMinutes:$twoDigitSeconds';
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      body: SafeArea(
        child: Stack(
          children: [
            _buildVideoArea(), //toàn màn hình

            if (_showControls) //Header overlay, chỉ hiện khi = true
              _buildHeader(),
          ],
        ),
      ),
    );
  }

  Widget _buildHeader() {
    return Positioned( //Đặt _buildHeader bên trên màn hình
      top: 0,
      left: 0,
      right: 0,
      child: AnimatedOpacity( //Thêm hiệu ứng mượt mà
        opacity: _showControls ? 1.0 : 0.0,
        duration: Duration(milliseconds: 300),
        child: Container(
          padding: EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          decoration: BoxDecoration(
            gradient: LinearGradient( //Đặt màu nền cho header
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [
                Colors.black.withOpacity(0.7),
                Colors.black.withOpacity(0.3),
                Colors.transparent,
              ],
            ),
          ),
          child: Row(
            children: [
              IconButton(
                icon: Icon(Icons.arrow_back, color: Colors.white, size: 24),
                onPressed: () => Navigator.of(context).pop(),
              ),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      widget.movieDetail.name,
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                        shadows: [
                          Shadow(
                            offset: Offset(1, 1),
                            blurRadius: 3,
                            color: Colors.black.withOpacity(0.5),
                          ),
                        ],
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    if (widget.movieDetail.episodes.isNotEmpty &&
                        widget.movieDetail.episodes[0].serverData.length > 1)
                      Text( //Tập ${_currentEpisodeIndex + 1}:
                        '${widget.movieDetail.episodes[0].serverData[_currentEpisodeIndex].name}',
                        style: TextStyle(
                          color: Colors.white.withOpacity(0.8),
                          fontSize: 12,
                          shadows: [
                            Shadow( //Cho chữ dễ đọc hơn trên màn hình
                              offset: Offset(1, 1),
                              blurRadius: 2,
                              color: Colors.black.withOpacity(0.5),
                            ),
                          ],
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildVideoArea() {
    return GestureDetector(
      onTap: _toggleControls,
      child: Container(
        width: double.infinity,
        height: double.infinity,
        color: Colors.black,
        child: Stack(
          alignment: Alignment.center,
          children: [
            // Video player
            if (_controller != null && _controller!.value.isInitialized)
              Center(
                child: AspectRatio(
                  aspectRatio: _controller!.value.aspectRatio,
                  child: VideoPlayer(_controller!),
                ),
              ),

            if (_isLoading) // Đang tải
              Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  CircularProgressIndicator(color: Colors.red),
                  SizedBox(height: 16),
                  Text(
                    'Đang tải video...',
                    style: TextStyle(color: Colors.white),
                  ),
                ],
              ),

            if (_hasError) // Tin nhắn lỗi
              Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.error_outline, color: Colors.red, size: 48),
                  SizedBox(height: 16),
                  Text(
                    _errorMessage,
                    style: TextStyle(color: Colors.white),
                    textAlign: TextAlign.center,
                  ),
                  SizedBox(height: 16),
                  ElevatedButton(
                    onPressed: _initializeVideo,
                    child: Text('Thử lại'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.red,
                    ),
                  ),
                ],
              ),

            // Video controls overlay
            if (_showControls && _controller != null && _controller!.value.isInitialized)
              _buildVideoControls(),
          ],
        ),
      ),
    );
  }

  Widget _buildVideoControls() {
    return AnimatedOpacity(
      opacity: _showControls ? 1.0 : 0.0,
      duration: Duration(milliseconds: 300),
      child: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient( // Trang trí cho đẹp như header
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              Colors.transparent,
              Colors.transparent,
              Colors.black.withOpacity(0.3),
              Colors.black.withOpacity(0.7),
            ],
          ),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.end,
          children: [
            Expanded(          // Nút play/pause ở giữa màn hình
              child: Center(
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    IconButton(
                      icon: Icon(Icons.replay_10, color: Colors.white, size: 32),
                      onPressed: () {
                        final current = _controller!.value.position;
                        _controller!.seekTo(current - Duration(seconds: 10));
                      },
                    ),
                    SizedBox(width: 20),
                    IconButton(
                      onPressed: _togglePlayPause,
                      icon: Icon(
                        _isPlaying ? Icons.pause_circle_filled : Icons.play_circle_filled,
                        size: 64,
                        color: Colors.white.withOpacity(0.9),
                      ),
                    ),
                    SizedBox(width: 20),
                    IconButton(
                      icon: Icon(Icons.forward_10, color: Colors.white, size: 32),
                      onPressed: () {
                        final current = _controller!.value.position;
                        _controller!.seekTo(current + Duration(seconds: 10));
                      },
                    ),
                  ],
                ),
              ),
            ),
            Container(            // Thanh điều khiển bên dưới
              padding: EdgeInsets.all(16),
              child: Column(
                children: [
                  // Thanh trạng thái
                  VideoProgressIndicator(
                    _controller!,
                    allowScrubbing: true,
                    colors: VideoProgressColors(
                      playedColor: Colors.red,
                      bufferedColor: Colors.grey,
                      backgroundColor: Colors.grey.withOpacity(0.3),
                    ),
                  ),
                  SizedBox(height: 8),
                  Row(        // Điều chỉnh thời gian và các nút điều khiển
                    children: [
                      Padding(
                        padding: const EdgeInsets.only(left: 12.0),
                        child: Row(
                          children: [
                            Text(
                              _formatDuration(_controller!.value.position),
                              style: TextStyle(color: Colors.white, fontSize: 15),
                            ),
                            Text(" / ",
                              style: TextStyle(color: Colors.grey, fontSize: 15),
                            ),
                            Text(
                              _formatDuration(_controller!.value.duration),
                              style: TextStyle(color: Colors.grey, fontSize: 15),
                            ),
                          ],
                        ),
                      ),
                      Spacer(),               // Tạo khoảng cách 2 bên
                      GestureDetector(        // Nút tốc độ phát
                        onTap: _changePlaybackSpeed,
                        child: Icon(Icons.speed, color: Colors.white, size: 24),
                      ),
                      SizedBox(width: 10.0),
                      IconButton(
                        icon: Icon(
                            _isFullScreen ? Icons.fullscreen_exit : Icons.fullscreen,
                            color: Colors.white, size: 24),
                        onPressed: _toggleFullScreen,
                      ),
                    ],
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