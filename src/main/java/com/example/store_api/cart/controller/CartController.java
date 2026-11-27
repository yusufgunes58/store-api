package com.example.store_api.cart.controller;

import com.example.store_api.cart.dto.AddCartItemRequest;
import com.example.store_api.cart.dto.CartResponse;
import com.example.store_api.cart.dto.CheckoutResponse;
import com.example.store_api.cart.service.CartService;
import com.example.store_api.cart.service.CheckoutService;
import jakarta.validation.Valid;
import org.springframework.http.HttpStatus;
import org.springframework.web.bind.annotation.*;

@RestController
@RequestMapping("/cart")
public class CartController {

    private final CartService cartService;
    private final CheckoutService checkoutService;

    public CartController(
            CartService cartService,
            CheckoutService checkoutService
    ) {
        this.cartService = cartService;
        this.checkoutService = checkoutService;
    }

    @PostMapping("/{userId}/add")
    @ResponseStatus(HttpStatus.NO_CONTENT)
    public void addItem(
            @PathVariable String userId,
            @Valid @RequestBody AddCartItemRequest request
    ) {
        cartService.addItem(userId, request);
    }

    @GetMapping("/{userId}")
    public CartResponse getCart(@PathVariable String userId) {
        return cartService.getCart(userId);
    }

    @DeleteMapping("/{userId}")
    @ResponseStatus(HttpStatus.NO_CONTENT)
    public void clearCart(@PathVariable String userId) {
        cartService.clearCart(userId);
    }

    @PostMapping("/{userId}/checkout")
    public CheckoutResponse checkout(@PathVariable String userId) {
        return checkoutService.checkout(userId);
    }
}