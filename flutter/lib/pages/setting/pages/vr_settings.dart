import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

class VrSettingsPage extends StatefulWidget {
  const VrSettingsPage({super.key});

  @override
  State<VrSettingsPage> createState() => _VrSettingsPageState();
}

class _VrSettingsPageState extends State<VrSettingsPage> {
  static const channel = MethodChannel('com.example.piliplus/vr_bridge');
  final values = <String, dynamic>{};
  bool loading = true;
  bool failed = false;

  @override
  void initState() {
    super.initState();
    load();
  }

  Future<void> load() async {
    try {
      final data = await channel.invokeMapMethod<String, dynamic>('getVrSettings');
      if (!mounted) return;
      values.addAll(data ?? {});
      failed = false;
    } catch (_) {
      failed = true;
    }
    if (mounted) setState(() => loading = false);
  }

  Future<void> save(String key, Object value) async {
    setState(() => values[key] = value);
    try {
      await channel.invokeMethod<void>('setVrSetting', {'key': key, 'value': value});
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('保存失败，请重试')));
      values.remove(key);
      await load();
    }
  }

  Future<void> restorePlaybackDefaults() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialog) => AlertDialog(
        title: const Text('应用播放默认值？'),
        content: const Text('自动进入 VR，开启透视，关闭拉幕。巨幕使用强档 AI 合成 3D 和 ZipDepth，关闭底部字幕保护，深度图上限 30 张/秒，边缘增强设为均衡。'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(dialog, false), child: const Text('取消')),
          TextButton(onPressed: () => Navigator.pop(dialog, true), child: const Text('应用')),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    try {
      final data = await channel.invokeMapMethod<String, dynamic>('restoreVrPlaybackDefaults');
      if (!mounted) return;
      setState(() {
        values.clear();
        values.addAll(data ?? {});
      });
    } catch (_) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('应用失败，请重试')));
    }
  }

  Widget section(String title) => Padding(
    padding: const EdgeInsets.fromLTRB(16, 20, 16, 6),
    child: Text(title, style: Theme.of(context).textTheme.titleSmall?.copyWith(
      color: Theme.of(context).colorScheme.primary,
    )),
  );

  Widget toggle(String key, String title, bool fallback, [String? hint]) =>
      SwitchListTile(
        title: Text(title),
        subtitle: hint == null ? null : Text(hint),
        value: values[key] as bool? ?? fallback,
        onChanged: (value) => save(key, value),
      );

  Widget choice(String key, String title, List<String> labels, int fallback,
      {List<int>? codes, int? disabled}) {
    final options = codes ?? List<int>.generate(labels.length, (i) => i);
    final selected = options.indexOf(values[key] as int? ?? fallback);
    return ListTile(
      title: Text(title),
      subtitle: Text(labels[selected < 0 ? 0 : selected]),
      trailing: const Icon(Icons.chevron_right),
      onTap: () async {
        final result = await showDialog<int>(
          context: context,
          builder: (dialog) => SimpleDialog(
            title: Text(title),
            children: [
              for (int i = 0; i < labels.length; i++)
                ListTile(
                  title: Text(labels[i]),
                  enabled: disabled != i,
                  selected: selected == i,
                  trailing: selected == i ? const Icon(Icons.check) : null,
                  onTap: () => Navigator.pop(dialog, options[i]),
                ),
            ],
          ),
        );
        if (result != null && mounted) await save(key, result);
      },
    );
  }

  Widget translation(String key, String title, String negative, String positive) {
    final cm = (values[key] as int? ?? 0).clamp(-200, 200).toInt();
    final label = cm == 0 ? '居中' : '${cm < 0 ? negative : positive} ${cm.abs()} 厘米';
    return ListTile(
      title: Text(title),
      trailing: IconButton(
        tooltip: '恢复居中',
        icon: const Icon(Icons.center_focus_strong),
        onPressed: cm == 0 ? null : () => save(key, 0),
      ),
      subtitle: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label),
          Row(children: [
            IconButton(
              tooltip: '${negative}移 1 厘米',
              onPressed: cm <= -200 ? null : () => save(key, cm - 1),
              icon: Icon(key == 'shift_right_cm' ? Icons.arrow_back : Icons.arrow_downward),
            ),
            Expanded(child: Slider(
              min: -200, max: 200, divisions: 400, value: cm.toDouble(),
              label: label,
              onChanged: (v) => setState(() => values[key] = v.round()),
              onChangeEnd: (v) => save(key, v.round()),
            )),
            IconButton(
              tooltip: '${positive}移 1 厘米',
              onPressed: cm >= 200 ? null : () => save(key, cm + 1),
              icon: Icon(key == 'shift_right_cm' ? Icons.arrow_forward : Icons.arrow_upward),
            ),
          ]),
        ],
      ),
    );
  }

  Widget controlSlider(String key, String title, String unit, int initial, int min, int max) {
    final value = (values[key] as int? ?? initial).clamp(min, max);
    return ListTile(
      title: Text('$title  $value$unit'),
      trailing: IconButton(
        tooltip: '恢复默认值',
        icon: const Icon(Icons.restore),
        onPressed: () => save(key, initial),
      ),
      subtitle: Slider(
        min: min.toDouble(),
        max: max.toDouble(),
        divisions: max - min,
        value: value.toDouble(),
        onChanged: (v) => setState(() => values[key] = v.round()),
        onChangeEnd: (v) => save(key, v.round()),
      ),
    );
  }

  Widget slider(String key, String title, double fallback, double min, double max) {
    final value = ((values[key] as num?)?.toDouble() ?? fallback).clamp(min, max).toDouble();
    final label = key == 'screen_fov'
        ? '${(value / 0.7 * 100).round()}%'
        : '${value.toStringAsFixed(1)} 米';
    return ListTile(
      title: Text(title),
      trailing: Text(label),
      subtitle: Slider(
        min: min, max: max, value: value,
        divisions: key == 'screen_fov' ? 295 : 248,
        onChanged: (v) => setState(() => values[key] = v),
        onChangeEnd: (v) => save(key, v),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final projection = values['projection_idx'] ?? 0;
    final stereo = values['stereo_mode'] ?? 3;
    final in3d = projection == 0 ? stereo != 0 : projection == 2 || projection == 4;
    const sizes = ['小 75%', '标准 100%', '大 125%', '特大 150%'];
    return Scaffold(
      appBar: AppBar(title: const Text('VR 设置')),
      body: SafeArea(
        child: loading
            ? const Center(child: CircularProgressIndicator())
            : failed
                ? Center(child: TextButton(onPressed: load, child: const Text('读取失败，点击重试')))
                : ListView(
                    padding: const EdgeInsets.only(bottom: 32),
                    children: [
                      section('2D 启动窗口'),
                      choice('launch_mode', '启动布局', [
                        '平板横屏 · 1280 × 800 dp（16:10）',
                        '平板横屏 · 1024 × 640 dp（16:10）',
                        '平板横屏 · 800 × 500 dp（16:10）',
                        '手机竖屏 · 450 × 800 dp（9:16）',
                        '手机竖屏 · 360 × 640 dp（9:16）',
                        '手机竖屏 · 320 × 568 dp',
                      ], 0, codes: [0, 2, 3, 1, 4, 5]),
                      const Padding(
                        padding: EdgeInsets.symmetric(horizontal: 16),
                        child: Text('关闭当前窗口后，从应用库重新启动生效。'),
                      ),
                      const Divider(),
                      section('沉浸播放'),
                      ListTile(
                        title: const Text('应用播放默认值'),
                        trailing: const Icon(Icons.restore),
                        onTap: restorePlaybackDefaults,
                      ),
                      toggle('auto_enter_vr', '自动进入 VR', true),
                      toggle('intro_curtain', '开场拉幕动画', false, '关闭后直接播放，跳过首帧停顿'),
                      toggle('default_passthrough', '默认开启透视', true, '关闭后使用全黑影院背景'),
                      toggle('limit_4k', '限制渲染分辨率', false, '开启后将长边限制在 2560 像素'),
                      choice('projection_idx', '播放格式', ['巨幕影院', 'VR180', '双目 180°', 'VR360', '双目 360°'], 0),
                      choice('stereo_mode', '巨幕立体模式', ['普通 2D', '左右 3D（SBS）', '上下 3D（OU）', 'AI 合成 3D'], 3),
                      choice('stereo_arrangement', '双目全景排列', ['左右（SBS）', '上下（OU）'], 0),
                      toggle('sbs_uncompressed', '全宽 SBS', false, '关闭后使用半宽 SBS'),
                      const Divider(),
                      section('巨幕'),
                      slider('screen_fov', '画面大小', 0.7, 0.05, 3.0),
                      slider('screen_dist', '观看距离', 2.5, 0.2, 25.0),
                      translation('shift_right_cm', '水平平移', '左', '右'),
                      translation('shift_up_cm', '垂直平移', '下', '上'),
                      choice('screen_curve_idx', '屏幕曲率', ['平面', '微曲 40%', '标准 70%', '环幕 100%'], 1),
                      choice('pitch_idx', '画面俯仰', [
                        '下俯 -30°', '下俯 -15°', '下俯 -10°', '下俯 -5°',
                        '平视 0°', '微仰 15°', '仰视 30°', '半躺 45°', '卧姿 65°',
                      ], 0, codes: [8, 7, 6, 5, 0, 1, 2, 3, 4]),
                      const Divider(),
                      section('控制栏'),
                      controlSlider('control_scale_pct', '控制栏大小', '%', 100, 70, 140),
                      controlSlider('control_distance_cm', '距离', ' cm', 140, 90, 220),
                      controlSlider('control_pitch_deg', '俯仰', '°', -10, -30, 15),
                      controlSlider('settings_scale_pct', '设置面板大小', '%', 100, 70, 180),
                      const Divider(),
                      section('弹幕与字幕'),
                      toggle('danmaku_enabled', '显示弹幕', true),
                      choice('danmaku_density_idx', '弹幕密度', ['稀少 25%', '适中 50%', '标准 75%', '满屏 100%'], 2),
                      toggle('fixed_danmaku_enabled', '显示顶部和底部固定弹幕', true),
                      choice('danmaku_size_idx', '弹幕字号', sizes, 1),
                      choice('danmaku_dist_idx', '弹幕出屏距离', ['贴屏 99%', '微浮 88%', '出屏 76%', '近眼 64%'], 1),
                      choice('danmaku_span_idx', '弹幕水平范围', ['常规平幕', '广角 130°', '全景包围 180°', '3D 环绕跑道（仅限 2D）'], 0, disabled: in3d ? 3 : null),
                      toggle('danmaku_vout', '弹幕上下出屏', false),
                      toggle('subtitle_enabled', '显示字幕', true),
                      choice('subtitle_size_idx', '字幕字号', sizes, 1),
                      const Divider(),
                      section('AI 合成 3D'),
                      choice('synth_3d_level', '立体强度', ['弱', '中', '强'], 3, codes: [1, 2, 3]),
                      choice('sub_prot_idx', '底部字幕保护区', ['关闭', '10%', '16%', '22%', '28%'], 0),
                      toggle('ai_depth_enabled', '使用 ZipDepth AI', true, '关闭后使用内置景深算法'),
                      choice('depth_rate', '深度图帧率上限', ['20 张/秒', '30 张/秒', '60 张/秒'], 30, codes: [20, 30, 60]),
                      choice('ai_edge_enhance_idx', '边缘增强', ['关闭', '均衡', '强锐化'], 1),
                      toggle('show_depth_map', '显示调试深度图', false, '红色表示近处，蓝色表示远处'),
                    ],
                  ),
      ),
    );
  }
}
