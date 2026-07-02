import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:movie/controllers/movie_controller.dart';
import 'package:movie/screens/movie_detail_screen.dart';

class WatchLaterScreen extends StatefulWidget {
  @override
  _WatchLaterScreenState createState() => _WatchLaterScreenState();
}

class _WatchLaterScreenState extends State<WatchLaterScreen> {
  late MovieController movieController;

  @override
  void initState() {
    super.initState();
    movieController = Get.put(MovieController());
  }

  @override
  Widget build(BuildContext context) {
    final movieController = Get.find<MovieController>();

    return Scaffold(
      appBar: AppBar(
        title: Text('Danh Sách Xem Sau'),
      ),
      body: FutureBuilder(
        future: movieController.loadWatchLater(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return Center(child: CircularProgressIndicator());
          }

          if (movieController.watchLaterMovies.isEmpty) {
            return Center(child: Text("Chưa có phim nào trong danh sách xem sau."));
          }

          return GridView.extent(
            maxCrossAxisExtent: 300,
            mainAxisSpacing: 8,
            crossAxisSpacing: 8,
            padding: EdgeInsets.all(10),
            childAspectRatio: 0.65,
            children: movieController.watchLaterMovies.map((movie) {
              return GestureDetector(
                onTap: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (context) => MovieDetailScreen(movie: movie),
                    ),
                  );
                },
                child: Card(
                  elevation: 4,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: Stack(
                          children: [
                            // ẢNH hoặc placeholder
                            Positioned.fill(
                              child: movie.posterUrl != null
                                  ? Image.network(
                                movie.posterUrl!,
                                fit: BoxFit.cover,
                                width: double.infinity,
                              )
                                  : Container(
                                color: Colors.grey[300],
                                child: Center(child: Text("Không có ảnh")),
                              ),
                            ),

                            // NÚT XOÁ ở góc phải trên
                            Positioned(
                              top: 2,
                              right: 2,
                              child: IconButton(
                                icon: Icon(Icons.delete, color: Colors.red),
                                onPressed: () async {
                                  final shouldDelete = await showDialog<bool>(
                                    context: context,
                                    builder: (context) {
                                      return AlertDialog(
                                        backgroundColor: Colors.blueGrey[900],
                                        title: Text(
                                          'Xác nhận xóa?',
                                          style: TextStyle(
                                            color: Colors.redAccent,
                                            fontWeight: FontWeight.bold,
                                          ),
                                        ),
                                        content: Text(
                                          'Bạn có chắc chắn muốn xóa phim\n"${movie.name}"\nra khỏi danh sách xem sau không?',
                                          style: TextStyle(color: Colors.white),
                                        ),
                                        actions: [
                                          TextButton(
                                            onPressed: () => Navigator.pop(context, false),
                                            child: Text('Hủy', style: TextStyle(color: Colors.red)),
                                          ),
                                          TextButton(
                                            onPressed: () => Navigator.pop(context, true),
                                            child: Text('Xóa', style: TextStyle(color: Colors.grey)),
                                          ),
                                        ],
                                      );
                                    },
                                  );

                                  if (shouldDelete == true) {
                                    try {
                                      setState(() {
                                        movieController.removeFromWatchLater(movie.slug);
                                      });
                                      ScaffoldMessenger.of(context).showSnackBar(
                                        SnackBar(
                                          content: Text('Đã xóa "${movie.name}" khỏi danh sách!'),
                                          backgroundColor: Colors.green,
                                        ),
                                      );
                                    } catch (e) {
                                      ScaffoldMessenger.of(context).showSnackBar(
                                        SnackBar(
                                          content: Text('Lỗi khi xóa phim: $e'),
                                          backgroundColor: Colors.red,
                                        ),
                                      );
                                    }
                                  }
                                },
                              ),
                            ),
                          ],
                        ),
                      ),

                      Padding(
                        padding: const EdgeInsets.all(8.0),
                        child: Text(
                          movie.name ?? "Không rõ tiêu đề",
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(fontWeight: FontWeight.bold),
                        ),
                      ),
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 8.0),
                        child: Text(
                          "Năm: ${movie.year ?? 'N/A'}",
                          style: TextStyle(fontSize: 12, color: Colors.grey[600]),
                        ),
                      ),
                    ],
                  ),
                ),
              );
            }).toList(),
          );
        },
      ),
    );
  }
}
