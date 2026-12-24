import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shop_pos/core/localization/multilingual_catalog.dart';
import 'package:shop_pos/data/models/cart_item.dart';
import 'package:shop_pos/data/models/product.dart';
import 'package:shop_pos/data/models/sale.dart';
import 'package:shop_pos/providers/cart_provider.dart';
import 'package:shop_pos/screens/pos/widgets/quick_sale_keypad.dart';

void main() {
  group('MultilingualCatalog exact name preservation', () {
    test('preserves qualified potato varieties instead of collapsing to आलू', () {
      expect(MultilingualCatalog.lookup('नयी आलू', 'hi'), isNull);
      expect(MultilingualCatalog.lookup('पुरानी आलू', 'hi'), isNull);
      expect(MultilingualCatalog.lookup('Nayi Aloo', 'hi'), isNull);
      expect(MultilingualCatalog.lookup('Purani Aloo', 'en'), isNull);

      final nayi = CartItem(name: 'नयी आलू', unit: 'kg', price: 30, qty: 2);
      final purani = CartItem(name: 'पुरानी आलू', unit: 'kg', price: 25, qty: 1);
      expect(nayi.localizedName('hi'), 'नयी आलू');
      expect(purani.localizedName('hi'), 'पुरानी आलू');
      expect(nayi.localizedName('en'), 'नयी आलू');

      // Even if generic nameEn was attached, primary qualified name stays intact
      final tagged = CartItem(name: 'नयी आलू', nameEn: 'Potato', unit: 'kg', price: 30, qty: 1);
      expect(tagged.localizedName('hi'), 'नयी आलू');
    });

    test('preserves chilli varieties instead of collapsing to हरी मिर्च', () {
      for (final name in ['शिमला मिर्च', 'लाल मिर्च', 'हरी मिर्च', 'Shimla Mirch', 'Red Mirch', 'Hari Mirch']) {
        final item = CartItem(name: name, unit: 'kg', price: 60, qty: 0.5);
        expect(item.localizedName('hi'), name, reason: '$name must not be replaced');
      }
      expect(MultilingualCatalog.lookup('शिमला मिर्च', 'hi'), isNull);
      expect(MultilingualCatalog.lookup('लाल मिर्च', 'hi'), isNull);
      expect(MultilingualCatalog.lookup('Red Mirch', 'en'), isNull);
    });

    test('still translates standalone exact produce names', () {
      expect(MultilingualCatalog.lookup('Potato', 'hi'), 'आलू');
      expect(MultilingualCatalog.lookup('Potato', 'mr'), 'बटाटा');
      expect(MultilingualCatalog.lookup('आलू (Potato)', 'hi'), 'आलू');
      expect(MultilingualCatalog.lookup('आलू (Potato)', 'en'), 'Potato');
      expect(MultilingualCatalog.lookup('Onion', 'hi'), 'प्याज');
    });
  });

  group('Per-item discount models & sync', () {
    test('CartItem computes percent and amount discounts accurately with clamping', () {
      final pctItem = CartItem(
        productId: 'p1',
        name: 'नयी आलू',
        unit: 'kg',
        price: 40,
        qty: 2,
        discountType: 'percent',
        discountValue: 10,
      );
      expect(pctItem.grossTotal, 80.0);
      expect(pctItem.discountAmount, 8.0);
      expect(pctItem.total, 72.0);
      expect(pctItem.discountRuleLabel, '10%');

      final amtItem = CartItem(
        productId: 'p2',
        name: 'शिमला मिर्च',
        unit: 'kg',
        price: 80,
        qty: 1,
        discountType: 'amount',
        discountValue: 15,
      );
      expect(amtItem.discountAmount, 15.0);
      expect(amtItem.total, 65.0);
      expect(amtItem.discountRuleLabel, '₹15');

      final clampedItem = CartItem(
        productId: 'p3',
        name: 'टमाटर',
        unit: 'kg',
        price: 20,
        qty: 1,
        discountType: 'amount',
        discountValue: 50,
      );
      expect(clampedItem.discountAmount, 20.0);
      expect(clampedItem.total, 0.0);
    });

    test('Product packs and parses scheme discount safely alongside sku and tag', () {
      final prod = Product(
        id: '11111111-1111-1111-1111-111111111111',
        shopId: 'shop1',
        name: 'नयी आलू',
        category: 'VEGETABLES',
        unit: 'kg',
        price: 40,
        sku: 'ALU-NEW',
        tag: 'Fresh',
        discountType: 'percent',
        discountValue: 10,
      );
      final supa = prod.toSupabaseJson();
      expect(supa['sku'], contains('DISC:p:10'));
      expect(supa['sku'], contains('TAG:Fresh'));

      final parsed = Product.fromJson({
        ...supa,
        'id': prod.id,
        'shop_id': prod.shopId,
      });
      expect(parsed.sku, 'ALU-NEW');
      expect(parsed.tag, 'Fresh');
      expect(parsed.discountType, 'percent');
      expect(parsed.discountValue, 10);
      expect(parsed.discountBadgeText, '10% OFF');
    });

    test('Sale encodes and restores per-item discounts via __POS_META__ even from bare sale_items', () {
      final item1 = CartItem(
        productId: 'prod-aloo',
        name: 'नयी आलू',
        unit: 'kg',
        price: 40,
        qty: 2,
        discountType: 'percent',
        discountValue: 10,
      );
      final item2 = CartItem(
        productId: 'prod-mirch',
        name: 'शिमला मिर्च',
        unit: 'kg',
        price: 100,
        qty: 1,
        discountType: 'amount',
        discountValue: 20,
      );
      final sale = Sale(
        id: 'sale-1',
        shopId: 'shop-1',
        billNo: 101,
        items: [item1, item2],
        subtotal: 180,
        discount: 33, // 8 + 20 item disc + 5 extra bill disc
        total: 147,
        paid: 147,
        paymentMode: 'cash',
        createdAt: DateTime(2026, 12, 24, 10, 0),
      );

      expect(sale.itemsDiscountTotal, 28.0);
      expect(sale.billLevelDiscount, 5.0);

      // Simulate cloud payload where sale_items rows lack discount columns
      final restored = Sale.fromJson({
        'id': sale.id,
        'shop_id': sale.shopId,
        'bill_no': sale.billNo,
        'sub_total': 180,
        'discount': 33,
        'total': 147,
        'paid': 147,
        'due': 0,
        'payment_mode': 'cash',
        'note': sale.encodedNote,
        'created_at': sale.createdAt.toUtc().toIso8601String(),
        'sale_items': [
          {'product_id': 'prod-aloo', 'name': 'नयी आलू', 'unit': 'kg', 'price': 40, 'qty': 2},
          {'product_id': 'prod-mirch', 'name': 'शिमला मिर्च', 'unit': 'kg', 'price': 100, 'qty': 1},
        ],
      });

      expect(restored.items[0].discountType, 'percent');
      expect(restored.items[0].discountValue, 10);
      expect(restored.items[0].discountAmount, 8.0);
      expect(restored.items[1].discountType, 'amount');
      expect(restored.items[1].discountValue, 20);
      expect(restored.items[1].discountAmount, 20.0);
      expect(restored.billLevelDiscount, 5.0);

      // CartProvider.startEditingSale must NOT double-count item discounts
      final cart = CartProvider();
      cart.startEditingSale(restored);
      expect(cart.subtotal, 180.0);
      expect(cart.itemDiscountTotal, 28.0);
      expect(cart.discount, 5.0);
      expect(cart.totalDiscount, 33.0);
      expect(cart.total, 147.0);
    });

    test('CartProvider auto-applies product discount and supports editing', () {
      final cart = CartProvider();
      final aloo = Product(
        id: 'aloo-1',
        shopId: 'shop1',
        name: 'नयी आलू',
        category: 'VEGETABLES',
        unit: 'kg',
        price: 50,
        discountType: 'percent',
        discountValue: 10,
      );

      cart.incrementOrAdd(aloo, 2); // gross 100, 10% off = 10 -> 90
      expect(cart.subtotal, 100.0);
      expect(cart.itemDiscountTotal, 10.0);
      expect(cart.total, 90.0);

      // Editable: change to fixed ₹25 off
      cart.setItemDiscount('aloo-1', 'नयी आलू', 'amount', 25);
      expect(cart.itemDiscountTotal, 25.0);
      expect(cart.total, 75.0);

      // Add extra bill-level discount ₹5 -> 70
      cart.setDiscount(5);
      expect(cart.totalDiscount, 30.0);
      expect(cart.total, 70.0);
    });
  });

  group('QuickSaleKeypad layout with cart bar below', () {
    testWidgets('0, 00, dot and Add Item buttons remain visible and unobstructed on mobile', (tester) async {
      tester.view.physicalSize = const Size(360, 740);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      final cart = CartProvider();
      await tester.pumpWidget(
        ChangeNotifierProvider.value(
          value: cart,
          child: MaterialApp(
            home: Scaffold(
              body: Column(
                children: [
                  const Expanded(child: QuickSaleKeypad()),
                  Container(height: 64, color: Colors.black, child: const Center(child: Text('Cart Bar'))),
                ],
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      final dotBtn = find.text('.');
      final zeroBtn = find.text('0');
      final doubleZeroBtn = find.text('00');
      final addBtn = find.text('बिल में जोड़ें');
      final cartBar = find.text('Cart Bar');

      expect(dotBtn, findsOneWidget);
      expect(zeroBtn, findsOneWidget);
      expect(doubleZeroBtn, findsOneWidget);
      expect(addBtn, findsOneWidget);

      final cartBarTop = tester.getTopLeft(cartBar).dy;
      expect(tester.getBottomLeft(dotBtn).dy, lessThanOrEqualTo(cartBarTop));
      expect(tester.getBottomLeft(zeroBtn).dy, lessThanOrEqualTo(cartBarTop));
      expect(tester.getBottomLeft(doubleZeroBtn).dy, lessThanOrEqualTo(cartBarTop));
      expect(tester.getBottomLeft(addBtn).dy, lessThanOrEqualTo(cartBarTop));
      expect(tester.takeException(), isNull);
    });
  });
}
