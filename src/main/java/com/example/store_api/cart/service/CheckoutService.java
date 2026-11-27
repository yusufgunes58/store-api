package com.example.store_api.cart.service;

import com.example.store_api.cart.dto.CartResponse;
import com.example.store_api.cart.dto.CheckoutResponse;
import org.springframework.beans.factory.annotation.Value;
import org.springframework.http.HttpStatus;
import org.springframework.stereotype.Service;
import org.springframework.web.server.ResponseStatusException;

import java.math.BigDecimal;
import java.math.RoundingMode;
import java.time.LocalDateTime;

@Service
public class CheckoutService {

    private final CartService cartService;
    private final BigDecimal discountRate;

    public CheckoutService(
            CartService cartService,
            @Value("${app.checkout.discount-rate:0}") BigDecimal discountRate
    ) {
        this.cartService = cartService;
        this.discountRate = discountRate;
    }

    public CheckoutResponse checkout(String userId) {

        CartResponse cart = cartService.getCart(userId);

        if (cart.items().isEmpty()) {
            throw new ResponseStatusException(
                    HttpStatus.BAD_REQUEST,
                    "Cart is empty"
            );
        }

        BigDecimal subtotal = cart.totalAmount();

        BigDecimal discountAmount = subtotal
                .multiply(discountRate)
                .setScale(2, RoundingMode.HALF_UP);

        BigDecimal totalAmount = subtotal.subtract(discountAmount);

        CheckoutResponse response = new CheckoutResponse(
                userId,
                subtotal,
                discountAmount,
                totalAmount,
                "COMPLETED",
                LocalDateTime.now()
        );

        cartService.clearCart(userId);

        return response;
    }
}