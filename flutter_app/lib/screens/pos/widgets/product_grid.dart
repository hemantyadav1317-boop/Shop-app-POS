import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../../core/services/sound_service.dart';
import '../../../../core/utils/currency_formatter.dart';
import '../../../../data/models/product.dart';
import '../../../../data/models/cart_item.dart';
import '../../../../providers/product_provider.dart';
import '../../../../providers/cart_provider.dart';
import '../../../../providers/shop_provider.dart';
import '../../../../providers/weighing_scale_provider.dart';
import '../../../../providers/locale_provider.dart';
import 'package:shop_pos/screens/widgets/product_image_view.dart';
import 'all_categories_sheet.dart';
import 'qty_rate_dialog.dart';

class _StickyCategoryHeaderDelegate extends SliverPersistentHeaderDelegate {
  final Widget child;
  final double height;
  final Color backgroundColor;

  _StickyCategoryHeaderDelegate({
    required this.child,
    this.height = 44.0,
    required this.backgroundColor,
  });

  @override
  double get minExtent => height;

  @override
  double get maxExtent => height;

  @override
  Widget build(BuildContext context, double shrinkOffset, bool overlapsContent) {
    return Container(
      height: height,
      color: backgroundColor,
      alignment: Alignment.centerLeft,
      child: child,
    );
  }

  @override
  bool shouldRebuild(covariant _StickyCategoryHeaderDelegate oldDelegate) {
    return oldDelegate.child != child ||
        oldDelegate.height != height ||
        oldDelegate.backgroundColor != backgroundColor;
  }
}

class ProductGrid extends StatefulWidget {
  const ProductGrid({super.key});

  @override
  State<ProductGrid> createState() => _ProductGridState();
}

class _ProductGridState extends State<ProductGrid> {
  late TextEditingController _searchCtrl;
  late ScrollController _categoryScrollCtrl;

  @override
  void initState() {
    super.initState();
    _searchCtrl = TextEditingController();
    _categoryScrollCtrl = ScrollController();
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    _categoryScrollCtrl.dispose();
    super.dispose();
  }

