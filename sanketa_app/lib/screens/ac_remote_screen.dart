import 'package:flutter/material.dart';
import 'package:sanketa_core/sanketa_core.dart' hide Key;
import 'package:sanketa_core/src/model/keys.dart' as ir_keys;
import 'package:sanketa_design/sanketa_design.dart';

import '../control/ir_device_service.dart';
import '../control/remote_controller.dart';
import '../theme/tokens_x.dart';
import '../widgets/common.dart';

class AcRemoteScreen extends StatefulWidget {
  const AcRemoteScreen({super.key});

  @override
  State<AcRemoteScreen> createState() => _AcRemoteScreenState();
}

class _AcRemoteScreenState extends State<AcRemoteScreen> {
  List<String> _brands = [];
  String? _selectedBrand;
  List<IrDeviceEntry> _codesets = [];
  IrDeviceEntry? _selectedCodeset;
  Set<ir_keys.Key> _supportedKeys = {};
  bool _loading = true;
  bool _sending = false;
  int _displayTemp = 24;
  bool _displayPower = false;
  int _displayModeIndex = 0;
  int _displayFanIndex = 0;
  bool _displaySwing = false;
  String? _lastError;

  static const _modes = ['Cool', 'Heat', 'Fan', 'Dry', 'Auto'];
  static const _fans = ['Auto', 'Low', 'Medium', 'High'];

