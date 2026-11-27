package com.example.store_api.cart.service;

import com.example.store_api.cart.dto.AddCartItemRequest;
import com.example.store_api.cart.dto.CartItemResponse;
import com.example.store_api.cart.dto.CartResponse;
import com.example.store_api.cart.repository.CartRepository;
import com.example.store_api.product.model.Product;
import com.example.store_api.product.service.ProductService;
import org.springframework.stereotype.Service;

import java.math.BigDecimal;
import java.util.ArrayList;
import java.util.List;
import java.util.Map;

@Service
public class CartService {

    private final CartRepository cartRepository;
    private final ProductService productService;

    public CartService(
            CartRepository cartRepository,
            ProductService productService
    ) {
        this.cartRepository = cartRepository;
        this.productService = productService;
    }

    public void addItem(String userId, AddCartItemRequest request) {

        Product product = productService.findById(request.productId());

        if (product == null) {
            throw new IllegalArgumentException("Product not found");
        }

        cartRepository.addItem(
                userId,
                request.productId(),
                request.quantity()
        );
    }

    public CartResponse getCart(String userId) {

        Map<Object, Object> cartItems =
                cartRepository.findCart(userId);

        List<CartItemResponse> items = new ArrayList<>();
        BigDecimal total = BigDecimal.ZERO;

        for (Map.Entry<Object, Object> entry : cartItems.entrySet()) {

            String productId = entry.getKey().toString();
            int quantity = Integer.parseInt(entry.getValue().toString());

            Product product = productService.findById(productId);

            if (product == null) {
                continue;
            }

            BigDecimal subtotal = product.price()
                    .multiply(BigDecimal.valueOf(quantity));

            total = total.add(subtotal);

            items.add(new CartItemResponse(
                    product.id(),
                    product.name(),
                    quantity,
                    product.price(),
                    subtotal
            ));
        }

        return new CartResponse(userId, items, total);
    }

    public void clearCart(String userId) {
        cartRepository.deleteCart(userId);
    }
}