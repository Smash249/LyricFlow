import 'package:get/get.dart';
import 'package:lyric_flow/app/data/repositories/lyrics_repository.dart';
import 'package:lyric_flow/app/modules/playback/controllers/playback_controller.dart';

class PlaybackBinding extends Bindings {
  @override
  void dependencies() {
    Get.lazyPut<LyricsRepository>(LyricsRepository.new);
    Get.lazyPut(() => PlaybackController(Get.find<LyricsRepository>()));
  }
}
