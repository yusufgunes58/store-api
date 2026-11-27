package com.example.store_api.product.service;

import com.example.store_api.product.dto.ProductResponse;
import com.example.store_api.product.model.Product;
import org.springframework.stereotype.Service;

import java.math.BigDecimal;
import java.util.List;

@Service
public class ProductService {

    private final List<Product> products = List.of(
            new Product("P101", "Mechanical Keyboard", new BigDecimal("2499.90"), 20),
            new Product("P102", "Wireless Mouse", new BigDecimal("899.90"), 35),
            new Product("P103", "Gaming Headset", new BigDecimal("1799.90"), 15),
            new Product("P104", "Monitor", new BigDecimal("7499.90"), 10)
    );

    public List<ProductResponse> getAllProducts() {
        return products.stream()
                .map(product -> new ProductResponse(
                        product.id(),
                        product.name(),
                        product.price(),
                        product.stock()
                ))
                .toList();
    }

    public Product findById(String productId) {
        return products.stream()
                .filter(product -> product.id().equals(productId))
                .findFirst()
                .orElse(null);
    }
}