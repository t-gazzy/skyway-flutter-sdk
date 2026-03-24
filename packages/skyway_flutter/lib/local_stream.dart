abstract class LocalStream {
  const LocalStream({required this.type});

  final String type;

  Map<String, dynamic> toMap() => <String, dynamic>{'type': type};
}

class LocalAudioStream extends LocalStream {
  const LocalAudioStream() : super(type: 'audio');
}

class LocalVideoStream extends LocalStream {
  const LocalVideoStream() : super(type: 'video');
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
