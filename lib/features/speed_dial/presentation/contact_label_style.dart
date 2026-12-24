import 'package:flutter/material.dart';

import 'package:speed_dial/features/speed_dial/domain/contact_label.dart';

extension ContactLabelStyle on ContactLabel {
  IconData get icon => switch (this) {
    ContactLabel.family => Icons.home_rounded,
    ContactLabel.friends => Icons.emoji_people_rounded,
    ContactLabel.work => Icons.work_rounded,
    ContactLabel.emergency => Icons.emergency_rounded,
  };
  Color get color => switch (this) {
    ContactLabel.family => const Color(0xFF43A047),
    ContactLabel.friends => const Color(0xFF1E88E5),
    ContactLabel.work => const Color(0xFF8E24AA),
    ContactLabel.emergency => const Color(0xFFE53935),
  };
}
