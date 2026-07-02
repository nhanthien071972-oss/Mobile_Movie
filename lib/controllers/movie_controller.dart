import 'package:get/get.dart';
import 'package:movie/models/movie.dart';
import 'package:movie/models/movie_detail.dart';
import 'package:movie/services/movie_api_service.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:uuid/uuid.dart';

class MovieController extends GetxController {
  // Danh sách phim hiện tại
  final SupabaseClient supabase = Supabase.instance.client;
  final MovieApiService movieApi = MovieApiService();
  List<Movie> _watchLaterMovies = [];
  List<Movie> get watchLaterMovies => _watchLaterMovies;

  List<Movie> _movies = [];
  List<Movie> get movies => _movies;

  // Chi tiết phim hiện tại
  MovieDetail? _currentMovieDetail;
  MovieDetail? get currentMovieDetail => _currentMovieDetail;

  // Trạng thái đang tải dữ liệu
  bool _isLoading = false;
  bool get isLoading => _isLoading;

  // Thông báo lỗi
  String? _errorMessage;
  String? get errorMessage => _errorMessage;

  // Từ khóa tìm kiếm hiện tại
  String _currentSearchKeyword = '';
  String get currentSearchKeyword => _currentSearchKeyword;

  // Phương thức tải danh sách phim mới nhất
  Future<void> loadLatestMovies() async {
    _setLoading(true);
    _clearError();

    try {
      final movies = await MovieApiService.getLatestMovies();
      _movies = movies;
      _currentSearchKeyword = '';
      update();
    } catch (e) {
      _setError('Không thể tải danh sách phim. Vui lòng thử lại sau.');
    } finally {
      _setLoading(false);
    }
  }

  // Phương thức tìm kiếm phim theo từ khóa
  Future<void> searchMovies(String keyword) async {
    if (keyword.trim().isEmpty) {
      await loadLatestMovies();
      return;
    }

    _setLoading(true);
    _clearError();

    try {
      final movies = await MovieApiService.searchMovies(keyword.trim());
      _movies = movies;
      _currentSearchKeyword = keyword.trim();
      update();
    } catch (e) {
      _setError('Không thể tìm kiếm phim. Vui lòng thử lại sau.');
    } finally {
      _setLoading(false);
    }
  }

  // Phương thức tải chi tiết phim
  Future<void> loadMovieDetail(String slug) async {
    _setLoading(true);
    _clearError();

    try {
      final detail = await MovieApiService.getMovieDetail(slug);
      _currentMovieDetail = detail;
      update();
    } catch (e) {
      _setError('Không thể tải chi tiết phim. Vui lòng thử lại sau.');
    } finally {
      _setLoading(false);
    }
  }

  // Phương thức tải phim theo thể loại
  Future<void> loadMoviesByCategory(String categorySlug) async {
    _setLoading(true);
    _clearError();

    try {
      final movies = await MovieApiService.getMoviesByCategory(categorySlug);
      _movies = movies;
      _currentSearchKeyword = '';
      update();
    } catch (e) {
      _setError('Không thể tải phim theo thể loại. Vui lòng thử lại sau.');
    } finally {
      _setLoading(false);
    }
  }

  // Lấy hoặc tạo device ID duy nhất, lưu trong SharedPreferences
  Future<String> _getDeviceId() async {
    final prefs = await SharedPreferences.getInstance();
    String? deviceId = prefs.getString('device_id');
    if (deviceId == null) {
      deviceId = const Uuid().v4(); // tạo UUID mới
      await prefs.setString('device_id', deviceId);
    }
    return deviceId;
  }

  // Hàm tải danh sách Xem Sau từ Supabase, rồi gọi API lấy chi tiết từng phim
  Future<void> loadWatchLater() async {
    _setLoading(true);
    final deviceId = await _getDeviceId();

    try {
      final response = await supabase
          .from('XemSau')
          .select('slug')
          .eq('device_id', deviceId);

      final List<dynamic> data = response;
      final List<Movie> loadedMovies = [];

      for (var row in data) {
        String slug = row['slug'];
        try {
          final detail = await MovieApiService.getMovieDetail(slug);
          if (detail != null) {
            loadedMovies.add(Movie(
              name: detail.name,
              slug: detail.slug,
              posterUrl: detail.posterUrl,
              description: detail.description,
              year: detail.year,
              categories: detail.categories,
              quality: detail.quality,
              language: detail.language,
            ));
          }
        } catch (e) {
          print('Lỗi khi lấy chi tiết phim $slug: $e');
        }
      }

      _watchLaterMovies = loadedMovies;
      update(); // QUAN TRỌNG
    } catch (e) {
      print('Lỗi khi tải danh sách Xem Sau: $e');
      _setError('Không thể tải danh sách xem sau');
    } finally {
      _setLoading(false);
    }
  }


  Future<void> removeFromWatchLater(String slug) async {
    final deviceId = await _getDeviceId();

    try {
      await supabase
          .from('XemSau')
          .delete()
          .eq('device_id', deviceId)
          .eq('slug', slug);

      print('Đã xóa phim $slug khỏi danh sách Xem Sau.');
    } catch (e) {
      print('Lỗi khi xóa khỏi Xem Sau: $e');
      throw e; // Re-throw to handle in UI
    }
  }

  // Method to check if movie is in watch later list
  Future<bool> isInWatchLater(String slug) async {
    final deviceId = await _getDeviceId();

    try {
      final response = await supabase
          .from('XemSau')
          .select()
          .eq('device_id', deviceId)
          .eq('slug', slug);

      return response.isNotEmpty;
    } catch (e) {
      print('Lỗi khi kiểm tra Xem Sau: $e');
      return false;
    }
  }

  // Enhanced addToWatchLater with better error handling
  Future<bool> addToWatchLater(String slug) async {
    final deviceId = await _getDeviceId();

    try {
      // Check if already exists
      final existing = await supabase
          .from('XemSau')
          .select()
          .eq('device_id', deviceId)
          .eq('slug', slug);

      if (existing.isEmpty) {
        await supabase
            .from('XemSau')
            .insert({'device_id': deviceId, 'slug': slug});
        print('Đã lưu phim $slug vào danh sách Xem Sau.');
        return true;
      } else {
        print('Phim $slug đã có trong danh sách Xem Sau.');
        return false; // Already exists
      }
    } catch (e) {
      print('Lỗi khi lưu Xem Sau: $e');
      throw e; // Re-throw to handle in UI
    }
  }

  // Phương thức riêng tư để cập nhật trạng thái loading
  void _setLoading(bool loading) {
    _isLoading = loading;
    update();
  }

  // Phương thức riêng tư để cập nhật thông báo lỗi
  void _setError(String error) {
    _errorMessage = error;
    update();
  }

  // Phương thức riêng tư để xóa thông báo lỗi
  void _clearError() {
    _errorMessage = null;
  }

  // Phương thức làm mới danh sách phim
  Future<void> refreshMovies() async {
    if (_currentSearchKeyword.isNotEmpty) {
      await searchMovies(_currentSearchKeyword);
    } else {
      await loadLatestMovies();
    }
  }
}