import 'package:audioplayers/audioplayers.dart';
import 'package:draggable_pos_keyboard/draggable_pos_keyboard.dart';
import 'package:flutter/material.dart';

import 'cart.dart';

void main() => runApp(const ExampleApp());

/// Plays `assets/click.wav` on every key.
///
/// The system click ([PosKeyboardOverlay.clickSound]) depends on the device's
/// "Touch sounds" setting and is silent on many POS terminals, so the example
/// plays its own file instead. It uses the low-latency player (Android
/// SoundPool) and mixes with other audio rather than taking audio focus.
class ClickSound {
  final _player = AudioPlayer();
  bool _ready = false;

  /// Loads the sound so the first key press is not late.
  Future<void> load() async {
    try {
      await _player.setAudioContext(
        AudioContextConfig(focus: AudioContextConfigFocus.mixWithOthers)
            .build(),
      );
      await _player.setPlayerMode(PlayerMode.lowLatency);
      await _player.setReleaseMode(ReleaseMode.stop);
      await _player.setSource(AssetSource('click.wav'));
      _ready = true;
    } catch (e) {
      debugPrint('Click sound not available: $e');
    }
  }

  /// Plays the click from the start, cutting off one still playing.
  Future<void> play() async {
    if (!_ready) return;
    try {
      await _player.stop();
      await _player.resume();
    } catch (e) {
      debugPrint('Click sound failed: $e');
    }
  }

  /// Frees the player.
  Future<void> dispose() => _player.dispose();
}

/// Example app for draggable_pos_keyboard.
///
/// The keyboard lives in [MaterialApp.builder], above the navigator, so the
/// same keyboard works on every screen and inside dialogs.
class ExampleApp extends StatefulWidget {
  /// Creates the example app.
  const ExampleApp({super.key});

  @override
  State<ExampleApp> createState() => _ExampleAppState();
}

class _ExampleAppState extends State<ExampleApp> {
  final click = ClickSound();
  late final keyboard = PosKeyboardController(onKey: (_) => click.play());
  Color brand = brandColors.first;
  bool dark = false;

  @override
  void initState() {
    super.initState();
    click.load();
  }

  @override
  void dispose() {
    keyboard.dispose();
    click.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      // The app's own colours. The keyboard is given no theme, so it takes
      // its colours from these and changes with them.
      theme: ThemeData(colorSchemeSeed: brand),
      darkTheme: ThemeData(colorSchemeSeed: brand, brightness: Brightness.dark),
      themeMode: dark ? ThemeMode.dark : ThemeMode.light,
      builder: (context, child) => PosKeyboardOverlay(
        controller: keyboard,
        // ClickSound plays through onKey; the system click is turned off
        // so a key never sounds twice.
        clickSound: false,
        child: child!,
      ),
      home: CheckoutScreen(
        keyboard: keyboard,
        brand: brand,
        onBrand: (c) => setState(() => brand = c),
        dark: dark,
        onToggleDark: () => setState(() => dark = !dark),
      ),
    );
  }
}

/// Brand colours to try; the app and its keyboard follow the one picked.
const brandColors = <Color>[
  Color(0xFF3F51B5), // indigo
  Color(0xFF009688), // teal
  Color(0xFFE65100), // orange
  Color(0xFFC2185B), // pink
  Color(0xFF2E7D32), // green
];

/// A small checkout form typed with the on-screen keyboard.
class CheckoutScreen extends StatefulWidget {
  /// Creates the screen.
  const CheckoutScreen({
    super.key,
    required this.keyboard,
    required this.brand,
    required this.onBrand,
    required this.dark,
    required this.onToggleDark,
  });

  /// The app's keyboard.
  final PosKeyboardController keyboard;

  /// The app's brand colour.
  final Color brand;

  /// Picks a new brand colour.
  final ValueChanged<Color> onBrand;

  /// Whether the app is in dark mode.
  final bool dark;

  /// Switches light and dark mode.
  final VoidCallback onToggleDark;

  @override
  State<CheckoutScreen> createState() => _CheckoutScreenState();
}

class _CheckoutScreenState extends State<CheckoutScreen> {
  final name = TextEditingController();
  final email = TextEditingController();
  final phone = TextEditingController();
  final amount = TextEditingController();
  String discount = '';

  PosKeyboardController get keyboard => widget.keyboard;

