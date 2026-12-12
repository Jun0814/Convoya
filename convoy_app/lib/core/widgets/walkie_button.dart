import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'package:convoy_app/app/app_theme.dart';

enum _Talk { idle, holding, latched }

// Mic that lives on the map. Hold to talk, or tap to leave it open.
class WalkieButton extends StatefulWidget {
  const WalkieButton({super.key, this.onTalk});

  final ValueChanged<bool>? onTalk;

  @override
  State<WalkieButton> createState() => _WalkieButtonState();
}

class _WalkieButtonState extends State<WalkieButton> {
  _Talk _talk = _Talk.idle;

  bool get _live => _talk != _Talk.idle;

  void _set(_Talk next) {
    setState(() => _talk = next);
    widget.onTalk?.call(next != _Talk.idle);
  }

  void _toggle() {
    _set(_talk == _Talk.latched ? _Talk.idle : _Talk.latched);
    HapticFeedback.selectionClick();
  }

  void _holdStart() {
    _set(_Talk.holding);
    HapticFeedback.mediumImpact();
  }

  void _holdEnd() {
    if (_talk != _Talk.holding) {
      return;
    }
    _set(_Talk.idle);
    HapticFeedback.selectionClick();
  }

  @override
  Widget build(BuildContext context) {
    final String caption;
    if (_talk == _Talk.holding) {
      caption = 'Release to stop';
    } else if (_talk == _Talk.latched) {
      caption = 'Tap to stop';
    } else {
      caption = '';
    }

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (_live) ...[
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            decoration: BoxDecoration(
              color: const Color(0xF01C1C1E),
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: const Color(0x33FFFFFF)),
            ),
            child: Text(
              caption,
              style: const TextStyle(
                fontFamily: appFont,
                color: Colors.white,
                fontSize: 13,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          const SizedBox(width: 8),
        ],
        Semantics(
          button: true,
          label: 'Walkie-talkie',
          child: GestureDetector(
            onTap: _toggle,
            onLongPressStart: (_) => _holdStart(),
            onLongPressEnd: (_) => _holdEnd(),
            onLongPressCancel: _holdEnd,
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 120),
              width: _live ? 64 : 56,
              height: _live ? 64 : 56,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: _live ? Colors.white : const Color(0xF01C1C1E),
                border: Border.all(color: Colors.white, width: _live ? 0 : 1.2),
              ),
              child: Icon(
                CupertinoIcons.mic_fill,
                color: _live ? Colors.black : Colors.white,
                size: 26,
              ),
            ),
          ),
        ),
      ],
    );
  }
}
