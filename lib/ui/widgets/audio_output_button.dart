import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:media_kit/media_kit.dart' show AudioDevice;

import '../../core/audio/kikizik_player_controller.dart';
import '../theme/kikizik_theme.dart';

class AudioOutputButton extends StatelessWidget {
  const AudioOutputButton({super.key, required this.player});

  final KikiZikPlayerController player;
  static const _channel = MethodChannel('kikizik/audio_output');

  @override
  Widget build(BuildContext context) {
    final platform = defaultTargetPlatform;
    if (platform == TargetPlatform.iOS) {
      return const SizedBox(
        width: 40,
        height: 40,
        child: UiKitView(viewType: 'kikizik/airplay'),
      );
    }
    if (platform != TargetPlatform.macOS &&
        platform != TargetPlatform.windows &&
        platform != TargetPlatform.linux) {
      return const SizedBox.shrink();
    }
    return IconButton(
      visualDensity: VisualDensity.compact,
      tooltip: 'Sortie audio',
      icon: Icon(
        platform == TargetPlatform.macOS
            ? Icons.airplay_rounded
            : Icons.speaker_group_outlined,
        color: context.kiki.textSoft,
        size: 20,
      ),
      onPressed: () => showDialog<void>(
        context: context,
        builder: (context) => _AudioOutputDialog(
          player: player,
          openAirPlay: platform == TargetPlatform.macOS
              ? () async {
                  await player.setAudioDevice(AudioDevice.auto());
                  if (await _channel.invokeMethod<bool>('openSoundSettings') !=
                      true) {
                    throw StateError('Sound settings unavailable');
                  }
                }
              : null,
        ),
      ),
    );
  }
}

class _AudioOutputDialog extends StatefulWidget {
  const _AudioOutputDialog({required this.player, this.openAirPlay});

  final KikiZikPlayerController player;
  final Future<void> Function()? openAirPlay;

  @override
  State<_AudioOutputDialog> createState() => _AudioOutputDialogState();
}

class _AudioOutputDialogState extends State<_AudioOutputDialog> {
  bool _busy = false;
  String? _error;

  Future<void> _select(Future<void> Function() action, String error) async {
    if (_busy) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await action();
      if (mounted) Navigator.of(context).pop();
    } catch (_) {
      if (mounted) {
        setState(() {
          _error = error;
          _busy = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final player = widget.player;
    final airPlay = widget.openAirPlay;
    return AlertDialog(
      title: const Text('Sortie audio'),
      content: SizedBox(
        width: 410,
        child: SingleChildScrollView(
          child: ListenableBuilder(
            listenable: player,
            builder: (context, _) {
              final devices = {
                'auto': AudioDevice.auto(),
                for (final device in player.audioDevices)
                  if (device.name != 'auto') device.name: device,
              };
              return Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (airPlay != null)
                    ListTile(
                      leading: const Icon(Icons.airplay_rounded),
                      title: const Text('AirPlay'),
                      subtitle: const Text(
                        'Choisir une enceinte ou une Apple TV dans Son → Sortie.',
                      ),
                      enabled: !_busy,
                      onTap: () => _select(
                        airPlay,
                        'Ouvre Réglages Système → Son → Sortie.',
                      ),
                    ),
                  for (final device in devices.values)
                    ListTile(
                      leading: Icon(
                        device.name == player.audioDevice.name
                            ? Icons.check_circle_outline_rounded
                            : Icons.speaker_outlined,
                      ),
                      title: Text(
                        device.name == 'auto'
                            ? 'Sortie par défaut du système'
                            : device.description.isEmpty
                            ? device.name
                            : device.description,
                      ),
                      selected: device.name == player.audioDevice.name,
                      enabled: !_busy,
                      onTap: () => _select(
                        () => player.setAudioDevice(device),
                        'Impossible de sélectionner cette sortie.',
                      ),
                    ),
                  if (_error case final error?)
                    Padding(
                      padding: const EdgeInsets.all(12),
                      child: Text(
                        error,
                        style: TextStyle(
                          color: Theme.of(context).colorScheme.error,
                        ),
                      ),
                    ),
                ],
              );
            },
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Fermer'),
        ),
      ],
    );
  }
}
