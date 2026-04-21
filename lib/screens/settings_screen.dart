import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import '../services/api_service.dart';
import '../utils/app_theme.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  bool _autoDetect = true;
  bool _showNotifications = true;
  bool _wifiOnly = false;
  String _defaultQuality = 'HD';

  final ApiService _apiService = ApiService();
  String _apiStatus = 'Tap to test';
  bool _testingApi = false;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.bgPrimary,
      appBar: AppBar(
        backgroundColor: AppTheme.bgPrimary,
        title: const Text('Settings'),
      ),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          _sectionHeader('Download'),
          _buildCard([
            _switchTile(
              'Auto Platform Detection',
              'Detect platform from URL automatically',
              Icons.auto_awesome_outlined,
              _autoDetect,
              (v) => setState(() => _autoDetect = v),
            ),
            _divider(),
            _selectTile(
              'Default Quality',
              _defaultQuality,
              Icons.hd_outlined,
              ['HD', 'SD', 'Audio Only'],
              (v) => setState(() => _defaultQuality = v),
            ),
            _divider(),
            _switchTile(
              'Wi-Fi Only',
              'Only download on Wi-Fi connections',
              Icons.wifi_outlined,
              _wifiOnly,
              (v) => setState(() => _wifiOnly = v),
            ),
          ]),
          const SizedBox(height: 20),
          _sectionHeader('Notifications'),
          _buildCard([
            _switchTile(
              'Download Notifications',
              'Show notification when download completes',
              Icons.notifications_outlined,
              _showNotifications,
              (v) => setState(() => _showNotifications = v),
            ),
          ]),
          const SizedBox(height: 20),
          _sectionHeader('About'),
          _buildCard([
            _infoTile('App Version', '1.0.0', Icons.info_outline),
            _divider(),
            _apiStatusTile(),
            _divider(),
            _actionTile(
              'Privacy Policy',
              Icons.privacy_tip_outlined,
              () {},
            ),
            _divider(),
            _actionTile(
              'Terms of Service',
              Icons.article_outlined,
              () {},
            ),
          ]),
          const SizedBox(height: 30),
          // Warning notice
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: AppTheme.accentOrange.withValues(alpha: 0.08),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(
                  color: AppTheme.accentOrange.withValues(alpha: 0.3)),
            ),
            child: const Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('⚠️', style: TextStyle(fontSize: 20)),
                SizedBox(width: 12),
                Expanded(
                  child: Text(
                    'This app is for personal use only. Please respect copyright laws and only download videos you have permission to save.',
                    style: TextStyle(
                      color: AppTheme.textSecondary,
                      fontSize: 12,
                      height: 1.6,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      )
          .animate()
          .fadeIn(duration: 400.ms)
          .slideY(begin: 0.05),
    );
  }

  Widget _sectionHeader(String title) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10, left: 4),
      child: Text(
        title.toUpperCase(),
        style: const TextStyle(
          color: AppTheme.textMuted,
          fontSize: 11,
          fontWeight: FontWeight.w700,
          letterSpacing: 1.5,
        ),
      ),
    );
  }

  Widget _buildCard(List<Widget> children) {
    return Container(
      decoration: BoxDecoration(
        color: AppTheme.bgCard,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppTheme.borderColor),
      ),
      child: Column(children: children),
    );
  }

  Widget _switchTile(
    String title,
    String subtitle,
    IconData icon,
    bool value,
    ValueChanged<bool> onChanged,
  ) {
    return ListTile(
      leading: Icon(icon, color: AppTheme.accentPrimary, size: 22),
      title:
          Text(title, style: const TextStyle(color: AppTheme.textPrimary, fontSize: 14)),
      subtitle: Text(subtitle,
          style: const TextStyle(color: AppTheme.textMuted, fontSize: 11)),
      trailing: Switch.adaptive(
        value: value,
        onChanged: onChanged,
        activeTrackColor: AppTheme.accentPrimary,
      ),
    );
  }

  Widget _selectTile(
    String title,
    String current,
    IconData icon,
    List<String> options,
    ValueChanged<String> onSelect,
  ) {
    return ListTile(
      leading: Icon(icon, color: AppTheme.accentPrimary, size: 22),
      title:
          Text(title, style: const TextStyle(color: AppTheme.textPrimary, fontSize: 14)),
      trailing: DropdownButton<String>(
        value: current,
        dropdownColor: AppTheme.bgCard,
        underline: const SizedBox(),
        style: const TextStyle(color: AppTheme.accentPrimary, fontSize: 13),
        items: options
            .map((o) => DropdownMenuItem(
                  value: o,
                  child: Text(o),
                ))
            .toList(),
        onChanged: (v) => v != null ? onSelect(v) : null,
      ),
    );
  }

  Widget _apiStatusTile() {
    return ListTile(
      leading: const Icon(Icons.api_outlined,
          color: AppTheme.accentPrimary, size: 22),
      title: const Text('API Status',
          style: TextStyle(color: AppTheme.textPrimary, fontSize: 14)),
      subtitle: Text(
        _apiStatus,
        style: TextStyle(
          color: _apiStatus.startsWith('✅')
              ? AppTheme.accentGreen
              : _apiStatus.startsWith('❌')
                  ? Colors.red[400]
                  : AppTheme.textMuted,
          fontSize: 11,
        ),
      ),
      trailing: _testingApi
          ? const SizedBox(
              width: 18,
              height: 18,
              child: CircularProgressIndicator(
                  strokeWidth: 2, color: AppTheme.accentPrimary),
            )
          : IconButton(
              icon: const Icon(Icons.refresh,
                  color: AppTheme.accentPrimary, size: 18),
              onPressed: _testApiConnection,
              tooltip: 'Test connection',
            ),
    );
  }

  Future<void> _testApiConnection() async {
    setState(() {
      _testingApi = true;
      _apiStatus = 'Testing…';
    });
    final result = await _apiService.testConnection();
    setState(() {
      _testingApi = false;
      _apiStatus = result.ok ? '✅ ${result.info}' : '❌ ${result.info}';
    });
  }

  Widget _infoTile(String title, String value, IconData icon) {
    return ListTile(
      leading: Icon(icon, color: AppTheme.textMuted, size: 22),
      title: Text(title,
          style: const TextStyle(color: AppTheme.textPrimary, fontSize: 14)),
      trailing: Text(value,
          style: const TextStyle(
              color: AppTheme.textSecondary, fontSize: 13)),
    );
  }

  Widget _actionTile(String title, IconData icon, VoidCallback onTap) {
    return ListTile(
      leading: Icon(icon, color: AppTheme.textMuted, size: 22),
      title: Text(title,
          style: const TextStyle(color: AppTheme.textPrimary, fontSize: 14)),
      trailing: const Icon(Icons.chevron_right,
          color: AppTheme.textMuted, size: 18),
      onTap: onTap,
    );
  }

  Widget _divider() {
    return const Divider(
      color: AppTheme.borderColor,
      height: 1,
      indent: 56,
    );
  }
}
