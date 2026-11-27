package com.example.store_api.cart.dto;

import java.math.BigDecimal;
import java.time.LocalDateTime;

public record CheckoutResponse(
        String userId,
        BigDecimal subtotal,
        BigDecimal discountAmount,
        BigDecimal totalAmount,
        String status,
        LocalDateTime createdAt
) {
}