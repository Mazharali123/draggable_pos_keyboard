import 'package:draggable_pos_keyboard/draggable_pos_keyboard.dart';
import 'package:flutter/material.dart';

/// How a discount is given.
enum DiscountType {
  /// A fixed amount off the price.
  amount,

  /// A percentage of the price.
  percent,
}

/// A discount on one cart line.
@immutable
class Discount {
  /// Creates a discount of [value] in [type] units.
  const Discount(this.type, this.value);

  /// Amount or percent.
  final DiscountType type;

  /// The amount, or the percentage from 0 to 100.
  final double value;

  /// The money taken off [price].
  double off(double price) =>
      type == DiscountType.amount ? value : price * value / 100;

  /// Short text for the cart, such as `-1.50` or `-10%`.
  String get label => type == DiscountType.amount
      ? '-${value.toStringAsFixed(2)}'
      : '-${value.toStringAsFixed(0)}%';
}

/// One product in the cart.
class CartLine {
  /// Creates a line for [name] at [price].
  CartLine(this.name, this.price);

  /// Product name.
  final String name;

  /// Price before discount.
  final double price;

  /// The discount, if any.
  Discount? discount;

  /// Price after discount, never below zero.
  double get total =>
      (price - (discount?.off(price) ?? 0)).clamp(0, double.infinity);
}

/// A small POS cart: tap a product to set its discount.
class CartSection extends StatefulWidget {
  /// Creates the cart.
  const CartSection({
    super.key,
    required this.keyboard,
    this.theme,
  });

  /// The app's floating keyboard; hidden while the discount dialog is open.
  final PosKeyboardController keyboard;

  /// Key colours for the dialog's number pad; null follows the app.
  final PosKeyboardTheme? theme;

  @override
  State<CartSection> createState() => _CartSectionState();
}

class _CartSectionState extends State<CartSection> {
  final lines = [
    CartLine('Cappuccino', 4.50),
    CartLine('Chicken sandwich', 7.25),
    CartLine('Chocolate cake', 3.80),
  ];

  Future<void> _editDiscount(CartLine line) async {
    widget.keyboard.hide();
    final result = await showDialog<_DialogResult>(
      context: context,
      builder: (_) => ProductDiscountDialog(
        line: line,
        theme: widget.theme,
        onKey: widget.keyboard.onKey,
      ),
    );
    if (result == null || !mounted) return;
    setState(() => line.discount = result.discount);
  }

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final total = lines.fold<double>(0, (sum, l) => sum + l.total);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text('Cart', style: text.titleLarge),
        const SizedBox(height: 4),
        Text('Tap a product to give it a discount.', style: text.bodySmall),
        const SizedBox(height: 8),
        for (final line in lines)
          Card(
            child: ListTile(
              onTap: () => _editDiscount(line),
              title: Text(line.name),
              subtitle: line.discount == null
                  ? null
                  : Text(
                      'Discount ${line.discount!.label}',
                      style: TextStyle(color: Colors.green.shade700),
                    ),
              trailing: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(line.total.toStringAsFixed(2), style: text.titleMedium),
                  if (line.discount != null)
                    Text(
                      line.price.toStringAsFixed(2),
                      style: text.bodySmall?.copyWith(
                        decoration: TextDecoration.lineThrough,
                      ),
                    ),
                ],
              ),
            ),
          ),
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
          child: Row(children: [
            Text('Total', style: text.titleMedium),
            const Spacer(),
            Text(total.toStringAsFixed(2), style: text.titleLarge),
          ]),
        ),
      ],
    );
  }
}

/// What the dialog hands back: a discount, or null to remove it.
class _DialogResult {
  const _DialogResult(this.discount);
  final Discount? discount;
}

/// A compact dialog to set one product's discount, with a number pad fixed
/// inside it.
///
/// The dialog is as wide as the number pad, so the keys keep a normal POS
/// size and there is no empty space around them.
class ProductDiscountDialog extends StatefulWidget {
  /// Creates the dialog for [line].
  const ProductDiscountDialog({
    super.key,
    required this.line,
    this.theme,
    this.onKey,
  });

  /// The product being discounted.
  final CartLine line;

  /// Key colours; null follows the app's colours.
  final PosKeyboardTheme? theme;

  /// Called for every key, for the click sound.
  final PosKeyCallback? onKey;

  @override
  State<ProductDiscountDialog> createState() => _ProductDiscountDialogState();
}

