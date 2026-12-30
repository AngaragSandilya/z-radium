import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../models/settings.dart';
import '../../state/settings_controller.dart';
import '../theme.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  late final TextEditingController _nickname;

  @override
  void initState() {
    super.initState();
    _nickname = TextEditingController(text: context.read<SettingsController>().value.nickname);
  }

  @override
  void dispose() {
    _nickname.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final controller = context.watch<SettingsController>();
    final settings = controller.value;
    final scheme = Theme.of(context).colorScheme;
    final color = avatarColors[settings.avatarColor % avatarColors.length];

    return Scaffold(
      appBar: AppBar(title: const Text('Profile')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 32),
        children: [
          Center(
            child: CircleAvatar(
              radius: 44,
              backgroundColor: color,
              child: const Icon(Icons.person, size: 48, color: Colors.white),
            ),
          ),
          const SizedBox(height: 24),
          TextField(
            controller: _nickname,
            textCapitalization: TextCapitalization.words,
            maxLength: 30,
            decoration: const InputDecoration(labelText: 'Nickname', border: OutlineInputBorder()),
            onChanged: (value) {
              final trimmed = value.trim();
              if (trimmed.isNotEmpty) controller.update((current) => current.copyWith(nickname: trimmed));
            },
          ),
          const SizedBox(height: 12),
          Text('Icon colour', style: AppText.ui(13, weight: FontWeight.w600, color: scheme.onSurfaceVariant)),
          const SizedBox(height: 10),
          Wrap(
            spacing: 12,
            children: [
              for (var i = 0; i < avatarColors.length; i++)
                Semantics(
                  selected: i == settings.avatarColor,
                  label: 'Colour ${i + 1}',
                  child: InkWell(
                    customBorder: const CircleBorder(),
                    onTap: () => controller.update((current) => current.copyWith(avatarColor: i)),
                    child: Container(
                      width: 44,
                      height: 44,
                      decoration: BoxDecoration(
                        color: avatarColors[i],
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: i == settings.avatarColor ? scheme.onSurface : Colors.transparent,
                          width: 3,
                        ),
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }
}
