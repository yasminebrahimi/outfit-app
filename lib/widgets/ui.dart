import 'package:flutter/material.dart';

import '../theme.dart';

/// Big screen title like the design ("Wardrobe", "Outfits"), with an optional button on the right.
class PageHeader extends StatelessWidget {
  const PageHeader(this.title, {super.key, this.trailing});
  final String title;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(24, 12, 24, 0),
      child: Row(children: [
        Expanded(
          child: Text(title, style: const TextStyle(fontSize: 30, fontWeight: FontWeight.w700, letterSpacing: -0.6)),
        ),
        ?trailing,
      ]),
    );
  }
}

/// Round 44px button with a thin border (search, add…).
class RoundButton extends StatelessWidget {
  const RoundButton({super.key, required this.icon, required this.label, required this.onTap, this.dark = false});
  final IconData icon;
  final String label;
  final VoidCallback onTap;
  final bool dark;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: label,
      child: InkResponse(
        onTap: onTap,
        radius: 26,
        child: Container(
          width: 44,
          height: 44,
          decoration: BoxDecoration(
            color: dark ? AppColors.text : Colors.white,
            shape: BoxShape.circle,
            border: dark ? null : Border.all(color: AppColors.line),
          ),
          child: Icon(icon, size: 22, color: dark ? Colors.white : AppColors.text),
        ),
      ),
    );
  }
}

/// Grey pill with options; the selected one is white.
class PillSwitch extends StatelessWidget {
  const PillSwitch({super.key, required this.labels, required this.selected, required this.onChanged});
  final List<String> labels;
  final int selected;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(color: const Color(0xFFF5F5F5), borderRadius: BorderRadius.circular(999)),
      child: Row(children: [
        for (var i = 0; i < labels.length; i++)
          Expanded(
            child: Semantics(
              button: true,
              selected: i == selected,
              child: GestureDetector(
                onTap: () => onChanged(i),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 150),
                  height: 38,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: i == selected ? Colors.white : Colors.transparent,
                    borderRadius: BorderRadius.circular(999),
                    boxShadow: i == selected
                        ? const [BoxShadow(color: Color(0x0F000000), blurRadius: 2, offset: Offset(0, 1))]
                        : null,
                  ),
                  child: Text(labels[i],
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: i == selected ? FontWeight.w600 : FontWeight.w500,
                        color: i == selected ? AppColors.text : AppColors.muted,
                      )),
                ),
              ),
            ),
          ),
      ]),
    );
  }
}

/// Friendly empty screen: icon in a pink circle, title, text, button.
class EmptyState extends StatelessWidget {
  const EmptyState({super.key, required this.icon, required this.title, this.text, this.button, this.onTap});
  final IconData icon;
  final String title;
  final String? text;
  final String? button;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Container(
            width: 72,
            height: 72,
            decoration: const BoxDecoration(color: AppColors.blushSoft, shape: BoxShape.circle),
            child: Icon(icon, size: 32, color: AppColors.text),
          ),
          const SizedBox(height: 16),
          Text(title, textAlign: TextAlign.center, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
          if (text != null) ...[
            const SizedBox(height: 6),
            Text(text!, textAlign: TextAlign.center, style: const TextStyle(fontSize: 14, color: AppColors.muted, height: 1.4)),
          ],
          if (button != null) ...[
            const SizedBox(height: 20),
            FilledButton(
              style: FilledButton.styleFrom(minimumSize: const Size(200, 48)),
              onPressed: onTap,
              child: Text(button!),
            ),
          ],
        ]),
      ),
    );
  }
}

/// Category pills: the selected one is pale pink with a black outline.
class CategoryPills extends StatelessWidget {
  const CategoryPills({super.key, required this.options, required this.labels, required this.selected, required this.onTap});
  final List<String> options;
  final Map<String, String> labels;
  final String? selected;
  final ValueChanged<String> onTap;

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [
        for (final c in options)
          Semantics(
            button: true,
            selected: selected == c,
            child: GestureDetector(
              onTap: () => onTap(c),
              child: Container(
                height: 40,
                padding: const EdgeInsets.symmetric(horizontal: 16),
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: selected == c ? AppColors.blushSoft : Colors.white,
                  borderRadius: BorderRadius.circular(999),
                  border: Border.all(
                    color: selected == c ? AppColors.text : AppColors.chipBorder,
                    width: selected == c ? 1.5 : 1,
                  ),
                ),
                child: Text(labels[c] ?? c,
                    style: TextStyle(fontSize: 14, fontWeight: selected == c ? FontWeight.w600 : FontWeight.w500)),
              ),
            ),
          ),
      ],
    );
  }
}

/// Dashed-looking "+" tile used at the start or end of a grid.
class AddTile extends StatelessWidget {
  const AddTile({super.key, required this.label, required this.onTap});
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: label,
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: AppColors.chipBorder, width: 1.5),
          ),
          child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
            Container(
              width: 44,
              height: 44,
              decoration: const BoxDecoration(color: AppColors.blush, shape: BoxShape.circle),
              child: const Icon(Icons.add, color: AppColors.text),
            ),
            const SizedBox(height: 10),
            Text(label, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w500)),
          ]),
        ),
      ),
    );
  }
}
