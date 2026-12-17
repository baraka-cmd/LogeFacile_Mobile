import 'package:logefacile/core/constants/app_color_values.dart';

// ============================================
// ENTITÉ ORDER ITEM (DOMAINE) - VERSION PREMIUM
// ============================================
// Représente un élément dans une commande avec
// variantes, retours et formatage. Design ShopPro.
// ============================================

import '../../../products/domain/entities/seller_summary.dart';
import 'order_item_return_request.dart';

class OrderItem {
  final int id;
  final int productId;
  final String productName;
  final String? productImage;
  final String productSku;
  final double unitPrice;
  final double? discountPrice;
  final int quantity;
  final String? variantName;
  final String? variantColor;
  final String? variantSize;
  final int? productVariantId;
  final int? sellerId;
  final SellerSummary? seller;
  final bool sellerIdentityKnown;
  final String? sellerStatus;
  final DateTime? sellerAcceptedAt;
  final DateTime? sellerShippedAt;
  final String itemStatus;
  final bool isReturned;
  final DateTime? returnDate;
  final String? returnReason;
  final bool isRefunded;
  final double? refundAmount;
  final List<OrderItemReturnRequest> returnRequests;
  final int? returnableQuantityValue;
  final bool? canReturnValue;
  final bool? canCancelValue;

  const OrderItem({
    required this.id,
    required this.productId,
    required this.productName,
    this.productImage,
    required this.productSku,
    required this.unitPrice,
    this.discountPrice,
    this.quantity = 1,
    this.variantName,
    this.variantColor,
    this.variantSize,
    this.productVariantId,
    this.sellerId,
    this.seller,
    this.sellerIdentityKnown = false,
    this.sellerStatus,
    this.sellerAcceptedAt,
    this.sellerShippedAt,
    this.itemStatus = 'pending',
    this.isReturned = false,
    this.returnDate,
    this.returnReason,
    this.isRefunded = false,
    this.refundAmount,
    this.returnRequests = const [],
    this.returnableQuantityValue,
    this.canReturnValue,
    this.canCancelValue,
  });

  // ============================================
  // PRIX
  // ============================================

  /// Prix effectif (avec réduction)
  double get effectivePrice => discountPrice ?? unitPrice;

  /// Sous-total de cet élément
  double get subtotal => effectivePrice * quantity;

  /// Prix formaté
  String get formattedPrice => _formatPrice(effectivePrice);

  /// Prix unitaire original formaté
  String get formattedUnitPrice => _formatPrice(unitPrice);

  /// Sous-total formaté
  String get formattedSubtotal => _formatPrice(subtotal);

  /// L'article a-t-il une réduction ?
  bool get hasDiscount => discountPrice != null && discountPrice! < unitPrice;

  /// Pourcentage de réduction
  int? get discountPercentage {
    if (!hasDiscount) return null;
    return ((unitPrice - discountPrice!) / unitPrice * 100).round();
  }

  /// Économies réalisées
  double get savings {
    if (!hasDiscount) return 0;
    return (unitPrice - discountPrice!) * quantity;
  }

  /// Économies formatées
  String get formattedSavings => _formatPrice(savings);

  // ============================================
  // NOM ET VARIANTES
  // ============================================

  /// Nom complet avec variante
  String get fullName {
    if (variantName != null && variantName!.isNotEmpty) {
      return variantName!;
    }
    if (variantColor != null || variantSize != null) {
      final parts = <String>[];
      if (variantColor != null) parts.add(variantColor!);
      if (variantSize != null) parts.add(variantSize!);
      return '$productName (${parts.join(' - ')})';
    }
    return productName;
  }

  /// Label des variantes
  String get variantLabel {
    final parts = <String>[];
    if (variantColor != null) parts.add(variantColor!);
    if (variantSize != null) parts.add(variantSize!);
    return parts.join(' • ');
  }

  /// L'article a-t-il des variantes ?
  bool get hasVariant => variantColor != null || variantSize != null;

  // ============================================
  // STATUT
  // ============================================

  /// Statut formaté
  String get statusLabel {
    switch (itemStatus) {
      case 'pending':
        return 'En attente';
      case 'shipped':
        return 'Expédié';
      case 'delivered':
        return 'Livré';
      case 'cancelled':
        return 'Annulé';
      case 'returned':
        return 'Retourné';
      default:
        return itemStatus;
    }
  }

  /// Couleur du statut (hex)
  int get statusColorHex {
    switch (itemStatus) {
      case 'pending':
        return AppColorValues.accent; // Gold
      case 'shipped':
        return AppColorValues.textSecondary; // Bleu
      case 'delivered':
        return AppColorValues.textSecondary; // Emerald
      case 'cancelled':
        return AppColorValues.textMuted; // État neutre
      case 'returned':
        return AppColorValues.textMuted; // Gris
      default:
        return AppColorValues.textMuted;
    }
  }

