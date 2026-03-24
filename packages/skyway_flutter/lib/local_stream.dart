import 'skyway_flutter_platform_interface.dart';

abstract class LocalStream {
  const LocalStream({required this.type, this.streamId = ''});

  final String type;
  final String streamId;

  Map<String, dynamic> toMap() => <String, dynamic>{
    'type': type,
    if (streamId.isNotEmpty) 'streamId': streamId,
  };
}

class LocalAudioStream extends LocalStream {
  const LocalAudioStream() : super(type: 'audio');
}

class LocalVideoStream extends LocalStream {
  const LocalVideoStream() : super(type: 'video');
}

class LocalDataStream extends LocalStream {
  LocalDataStream({String? streamId})
    : super(type: 'data', streamId: streamId ?? _nextStreamId());

  static int _counter = 0;

  static String _nextStreamId() {
    _counter += 1;
    return 'local-data-stream-$_counter';
  }

  Future<bool> write(String data) {
    if (data.isEmpty) {
      return Future<bool>.value(false);
    }
    return SkywayFlutterPlatform.instance.writeDataStream(
      streamId: streamId,
      data: data,
    );
  }
}

abstract class StreamSource<T extends LocalStream> {
  const StreamSource();

  T createStream();
}

class MicrophoneSource extends StreamSource<LocalAudioStream> {
  const MicrophoneSource();

  @override
  LocalAudioStream createStream() => const LocalAudioStream();
}

class CameraSource extends StreamSource<LocalVideoStream> {
  const CameraSource();

  @override
  LocalVideoStream createStream() => const LocalVideoStream();
}
