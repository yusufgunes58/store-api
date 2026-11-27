package com.example.store_api.cart.repository;

import org.springframework.data.redis.core.StringRedisTemplate;
import org.springframework.stereotype.Repository;

import java.time.Duration;
import java.util.Map;

@Repository
public class CartRepository {

    private static final Duration CART_TTL = Duration.ofHours(1);

    private final StringRedisTemplate redisTemplate;

    public CartRepository(StringRedisTemplate redisTemplate) {
        this.redisTemplate = redisTemplate;
    }

    public void addItem(String userId, String productId, int quantity) {
        String key = getCartKey(userId);

        redisTemplate.opsForHash()
                .increment(key, productId, quantity);

        redisTemplate.expire(key, CART_TTL);
    }

    public Map<Object, Object> findCart(String userId) {
        return redisTemplate.opsForHash()
                .entries(getCartKey(userId));
    }

    public void deleteCart(String userId) {
        redisTemplate.delete(getCartKey(userId));
    }

    private String getCartKey(String userId) {
        return "cart:" + userId;
    }
}