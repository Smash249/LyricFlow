import 'package:get/get.dart';
import 'package:lyric_flow/data/repositories/lyrics_repository.dart';
import 'package:lyric_flow/ui/playback/controllers/playback_controller.dart';

class AppBinding extends Bindings {
  @override
  void dependencies() {
    Get.lazyPut(() => PlaybackController(LyricsRepository()));
  }
}
