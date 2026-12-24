import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:uuid/uuid.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/utils/currency_formatter.dart';
import '../../../../data/models/customer.dart';
import '../../../../data/models/cart_item.dart';
import '../../../../providers/cart_provider.dart';
import '../../../../providers/customer_provider.dart';
import '../../../../providers/shop_provider.dart';
import '../../../../providers/product_provider.dart';
import '../../../../providers/locale_provider.dart';
import 'package:shop_pos/screens/widgets/product_image_view.dart';
import '../../../../core/services/sound_service.dart';
import '../../../../core/services/contact_service.dart';
import 'payment_dialog.dart';

class CartPanel extends StatefulWidget {
  final VoidCallback? onCompleted;

  const CartPanel({super.key, this.onCompleted});

  @override
  State<CartPanel> createState() => _CartPanelState();
}

class _CartPanelState extends State<CartPanel> {
  final TextEditingController _discountController = TextEditingController();

  @override
  void dispose() {
    _discountController.dispose();
    super.dispose();
  }

  void _showCustomerPicker(BuildContext context) {
    showModalBottomSheet(
      context: context,
      useSafeArea: true,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(16))),
      builder: (ctx) {
        final custProvider = ctx.watch<CustomerProvider>();
        final cart = ctx.read<CartProvider>();

        return SafeArea(
          top: false,
          bottom: true,
          child: Container(
            padding: const EdgeInsets.all(16),
            constraints: const BoxConstraints(maxHeight: 450),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text('Select Customer', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                  TextButton.icon(
                    icon: const Icon(Icons.person_add, size: 16),
                    label: const Text('New'),
                    onPressed: () {
                      Navigator.pop(ctx);
                      _showAddCustomerDialog(context);
                    },
                  ),
                ],
              ),
              const SizedBox(height: 8),
              TextField(
                decoration: const InputDecoration(
                  hintText: 'Search by name or mobile...',
                  prefixIcon: Icon(Icons.search),
                ),
                onChanged: (q) => custProvider.setSearchQuery(q),
              ),
              const SizedBox(height: 12),
              ListTile(
                leading: const CircleAvatar(child: Icon(Icons.person_outline)),
                title: const Text('Walk-in Customer'),
                selected: cart.customer == null,
                onTap: () {
                  cart.setCustomer(null);
                  Navigator.pop(ctx);
                },
              ),
              const Divider(),
              Expanded(
                child: ListView.builder(
                  itemCount: custProvider.filteredCustomers.length,
                  itemBuilder: (context, i) {
                    final cust = custProvider.filteredCustomers[i];
                    final isSelected = cart.customer?.id == cust.id;

                    return ListTile(
                      leading: CircleAvatar(
                        backgroundColor: isSelected ? AppColors.primary : AppColors.lightMuted,
                        child: Text(cust.name.substring(0, 1).toUpperCase()),
                      ),
                      title: Text(cust.name, style: const TextStyle(fontWeight: FontWeight.w600)),
                      subtitle: Text(cust.phone ?? 'No phone'),
                      trailing: cust.balance > 0
                          ? Text(
                              'Due: ${CurrencyFormatter.format(cust.balance)}',
                              style: const TextStyle(color: AppColors.error, fontWeight: FontWeight.bold, fontSize: 12),
                            )
                          : null,
                      onTap: () {
                        cart.setCustomer(cust);
                        Navigator.pop(ctx);
                      },
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      );
    },
  );
  }

  void _showClearCartConfirmationDialog(BuildContext context, CartProvider cart) {
    if (cart.lines.isEmpty) return;
    SoundService.instance.playButtonClick();
    final isHindi = Provider.of<LocaleProvider>(context, listen: false).localeCode == 'hi';

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: AppColors.error.withOpacity(0.12),
                shape: BoxShape.circle,
              ),
              child: const Icon(Icons.delete_forever_rounded, color: AppColors.error, size: 24),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                isHindi ? 'कार्ट खाली करें?' : 'Clear Cart?',
                style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 17),
              ),
            ),
          ],
        ),
        content: Text(
          isHindi
              ? 'क्या आप वाकई पूरा कार्ट खाली करना चाहते हैं? इसमें जोड़े गए सभी ${cart.lines.length} आइटम हट जाएंगे।'
              : 'Are you sure you want to remove all ${cart.lines.length} items from the cart? This action cannot be undone.',
          style: const TextStyle(fontSize: 14, color: AppColors.lightTextSecondary, height: 1.4),
        ),
        actionsPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        actions: [
          OutlinedButton(
            style: OutlinedButton.styleFrom(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
            ),
            onPressed: () => Navigator.of(ctx).pop(),
            child: Text(
              isHindi ? 'रद्द करें' : 'Cancel',
              style: const TextStyle(fontWeight: FontWeight.w600),
            ),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.error,
              foregroundColor: Colors.white,
              elevation: 0,
              padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 10),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
            ),
            onPressed: () {
              Navigator.of(ctx).pop();
              SoundService.instance.playDelete();
              cart.clear();
              _discountController.clear();
            },
            child: Text(
              isHindi ? 'हाँ, खाली करें' : 'Yes, Delete',
              style: const TextStyle(fontWeight: FontWeight.bold),
            ),
          ),
        ],
      ),
    );
  }

  void _showEditRateDialog(BuildContext context, CartItem item, CartProvider cart) {
    SoundService.instance.playButtonClick();
    final localeCode = Provider.of<LocaleProvider>(context, listen: false).localeCode;
    final rateCtrl = TextEditingController(
      text: item.price % 1 == 0 ? item.price.toInt().toString() : item.price.toStringAsFixed(2),
    );

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Row(
          children: [
            const Icon(Icons.edit_note_rounded, color: Color(0xFF00875A), size: 24),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                'Update Rate',
                style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
              ),
            ),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              item.localizedName(localeCode),
              style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
            ),
            const SizedBox(height: 4),
            Text(
              'Current Rate: ₹${item.price} per ${item.unit}  •  Qty: ${item.qty} ${item.unit}',
              style: const TextStyle(fontSize: 11.5, color: Colors.grey),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: rateCtrl,
              autofocus: true,
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
              decoration: InputDecoration(
                labelText: 'New Rate (₹ per ${item.unit}) *',
                prefixIcon: const Icon(Icons.currency_rupee),
                border: const OutlineInputBorder(),
                isDense: true,
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF00875A),
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
            ),
            onPressed: () {
              final newRate = double.tryParse(rateCtrl.text.trim());
              if (newRate != null && newRate >= 0) {
                cart.setPrice(item.productId, item.name, newRate);
                SoundService.instance.playSuccess();
                Navigator.pop(ctx);
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    backgroundColor: const Color(0xFF00875A),
                    duration: const Duration(seconds: 2),
                    content: Text('\'${item.name}\' rate updated to ₹$newRate'),
                  ),
                );
              }
            },
            child: const Text('Save'),
          ),
        ],
      ),
    );
  }

  void _showEditItemDiscountDialog(BuildContext context, CartItem item, CartProvider cart) {
    SoundService.instance.playButtonClick();
    final localeCode = Provider.of<LocaleProvider>(context, listen: false).localeCode;
    String discType = (item.discountType == 'amount') ? 'amount' : 'percent';
    final discCtrl = TextEditingController(
      text: item.discountValue > 0
          ? (item.discountValue % 1 == 0
              ? item.discountValue.toInt().toString()
              : item.discountValue.toStringAsFixed(2))
          : '',
    );

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDlgState) {
          final rawVal = double.tryParse(discCtrl.text.trim()) ?? 0.0;
          final gross = item.grossTotal;
          final previewOff = rawVal <= 0
              ? 0.0
              : (discType == 'percent'
                  ? gross * (rawVal.clamp(0.0, 100.0) / 100.0)
                  : rawVal.clamp(0.0, gross));
          final previewNet = (gross - previewOff).clamp(0.0, gross);
          final presets = discType == 'percent'
              ? [5.0, 10.0, 15.0, 20.0]
              : [5.0, 10.0, 20.0, 50.0];

          return AlertDialog(
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
            title: Row(
              children: const [
                Icon(Icons.local_offer_rounded, color: Color(0xFFEA580C), size: 22),
                SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'आइटम छूट (Item Discount)',
                    style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                  ),
                ),
              ],
            ),
            content: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    item.localizedName(localeCode),
                    style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
                  ),
                  Text(
                    '${item.qty % 1 == 0 ? item.qty.toInt() : item.qty.toStringAsFixed(2)} ${item.unit} × ₹${item.price.toStringAsFixed(item.price % 1 == 0 ? 0 : 2)} = ₹${gross.toStringAsFixed(2)}',
                    style: const TextStyle(fontSize: 12, color: Colors.grey),
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: discCtrl,
                          autofocus: true,
                          keyboardType: const TextInputType.numberWithOptions(decimal: true),
                          decoration: InputDecoration(
                            labelText: discType == 'percent' ? 'छूट (%)' : 'छूट (₹)',
                            prefixText: discType == 'amount' ? '₹ ' : null,
                            suffixText: discType == 'percent' ? '%' : null,
                            border: const OutlineInputBorder(),
                            isDense: true,
                          ),
                          onChanged: (_) => setDlgState(() {}),
                        ),
                      ),
                      const SizedBox(width: 8),
                      ToggleButtons(
                        isSelected: [discType == 'percent', discType == 'amount'],
                        onPressed: (idx) {
                          SoundService.instance.playClick();
                          setDlgState(() {
                            discType = idx == 0 ? 'percent' : 'amount';
                          });
                        },
                        borderRadius: BorderRadius.circular(8),
                        selectedColor: Colors.white,
                        fillColor: const Color(0xFFEA580C),
                        constraints: const BoxConstraints(minWidth: 42, minHeight: 40),
                        children: const [
                          Text('%', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
                          Text('₹', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
                        ],
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    children: presets.map((p) {
                      final label = discType == 'percent' ? '${p.toInt()}%' : '₹${p.toInt()}';
                      return ActionChip(
                        label: Text(label, style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.bold)),
                        onPressed: () {
                          SoundService.instance.playClick();
                          discCtrl.text = p.toInt().toString();
                          setDlgState(() {});
                        },
                      );
                    }).toList(),
                  ),
                  const SizedBox(height: 12),
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: const Color(0xFFEA580C).withValues(alpha: 0.08),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Column(
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            const Text('छूट (Discount):', style: TextStyle(fontSize: 12)),
                            Text(
                              '-₹${previewOff.toStringAsFixed(2)}',
                              style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.bold, color: Color(0xFFEA580C)),
                            ),
                          ],
                        ),
                        const SizedBox(height: 2),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            const Text('नया कुल (After Disc):', style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.bold)),
                            Text(
                              '₹${previewNet.toStringAsFixed(2)}',
                              style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w900, color: Color(0xFF00875A)),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            actions: [
              TextButton(
                onPressed: () {
                  cart.setItemDiscount(item.productId, item.name, null, 0.0);
                  Navigator.pop(ctx);
                },
                child: const Text('हटाएं (0)', style: TextStyle(color: AppColors.error)),
              ),
              TextButton(
                onPressed: () => Navigator.pop(ctx),
                child: const Text('Cancel'),
              ),
              ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFFEA580C),
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                ),
                onPressed: () {
                  final v = double.tryParse(discCtrl.text.trim()) ?? 0.0;
                  cart.setItemDiscount(item.productId, item.name, discType, v);
                  Navigator.pop(ctx);
                },
                child: const Text('Apply'),
              ),
            ],
          );
        },
      ),
    );
  }

  void _showAddCustomerDialog(BuildContext context) {
    final nameCtrl = TextEditingController();
    final phoneCtrl = TextEditingController();

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Text('Add New Customer', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              SizedBox(
                width: double.infinity,
                child: OutlinedButton.icon(
                  onPressed: () async {
                    final res = await ContactService.pickContact();
                    if (!ctx.mounted) return;
                    if (res != null) {
                      if (res.permissionDenied) {
                        ScaffoldMessenger.of(ctx).showSnackBar(
                          const SnackBar(
                            content: Text('कॉन्टैक्ट चुनने के लिए कृपया Contacts परमिशन चालू करें।'),
                            backgroundColor: AppColors.error,
                          ),
                        );
                        return;
                      }
                      if (res.name.isNotEmpty) nameCtrl.text = res.name;
                      if (res.phone.isNotEmpty) phoneCtrl.text = res.phone;
                    }
                  },
                  icon: const Icon(Icons.perm_contact_calendar_outlined, size: 18),
                  label: const Text('Import from Contacts'),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: AppColors.primary,
                    side: const BorderSide(color: AppColors.primary),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                  ),
                ),
              ),
              const SizedBox(height: 10),
              TextField(controller: nameCtrl, decoration: const InputDecoration(labelText: 'Customer Name *')),
              const SizedBox(height: 10),
              TextField(controller: phoneCtrl, keyboardType: TextInputType.phone, decoration: const InputDecoration(labelText: 'Phone Number (Optional)')),
            ],
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
          ElevatedButton(
            onPressed: () async {
              final name = nameCtrl.text.trim();
              if (name.isEmpty) return;
              final shop = context.read<ShopProvider>().shop;
              final cust = await context.read<CustomerProvider>().addCustomer(
                    Customer(
                      id: const Uuid().v4(),
                      shopId: shop.id,
                      name: name,
                      phone: phoneCtrl.text.trim().isEmpty ? null : phoneCtrl.text.trim(),
                      createdAt: DateTime.now(),
                    ),
                  );
              if (context.mounted) {
                context.read<CartProvider>().setCustomer(cust);
                Navigator.pop(ctx);
              }
            },
            child: const Text('Save & Select'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final cart = context.watch<CartProvider>();
    final localeCode = context.watch<LocaleProvider>().localeCode;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    // Auto-clear discount input if cart is empty and discount is reset
    if (cart.discount == 0 && cart.lines.isEmpty && _discountController.text.isNotEmpty) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && cart.discount == 0 && cart.lines.isEmpty) {
          _discountController.clear();
        }
      });
    } else if (cart.isEditingBill &&
        cart.discount > 0 &&
        _discountController.text.isEmpty) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && cart.isEditingBill && cart.discount > 0) {
          _discountController.text = cart.discount.toStringAsFixed(0);
        }
      });
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (cart.isEditingBill)
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            decoration: BoxDecoration(
              color: Colors.amber.shade50,
              border: Border(
                bottom: BorderSide(color: Colors.amber.shade300),
              ),
            ),
            child: Row(
              children: [
                Icon(Icons.edit_note_rounded,
                    size: 18, color: Colors.amber.shade900),
                const SizedBox(width: 6),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'बिल #${cart.editingSale!.billNo} एडिट हो रहा है',
                        style: TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w800,
                          color: Colors.amber.shade900,
                        ),
                      ),
                      Text(
                        cart.editingSale!.isEdited
                            ? 'पहले ${cart.editingSale!.editCount} बार एडिट किया गया • सेव करने के लिए Checkout दबाएँ'
                            : 'आइटम जोड़ें/हटाएँ और सेव करने के लिए Checkout दबाएँ',
                        style: TextStyle(
                          fontSize: 10,
                          color: Colors.amber.shade800,
                        ),
                      ),
                    ],
                  ),
                ),
                TextButton(
                  onPressed: () {
                    SoundService.instance.playButtonClick();
                    cart.cancelEditing();
                    _discountController.clear();
                    widget.onCompleted?.call();
                  },
                  style: TextButton.styleFrom(
                    foregroundColor: AppColors.error,
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                    minimumSize: Size.zero,
                    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  ),
                  child: const Text('रद्द करें',
                      style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.bold)),
                ),
              ],
            ),
          ),
        // Top Customer Header
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          decoration: BoxDecoration(
            color: Theme.of(context).cardColor,
            border: Border(bottom: BorderSide(color: Theme.of(context).dividerColor)),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: InkWell(
                  onTap: () => _showCustomerPicker(context),
                  child: Row(
                    children: [
                      CircleAvatar(
                        radius: 16,
                        backgroundColor: cart.customer != null ? AppColors.primarySurface : AppColors.lightMuted,
                        child: Icon(
                          cart.customer != null ? Icons.person : Icons.person_outline,
                          size: 18,
                          color: cart.customer != null ? AppColors.primary : AppColors.lightTextSecondary,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              cart.customer?.name ?? 'Walk-in Customer',
                              style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
                              overflow: TextOverflow.ellipsis,
                            ),
                            Text(
                              cart.customer?.phone ?? 'Click to select customer',
                              style: const TextStyle(fontSize: 11, color: AppColors.lightTextSecondary),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              OutlinedButton.icon(
                icon: const Icon(Icons.swap_horiz, size: 14),
                label: const Text('Change', style: TextStyle(fontSize: 11)),
                style: OutlinedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  visualDensity: VisualDensity.compact,
                ),
                onPressed: () => _showCustomerPicker(context),
              ),
            ],
          ),
        ),

        // Cart Line Items List
        Expanded(
          child: cart.lines.isEmpty
              ? Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.shopping_cart_outlined, size: 48, color: AppColors.lightTextSecondary.withOpacity(0.5)),
                      const SizedBox(height: 8),
                      const Text(
                        'Cart is empty\nTap items to add to bill',
                        textAlign: TextAlign.center,
                        style: TextStyle(color: AppColors.lightTextSecondary, fontSize: 13),
                      ),
                    ],
                  ),
                )
              : ListView.separated(
                  padding: const EdgeInsets.all(12),
                  itemCount: cart.lines.length,
                  separatorBuilder: (_, __) => const Divider(height: 1),
                  itemBuilder: (context, i) {
                    final item = cart.lines[i];
                    final step = item.unit.toLowerCase() == 'kg' ? 0.25 : 1.0;
                    final isDark = Theme.of(context).brightness == Brightness.dark;

                    return Dismissible(
                      key: ValueKey('cart_line_${item.productId ?? item.name}_$i'),
                      direction: DismissDirection.endToStart,
                      background: Container(
                        alignment: Alignment.centerRight,
                        padding: const EdgeInsets.symmetric(horizontal: 16),
                        decoration: BoxDecoration(
                          color: AppColors.error,
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: const Row(
                          mainAxisAlignment: MainAxisAlignment.end,
                          children: [
                            Icon(Icons.delete_sweep_rounded, color: Colors.white, size: 22),
                            SizedBox(width: 4),
                            Text(
                              'Remove',
                              style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 13),
                            ),
                          ],
                        ),
                      ),
                      onDismissed: (_) {
                        SoundService.instance.playDelete();
                        cart.removeLine(item.productId, item.name);
                        ScaffoldMessenger.of(context).clearSnackBars();
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            behavior: SnackBarBehavior.floating,
                            margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                            duration: const Duration(milliseconds: 900),
                            content: Text('\'${item.name}\' removed from bill'),
                            action: SnackBarAction(
                              label: 'Undo',
                              textColor: Colors.amber,
                              onPressed: () => cart.addLine(item),
                            ),
                          ),
                        );
                      },
                      child: Padding(
                        padding: const EdgeInsets.symmetric(vertical: 8),
                        child: Row(
                          children: [
                            ProductImageView(
                              imageUrl: item.imageUrl,
                              fallbackIcon: item.icon,
                              size: 38,
                              borderRadius: 6,
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    item.localizedName(localeCode),
                                    style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
                                    maxLines: 2,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                  const SizedBox(height: 2),
                                  // Editable Rate with pencil icon + Per-Item Discount chip
                                  Wrap(
                                    spacing: 6,
                                    runSpacing: 3,
                                    crossAxisAlignment: WrapCrossAlignment.center,
                                    children: [
                                      InkWell(
                                        onTap: () => _showEditRateDialog(context, item, cart),
                                        borderRadius: BorderRadius.circular(4),
                                        child: Row(
                                          mainAxisSize: MainAxisSize.min,
                                          children: [
                                            Text(
                                              '₹${item.price.toStringAsFixed(item.price % 1 == 0 ? 0 : 2)}/${item.unit}',
                                              style: TextStyle(
                                                fontSize: 11.5,
                                                fontWeight: FontWeight.w600,
                                                color: isDark ? Colors.white70 : Colors.black87,
                                              ),
                                            ),
                                            const SizedBox(width: 2),
                                            const Icon(Icons.edit_outlined, size: 11, color: Color(0xFF00875A)),
                                          ],
                                        ),
                                      ),
                                      InkWell(
                                        onTap: () => _showEditItemDiscountDialog(context, item, cart),
                                        borderRadius: BorderRadius.circular(5),
                                        child: Container(
                                          padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1.5),
                                          decoration: BoxDecoration(
                                            color: item.hasDiscount
                                                ? const Color(0xFFEA580C).withValues(alpha: 0.14)
                                                : (isDark ? const Color(0xFF1E293B) : Colors.grey.shade100),
                                            borderRadius: BorderRadius.circular(5),
                                            border: Border.all(
                                              color: item.hasDiscount
                                                  ? const Color(0xFFEA580C).withValues(alpha: 0.55)
                                                  : Colors.grey.withValues(alpha: 0.4),
                                            ),
                                          ),
                                          child: Row(
                                            mainAxisSize: MainAxisSize.min,
                                            children: [
                                              Icon(
                                                Icons.local_offer_outlined,
                                                size: 10,
                                                color: item.hasDiscount ? const Color(0xFFEA580C) : Colors.grey.shade600,
                                              ),
                                              const SizedBox(width: 2.5),
                                              Text(
                                                item.hasDiscount
                                                    ? '${item.discountRuleLabel} (-₹${item.discountAmount.toStringAsFixed(item.discountAmount % 1 == 0 ? 0 : 2)})'
                                                    : '+ Disc',
                                                style: TextStyle(
                                                  fontSize: 9.5,
                                                  fontWeight: FontWeight.w700,
                                                  color: item.hasDiscount ? const Color(0xFFEA580C) : Colors.grey.shade600,
                                                ),
                                              ),
                                            ],
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                            ),
                            // Qty buttons with High-Contrast Quantity Pill
                            Row(
                              children: [
                                IconButton(
                                  icon: const Icon(Icons.remove_circle_outline, size: 20),
                                  visualDensity: VisualDensity.compact,
                                  onPressed: () {
                                    if (item.qty <= step) {
                                      SoundService.instance.playDelete();
                                    } else {
                                      SoundService.instance.playClick();
                                    }
                                    cart.setQty(item.productId, item.name, item.qty - step);
                                  },
                                ),
                                Container(
                                  constraints: const BoxConstraints(minWidth: 46),
                                  padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 4),
                                  alignment: Alignment.center,
                                  decoration: BoxDecoration(
                                    color: isDark ? const Color(0xFF1E293B) : const Color(0xFFF1F5F9),
                                    borderRadius: BorderRadius.circular(6),
                                    border: Border.all(
                                      color: isDark ? const Color(0xFF10B981) : const Color(0xFF00875A).withValues(alpha: 0.3),
                                      width: isDark ? 1.5 : 1.0,
                                    ),
                                  ),
                                  child: Text(
                                    item.qty % 1 == 0 ? '${item.qty.toInt()} ${item.unit}' : '${item.qty.toStringAsFixed(2)} ${item.unit}',
                                    style: TextStyle(
                                      fontWeight: FontWeight.w900,
                                      fontSize: 12.5,
                                      color: isDark ? const Color(0xFF34D399) : const Color(0xFF00875A),
                                      letterSpacing: 0.2,
                                    ),
                                  ),
                                ),
                                IconButton(
                                  icon: const Icon(Icons.add_circle_outline, size: 20),
                                  visualDensity: VisualDensity.compact,
                                  onPressed: () {
                                    final shop = context.read<ShopProvider>().shop;
                                    final productProv = context.read<ProductProvider>();
                                    final prod = productProv.getProductById(item.productId);
                                    final nextQty = item.qty + step;

                                    if (prod != null && nextQty > prod.stock && !shop.allowNegativeStock) {
                                      SoundService.instance.playError();
                                      ScaffoldMessenger.of(context).showSnackBar(
                                        SnackBar(
                                          backgroundColor: AppColors.error,
                                          duration: const Duration(seconds: 2),
                                          content: Text('⚠️ Maximum stock limit reached (${prod.stock} ${item.unit})!'),
                                        ),
                                      );
                                      return;
                                    }

                                    SoundService.instance.playProductAdd();
                                    cart.setQty(item.productId, item.name, nextQty);
                                  },
                                ),
                              ],
                            ),
                            const SizedBox(width: 8),
                            Column(
                              crossAxisAlignment: CrossAxisAlignment.end,
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                if (item.hasDiscount)
                                  Text(
                                    CurrencyFormatter.format(item.grossTotal),
                                    style: const TextStyle(
                                      fontSize: 10,
                                      color: Colors.grey,
                                      decoration: TextDecoration.lineThrough,
                                    ),
                                  ),
                                Text(
                                  CurrencyFormatter.format(item.total),
                                  style: TextStyle(
                                    fontWeight: FontWeight.bold,
                                    fontSize: 14,
                                    color: item.hasDiscount ? const Color(0xFF00875A) : null,
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
        ),

        // Bottom Billing Summary
        SafeArea(
          top: false,
          bottom: true,
          child: Container(
            padding: const EdgeInsets.fromLTRB(14, 12, 14, 16),
          decoration: BoxDecoration(
            color: Theme.of(context).cardColor,
            border: Border(top: BorderSide(color: Theme.of(context).dividerColor)),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.04),
                offset: const Offset(0, -2),
                blurRadius: 8,
              ),
            ],
          ),
          child: Column(
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text('Subtotal:', style: TextStyle(fontSize: 13, color: AppColors.lightTextSecondary)),
                  Text(CurrencyFormatter.format(cart.subtotal), style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
                ],
              ),
              const SizedBox(height: 6),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text('Total Items:', style: TextStyle(fontSize: 13, color: AppColors.lightTextSecondary)),
                  Text(
                    '${cart.lines.length} ${cart.lines.length == 1 ? "Item" : "Items"} (${cart.totalQty % 1 == 0 ? cart.totalQty.toInt() : cart.totalQty.toStringAsFixed(2)} qty)',
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.bold,
                      color: isDark ? Colors.white : Colors.black87,
                    ),
                  ),
                ],
              ),
              if (cart.itemDiscountTotal > 0.004) ...[
                const SizedBox(height: 6),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text(
                      'Item Discount:',
                      style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: Color(0xFFEA580C)),
                    ),
                    Text(
                      '-${CurrencyFormatter.format(cart.itemDiscountTotal)}',
                      style: const TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: Color(0xFFEA580C)),
                    ),
                  ],
                ),
              ],
              const SizedBox(height: 6),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    cart.itemDiscountTotal > 0.004 ? 'Extra Bill Discount:' : 'Discount:',
                    style: const TextStyle(fontSize: 13, color: AppColors.lightTextSecondary),
                  ),
                  SizedBox(
                    width: 90,
                    height: 32,
                    child: TextField(
                      controller: _discountController,
                      keyboardType: const TextInputType.numberWithOptions(decimal: true),
                      textAlign: TextAlign.end,
                      decoration: const InputDecoration(
                        contentPadding: EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                        prefixText: '₹ ',
                        hintText: '0',
                      ),
                      onChanged: (val) {
                        final d = double.tryParse(val) ?? 0.0;
                        cart.setDiscount(d);
                      },
                    ),
                  ),
                ],
              ),
              const Divider(height: 16),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text('Total Payable:', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15)),
                  Text(
                    CurrencyFormatter.format(cart.total),
                    style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 20, color: AppColors.primary),
                  ),
                ],
              ),
              const SizedBox(height: 12),

              // Action Buttons: Clear (with confirmation & safe margin), Hold, Bill / Print
              Row(
                children: [
                  Container(
                    margin: const EdgeInsets.only(right: 8),
                    decoration: BoxDecoration(
                      color: cart.lines.isEmpty ? Colors.transparent : AppColors.error.withOpacity(0.08),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: IconButton(
                      icon: Icon(
                        Icons.delete_outline,
                        color: cart.lines.isEmpty ? const Color(0xFF94A3B8) : AppColors.error,
                      ),
                      tooltip: 'Clear Cart',
                      onPressed: cart.lines.isEmpty
                          ? null
                          : () => _showClearCartConfirmationDialog(context, cart),
                    ),
                  ),
                  OutlinedButton.icon(
                    icon: const Icon(Icons.save_outlined, size: 16),
                    label: const Text('Hold', style: TextStyle(fontSize: 12)),
                    onPressed: cart.lines.isEmpty
                        ? null
                        : () {
                            SoundService.instance.playButtonClick();
                            final shopId = context.read<ShopProvider>().shop.id;
                            cart.saveCurrentCart(shopId);
                            _discountController.clear();
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(content: Text('Bill saved and held')),
                            );
                          },
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: ElevatedButton.icon(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.primary,
                        padding: const EdgeInsets.symmetric(vertical: 14),
                      ),
                      icon: const Icon(Icons.print, size: 18, color: Colors.white),
                      label: Text(
                        'BILL / PRINT · ${CurrencyFormatter.format(cart.total)}',
                        style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14, color: Colors.white),
                      ),
                      onPressed: cart.lines.isEmpty
                          ? null
                          : () {
                              SoundService.instance.playButtonClick();
                              showDialog(
                                context: context,
                                builder: (_) => PaymentDialog(
                                  onSaleCompleted: () {
                                    _discountController.clear();
                                    widget.onCompleted?.call();
                                  },
                                ),
                              );
                            },
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
        ),
      ],
    );
  }
}