  Future<void> _openAllCategoriesSheet(
    BuildContext context,
    List<String> categories,
  ) async {
    SoundService.instance.playButtonClick();
    final selected = await showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Colors.transparent,
      builder: (_) => const AllCategoriesSheet(),
    );
    if (selected != null && mounted) {
      _scrollCategoryRowTo(categories, selected);
    }
  }

  void _scrollCategoryRowTo(List<String> categories, String selected) {
    if (!_categoryScrollCtrl.hasClients || categories.length <= 1) return;
    final idx = categories.indexOf(selected);
    if (idx == -1) return;
    final maxScroll = _categoryScrollCtrl.position.maxScrollExtent;
    if (maxScroll <= 0) return;
    final target = (maxScroll * (idx / (categories.length - 1)))
        .clamp(0.0, maxScroll);
    _categoryScrollCtrl.animateTo(
      target,
      duration: const Duration(milliseconds: 260),
      curve: Curves.easeOutCubic,
    );
  }

  void _showQuickSellDialog(BuildContext context) {
    SoundService.instance.playButtonClick();
    final nameCtrl = TextEditingController(text: 'Loose Item');
    final priceCtrl = TextEditingController();
    final qtyCtrl = TextEditingController(text: '1');
    String selectedUnit = 'pc';

    final presets = ['Loose Item', 'Milk / Dairy', 'Vegetables', 'Fruits', 'Snacks', 'Other'];

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) {
          return AlertDialog(
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
            title: const Row(
              children: [
                Icon(Icons.bolt, color: Color(0xFF00875A), size: 24),
                SizedBox(width: 8),
                Expanded(
                  child: Text(
                    '⚡ Quick Item Sale',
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
                  const Text('Select Preset:', style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.bold, color: Colors.grey)),
                  const SizedBox(height: 6),
                  Wrap(
                    spacing: 6,
                    runSpacing: 4,
                    children: presets.map((p) {
                      final isSel = nameCtrl.text == p;
                      return ChoiceChip(
                        label: Text(p, style: TextStyle(fontSize: 11, color: isSel ? Colors.white : null)),
                        selected: isSel,
                        selectedColor: const Color(0xFF00875A),
                        onSelected: (val) {
                          if (val) {
                            setDialogState(() => nameCtrl.text = p);
                          }
                        },
                      );
                    }).toList(),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: nameCtrl,
                    decoration: const InputDecoration(
                      labelText: 'Item Name *',
                      prefixIcon: Icon(Icons.shopping_bag_outlined),
                      isDense: true,
                    ),
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Expanded(
                        flex: 3,
                        child: TextField(
                          controller: priceCtrl,
                          autofocus: true,
                          keyboardType: const TextInputType.numberWithOptions(decimal: true),
                          decoration: const InputDecoration(
                            labelText: 'Price (₹) *',
                            prefixIcon: Icon(Icons.currency_rupee),
                            isDense: true,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        flex: 2,
                        child: TextField(
                          controller: qtyCtrl,
                          keyboardType: const TextInputType.numberWithOptions(decimal: true),
                          decoration: const InputDecoration(
                            labelText: 'Qty *',
                            isDense: true,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      DropdownButton<String>(
                        value: selectedUnit,
                        underline: const SizedBox(),
                        items: ['pc', 'kg', 'ltr', 'g', 'pack'].map((u) {
                          return DropdownMenuItem(value: u, child: Text(u, style: const TextStyle(fontWeight: FontWeight.bold)));
                        }).toList(),
                        onChanged: (val) {
                          if (val != null) {
                            setDialogState(() => selectedUnit = val);
                          }
                        },
                      ),
                    ],
                  ),
                ],
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(ctx),
                child: const Text('Cancel'),
              ),
              ElevatedButton.icon(
                icon: const Icon(Icons.check, size: 16),
                label: const Text('Add to Bill'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF00875A),
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                ),
                onPressed: () {
                  final name = nameCtrl.text.trim().isNotEmpty ? nameCtrl.text.trim() : 'Quick Item';
                  final price = double.tryParse(priceCtrl.text.trim()) ?? 0.0;
                  final qty = double.tryParse(qtyCtrl.text.trim()) ?? 1.0;

                  if (price <= 0 || qty <= 0) {
                    SoundService.instance.playError();
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        backgroundColor: Color(0xFFDC2626),
                        content: Text('⚠️ Please enter valid price and quantity'),
                      ),
                    );
                    return;
                  }

                  final cart = context.read<CartProvider>();
                  final quickItem = CartItem(
                    productId: 'quick_${DateTime.now().millisecondsSinceEpoch}',
                    name: name,
                    unit: selectedUnit,
                    price: price,
                    qty: qty,
                    icon: '⚡',
                  );

                  cart.addLine(quickItem);
                  SoundService.instance.playSuccess();
                  Navigator.pop(ctx);
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      backgroundColor: const Color(0xFF00875A),
                      duration: const Duration(seconds: 2),
                      content: Text('⚡ "$name" added to bill (₹${quickItem.total})'),
                    ),
                  );
                },
              ),
            ],
          );
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final productProvider = context.watch<ProductProvider>();
    final cart = context.watch<CartProvider>();
    final shopProvider = context.watch<ShopProvider>();
    final localeCode = context.watch<LocaleProvider>().localeCode;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final isMobile = MediaQuery.of(context).size.width < 600;
    final filteredProducts = productProvider.filteredProducts;
    final cartQtyById = <String, double>{};
    for (final line in cart.lines) {
      final pid = line.productId;
      if (pid != null && pid.isNotEmpty) {
        cartQtyById[pid] = (cartQtyById[pid] ?? 0.0) + line.qty;
      }
    }

    return CustomScrollView(
      slivers: [
        // 1. Search Bar + Quick Sell Action Button
        SliverToBoxAdapter(
          child: Padding(
            padding: EdgeInsets.fromLTRB(isMobile ? 10 : 14, isMobile ? 8 : 10, isMobile ? 10 : 14, 6),
            child: Row(
              children: [
                Expanded(
                  child: Container(
                    decoration: BoxDecoration(
                      color: isDark ? const Color(0xFF1E293B) : Colors.white,
                      borderRadius: BorderRadius.circular(24),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withValues(alpha: 0.04),
                          blurRadius: 8,
                          offset: const Offset(0, 2),
                        ),
                      ],
                      border: Border.all(
                        color: isDark ? Colors.white12 : Colors.grey.shade200,
                      ),
                    ),
                    child: TextField(
                      controller: _searchCtrl,
                      decoration: InputDecoration(
                        hintText: shopProvider.hasBarcodeSupport
                            ? 'Scan barcode or search items...'
                            : 'Search produce (e.g. Potato, Onion, Tomato)...',
                        hintStyle: TextStyle(
                          fontSize: isMobile ? 11.5 : 13,
                          color: isDark ? Colors.white60 : Colors.grey.shade500,
                        ),
                        prefixIcon: Icon(
                          shopProvider.hasBarcodeSupport ? Icons.qr_code_scanner_rounded : Icons.search_rounded,
                          size: isMobile ? 20 : 22,
                          color: const Color(0xFF00875A),
                        ),
                        suffixIcon: _searchCtrl.text.isNotEmpty
                            ? IconButton(
                                icon: const Icon(Icons.clear, size: 18),
                                onPressed: () {
                                  _searchCtrl.clear();
                                  productProvider.setSearchQuery('');
                                },
                              )
                            : null,
                        border: InputBorder.none,
                        contentPadding: EdgeInsets.symmetric(horizontal: 14, vertical: isMobile ? 8 : 10),
                      ),
                      onChanged: (val) {
                        SoundService.instance.playTypeKey();
                        productProvider.setSearchQuery(val);
                      },
                      onSubmitted: (val) {
                        productProvider.setSearchQuery(val);
                      },
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),

        // 2. FIXED / STICKY Compact Category Bar (Horizontal Scrollable Chips + Fixed Right MORE Button)
        SliverPersistentHeader(
          pinned: true,
          delegate: _StickyCategoryHeaderDelegate(
            height: isMobile ? 38.0 : 44.0,
            backgroundColor: isDark ? const Color(0xFF0F172A) : Theme.of(context).scaffoldBackgroundColor,
            child: SizedBox(
              height: isMobile ? 38.0 : 44.0,
              child: Padding(
                padding: EdgeInsets.only(right: isMobile ? 8 : 12),
                child: Row(
                  children: [
                    Expanded(
                      child: ListView.separated(
                        controller: _categoryScrollCtrl,
                        physics: const BouncingScrollPhysics(
                          parent: AlwaysScrollableScrollPhysics(),
                        ),
                        padding: EdgeInsets.fromLTRB(
                          isMobile ? 10 : 14,
                          isMobile ? 3 : 4,
                          6,
                          isMobile ? 3 : 4,
                        ),
                        scrollDirection: Axis.horizontal,
                        itemCount: productProvider.categories.length,
                        separatorBuilder: (_, _) => SizedBox(width: isMobile ? 6 : 8),
                        itemBuilder: (context, i) {
                          final cat = productProvider.categories[i];
                          final isSelected = productProvider.selectedCategory == cat;
                          final count = productProvider.getProductCountForCategory(cat);

                          return InkWell(
                            onTap: () {
                              SoundService.instance.playButtonClick();
                              productProvider.selectCategory(cat);
                            },
                            borderRadius: BorderRadius.circular(20),
                            child: AnimatedContainer(
                              duration: const Duration(milliseconds: 180),
                              padding: EdgeInsets.symmetric(
                                horizontal: isMobile ? 11 : 15,
                                vertical: isMobile ? 4 : 5,
                              ),
                              alignment: Alignment.center,
                              decoration: BoxDecoration(
                                color: isSelected
                                    ? const Color(0xFF00875A)
                                    : (isDark ? const Color(0xFF1E293B) : Colors.white),
                                borderRadius: BorderRadius.circular(20),
                                border: Border.all(
                                  color: isSelected
                                      ? const Color(0xFF00875A)
                                      : (isDark ? Colors.white24 : Colors.grey.shade300),
                                  width: isSelected ? 1.5 : 1.0,
                                ),
                                boxShadow: [
                                  if (isSelected)
                                    BoxShadow(
                                      color: const Color(0xFF00875A).withValues(alpha: 0.25),
                                      blurRadius: 4,
                                      offset: const Offset(0, 1.5),
                                    )
                                  else
                                    BoxShadow(
                                      color: Colors.black.withValues(alpha: 0.03),
                                      blurRadius: 1,
                                      offset: const Offset(0, 1),
                                    ),
                                ],
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  ConstrainedBox(
                                    constraints: BoxConstraints(
                                      maxWidth: isMobile ? 130 : 180,
                                    ),
                                    child: Text(
                                      Product.localizeCategory(cat, localeCode),
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: TextStyle(
                                        fontSize: isMobile ? 12.5 : 14.5,
                                        fontWeight: isSelected ? FontWeight.w700 : FontWeight.w600,
                                        color: isSelected
                                            ? Colors.white
                                            : (isDark ? Colors.white : const Color(0xFF1E293B)),
                                        letterSpacing: 0.2,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 5),
                                  Container(
                                    padding: EdgeInsets.symmetric(
                                      horizontal: isMobile ? 6 : 8,
                                      vertical: isMobile ? 1.5 : 2.5,
                                    ),
                                    decoration: BoxDecoration(
                                      color: isSelected
                                          ? Colors.white.withValues(alpha: 0.25)
                                          : (isDark
                                              ? Colors.white.withValues(alpha: 0.1)
                                              : Colors.grey.shade200),
                                      borderRadius: BorderRadius.circular(10),
                                    ),
                                    child: Text(
                                      '$count',
                                      style: TextStyle(
                                        fontSize: isMobile ? 10.5 : 12.0,
                                        fontWeight: FontWeight.w700,
                                        color: isSelected
                                            ? Colors.white
                                            : (isDark ? Colors.white70 : Colors.grey.shade800),
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          );
                        },
                      ),
                    ),
                    const SizedBox(width: 6),
                    Container(
                      width: 1,
                      height: isMobile ? 20 : 24,
                      color: isDark ? Colors.white12 : Colors.grey.shade300,
                    ),
                    const SizedBox(width: 6),
                    Tooltip(
                      message: 'All Categories',
                      child: Material(
                        color: const Color(0xFF00875A),
                        borderRadius: BorderRadius.circular(20),
                        elevation: 1,
                        shadowColor: const Color(0xFF00875A).withValues(alpha: 0.35),
                        child: InkWell(
                          key: const Key('category_more_button'),
                          onTap: () => _openAllCategoriesSheet(
                            context,
                            productProvider.categories,
                          ),
                          borderRadius: BorderRadius.circular(20),
                          child: Container(
                            height: isMobile ? 30 : 34,
                            padding: EdgeInsets.symmetric(
                              horizontal: isMobile ? 10 : 13,
                            ),
                            alignment: Alignment.center,
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                  Icons.grid_view_rounded,
                                  size: isMobile ? 14 : 16,
                                  color: Colors.white,
                                ),
                                const SizedBox(width: 4),
                                Text(
                                  'MORE',
                                  style: TextStyle(
                                    color: Colors.white,
                                    fontSize: isMobile ? 11 : 12.5,
                                    fontWeight: FontWeight.w800,
                                    letterSpacing: 0.4,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),

        const SliverToBoxAdapter(child: SizedBox(height: 4)),

        // 3. Dense Product Grid with Full-Bleed Photos
        filteredProducts.isEmpty
            ? SliverFillRemaining(
                hasScrollBody: false,
                child: Center(
                  child: productProvider.isLoading && productProvider.products.isEmpty
                      ? const Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            SizedBox(
                              width: 36,
                              height: 36,
                              child: CircularProgressIndicator(strokeWidth: 3, color: Color(0xFF00875A)),
                            ),
                            SizedBox(height: 14),
                            Text(
                              'दुकान का सामान लोड हो रहा है...',
                              style: TextStyle(color: Color(0xFF00875A), fontWeight: FontWeight.bold, fontSize: 14),
                            ),
                            SizedBox(height: 4),
                            Text(
                              'कृपया प्रतीक्षा करें',
                              style: TextStyle(color: Colors.grey, fontSize: 12),
                            ),
                          ],
                        )
                      : Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            const Icon(Icons.inventory_2_outlined, size: 54, color: Colors.grey),
                            const SizedBox(height: 10),
                            Text(
                              productProvider.searchQuery.isNotEmpty
                                  ? 'No products found for "${productProvider.searchQuery}"'
                                  : (productProvider.products.isEmpty
                                      ? 'दुकान में कोई सामान नहीं है\n(स्टॉक सेक्शन में जाकर सामान जोड़ें)'
                                      : 'इस कैटेगरी में कोई सामान नहीं है'),
                              textAlign: TextAlign.center,
                              style: const TextStyle(color: Colors.grey, fontSize: 13),
                            ),
                          ],
                        ),
                ),
              )
            : SliverPadding(
                padding: EdgeInsets.fromLTRB(isMobile ? 8 : 12, 0, isMobile ? 8 : 12, 80),
                sliver: SliverGrid(
                  gridDelegate: isMobile
                      ? const SliverGridDelegateWithFixedCrossAxisCount(
                          crossAxisCount: 3,
                          childAspectRatio: 0.84,
                          crossAxisSpacing: 6,
                          mainAxisSpacing: 6,
                        )
                      : const SliverGridDelegateWithMaxCrossAxisExtent(
                          maxCrossAxisExtent: 130,
                          childAspectRatio: 0.88,
                          crossAxisSpacing: 8,
                          mainAxisSpacing: 8,
                        ),
                  delegate: SliverChildBuilderDelegate(
                    (context, i) {
                      final product = filteredProducts[i];
                      final inCartQty = cartQtyById[product.id] ?? 0.0;
                      return RepaintBoundary(
                        child: _buildProductCard(context, product, inCartQty, cart, isMobile, localeCode),
                      );
                    },
                    childCount: filteredProducts.length,
                  ),
                ),
              ),
      ],
    );
  }

  Widget _buildProductCard(
    BuildContext context,
    Product product,
    double inCartQty,
    CartProvider cart,
    bool isMobile,
    String localeCode,
  ) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Container(
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF1E293B) : Colors.white,
        borderRadius: BorderRadius.circular(isMobile ? 10 : 12),
        border: Border.all(
          color: inCartQty > 0
              ? const Color(0xFF00875A)
              : (isDark ? Colors.white12 : Colors.grey.shade200),
          width: inCartQty > 0 ? 2.0 : 1.0,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.03),
            blurRadius: 4,
            offset: const Offset(0, 1),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(isMobile ? 10 : 12),
          onTap: () {
            SoundService.instance.playProductAdd();
            final unitLower = product.unit.trim().toLowerCase();
            final isWeighable = unitLower == 'kg' ||
                unitLower == 'g' ||
                unitLower == 'gram' ||
                unitLower == 'grams' ||
                unitLower == 'kilo' ||
                unitLower == 'kilogram';

            final scale = context.read<WeighingScaleProvider>();

            if (!isWeighable) {
              // ⚡ All Piece / Packaged Goods: Always 1-Tap Fast Add / Increment Qty=1!
              // NEVER take weight from Bluetooth Scale for piece/packet items!
              cart.incrementOrAdd(product);
            } else if (scale.isConnected && scale.autoAddOnStable && scale.liveWeight > 0) {
              // ⚡ Zero-Touch Mandi Mode: Produce on scale -> 1 tap instant add!
              final itemWeight = scale.liveWeight;
              cart.addLine(CartItem(
                productId: product.id,
                name: product.name,
                nameEn: product.nameEn,
                nameHi: product.nameHi,
                unit: product.unit,
                price: product.price,
                qty: itemWeight,
                imageUrl: product.imageUrl,
                icon: product.icon,
                discountType: product.hasDiscount ? product.discountType : null,
                discountValue: product.hasDiscount ? product.discountValue : 0.0,
              ));
              SoundService.instance.playProductAdd();
              ScaffoldMessenger.of(context).hideCurrentSnackBar();
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text(
                    '⚡ Added ${product.localizedName(localeCode)} (${itemWeight.toStringAsFixed(3)} kg)',
                    style: const TextStyle(fontWeight: FontWeight.bold),
                  ),
                  duration: const Duration(milliseconds: 900),
                  backgroundColor: const Color(0xFF00875A),
                  behavior: SnackBarBehavior.floating,
                ),
              );
            } else {
              // ⚖️ Detailed weight/qty dialog for produce (auto-filled with scale weight if available)
              final double defaultQty = (scale.isConnected && scale.autoFillDialog && scale.liveWeight > 0)
                  ? scale.liveWeight
                  : (inCartQty > 0 ? inCartQty : 1.0);

              showDialog(
                context: context,
                builder: (_) => QtyRateDialog(
                  product: product,
                  initialQty: defaultQty,
                  onConfirm: (cartItem) => cart.addLine(cartItem),
                ),
              );
            }
          },
          onLongPress: () {
            SoundService.instance.playButtonClick();
            final unitLower = product.unit.trim().toLowerCase();
            final isWeighable = unitLower == 'kg' ||
                unitLower == 'g' ||
                unitLower == 'gram' ||
                unitLower == 'grams' ||
                unitLower == 'kilo' ||
                unitLower == 'kilogram';
            final scale = context.read<WeighingScaleProvider>();
            final double defaultQty = (isWeighable && scale.isConnected && scale.autoFillDialog && scale.liveWeight > 0)
                ? scale.liveWeight
                : (inCartQty > 0 ? inCartQty : 1.0);
            showDialog(
              context: context,
              builder: (_) => QtyRateDialog(
                product: product,
                initialQty: defaultQty,
                onConfirm: (cartItem) => cart.addLine(cartItem),
              ),
            );
          },
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Full-Bleed Product Image (Fills 100% available width & height, no empty spaces)
              Expanded(
                flex: 5,
                child: Stack(
                  children: [
                    Positioned.fill(
                      child: ClipRRect(
                        borderRadius: BorderRadius.vertical(top: Radius.circular(isMobile ? 10 : 12)),
                        child: ProductImageView(
                          imageUrl: product.imageUrl,
                          fallbackIcon: product.icon,
                          width: double.infinity,
                          height: double.infinity,
                          borderRadius: 0,
                          fit: BoxFit.cover,
                        ),
                      ),
                    ),

                    // Product Scheme / Discount Badge (e.g. 10% OFF)
                    if (product.hasDiscount)
                      Positioned(
                        top: 4,
                        left: 4,
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 2),
                          decoration: BoxDecoration(
                            color: const Color(0xFFEA580C),
                            borderRadius: BorderRadius.circular(6),
                            boxShadow: [
                              BoxShadow(
                                color: Colors.black.withValues(alpha: 0.2),
                                blurRadius: 3,
                              ),
                            ],
                          ),
                          child: Text(
                            product.discountBadgeText,
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 8.5,
                              fontWeight: FontWeight.w900,
                            ),
                          ),
                        ),
                      ),

                    // In-Cart Indicator Badge (if already added to current bill)
                    if (inCartQty > 0)
                      Positioned(
                        top: 4,
                        right: 4,
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 2),
                          decoration: BoxDecoration(
                            color: const Color(0xFF00875A),
                            borderRadius: BorderRadius.circular(10),
                            boxShadow: [
                              BoxShadow(
                                color: Colors.black.withValues(alpha: 0.2),
                                blurRadius: 3,
                              ),
                            ],
                          ),
                          child: Text(
                            '✓ ${inCartQty % 1 == 0 ? inCartQty.toInt() : inCartQty.toStringAsFixed(1)}',
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 9.5,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                      ),

                    // Out of stock overlay indicator
                    if (product.stock <= 0)
                      Positioned.fill(
                        child: Container(
                          decoration: BoxDecoration(
                            color: Colors.black.withValues(alpha: 0.5),
                            borderRadius: BorderRadius.vertical(top: Radius.circular(isMobile ? 10 : 12)),
                          ),
                          child: Center(
                            child: Container(
                              padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 2),
                              decoration: BoxDecoration(
                                color: const Color(0xFFDC2626),
                                borderRadius: BorderRadius.circular(4),
                              ),
                              child: const Text(
                                'OUT OF STOCK',
                                style: TextStyle(
                                  color: Colors.white,
                                  fontSize: 8,
                                  fontWeight: FontWeight.w900,
                                  letterSpacing: 0.3,
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
              ),

              // Product Info: Name, Price, and Stock (Full width without cramped cart icon)
              Padding(
                padding: const EdgeInsets.fromLTRB(6, 4, 6, 5),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    // Product Name
                    Text(
                      product.localizedName(localeCode),
                      style: TextStyle(
                        fontWeight: FontWeight.w700,
                        fontSize: isMobile ? 11 : 12,
                        height: 1.15,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 2),

                    // Bold Green Price
                    RichText(
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      text: TextSpan(
                        children: [
                          TextSpan(
                            text: CurrencyFormatter.formatCompact(product.price),
                            style: TextStyle(
                              fontSize: isMobile ? 12.5 : 13.5,
                              fontWeight: FontWeight.w900,
                              color: const Color(0xFF00875A),
                            ),
                          ),
                          TextSpan(
                            text: ' /${product.unit}',
                            style: TextStyle(
                              fontSize: isMobile ? 9 : 10,
                              color: isDark ? Colors.white60 : Colors.grey.shade600,
                            ),
                          ),
                          if (product.mrp != null && product.mrp! > product.price) ...[
                            TextSpan(
                              text: '  ₹${product.mrp!.toStringAsFixed(0)}',
                              style: TextStyle(
                                fontSize: isMobile ? 8.5 : 9.5,
                                color: isDark ? Colors.white38 : Colors.grey.shade500,
                                decoration: TextDecoration.lineThrough,
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                    const SizedBox(height: 1.5),

                    // Real-time Stock Display
                    Row(
                      children: [
                        Icon(
                          Icons.inventory_2_outlined,
                          size: 9,
                          color: product.isLowStock ? Colors.red : const Color(0xFF00875A),
                        ),
                        const SizedBox(width: 2),
                        Expanded(
                          child: Text(
                            'Stock: ${product.stock} ${product.unit}',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 8.5,
                              color: product.isLowStock
                                  ? Colors.red.shade700
                                  : (isDark ? Colors.white60 : Colors.grey.shade600),
                              fontWeight: product.isLowStock ? FontWeight.bold : FontWeight.w500,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
