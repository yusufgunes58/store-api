package com.example.store_api.product.model;

import java.math.BigDecimal;

public record Product(
        String id,
        String name,
        BigDecimal price,
        int stock
) {
}