  /// L'article est-il livré ?
  bool get isDelivered => itemStatus == 'delivered';

  /// L'article est-il annulé ?
  bool get isCancelled => itemStatus == 'cancelled';

  String? get refundDisplayLabel {
    if (refundAmount != null && refundAmount! > 0) {
      return 'Remboursement indiqué : ${_formatPrice(refundAmount!)}';
    }
    if (isRefunded) return 'Remboursement indiqué pour cet article';
    return null;
  }

  /// L'article peut-il être retourné ?
  bool get canReturn =>
      canReturnValue ??
      (itemStatus == 'delivered' &&
          !isReturned &&
          !isRefunded &&
          returnableQuantity > 0);

  bool get canCancel =>
      canCancelValue ??
      (sellerId == null
          ? itemStatus == 'pending'
          : const {
              'to_accept',
              'accepted',
              'preparing',
              'ready_to_ship',
            }.contains(sellerStatus));

  int get returnableQuantity {
    if (returnableQuantityValue != null) return returnableQuantityValue!;
    if (isReturned || isRefunded) return 0;
    return (quantity - requestedReturnQuantity).clamp(0, quantity).toInt();
  }

  int get requestedReturnQuantity => returnRequests
      .where((request) => request.status == 'requested' || request.status == 'approved')
      .fold(0, (total, request) => total + request.quantity);

  String get sellerStatusLabel {
    switch (sellerStatus) {
      case 'to_accept':
        return 'En attente du vendeur';
      case 'accepted':
        return 'Acceptée par le vendeur';
      case 'preparing':
        return 'En préparation';
      case 'ready_to_ship':
        return 'Prête à être expédiée';
      case 'shipped':
        return 'Expédiée';
      case 'delivered':
        return 'Livrée';
      case 'cancelled':
        return 'Annulée par le vendeur';
      case 'rejected':
        return 'Refusée par le vendeur';
      default:
        return statusLabel;
    }
  }

  // ============================================
  // VALIDATION
  // ============================================

  /// L'article a-t-il des données valides ?
  bool get isValid {
    return id > 0 &&
        productId > 0 &&
        productName.isNotEmpty &&
        unitPrice >= 0 &&
        quantity > 0;
  }

  // ============================================
  // FORMATAGE
  // ============================================

  /// Formater un prix
  String _formatPrice(double amount) {
    final formatted = amount.toStringAsFixed(0);
    final buffer = StringBuffer();
    for (int i = 0; i < formatted.length; i++) {
      buffer.write(formatted[i]);
      if ((formatted.length - 1 - i) % 3 == 0 && i != formatted.length - 1) {
        buffer.write(' ');
      }
    }
    return '$buffer FCFA';
  }

  // ============================================
  // MÉTHODES
  // ============================================

  /// Copier avec modifications
  OrderItem copyWith({
    int? id,
    int? productId,
    String? productName,
    String? productImage,
    String? productSku,
    double? unitPrice,
    double? discountPrice,
    int? quantity,
    String? variantName,
    String? variantColor,
    String? variantSize,
    int? productVariantId,
    int? sellerId,
    SellerSummary? seller,
    bool replaceSeller = false,
    bool? sellerIdentityKnown,
    String? sellerStatus,
    DateTime? sellerAcceptedAt,
    DateTime? sellerShippedAt,
    String? itemStatus,
    bool? isReturned,
    DateTime? returnDate,
    String? returnReason,
    bool? isRefunded,
    double? refundAmount,
    List<OrderItemReturnRequest>? returnRequests,
    int? returnableQuantityValue,
    bool? canReturnValue,
    bool? canCancelValue,
  }) {
    return OrderItem(
      id: id ?? this.id,
      productId: productId ?? this.productId,
      productName: productName ?? this.productName,
      productImage: productImage ?? this.productImage,
      productSku: productSku ?? this.productSku,
      unitPrice: unitPrice ?? this.unitPrice,
      discountPrice: discountPrice ?? this.discountPrice,
      quantity: quantity ?? this.quantity,
      variantName: variantName ?? this.variantName,
      variantColor: variantColor ?? this.variantColor,
      variantSize: variantSize ?? this.variantSize,
      productVariantId: productVariantId ?? this.productVariantId,
      sellerId: sellerId ?? this.sellerId,
      seller: replaceSeller ? seller : seller ?? this.seller,
      sellerIdentityKnown: sellerIdentityKnown ?? this.sellerIdentityKnown,
      sellerStatus: sellerStatus ?? this.sellerStatus,
      sellerAcceptedAt: sellerAcceptedAt ?? this.sellerAcceptedAt,
      sellerShippedAt: sellerShippedAt ?? this.sellerShippedAt,
      itemStatus: itemStatus ?? this.itemStatus,
      isReturned: isReturned ?? this.isReturned,
      returnDate: returnDate ?? this.returnDate,
      returnReason: returnReason ?? this.returnReason,
      isRefunded: isRefunded ?? this.isRefunded,
      refundAmount: refundAmount ?? this.refundAmount,
      returnRequests: returnRequests ?? this.returnRequests,
      returnableQuantityValue:
          returnableQuantityValue ?? this.returnableQuantityValue,
      canReturnValue: canReturnValue ?? this.canReturnValue,
      canCancelValue: canCancelValue ?? this.canCancelValue,
    );
  }

