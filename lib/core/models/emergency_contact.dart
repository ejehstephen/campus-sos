import 'package:flutter/material.dart';

class EmergencyContact {
  const EmergencyContact({
    required this.id,
    required this.title,
    required this.subtitle,
    required this.phoneNumber,
    required this.unitTag,
    required this.icon,
    this.isAvailable24x7 = true,
  });

  final String id;
  final String title;
  final String subtitle;
  final String phoneNumber;
  final String unitTag;
  final IconData icon;
  final bool isAvailable24x7;
}
