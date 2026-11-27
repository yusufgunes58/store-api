package com.example.store_api.cart.dto;

import jakarta.validation.constraints.Min;
import jakarta.validation.constraints.NotBlank;

public record AddCartItemRequest(
        @NotBlank
        String productId,

        @Min(1)
        int quantity
) {
}