  bool _started = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_started) {
      _started = true;
      _initialize();
    }
  }

  Future<void> _initialize() async {
    final controller = RemoteScope.of(context);
    await controller.irService.initialize();
    if (!mounted) return;
    final brands = controller.irService.availableBrandNames(
      deviceType: DeviceType.airConditioner,
    );
    if (brands.isEmpty) {
      setState(() => _loading = false);
      return;
    }
    final preferred =
        brands.contains('Hitachi') ? 'Hitachi' : brands.first;
    setState(() {
      _brands = brands;
      _selectedBrand = preferred;
    });
    await _loadCodesetsForBrand(preferred);
    setState(() => _loading = false);
  }

  Future<void> _loadCodesetsForBrand(String brand) async {
    final controller = RemoteScope.of(context);
    final entries = controller.irService.byBrandName(
      brand,
      deviceType: DeviceType.airConditioner,
    );
    if (entries.isEmpty) {
      setState(() {
        _codesets = [];
        _selectedCodeset = null;
        _supportedKeys = {};
      });
      return;
    }
    setState(() {
      _codesets = entries;
      _selectedCodeset = entries.first;
    });
    await _loadCodesetKeys(entries.first);
  }

  Future<void> _loadCodesetKeys(IrDeviceEntry entry) async {
    final controller = RemoteScope.of(context);
    try {
      final codeset = await controller.irService.loadCodeset(entry);
      if (!mounted) return;
      setState(() => _supportedKeys = codeset.keys.keys.toSet());
    } on Object {
      if (mounted) setState(() => _supportedKeys = {});
    }
  }

  Future<void> _send(ir_keys.Key key) async {
    if (_sending || _selectedCodeset == null) return;
    setState(() {
      _sending = true;
      _lastError = null;
    });
    final controller = RemoteScope.of(context);
    final result = await controller.sendAcKey(_selectedCodeset!, key);
    if (!mounted) return;
    setState(() {
      _sending = false;
      if (!result.ok) {
        _lastError = result.error ?? 'Failed to send command';
      }
    });
  }

  void _onPower() async {
    final hasPowerOn = _supportedKeys.contains(ir_keys.Key.powerOn);
    final hasPowerOff = _supportedKeys.contains(ir_keys.Key.powerOff);
    final key = !_displayPower
        ? (hasPowerOn ? ir_keys.Key.powerOn : ir_keys.Key.power)
        : (hasPowerOff ? ir_keys.Key.powerOff : ir_keys.Key.power);
    await _send(key);
    if (_lastError == null) {
      setState(() => _displayPower = !_displayPower);
    }
  }

  void _onTempUp() async {
    if (_displayTemp >= 30) return;
    await _send(ir_keys.Key.acTemperatureUp);
    if (_lastError == null) {
      setState(() => _displayTemp++);
    }
  }

  void _onTempDown() async {
    if (_displayTemp <= 16) return;
    await _send(ir_keys.Key.acTemperatureDown);
    if (_lastError == null) {
      setState(() => _displayTemp--);
    }
  }

  void _onMode() async {
    await _send(ir_keys.Key.acMode);
    if (_lastError == null) {
      setState(() => _displayModeIndex = (_displayModeIndex + 1) % _modes.length);
    }
  }

  void _onFan() async {
    await _send(ir_keys.Key.acFanSpeed);
    if (_lastError == null) {
      setState(() => _displayFanIndex = (_displayFanIndex + 1) % _fans.length);
    }
  }

  void _onSwing() async {
    await _send(ir_keys.Key.acSwing);
    if (_lastError == null) {
      setState(() => _displaySwing = !_displaySwing);
    }
  }

  void _onStop() async {
    await _send(ir_keys.Key.stop);
    if (_lastError == null) {
      setState(() => _displayPower = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final controller = RemoteScope.of(context);
    return Scaffold(
      backgroundColor: hex(AppColors.surface),
      appBar: AppBar(
        backgroundColor: hex(AppColors.surface),
        foregroundColor: hex(AppColors.onSurface),
        elevation: 0,
        title: Text(
          'AC Remote',
          style: gfont(AppType.headlineMd,
              color: hex(AppColors.onSurface), size: 18, weight: FontWeight.w600),
        ),
      ),
      body: _loading
          ? Center(
              child: Column(mainAxisSize: MainAxisSize.min, children: [
                CircularProgressIndicator(color: hex(AppColors.primary)),
                const SizedBox(height: AppSpacing.md),
                Text('Loading AC codesets...',
                    style: gfont(AppType.bodySm, color: hex(AppColors.onSurface))),
              ]),
            )
          : _brands.isEmpty
              ? _emptyState()
              : _body(controller),
    );
  }

  Widget _emptyState() => Center(
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.xl),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            Icon(Icons.ac_unit, size: 48, color: hex(AppColors.outlineVariant)),
            const SizedBox(height: AppSpacing.md),
            Text(
              'No AC codesets found in catalog',
              textAlign: TextAlign.center,
              style: gfont(AppType.bodySm, color: hex(AppColors.onSurface), size: 13),
            ),
          ]),
        ),
      );

  Widget _body(RemoteController controller) {
    return ListView(
      padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.lg, vertical: AppSpacing.sm),
      children: [
        if (!controller.hasIrHardware) _irWarning(),
        _brandPicker(),
        const SizedBox(height: AppSpacing.md),
        if (_codesets.isNotEmpty) ...[
          _codesetPicker(),
          const SizedBox(height: AppSpacing.lg),
        ],
        if (_selectedCodeset != null) ...[
          _statusPanel(),
          const SizedBox(height: AppSpacing.lg),
          _powerButton(),
          const SizedBox(height: AppSpacing.lg),
          _temperatureControl(),
          const SizedBox(height: AppSpacing.md),
          _modeRow(),
          const SizedBox(height: AppSpacing.sm),
          _secondaryRow(),
          if (_lastError != null) ...[
            const SizedBox(height: AppSpacing.md),
            Text(
              _lastError!,
              textAlign: TextAlign.center,
              style: gfont(AppType.bodySm, color: hex(AppColors.error), size: 11),
            ),
          ],
        ],
      ],
    );
  }

  Widget _irWarning() => Container(
        margin: const EdgeInsets.only(bottom: AppSpacing.md),
        padding: const EdgeInsets.all(AppSpacing.md),
        decoration: panel(
          fill: AppColors.surfaceContainerHigh,
          borderColor: AppColors.alertAmber,
          borderOpacity: 0.5,
        ),
        child: Row(children: [
          Icon(Icons.info_outline, size: 18, color: hex(AppColors.alertAmber)),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: Text(
              'No IR blaster detected. You can browse codesets but cannot transmit.',
              style: gfont(AppType.bodySm,
                  color: hex(AppColors.alertAmber), size: 11),
            ),
          ),
        ]),
      );

  Widget _brandPicker() => Container(
        padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.md, vertical: AppSpacing.sm),
        decoration: panel(),
        child: Row(children: [
          Icon(Icons.ac_unit, size: 20, color: hex(AppColors.primary)),
          const SizedBox(width: AppSpacing.sm),
          Text('Brand',
              style: gfont(AppType.bodySm,
                  color: hex(AppColors.onSurfaceVariant), size: 12)),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: DropdownButtonHideUnderline(
              child: DropdownButton<String>(
                value: _selectedBrand,
                isExpanded: true,
                dropdownColor: hex(AppColors.surfaceContainerHigh),
                style: gfont(AppType.bodyMd,
                    color: hex(AppColors.onSurface), weight: FontWeight.w600),
                icon: Icon(Icons.expand_more,
                    size: 18, color: hex(AppColors.onSurfaceVariant)),
                items: _brands
                    .map((b) => DropdownMenuItem(value: b, child: Text(b)))
                    .toList(),
                onChanged: (brand) {
                  if (brand == null || brand == _selectedBrand) return;
                  setState(() {
                    _selectedBrand = brand;
                    _codesets = [];
                    _selectedCodeset = null;
                    _supportedKeys = {};
                  });
                  _loadCodesetsForBrand(brand);
                },
              ),
            ),
          ),
        ]),
      );

  Widget _codesetPicker() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(left: 4, bottom: 6),
          child: Text(
            '${_codesets.length} codeset${_codesets.length == 1 ? '' : 's'} available',
            style: gfont(AppType.labelMonoSm,
                color: hex(AppColors.outline), size: 10),
          ),
        ),
        SizedBox(
          height: 36,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            itemCount: _codesets.length,
            separatorBuilder: (_, __) => const SizedBox(width: 8),
            itemBuilder: (_, i) {
              final entry = _codesets[i];
              final selected = entry.id == _selectedCodeset?.id;
              return GestureDetector(
                onTap: () {
                  if (selected) return;
                  setState(() {
                    _selectedCodeset = entry;
                    _supportedKeys = {};
                  });
                  _loadCodesetKeys(entry);
                },
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                  decoration: BoxDecoration(
                    color: selected
                        ? hex(AppColors.primary).withValues(alpha: 0.2)
                        : hex(AppColors.surfaceContainerHigh),
                    borderRadius: BorderRadius.circular(AppRadii.full),
                    border: Border.all(
                      color: selected
                          ? hex(AppColors.primary)
                          : hex(AppColors.outlineVariant).withValues(alpha: 0.3),
                    ),
                  ),
                  child: Text(
                    '${entry.displayName} (${entry.keyCount})',
                    style: gfont(AppType.bodySm,
                        color: selected
                            ? hex(AppColors.primary)
                            : hex(AppColors.onSurfaceVariant),
                        size: 11,
                        weight: selected ? FontWeight.w600 : FontWeight.w400),
                  ),
                ),
              );
            },
          ),
        ),
      ],
    );
  }

  Widget _powerButton() {
    final color = _displayPower ? AppColors.signalEmerald : AppColors.error;
    return Center(
      child: GestureDetector(
        onTap: _onPower,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          width: 80,
          height: 80,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: hex(color).withValues(alpha: _sending ? 0.3 : 0.15),
            border: Border.all(color: hex(color), width: 2.5),
            boxShadow: [
              BoxShadow(
                color: hex(color).withValues(alpha: 0.25),
                blurRadius: 16,
              ),
            ],
          ),
          child: Icon(
            Icons.power_settings_new,
            size: 36,
            color: hex(color),
          ),
        ),
      ),
    );
  }

  Widget _temperatureControl() => Container(
        padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.lg, vertical: AppSpacing.lg),
        decoration: panel(),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            _circleButton(
              icon: Icons.remove,
              onTap: _onTempDown,
              enabled: _displayTemp > 16,
            ),
            const SizedBox(width: AppSpacing.xl),
            Column(
              children: [
                Text(
                  '$_displayTemp',
                  style: gfont(AppType.headlineMd,
                      color: hex(AppColors.onSurface),
                      size: 42,
                      weight: FontWeight.w700),
                ),
                Text(
                  '°C',
                  style: gfont(AppType.bodySm,
                      color: hex(AppColors.onSurfaceVariant), size: 14),
                ),
              ],
            ),
            const SizedBox(width: AppSpacing.xl),
            _circleButton(
              icon: Icons.add,
              onTap: _onTempUp,
              enabled: _displayTemp < 30,
            ),
          ],
        ),
      );

  Widget _circleButton({
    required IconData icon,
    required VoidCallback onTap,
    bool enabled = true,
  }) =>
      GestureDetector(
        onTap: enabled ? onTap : null,
        child: Container(
          width: 48,
          height: 48,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: hex(enabled
                ? AppColors.surfaceContainerHigh
                : AppColors.surfaceContainerLow),
            border: Border.all(
              color: hex(AppColors.outlineVariant).withValues(alpha: 0.3),
            ),
          ),
          child: Icon(
            icon,
            size: 24,
            color: hex(enabled ? AppColors.onSurface : AppColors.outline),
          ),
        ),
      );

  Widget _statusPanel() {
    final hasMode = _supportedKeys.contains(ir_keys.Key.acMode);
    final hasFan = _supportedKeys.contains(ir_keys.Key.acFanSpeed);
    final hasSwing = _supportedKeys.contains(ir_keys.Key.acSwing);

    return Container(
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: panel(borderOpacity: 0.15),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceAround,
        children: [
          _statusItem(
            icon: _displayPower ? Icons.power : Icons.power_off,
            label: _displayPower ? 'ON' : 'OFF',
            color: _displayPower ? AppColors.signalEmerald : AppColors.outline,
          ),
          _statusItem(
            icon: Icons.thermostat,
            label: hasMode ? _modes[_displayModeIndex] : 'Mode',
            color: hasMode ? AppColors.beamCyan : AppColors.outline,
          ),
          _statusItem(
            icon: Icons.air,
            label: hasFan ? _fans[_displayFanIndex] : 'Fan',
            color: hasFan ? AppColors.primary : AppColors.outline,
          ),
          _statusItem(
            icon: Icons.swap_vert,
            label: hasSwing
                ? (_displaySwing ? 'On' : 'Off')
                : 'Swing',
            color: _displaySwing && hasSwing
                ? AppColors.signalEmerald
                : AppColors.outline,
          ),
        ],
      ),
    );
  }

  Widget _statusItem({
    required IconData icon,
    required String label,
    required int color,
  }) =>
      Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 18, color: hex(color)),
          const SizedBox(height: 4),
          Text(
            label,
            style: gfont(AppType.labelMonoSm,
                color: hex(color), size: 10, weight: FontWeight.w600),
          ),
        ],
      );

  Widget _modeRow() {
    final hasMode = _supportedKeys.contains(ir_keys.Key.acMode);
    final hasFan = _supportedKeys.contains(ir_keys.Key.acFanSpeed);
    final hasSwing = _supportedKeys.contains(ir_keys.Key.acSwing);

    return Wrap(
      spacing: 8,
      runSpacing: 8,
      alignment: WrapAlignment.center,
      children: [
        _chip(
          label: _modes[_displayModeIndex],
          icon: Icons.thermostat,
          onTap: _onMode,
          active: hasMode,
          enabled: hasMode,
        ),
        _chip(
          label: _fans[_displayFanIndex],
          icon: Icons.air,
          onTap: _onFan,
          active: hasFan,
          enabled: hasFan,
        ),
        _chip(
          label: 'Swing ${_displaySwing ? "On" : "Off"}',
          icon: Icons.swap_vert,
          onTap: _onSwing,
          active: _displaySwing && hasSwing,
          enabled: hasSwing,
        ),
      ],
    );
  }

  Widget _secondaryRow() {
    final hasStop = _supportedKeys.contains(ir_keys.Key.stop);
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      alignment: WrapAlignment.center,
      children: [
        _chip(
          label: 'Stop',
          icon: Icons.stop_rounded,
          onTap: _onStop,
          color: AppColors.error,
          enabled: hasStop,
        ),
      ],
    );
  }

  Widget _chip({
    required String label,
    required IconData icon,
    required VoidCallback onTap,
    bool active = false,
    bool enabled = true,
    int? color,
  }) {
    final c = color ?? AppColors.primary;
    final fg = !enabled
        ? AppColors.outline
        : active
            ? c
            : AppColors.onSurfaceVariant;
    return GestureDetector(
      onTap: enabled ? onTap : null,
      child: Opacity(
        opacity: enabled ? 1.0 : 0.45,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          decoration: BoxDecoration(
            color: active && enabled
                ? hex(c).withValues(alpha: 0.15)
                : hex(AppColors.surfaceContainerHigh),
            borderRadius: BorderRadius.circular(AppRadii.full),
            border: Border.all(
              color: active && enabled
                  ? hex(c).withValues(alpha: 0.6)
                  : hex(AppColors.outlineVariant).withValues(alpha: 0.3),
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, size: 16, color: hex(fg)),
              const SizedBox(width: 6),
              Text(
                label,
                style: gfont(AppType.bodySm,
                    color: hex(fg),
                    size: 12,
                    weight: active && enabled ? FontWeight.w600 : FontWeight.w400),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