class _ProductDiscountDialogState extends State<ProductDiscountDialog> {
  /// Width of the dialog's content and of the number pad.
  static const _width = 300.0;

  /// Height of one key row; four rows make the pad.
  static const _rowHeight = 62.0;

  /// A number pad with `00` for quick amounts: 00, 0 and backspace.
  static const _layouts = PosKeyboardLayouts(
    numeric: [
      ['1', '2', '3'],
      ['4', '5', '6'],
      ['7', '8', '9'],
      ['00', '0'],
    ],
  );

  late final keyboard = PosKeyboardController(
    onKey: widget.onKey,
    numPadWidth: _width,
  );
  final value = TextEditingController();
  late DiscountType type = widget.line.discount?.type ?? DiscountType.amount;

  double get price => widget.line.price;

  PosKeyboardInputType get _inputType => type == DiscountType.amount
      ? PosKeyboardInputType.amount
      : PosKeyboardInputType.number;

  double get _entered => double.tryParse(value.text) ?? 0;

  String? get _error {
    if (type == DiscountType.percent && _entered > 100) return 'Max 100%';
    if (type == DiscountType.amount && _entered > price) {
      return 'More than the price';
    }
    return null;
  }

  @override
  void initState() {
    super.initState();
    final d = widget.line.discount;
    if (d != null) {
      value.text = d.type == DiscountType.amount
          ? d.value.toStringAsFixed(2)
          : d.value.toStringAsFixed(0);
    }
    value.addListener(_changed);
    keyboard.attach(value, inputType: _inputType);
  }

  void _changed() => setState(() {});

  @override
  void dispose() {
    value.removeListener(_changed);
    keyboard.dispose();
    value.dispose();
    super.dispose();
  }

  void _setType(DiscountType next) {
    if (next == type) return;
    setState(() => type = next);
    value.text = '';
    keyboard.attach(value, inputType: _inputType);
  }

  void _apply() {
    Navigator.pop(
      context,
      _DialogResult(_entered == 0 ? null : Discount(type, _entered)),
    );
  }

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final error = _error;
    final newPrice =
        (price - Discount(type, _entered).off(price)).clamp(0, double.infinity);

    return AlertDialog(
      titlePadding: const EdgeInsets.fromLTRB(24, 20, 24, 0),
      contentPadding: const EdgeInsets.fromLTRB(24, 12, 24, 0),
      actionsPadding: const EdgeInsets.fromLTRB(24, 8, 24, 16),
      title: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(widget.line.name),
          Text('Price ${price.toStringAsFixed(2)}', style: text.bodyMedium),
        ],
      ),
      content: SizedBox(
        width: _width,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            SegmentedButton<DiscountType>(
              segments: const [
                ButtonSegment(
                  value: DiscountType.amount,
                  label: Text('Amount'),
                ),
                ButtonSegment(value: DiscountType.percent, label: Text('%')),
              ],
              selected: {type},
              showSelectedIcon: false,
              onSelectionChanged: (s) => _setType(s.first),
            ),
            const SizedBox(height: 12),
            PosKeyboardTextField(
              controller: value,
              keyboard: keyboard,
              inputType: _inputType,
              textAlign: TextAlign.end,
              style: text.headlineSmall,
              decoration: InputDecoration(
                labelText: 'Discount',
                suffixText: type == DiscountType.percent ? '%' : null,
                border: const OutlineInputBorder(),
                isDense: true,
                errorText: error,
              ),
            ),
            const SizedBox(height: 8),
            Row(children: [
              Text('New price', style: text.bodyMedium),
              const Spacer(),
              Text(newPrice.toStringAsFixed(2), style: text.titleMedium),
            ]),
            const SizedBox(height: 12),
            SizedBox(
              height: _rowHeight * 4,
              child: PosKeyboardView.embedded(
                controller: keyboard,
                theme: widget.theme,
                layouts: _layouts,
                clickSound: false, // the app plays its own click via onKey
              ),
            ),
          ],
        ),
      ),
      actions: [
        if (widget.line.discount != null)
          TextButton(
            onPressed: () => Navigator.pop(context, const _DialogResult(null)),
            child: const Text('Remove'),
          ),
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancel'),
        ),
        FilledButton(
          onPressed: error == null ? _apply : null,
          child: const Text('Apply'),
        ),
      ],
    );
  }
}
