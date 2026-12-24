import '../../core/localization/multilingual_catalog.dart';

class CartItem {
  final String? productId; // Null for Quick Sell one-off items
  final String name;
  final String? nameEn;
  final String? nameHi;
  final String unit; // 'kg', 'pc', etc.
  final double price; // Rate per unit (before discount)
  final double qty;
  final String? imageUrl;
  final String? icon;
  final String? discountType; // 'percent' | 'amount' | null
  final double discountValue; // e.g. 10 for 10% or 10 for ₹10

  CartItem({
    this.productId,
    required this.name,
    this.nameEn,
    this.nameHi,
    required this.unit,
    required this.price,
    required this.qty,
    this.imageUrl,
    this.icon,
    this.discountType,
    this.discountValue = 0.0,
  });

  /// Line total before discount (Rate × Qty).
  double get grossTotal => price * qty;

  /// Effective currency discount for this line, clamped to [0, grossTotal].
  double get discountAmount {
    final gross = grossTotal;
    if (gross <= 0 || discountValue <= 0) return 0.0;
    final type = discountType?.trim().toLowerCase();
    double raw;
    if (type == 'percent' || type == 'p' || type == '%') {
      raw = gross * (discountValue.clamp(0.0, 100.0) / 100.0);
    } else if (type == 'amount' || type == 'a' || type == 'rs' || type == 'flat') {
      raw = discountValue;
    } else {
      return 0.0;
    }
    final clamped = raw.clamp(0.0, gross);
    return (clamped * 100).roundToDouble() / 100.0;
  }

  bool get hasDiscount => discountAmount > 0.004;

  /// Net payable line total after per-item discount.
  double get total {
    final net = grossTotal - discountAmount;
    return net > 0 ? net : 0.0;
  }

  /// Compact display string for the item's discount rule (e.g. "10%" or "₹15").
  String get discountRuleLabel {
    if (discountValue <= 0) return '';
    final valStr = discountValue % 1 == 0
        ? discountValue.toInt().toString()
        : discountValue.toStringAsFixed(2);
    final type = discountType?.trim().toLowerCase();
    if (type == 'percent' || type == 'p' || type == '%') {
      return '$valStr%';
    }
    return '₹$valStr';
  }

  /// Returns localized item name based on current locale.
  /// Eliminates bilingual parenthetical strings (e.g. "स्ट्रॉबेरी (Strawberry)").
  /// Supports all 9 native Indian languages via MultilingualCatalog.
  String localizedName([String localeCode = 'hi']) {
    // 1. Check MultilingualCatalog for native regional produce name
    final regional = MultilingualCatalog.lookup(name, localeCode, nameEn: nameEn, nameHi: nameHi);
    if (regional != null && regional.isNotEmpty) {
      return regional;
    }

    final isEn = localeCode == 'en';
    if (isEn && nameEn != null && nameEn!.trim().isNotEmpty) {
      return nameEn!.trim();
    }
    if ((localeCode == 'hi' || localeCode == 'mr') && nameHi != null && nameHi!.trim().isNotEmpty) {
      return nameHi!.trim();
    }

    final parenMatch = RegExp(r'^(.*?)\s*\((.*?)\)\s*$').firstMatch(name);
    if (parenMatch != null) {
      final part1 = parenMatch.group(1)?.trim() ?? '';
      final part2 = parenMatch.group(2)?.trim() ?? '';

      final part1HasHindi = RegExp(r'[\u0900-\u097F]').hasMatch(part1);
      final part2HasHindi = RegExp(r'[\u0900-\u097F]').hasMatch(part2);

      if (isEn) {
        if (!part2HasHindi && part2.isNotEmpty) return part2;
        if (!part1HasHindi && part1.isNotEmpty) return part1;
      } else if (localeCode == 'hi' || localeCode == 'mr') {
        if (part1HasHindi && part1.isNotEmpty) return part1;
        if (part2HasHindi && part2.isNotEmpty) return part2;
      } else {
        if (!part2HasHindi && part2.isNotEmpty) return part2;
        if (!part1HasHindi && part1.isNotEmpty) return part1;
        if (part1HasHindi && part1.isNotEmpty) return part1;
      }
    }

    if (localeCode != 'hi' && localeCode != 'mr' && nameEn != null && nameEn!.isNotEmpty) {
      return nameEn!;
    }

    return name;
  }

  Map<String, dynamic> toJson() {
    return {
      'product_id': productId ?? '',
      'name': name,
      if (nameEn != null && nameEn!.isNotEmpty) 'name_en': nameEn,
      if (nameHi != null && nameHi!.isNotEmpty) 'name_hi': nameHi,
      'unit': unit,
      'price': price,
      'qty': qty,
      'image_url': imageUrl,
      'icon': icon,
      if (discountType != null && discountValue > 0) 'discount_type': discountType,
      if (discountValue > 0) 'discount_value': discountValue,
    };
  }

  factory CartItem.fromJson(Map<String, dynamic> json) {
    final rawType = json['discount_type'] as String?;
    final rawVal = (json['discount_value'] as num?)?.toDouble() ?? 0.0;
    return CartItem(
      productId: json['product_id'] as String?,
      name: json['name'] as String,
      nameEn: json['name_en'] as String?,
      nameHi: json['name_hi'] as String?,
      unit: json['unit'] as String? ?? 'pc',
      price: (json['price'] as num).toDouble(),
      qty: (json['qty'] as num).toDouble(),
      imageUrl: json['image_url'] as String?,
      icon: json['icon'] as String?,
      discountType: rawVal > 0 ? rawType : null,
      discountValue: rawVal > 0 ? rawVal : 0.0,
    );
  }

  CartItem copyWith({
    String? productId,
    String? name,
    String? nameEn,
    String? nameHi,
    String? unit,
    double? price,
    double? qty,
    String? imageUrl,
    String? icon,
    String? discountType,
    double? discountValue,
    bool clearDiscount = false,
  }) {
    return CartItem(
      productId: productId ?? this.productId,
      name: name ?? this.name,
      nameEn: nameEn ?? this.nameEn,
      nameHi: nameHi ?? this.nameHi,
      unit: unit ?? this.unit,
      price: price ?? this.price,
      qty: qty ?? this.qty,
      imageUrl: imageUrl ?? this.imageUrl,
      icon: icon ?? this.icon,
      discountType: clearDiscount ? null : (discountType ?? this.discountType),
      discountValue: clearDiscount ? 0.0 : (discountValue ?? this.discountValue),
    );
  }
}

