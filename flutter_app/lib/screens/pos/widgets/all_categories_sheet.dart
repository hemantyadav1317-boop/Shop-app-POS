import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../../core/services/sound_service.dart';
import '../../../../data/models/product.dart';
import '../../../../providers/locale_provider.dart';
import '../../../../providers/product_provider.dart';
import '../../widgets/product_image_view.dart';

/// Responsive Bottom Sheet displaying all available product categories
/// with real-time search, product counts, and active highlight.
class AllCategoriesSheet extends StatefulWidget {
  const AllCategoriesSheet({super.key});

  @override
  State<AllCategoriesSheet> createState() => _AllCategoriesSheetState();
}

class _AllCategoriesSheetState extends State<AllCategoriesSheet> {
  final TextEditingController _searchCtrl = TextEditingController();
  String _query = '';

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  List<String> _filterCategories(List<String> allCategories, String localeCode) {
    final q = _query.trim().toLowerCase();
    if (q.isEmpty) return allCategories;
    return allCategories.where((cat) {
      final rawLower = cat.toLowerCase();
      final localizedLower =
          Product.localizeCategory(cat, localeCode).toLowerCase();
      return rawLower.contains(q) || localizedLower.contains(q);
    }).toList();
  }

  @override
  Widget build(BuildContext context) {
    final productProvider = context.watch<ProductProvider>();
    final localeCode = context.watch<LocaleProvider>().localeCode;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final media = MediaQuery.of(context);
    final availableHeight =
        (media.size.height - media.viewInsets.bottom - media.padding.top) *
            0.82;
    final sheetMaxHeight = availableHeight.clamp(280.0, 680.0);

    final allCats = productProvider.categories;
    final filteredCats = _filterCategories(allCats, localeCode);

    return Padding(
      padding: EdgeInsets.only(bottom: media.viewInsets.bottom),
      child: SafeArea(
        top: false,
        child: Container(
          constraints: BoxConstraints(maxHeight: sheetMaxHeight),
          decoration: BoxDecoration(
            color: isDark ? const Color(0xFF0F172A) : Colors.white,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.2),
                blurRadius: 18,
                offset: const Offset(0, -4),
              ),
            ],
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const SizedBox(height: 10),
              // Drag Handle
              Container(
                width: 42,
                height: 4,
                decoration: BoxDecoration(
                  color: isDark ? Colors.white24 : Colors.grey.shade300,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              // Header
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 12, 10, 8),
                child: Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(9),
                      decoration: BoxDecoration(
                        color: const Color(0xFF00875A).withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: const Icon(
                        Icons.grid_view_rounded,
                        color: Color(0xFF00875A),
                        size: 20,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'All Categories',
                            style: TextStyle(
                              fontSize: 17,
                              fontWeight: FontWeight.w800,
                              color: isDark
                                  ? Colors.white
                                  : const Color(0xFF0F172A),
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                          const SizedBox(height: 2),
                          Text(
                            'Select a category to view products.',
                            style: TextStyle(
                              fontSize: 12,
                              color: isDark
                                  ? Colors.white60
                                  : const Color(0xFF64748B),
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ],
                      ),
                    ),
                    IconButton(
                      key: const Key('close_categories_sheet_button'),
                      tooltip: 'Close',
                      onPressed: () {
                        SoundService.instance.playButtonClick();
                        Navigator.pop(context);
                      },
                      icon: Icon(
                        Icons.close_rounded,
                        color: isDark ? Colors.white70 : const Color(0xFF475569),
                      ),
                    ),
                  ],
                ),
              ),

              // Real-Time Search Bar
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 2, 16, 10),
                child: TextField(
                  key: const Key('category_sheet_search_field'),
                  controller: _searchCtrl,
                  onChanged: (val) => setState(() => _query = val),
                  style: TextStyle(
                    fontSize: 14,
                    color: isDark ? Colors.white : const Color(0xFF0F172A),
                  ),
                  decoration: InputDecoration(
                    hintText: 'Search category...',
                    hintStyle: TextStyle(
                      fontSize: 13.5,
                      color: isDark ? Colors.white38 : Colors.grey.shade500,
                    ),
                    prefixIcon: const Icon(
                      Icons.search_rounded,
                      color: Color(0xFF00875A),
                      size: 20,
                    ),
                    suffixIcon: _query.isNotEmpty
                        ? IconButton(
                            key: const Key('clear_category_search_button'),
                            tooltip: 'Clear search',
                            icon: const Icon(Icons.clear_rounded, size: 18),
                            onPressed: () {
                              _searchCtrl.clear();
                              setState(() => _query = '');
                            },
                          )
                        : null,
                    isDense: true,
                    filled: true,
                    fillColor: isDark
                        ? const Color(0xFF1E293B)
                        : const Color(0xFFF8FAFC),
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 11,
                    ),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(14),
                      borderSide: BorderSide(
                        color: isDark ? Colors.white12 : const Color(0xFFE2E8F0),
                      ),
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(14),
                      borderSide: BorderSide(
                        color: isDark ? Colors.white12 : const Color(0xFFE2E8F0),
                      ),
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(14),
                      borderSide: const BorderSide(
                        color: Color(0xFF00875A),
                        width: 1.5,
                      ),
                    ),
                  ),
                ),
              ),

              const Divider(height: 1),

              // Responsive Categories Grid (or Empty Search State)
              Expanded(
                child: filteredCats.isEmpty
                    ? _buildEmptyState(isDark)
                    : LayoutBuilder(
                        builder: (context, constraints) {
                          final w = constraints.maxWidth;
                          final int cols = w >= 860
                              ? 5
                              : (w >= 580 ? 4 : 3);
                          final double aspect =
                              cols >= 4 ? 0.98 : (w < 360 ? 0.80 : 0.88);

                          return GridView.builder(
                            padding: const EdgeInsets.fromLTRB(14, 14, 14, 20),
                            gridDelegate:
                                SliverGridDelegateWithFixedCrossAxisCount(
                              crossAxisCount: cols,
                              crossAxisSpacing: 10,
                              mainAxisSpacing: 10,
                              childAspectRatio: aspect,
                            ),
                            itemCount: filteredCats.length,
                            itemBuilder: (ctx, idx) {
                              final cat = filteredCats[idx];
                              final isSelected =
                                  productProvider.selectedCategory == cat;
                              final count = productProvider
                                  .getProductCountForCategory(cat);
                              final imageUrl = cat == 'All'
                                  ? null
                                  : productProvider.getCategoryImage(cat);

                              return _CategoryGridCard(
                                category: cat,
                                localizedName: Product.localizeCategory(
                                  cat,
                                  localeCode,
                                ),
                                count: count,
                                imageUrl: imageUrl,
                                isSelected: isSelected,
                                isDark: isDark,
                                onTap: () {
                                  SoundService.instance.playButtonClick();
                                  productProvider.selectCategory(cat);
                                  Navigator.pop(context, cat);
                                },
                              );
                            },
                          );
                        },
                      ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildEmptyState(bool isDark) {
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: const Color(0xFF00875A).withValues(alpha: 0.1),
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.search_off_rounded,
                size: 34,
                color: Color(0xFF00875A),
              ),
            ),
            const SizedBox(height: 12),
            Text(
              'No categories found for "${_query.trim()}"',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w700,
                color: isDark ? Colors.white : const Color(0xFF1E293B),
              ),
            ),
            const SizedBox(height: 4),
            Text(
              'Try another name or clear your search.',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 12,
                color: isDark ? Colors.white60 : const Color(0xFF64748B),
              ),
            ),
            const SizedBox(height: 12),
            OutlinedButton.icon(
              onPressed: () {
                _searchCtrl.clear();
                setState(() => _query = '');
              },
              icon: const Icon(Icons.clear_rounded, size: 16),
              label: const Text('Clear Search'),
              style: OutlinedButton.styleFrom(
                foregroundColor: const Color(0xFF00875A),
                side: const BorderSide(color: Color(0xFF00875A)),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _CategoryGridCard extends StatelessWidget {
  final String category;
  final String localizedName;
  final int count;
  final String? imageUrl;
  final bool isSelected;
  final bool isDark;
  final VoidCallback onTap;

  const _CategoryGridCard({
    required this.category,
    required this.localizedName,
    required this.count,
    required this.imageUrl,
    required this.isSelected,
    required this.isDark,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final bool isAll = category == 'All';
    final bool hasImage = imageUrl != null && imageUrl!.trim().isNotEmpty;

    return Material(
      color: isSelected
          ? const Color(0xFF00875A).withValues(alpha: isDark ? 0.22 : 0.10)
          : (isDark ? const Color(0xFF1E293B) : const Color(0xFFF8FAFC)),
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: isSelected
                  ? const Color(0xFF00875A)
                  : (isDark ? Colors.white12 : const Color(0xFFE2E8F0)),
              width: isSelected ? 2.0 : 1.0,
            ),
          ),
          child: Stack(
            children: [
              if (isSelected)
                const Positioned(
                  top: 0,
                  right: 0,
                  child: Icon(
                    Icons.check_circle_rounded,
                    size: 16,
                    color: Color(0xFF00875A),
                  ),
                ),
              Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  Center(
                    child: isAll
                        ? _buildDefaultIconBox(
                            Icons.apps_rounded,
                            isSelected: isSelected,
                          )
                        : hasImage
                            ? ProductImageView(
                                imageUrl: imageUrl,
                                fallbackIcon: _fallbackEmoji(category),
                                size: 42,
                                borderRadius: 12,
                              )
                            : _buildDefaultIconBox(
                                Icons.category_rounded,
                                isSelected: isSelected,
                              ),
                  ),
                  const SizedBox(height: 6),
                  Flexible(
                    child: Text(
                      localizedName,
                      textAlign: TextAlign.center,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 12,
                        height: 1.15,
                        fontWeight:
                            isSelected ? FontWeight.w800 : FontWeight.w700,
                        color: isSelected
                            ? (isDark
                                ? const Color(0xFF34D399)
                                : const Color(0xFF00875A))
                            : (isDark
                                ? Colors.white
                                : const Color(0xFF1E293B)),
                      ),
                    ),
                  ),
                  const SizedBox(height: 4),
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 7, vertical: 1.5),
                    decoration: BoxDecoration(
                      color: isSelected
                          ? const Color(0xFF00875A)
                          : (isDark
                              ? Colors.white.withValues(alpha: 0.1)
                              : Colors.grey.shade200),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Text(
                      '$count',
                      style: TextStyle(
                        fontSize: 10.5,
                        fontWeight: FontWeight.w700,
                        color: isSelected
                            ? Colors.white
                            : (isDark
                                ? Colors.white70
                                : const Color(0xFF475569)),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildDefaultIconBox(IconData icon, {required bool isSelected}) {
    return Container(
      width: 42,
      height: 42,
      decoration: BoxDecoration(
        color: isSelected
            ? const Color(0xFF00875A)
            : const Color(0xFF00875A).withValues(alpha: isDark ? 0.2 : 0.12),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Icon(
        icon,
        size: 22,
        color: isSelected ? Colors.white : const Color(0xFF00875A),
      ),
    );
  }

  static String? _fallbackEmoji(String category) {
    final upper = category.trim().toUpperCase();
    if (upper.contains('VEG')) return '🥬';
    if (upper.contains('FRUIT')) return '🍎';
    if (upper.contains('DAIRY') || upper.contains('MILK')) return '🥛';
    if (upper.contains('GRAIN') || upper.contains('RICE') || upper.contains('ATTA')) return '🌾';
    if (upper.contains('SNACK')) return '🍪';
    if (upper.contains('BEVERAGE') || upper.contains('DRINK')) return '🥤';
    if (upper.contains('SPICE') || upper.contains('MASALA')) return '🌶️';
    return null;
  }
}
