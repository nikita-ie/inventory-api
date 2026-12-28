package com.example.inventory.dto;

import jakarta.validation.constraints.NotNull;

/** change > 0 adds stock, change < 0 removes stock. */
public record StockAdjustRequest(
        @NotNull(message = "change is required")
        Integer change) {
}
