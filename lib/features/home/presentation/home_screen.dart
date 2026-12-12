import 'package:flutter/material.dart';

import '../../../core/database/vault_repository.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_dimensions.dart';
import '../../../core/theme/app_typography.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({
    super.key,
    this.displayName,
    this.username,
    this.vaultRepository,
  });

  final String? displayName;
  final String? username;
  final VaultRepository? vaultRepository;

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  static const _destinations = [
    _NavigationTab(
      label: 'Home',
      icon: Icons.home_outlined,
      selectedIcon: Icons.home_rounded,
    ),
    _NavigationTab(
      label: 'Collections',
      icon: Icons.public_rounded,
      selectedIcon: Icons.public_rounded,
    ),
    _NavigationTab(
      label: 'Screenshots',
      icon: Icons.image_outlined,
      selectedIcon: Icons.image_rounded,
    ),
    _NavigationTab(
      label: 'Profile',
      icon: Icons.person_outline_rounded,
      selectedIcon: Icons.person_rounded,
    ),
  ];

  int _selectedIndex = 0;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.appBG,
      appBar: AppBar(
        title: Text(
          _destinations[_selectedIndex].label == 'Home'
              ? 'Kipsy'
              : _destinations[_selectedIndex].label,
          style: AppTypography.headingMedium1,
        ),
      ),
      body: IndexedStack(
        index: _selectedIndex,
        children: [
          _HomeContent(displayName: widget.displayName, username: widget.username),
          const _ComingSoonContent(
            icon: Icons.collections_bookmark_outlined,
            title: 'Your collections',
            message: 'Collections you create will appear here.',
          ),
          const _ComingSoonContent(
            icon: Icons.image_outlined,
            title: 'Screenshots',
            message: 'Screenshots you save will appear here.',
          ),
          _ProfileContent(displayName: widget.displayName, username: widget.username),
        ],
      ),
      bottomNavigationBar: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(AppDimensions.md, 0,
              AppDimensions.md, AppDimensions.sm),
          child: Row(
            children: [
              Expanded(child: _buildFloatingTabBar()),
              const SizedBox(width: AppDimensions.sm),
              _buildAddButton(),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildFloatingTabBar() {
    return Container(
      height: 64,
      padding: const EdgeInsets.all(AppDimensions.xs),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(AppDimensions.radiusFull),
        boxShadow: [
          BoxShadow(
            color: AppColors.scrim.withValues(alpha: 0.16),
            blurRadius: 16,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: Row(
        children: [
          for (var index = 0; index < _destinations.length; index++)
            Expanded(
              flex: index == _selectedIndex ? 2 : 1,
              child: _buildTab(index),
            ),
        ],
      ),
    );
  }

  Widget _buildTab(int index) {
    final tab = _destinations[index];
    final selected = index == _selectedIndex;
    return Semantics(
      button: true,
      selected: selected,
      label: tab.label,
      child: Padding(
        padding: const EdgeInsets.all(2),
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            key: ValueKey('navigation-tab-${tab.label.toLowerCase()}'),
            borderRadius: BorderRadius.circular(AppDimensions.radiusFull),
            onTap: () => setState(() => _selectedIndex = index),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 180),
              curve: Curves.easeOut,
              padding: const EdgeInsets.symmetric(horizontal: AppDimensions.xs),
              decoration: BoxDecoration(
                color: selected ? AppColors.scrim : Colors.transparent,
                borderRadius: BorderRadius.circular(AppDimensions.radiusFull),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    selected ? tab.selectedIcon : tab.icon,
                    size: 25,
                    color: selected ? AppColors.surface : AppColors.scrim,
                  ),
                  if (selected) ...[
                    const SizedBox(width: AppDimensions.xs),
                    Flexible(
                      child: Text(
                        tab.label,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppTypography.titleLarge2.copyWith(
                          color: AppColors.surface,
                          fontSize: 14,
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildAddButton() {
    return SizedBox.square(
      dimension: 64,
      child: Material(
        color: AppColors.scrim,
        shape: const CircleBorder(),
        elevation: 4,
        shadowColor: AppColors.scrim.withValues(alpha: 0.24),
        child: IconButton(
          key: const ValueKey('add-saved-data'),
          tooltip: 'Add saved data',
          onPressed: _showSaveDataSheet,
          icon: const Icon(Icons.add_rounded, size: 34),
          color: AppColors.surface,
        ),
      ),
    );
  }

  Future<void> _showSaveDataSheet() async {
    final repository = widget.vaultRepository;
    if (repository == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Saving is not available right now.')),
      );
      return;
    }

    final text = await showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => const _SaveDataSheet(),
    );
    if (text == null || text.trim().isEmpty) return;

    final value = text.trim();
    final uri = Uri.tryParse(value);
    final isLink = uri != null &&
        uri.hasAuthority &&
        uri.host.isNotEmpty &&
        (uri.scheme == 'http' || uri.scheme == 'https');
    final title = isLink ? uri.host : _titleFromText(value);

    try {
      await repository.insertItem(
        title: title,
        content: isLink ? '' : value,
        url: isLink ? value : '',
        type: isLink ? 'link' : 'text',
        localPath: '',
      );
    } on Exception catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Could not save item: $error')),
      );
      return;
    }

    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Saved to your vault')),
    );
  }

  String _titleFromText(String text) {
    final firstLine = text.split('\n').first.trim();
    return firstLine.length > 80
        ? '${firstLine.substring(0, 77)}...'
        : firstLine;
  }
}

class _NavigationTab {
  const _NavigationTab({
    required this.label,
    required this.icon,
    required this.selectedIcon,
  });

  final String label;
  final IconData icon;
  final IconData selectedIcon;
}

class _SaveDataSheet extends StatefulWidget {
  const _SaveDataSheet();

  @override
  State<_SaveDataSheet> createState() => _SaveDataSheetState();
}

class _SaveDataSheetState extends State<_SaveDataSheet> {
  final _controller = TextEditingController();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(
        bottom: MediaQuery.viewInsetsOf(context).bottom,
      ),
      child: SafeArea(
        top: false,
        child: Container(
          padding: const EdgeInsets.all(AppDimensions.lg),
          decoration: const BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.vertical(
              top: Radius.circular(AppDimensions.radiusXl),
            ),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text('Save to Kipsy', style: AppTypography.headingMedium1),
              const SizedBox(height: AppDimensions.md),
              TextField(
                controller: _controller,
                autofocus: true,
                minLines: 3,
                maxLines: 6,
                decoration: InputDecoration(
                  hintText: 'Paste a link or write a note',
                  filled: true,
                  fillColor: AppColors.appBG,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(AppDimensions.radiusLg),
                    borderSide: BorderSide.none,
                  ),
                ),
              ),
              const SizedBox(height: AppDimensions.md),
              FilledButton(
                onPressed: () {
                  final value = _controller.text.trim();
                  if (value.isNotEmpty) Navigator.pop(context, value);
                },
                child: const Text('Save'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _HomeContent extends StatelessWidget {
  const _HomeContent({this.displayName, this.username});

  final String? displayName;
  final String? username;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(AppDimensions.lg),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(AppDimensions.radiusXl),
              child: Image.asset(
                'assets/icons/app_logo.png',
                width: 80,
                height: 80,
                fit: BoxFit.cover,
              ),
            ),
            const SizedBox(height: AppDimensions.lg),
            Text(
              displayName == null
                  ? 'Your space is ready'
                  : 'Welcome, $displayName!',
              textAlign: TextAlign.center,
              style: AppTypography.headingLarge1,
            ),
            const SizedBox(height: AppDimensions.sm),
            if (username != null) ...[
              Text(
                '@$username',
                textAlign: TextAlign.center,
                style: AppTypography.bodyMedium1.copyWith(
                  color: AppColors.primary,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: AppDimensions.sm),
            ],
            Text(
              'Your saved ideas, notes, and memories will live here.',
              textAlign: TextAlign.center,
              style: AppTypography.bodyMedium1.copyWith(
                color: AppColors.textSecondaryDark,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ComingSoonContent extends StatelessWidget {
  const _ComingSoonContent({
    required this.icon,
    required this.title,
    required this.message,
  });

  final IconData icon;
  final String title;
  final String message;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(AppDimensions.xl),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 76,
              height: 76,
              decoration: const BoxDecoration(
                color: AppColors.primaryTint,
                shape: BoxShape.circle,
              ),
              child: Icon(icon, size: 34, color: AppColors.primary),
            ),
            const SizedBox(height: AppDimensions.lg),
            Text(title, style: AppTypography.headingLarge1),
            const SizedBox(height: AppDimensions.sm),
            Text(
              message,
              textAlign: TextAlign.center,
              style: AppTypography.bodyMedium1.copyWith(
                color: AppColors.textSecondaryDark,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ProfileContent extends StatelessWidget {
  const _ProfileContent({this.displayName, this.username});

  final String? displayName;
  final String? username;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(AppDimensions.lg),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const CircleAvatar(
              radius: 36,
              backgroundColor: AppColors.primaryTint,
              child: Icon(
                Icons.person_rounded,
                size: 36,
                color: AppColors.primary,
              ),
            ),
            const SizedBox(height: AppDimensions.md),
            Text(
              displayName ?? 'Your profile',
              style: AppTypography.headingLarge1,
            ),
            if (username != null) ...[
              const SizedBox(height: AppDimensions.xs),
              Text(
                '@$username',
                style: AppTypography.bodyMedium1.copyWith(
                  color: AppColors.textSecondaryDark,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
