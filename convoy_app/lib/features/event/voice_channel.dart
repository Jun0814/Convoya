import 'package:agora_rtc_engine/agora_rtc_engine.dart';

import 'package:convoy_app/core/api/api.dart';

// One muted group channel. Holding the mic publishes, everyone else can hear.
class VoiceChannel {
  RtcEngine? _engine;
  bool _open = true;

  Future<void> join(String eventId) async {
    final data = await Api.post('/api/events/$eventId/voice');
    if (!_open) {
      return;
    }
    final engine = createAgoraRtcEngine();
    await engine.initialize(
      RtcEngineContext(appId: data['appId'] as String),
    );
    if (!_open) {
      await engine.release();
      return;
    }
    await engine.setChannelProfile(
      ChannelProfileType.channelProfileCommunication,
    );
    await engine.enableAudio();
    await engine.setDefaultAudioRouteToSpeakerphone(true);
    await engine.joinChannel(
      token: data['token'] as String,
      channelId: data['channel'] as String,
      uid: (data['uid'] as num).toInt(),
      options: const ChannelMediaOptions(
        clientRoleType: ClientRoleType.clientRoleBroadcaster,
        publishMicrophoneTrack: false,
        autoSubscribeAudio: true,
      ),
    );
    await engine.muteLocalAudioStream(true);
    _engine = engine;
  }

  Future<void> setTalking(bool talking) async {
    final engine = _engine;
    if (engine == null) {
      return;
    }
    await engine.muteLocalAudioStream(!talking);
    await engine.updateChannelMediaOptions(
      ChannelMediaOptions(publishMicrophoneTrack: talking),
    );
  }

  Future<void> leave() async {
    _open = false;
    final engine = _engine;
    _engine = null;
    if (engine == null) {
      return;
    }
    await engine.leaveChannel();
    await engine.release();
  }
}
