package com.example.store_api.cart.dto;

import java.math.BigDecimal;

public record CartItemResponse(
        String productId,
        String productName,
        int quantity,
        BigDecimal unitPrice,
        BigDecimal subtotal
) {
}