  /// Convertir en JSON
  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'product_id': productId,
      'product_name': productName,
      'product_image': productImage,
      'product_sku': productSku,
      'unit_price': unitPrice,
      'discount_price': discountPrice,
      'quantity': quantity,
      'variant_name': variantName,
      'variant_color': variantColor,
      'variant_size': variantSize,
      'product_variant_id': productVariantId,
      'seller_id': sellerId,
      'seller': seller?.toJson(),
      'seller_identity_known': sellerIdentityKnown,
      'seller_status': sellerStatus,
      'seller_accepted_at': sellerAcceptedAt?.toIso8601String(),
      'seller_shipped_at': sellerShippedAt?.toIso8601String(),
      'item_status': itemStatus,
      'is_returned': isReturned,
      'return_date': returnDate?.toIso8601String(),
      'return_reason': returnReason,
      'is_refunded': isRefunded,
      'refund_amount': refundAmount,
      'return_requests': returnRequests
          .map(
            (request) => {
              'id': request.id,
              'order_item_id': request.orderItemId,
              'quantity': request.quantity,
              'reason': request.reason,
              'status': request.status,
              'review_note': request.reviewNote,
              'requested_at': request.requestedAt?.toIso8601String(),
              'reviewed_at': request.reviewedAt?.toIso8601String(),
            },
          )
          .toList(),
      'returnable_quantity': returnableQuantityValue,
      'can_return': canReturnValue,
      'can_cancel': canCancelValue,
    };
  }

  /// Créer depuis JSON
  factory OrderItem.fromJson(Map<String, dynamic> json) {
    return OrderItem(
      id: json['id'] as int? ?? 0,
      productId: json['product_id'] as int? ?? 0,
      productName: json['product_name'] as String? ?? '',
      productImage: json['product_image'] as String?,
      productSku: json['product_sku'] as String? ?? '',
      unitPrice: (json['unit_price'] as num?)?.toDouble() ?? 0,
      discountPrice: (json['discount_price'] as num?)?.toDouble(),
      quantity: json['quantity'] as int? ?? 1,
      variantName: json['variant_name'] as String?,
      variantColor: json['variant_color'] as String?,
      variantSize: json['variant_size'] as String?,
      productVariantId: _parseNullableInt(
        json['product_variant_id'] ?? json['variant_id'],
      ),
      sellerId: _parseNullableInt(json['seller_id']),
      seller: json['seller'] is Map
          ? SellerSummary.fromJson(
              Map<String, dynamic>.from(json['seller'] as Map),
            )
          : null,
      sellerIdentityKnown: json['seller_identity_known'] is bool
          ? json['seller_identity_known'] as bool
          : json.containsKey('seller_id') || json.containsKey('seller'),
      sellerStatus: json['seller_status'] as String?,
      sellerAcceptedAt: DateTime.tryParse(
        (json['seller_accepted_at'] ?? json['accepted_at']) as String? ?? '',
      ),
      sellerShippedAt: DateTime.tryParse(
        (json['seller_shipped_at'] ?? json['shipped_at']) as String? ?? '',
      ),
      itemStatus: json['item_status'] as String? ?? 'pending',
      isReturned: json['is_returned'] as bool? ?? false,
      returnDate: DateTime.tryParse(json['return_date'] as String? ?? ''),
      returnReason: json['return_reason'] as String?,
      isRefunded: json['is_refunded'] as bool? ?? false,
      refundAmount: (json['refund_amount'] as num?)?.toDouble(),
      returnRequests: (json['return_requests'] as List? ?? const [])
          .whereType<Map>()
          .map(
            (request) => OrderItemReturnRequest.fromJson(
              Map<String, dynamic>.from(request),
            ),
          )
          .toList(growable: false),
      returnableQuantityValue: _parseNullableInt(json['returnable_quantity']),
      canReturnValue: json['can_return'] as bool?,
      canCancelValue: json['can_cancel'] as bool?,
    );
  }

  static int? _parseNullableInt(dynamic value) {
    if (value is int) return value;
    if (value is num) return value.toInt();
    if (value is String) return int.tryParse(value);
    return null;
  }

  // ============================================
  // TOSTRING
  // ============================================

  @override
  String toString() {
    return 'OrderItem(id: $id, product: $productName, '
        'quantity: $quantity, subtotal: $formattedSubtotal, '
        'status: $statusLabel)';
  }
}
