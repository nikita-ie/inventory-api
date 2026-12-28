package com.example.inventory.dto;

import java.math.BigDecimal;
import java.time.LocalDateTime;

import com.example.inventory.model.Product;

public record ProductResponse(
        Long id,
        String name,
        String description,
        BigDecimal price,
        Integer quantity,
        Long categoryId,
        String categoryName,
        LocalDateTime createdAt,
        LocalDateTime updatedAt) {

    public static ProductResponse from(Product p) {
        return new ProductResponse(
                p.getId(),
                p.getName(),
                p.getDescription(),
                p.getPrice(),
                p.getQuantity(),
                p.getCategory().getId(),
                p.getCategory().getName(),
                p.getCreatedAt(),
                p.getUpdatedAt());
    }
}
