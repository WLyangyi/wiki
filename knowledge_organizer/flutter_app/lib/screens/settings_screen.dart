import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../services/secure_storage_service.dart';
import '../providers/auth_provider.dart';

class SettingsScreen extends ConsumerStatefulWidget {
  const SettingsScreen({super.key});
  @override
  ConsumerState<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends ConsumerState<SettingsScreen> {
  final _apiKeyController = TextEditingController();
  final _oldPasswordController = TextEditingController();
  final _newPasswordController = TextEditingController();
  final _confirmPasswordController = TextEditingController();
  bool _apiKeyVisible = false;
  bool _oldPasswordVisible = false;
  bool _newPasswordVisible = false;
  String _selectedModel = 'gpt-4o';
  final List<String> _models = ['gpt-4o', 'gpt-4o-mini', 'claude-3-opus', 'claude-3-sonnet'];

  @override
  void initState() {
    super.initState();
    _loadSettings();
  }

  Future<void> _loadSettings() async {
    final storage = ref.read(secureStorageProvider);
    final apiKey = await storage.readApiKey();
    if (apiKey != null && mounted) {
      _apiKeyController.text = apiKey;
    }
  }

  @override
  void dispose() {
    _apiKeyController.dispose();
    _oldPasswordController.dispose();
    _newPasswordController.dispose();
    _confirmPasswordController.dispose();
    super.dispose();
  }

  Future<void> _saveApiKey() async {
    final storage = ref.read(secureStorageProvider);
    await storage.saveApiKey(_apiKeyController.text.trim());
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: const Row(children: [
            Icon(Icons.check_circle, color: Color(0xFF00D9FF)),
            SizedBox(width: 8),
            Text('API Key 已保存')]),
          backgroundColor: const Color(0xFF1A1F3A),
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12))));}}

  Future<void> _changePassword() async {
    final oldPwd = _oldPasswordController.text.trim();
    final newPwd = _newPasswordController.text.trim();
    final confirmPwd = _confirmPasswordController.text.trim();

    if (newPwd != confirmPwd) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: const Text('新密码两次输入不一致'),
          backgroundColor: const Color(0xFFFF6B6B),
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12))));
      return;
    }
    if (newPwd.length < 4) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: const Text('新密码至少4位'),
          backgroundColor: const Color(0xFFFF6B6B),
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12))));
      return;
    }
    final storage = ref.read(secureStorageProvider);
    final storedPwd = await storage.readPassword();
    if (storedPwd != null && storedPwd != oldPwd) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: const Text('旧密码不正确'),
          backgroundColor: const Color(0xFFFF6B6B),
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12))));
      return;
    }
    await storage.savePassword(newPwd);
    _oldPasswordController.clear();
    _newPasswordController.clear();
    _confirmPasswordController.clear();
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: const Row(children: [
          Icon(Icons.check_circle, color: Color(0xFF00D9FF)),
          SizedBox(width: 8),
          Text('密码已更新')]),
          backgroundColor: const Color(0xFF1A1F3A),
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)))));}}
@override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF0A0E21),
      appBar: AppBar(title: const Text('设置'), backgroundColor: Colors.transparent, elevation: 0),
      body: SingleChildScrollView(padding: const EdgeInsets.all(16),
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          _buildSectionCard('API 配置', [
            TextField(
              controller: _apiKeyController,
              obscureText: !_apiKeyVisible,
              style: const TextStyle(color: Colors.white),
              decoration: InputDecoration(
                labelText: 'API Key',
                hintText: '输入你的 API Key',
                suffixIcon: IconButton(
                  icon: Icon(_apiKeyVisible ? Icons.visibility_off : Icons.visibility, color: const Color(0xFF8892B0)),
                  onPressed: () => setState(() => _apiKeyVisible = !_apiKeyVisible))),
              onChanged: (_) => setState(() {}))]),
          const SizedBox(height: 8),
          _buildSectionCard('模型选择', [
            DropdownButtonFormField<String>(
              value: _selectedModel,
              dropdownColor: const Color(0xFF1A1F3A),
              style: const TextStyle(color: Colors.white),
              decoration: const InputDecoration(labelText: '选择模型'),
              items: _models.map((m) => DropdownMenuItem(value: m,
                child: Text(m, style: const TextStyle(color: Colors.white)))).toList(),
              onChanged: (v) => setState(() => _selectedModel = v!))]),
          const SizedBox(height: 4),
          SizedBox(height: 52,
            child: ElevatedButton(
              onPressed: _apiKeyController.text.trim().isNotEmpty ? _saveApiKey : null,
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF6C63FF),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14))),
              child: const Text('保存 API 配置',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600)))),
          const SizedBox(height: 24),
          _buildSectionCard('密码安全', [
            TextField(controller: _oldPasswordController, obscureText: !_oldPasswordVisible,
              style: const TextStyle(color: Colors.white),
              decoration: InputDecoration(
                labelText: '旧密码',
                suffixIcon: IconButton(icon: Icon(_oldPasswordVisible ? Icons.visibility_off : Icons.visibility,
                  color: const Color(0xFF8892B0)),
                  onPressed: () => setState(() => _oldPasswordVisible = !_oldPasswordVisible)))),
            const SizedBox(height: 12),
            TextField(controller: _newPasswordController, obscureText: !_newPasswordVisible,
              style: const TextStyle(color: Colors.white),
              decoration: InputDecoration(
                labelText: '新密码',
                suffixIcon: IconButton(icon: Icon(_newPasswordVisible ? Icons.visibility_off : Icons.visibility,
                  color: const Color(0xFF8892B0)),
                  onPressed: () => setState(() => _newPasswordVisible = !_newPasswordVisible)))),
            const SizedBox(height: 12),
            TextField(controller: _confirmPasswordController, obscureText: true,
              style: const TextStyle(color: Colors.white),
              decoration: const InputDecoration(labelText: '确认新密码'))]),
          const SizedBox(height: 4),
          SizedBox(height: 52,
            child: ElevatedButton(
              onPressed: _changePassword,
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF6C63FF),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14))),
              child: const Text('更改密码',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600)))),
          const SizedBox(height: 24),
          _buildSectionCard('关于', [
            _buildInfoRow('版本', '1.0.0'),
            const SizedBox(height: 8),
            _buildInfoRow('build', '2026-05-13'),
            const SizedBox(height: 8),
            _buildInfoRow('作者', 'Knowledge Organizer Team')])])));}

  Widget _buildSectionCard(String title, List<Widget> children) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(color: const Color(0xFF1A1F3A), borderRadius: BorderRadius.circular(16),
        boxShadow: [BoxShadow(color: const Color(0xFF6C63FF).withAlpha(20), blurRadius: 12)]),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(title, style: const TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.w600)),
        const SizedBox(height: 16),
        ...children]));}

  Widget _buildInfoRow(String label, String value) {
    return Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
      Text(label, style: TextStyle(color: Colors.white.withAlpha(140), fontSize: 14)),
      Text(value, style: const TextStyle(color: Colors.white, fontSize: 14, fontWeight: FontWeight.w500))]);}
}