  @override
  void dispose() {
    for (final c in [name, email, phone, amount]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _openDiscountDialog({bool fixedKeyboard = false}) async {
    keyboard.hide();
    final result = await showDialog<String>(
      context: context,
      builder: (_) => fixedKeyboard
          ? FixedKeyboardDiscountDialog(onKey: keyboard.onKey)
          : DiscountDialog(keyboard: keyboard),
    );
    // The dialog's fields are gone: let go of them.
    keyboard.hide();
    if (result != null && mounted) setState(() => discount = result);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Draggable POS keyboard'),
        actions: [
          for (final c in brandColors)
            _BrandDot(
              color: c,
              selected: c == widget.brand,
              onTap: () => widget.onBrand(c),
            ),
          const SizedBox(width: 8),
          IconButton(
            tooltip: 'Dark mode',
            icon: Icon(widget.dark ? Icons.light_mode : Icons.dark_mode),
            onPressed: widget.onToggleDark,
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(24),
        children: [
          CartSection(keyboard: keyboard),
          const SizedBox(height: 24),
          PosKeyboardTextField(
            controller: name,
            keyboard: keyboard,
            decoration: const InputDecoration(labelText: 'Customer name'),
          ),
          PosKeyboardTextField(
            controller: email,
            keyboard: keyboard,
            inputType: PosKeyboardInputType.email,
            decoration: const InputDecoration(labelText: 'Email'),
          ),
          PosKeyboardTextField(
            controller: phone,
            keyboard: keyboard,
            inputType: PosKeyboardInputType.number,
            decoration: const InputDecoration(labelText: 'Phone'),
          ),
          PosKeyboardTextField(
            controller: amount,
            keyboard: keyboard,
            inputType: PosKeyboardInputType.amount,
            decoration: const InputDecoration(labelText: 'Amount tendered'),
            onSubmit: () => ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(content: Text('Tendered ${amount.text}')),
            ),
          ),
          const SizedBox(height: 24),
          FilledButton.icon(
            onPressed: _openDiscountDialog,
            icon: const Icon(Icons.percent),
            label: const Text('Add discount (dialog)'),
          ),
          const SizedBox(height: 12),
          OutlinedButton.icon(
            onPressed: () => _openDiscountDialog(fixedKeyboard: true),
            icon: const Icon(Icons.keyboard),
            label: const Text('Add discount (fixed keyboard)'),
          ),
          if (discount.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(top: 12),
              child: Text('Discount: $discount'),
            ),
        ],
      ),
    );
  }
}

/// A dialog whose fields are typed with the app's keyboard.
class DiscountDialog extends StatefulWidget {
  /// Creates the dialog.
  const DiscountDialog({super.key, required this.keyboard});

  /// The app's keyboard.
  final PosKeyboardController keyboard;

  @override
  State<DiscountDialog> createState() => _DiscountDialogState();
}

class _DiscountDialogState extends State<DiscountDialog> {
  final reason = TextEditingController();
  final value = TextEditingController();

  @override
  void dispose() {
    reason.dispose();
    value.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Discount'),
      content: SizedBox(
        width: 320,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            PosKeyboardTextField(
              controller: reason,
              keyboard: widget.keyboard,
              decoration: const InputDecoration(labelText: 'Reason'),
            ),
            PosKeyboardTextField(
              controller: value,
              keyboard: widget.keyboard,
              inputType: PosKeyboardInputType.amount,
              decoration: const InputDecoration(labelText: 'Amount off'),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancel'),
        ),
        FilledButton(
          onPressed: () =>
              Navigator.pop(context, '${value.text} (${reason.text})'),
          child: const Text('Apply'),
        ),
      ],
    );
  }
}

/// A dialog with the keyboard fixed inside it: only the keys, no close keys
/// and no panel, as part of the dialog. It has its own controller, so the
/// app's floating keyboard stays out of the way.
class FixedKeyboardDiscountDialog extends StatefulWidget {
  /// Creates the dialog.
  const FixedKeyboardDiscountDialog({
    super.key,
    this.onKey,
    this.theme,
  });

  /// Called for every key, for the click sound.
  final PosKeyCallback? onKey;

  /// Key colours; null follows the app's colours.
  final PosKeyboardTheme? theme;

  @override
  State<FixedKeyboardDiscountDialog> createState() =>
      _FixedKeyboardDiscountDialogState();
}

class _FixedKeyboardDiscountDialogState
    extends State<FixedKeyboardDiscountDialog> {
  late final keyboard = PosKeyboardController(onKey: widget.onKey);
  final reason = TextEditingController();
  final value = TextEditingController();

  @override
  void initState() {
    super.initState();
    // The keyboard is always there, so start typing into the first field.
    keyboard.attach(reason);
  }

  @override
  void dispose() {
    keyboard.dispose();
    reason.dispose();
    value.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Discount'),
      content: SizedBox(
        width: 620,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(children: [
              Expanded(
                child: PosKeyboardTextField(
                  controller: reason,
                  keyboard: keyboard,
                  decoration: const InputDecoration(labelText: 'Reason'),
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: PosKeyboardTextField(
                  controller: value,
                  keyboard: keyboard,
                  inputType: PosKeyboardInputType.amount,
                  decoration: const InputDecoration(labelText: 'Amount off'),
                ),
              ),
            ]),
            const SizedBox(height: 16),
            SizedBox(
              height: 270,
              child: PosKeyboardView.embedded(
                controller: keyboard,
                theme: widget.theme,
                clickSound: false, // the app plays its own click via onKey
              ),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancel'),
        ),
        FilledButton(
          onPressed: () =>
              Navigator.pop(context, '${value.text} (${reason.text})'),
          child: const Text('Apply'),
        ),
      ],
    );
  }
}

/// A round colour swatch in the app bar.
class _BrandDot extends StatelessWidget {
  const _BrandDot({
    required this.color,
    required this.selected,
    required this.onTap,
  });

  final Color color;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      selected: selected,
      label: 'Brand colour',
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          width: 28,
          height: 28,
          margin: const EdgeInsets.symmetric(horizontal: 4),
          decoration: BoxDecoration(
            color: color,
            shape: BoxShape.circle,
            border: Border.all(
              color: selected
                  ? Theme.of(context).colorScheme.onSurface
                  : Colors.transparent,
              width: 3,
            ),
          ),
        ),
      ),
    );
  }
}
