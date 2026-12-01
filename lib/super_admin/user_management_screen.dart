import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../models/platform_user.dart';
import '../models/user_role.dart';
import '../state/app_state.dart';
import '../user/widgets/cover_image.dart';
import 'admin_widgets.dart';
import '../theme/app_colors.dart';

class UserManagementScreen extends StatefulWidget {
  const UserManagementScreen({super.key});

  @override
  State<UserManagementScreen> createState() => _UserManagementScreenState();
}

class _UserManagementScreenState extends State<UserManagementScreen> {
  String _query = '';
  UserRole? _roleFilter;

  Color _roleColor(UserRole r) => switch (r) {
        UserRole.admin => Colors.amber,
        UserRole.moderator => Color(0xFF0288D1),
        UserRole.user => AppColors.textMuted,
      };

  Widget _statusChip(PlatformUser u) {
    if (u.isBanned) return const Text('BANNED', style: TextStyle(color: Color(0xFFE53935), fontSize: 11, fontWeight: FontWeight.bold));
    if (u.isSuspended) return const Text('SUSPENDED', style: TextStyle(color: Color(0xFFEF6C00), fontSize: 11, fontWeight: FontWeight.bold));
    return const Text('ACTIVE', style: TextStyle(color: adminGreen, fontSize: 11, fontWeight: FontWeight.bold));
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final q = _query.toLowerCase();
    final users = state.platformUsers.where((u) {
      final matchQ = q.isEmpty || u.name.toLowerCase().contains(q) || u.email.toLowerCase().contains(q);
      return matchQ && (_roleFilter == null || u.role == _roleFilter);
    }).toList();

    return AdminPage(
      title: 'Platform Users (${state.platformUsers.length})',
      onRefresh: state.loadAdminData,
      children: [
        Row(
          children: [
            Expanded(child: AdminSearchField(hint: 'Search name or email', onChanged: (v) => setState(() => _query = v))),
            const SizedBox(width: 12),
            DropdownButton<UserRole?>(
              value: _roleFilter,
              dropdownColor: adminCardColor,
              items: [
                const DropdownMenuItem(value: null, child: Text('All roles')),
                ...UserRole.values.map((r) => DropdownMenuItem(value: r, child: Text(r.label))),
              ],
              onChanged: (v) => setState(() => _roleFilter = v),
            ),
          ],
        ),
        const SizedBox(height: 12),
        if (users.isEmpty)
          const Padding(padding: EdgeInsets.all(32), child: Center(child: Text('No users match.', style: TextStyle(color: AppColors.textMuted)))),
        ...users.map((u) {
          final isSelf = u.id == state.account?.id;
          return Card(
            color: adminCardColor,
            child: ListTile(
              onTap: () => _showUser(context, u.id),
              leading: CoverImage(u.avatarUrl, width: 42, height: 42, circle: true, placeholderIcon: Icons.person),
              title: Text(isSelf ? '${u.name} (you)' : u.name, style: TextStyle(decoration: u.isBanned ? TextDecoration.lineThrough : null)),
              subtitle: Text('${u.email}\nJoined ${u.joinedDate} • ${u.totalStreams} streams', maxLines: 2, overflow: TextOverflow.ellipsis),
              isThreeLine: true,
              trailing: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(u.role.label, style: TextStyle(color: _roleColor(u.role), fontWeight: FontWeight.bold)),
                  const SizedBox(height: 4),
                  _statusChip(u),
                ],
              ),
            ),
          );
        }),
      ],
    );
  }

  void _showUser(BuildContext context, String userId) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.surface,
      builder: (ctx) {
        final state = ctx.watch<AppState>();
        final matches = state.platformUsers.where((u) => u.id == userId);
        if (matches.isEmpty) return const SizedBox(height: 120, child: Center(child: Text('User removed')));
        final u = matches.first;
        final isSelf = u.id == state.account?.id;

        return SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    CoverImage(u.avatarUrl, width: 56, height: 56, circle: true, placeholderIcon: Icons.person),
                    const SizedBox(width: 16),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(u.name, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                          Text(u.email, style: const TextStyle(color: AppColors.textMuted)),
                          const SizedBox(height: 4),
                          _statusChip(u),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                Text('Joined ${u.joinedDate} • Last active ${u.lastActive} • ${u.totalStreams} streams',
                    style: const TextStyle(color: AppColors.text70)),
                const SizedBox(height: 16),
                const Text('Recent Activity', style: TextStyle(fontWeight: FontWeight.bold)),
                const SizedBox(height: 4),
                if (u.recentActivity.isEmpty) const Text('No activity yet', style: TextStyle(color: AppColors.textMuted)),
                ...u.recentActivity.map((a) => Padding(
                      padding: const EdgeInsets.symmetric(vertical: 2),
                      child: Row(children: [
                        const Icon(Icons.circle, size: 6, color: AppColors.textMuted),
                        const SizedBox(width: 8),
                        Expanded(child: Text(a)),
                      ]),
                    )),
                const Divider(height: 32, color: AppColors.text12),
                if (isSelf)
                  const Text('You cannot change your own role or status.', style: TextStyle(color: AppColors.textMuted))
                else ...[
                  Row(
                    children: [
                      const Expanded(child: Text('Role', style: TextStyle(fontWeight: FontWeight.bold))),
                      SegmentedButton<UserRole>(
                        segments: UserRole.values.map((r) => ButtonSegment(value: r, label: Text(r.label))).toList(),
                        selected: {u.role},
                        onSelectionChanged: (s) => state.setUserRole(u.id, s.first),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: const Text('Suspended'),
                    subtitle: const Text('Temporarily blocks sign-in'),
                    value: u.isSuspended,
                    activeThumbColor: Color(0xFFEF6C00),
                    onChanged: (_) => state.toggleUserSuspend(u.id),
                  ),
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: const Text('Banned'),
                    subtitle: const Text('Permanently blocks sign-in'),
                    value: u.isBanned,
                    activeThumbColor: Color(0xFFE53935),
                    onChanged: (_) => state.toggleUserBan(u.id),
                  ),
                  const SizedBox(height: 8),
                  TextButton.icon(
                    icon: Icon(Icons.delete_outline, color: Color(0xFFE53935)),
                    label: const Text('Delete account', style: TextStyle(color: Color(0xFFE53935))),
                    onPressed: () async {
                      if (!await confirmDelete(ctx, 'the account of ${u.name}')) return;
                      await state.deletePlatformUser(u.id);
                      if (ctx.mounted) Navigator.pop(ctx);
                    },
                  ),
                ],
              ],
            ),
          ),
        );
      },
    );
  }
}
