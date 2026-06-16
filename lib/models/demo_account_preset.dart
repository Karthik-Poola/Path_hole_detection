import 'package:flutter/material.dart';

class DemoAccountPreset {
  const DemoAccountPreset({
    required this.role,
    required this.label,
    required this.email,
    required this.password,
    required this.name,
    required this.age,
    required this.phone,
    required this.address,
    required this.accent,
    required this.icon,
  });

  final String role;
  final String label;
  final String email;
  final String password;
  final String name;
  final int age;
  final String phone;
  final String address;
  final Color accent;
  final IconData icon;
}

const List<DemoAccountPreset> demoAccountPresets = [
  DemoAccountPreset(
    role: 'user',
    label: 'User',
    email: 'user.demo@potholeguard.app',
    password: 'Demo@123',
    name: 'Demo User',
    age: 24,
    phone: '9876543210',
    address: 'MG Road, Bengaluru',
    accent: Color(0xFF53B7FF),
    icon: Icons.person_rounded,
  ),
  DemoAccountPreset(
    role: 'admin',
    label: 'Admin',
    email: 'admin.demo@potholeguard.app',
    password: 'Demo@123',
    name: 'Demo Admin',
    age: 29,
    phone: '9876501234',
    address: 'Anna Salai, Chennai',
    accent: Color(0xFFFFB347),
    icon: Icons.admin_panel_settings_rounded,
  ),
  DemoAccountPreset(
    role: 'owner',
    label: 'Owner',
    email: 'owner.demo@potholeguard.app',
    password: 'Demo@123',
    name: 'Demo Owner',
    age: 34,
    phone: '9876509876',
    address: 'Banjara Hills, Hyderabad',
    accent: Color(0xFFFF6B6B),
    icon: Icons.shield_rounded,
  ),
];

DemoAccountPreset demoAccountForRole(String role) {
  return demoAccountPresets.firstWhere(
    (preset) => preset.role == role,
    orElse: () => demoAccountPresets.first,
  );
}
