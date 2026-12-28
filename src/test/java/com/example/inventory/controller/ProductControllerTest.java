package com.example.inventory.controller;

import static org.mockito.ArgumentMatchers.any;
import static org.mockito.ArgumentMatchers.anyInt;
import static org.mockito.ArgumentMatchers.eq;
import static org.mockito.Mockito.when;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.delete;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.get;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.patch;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.post;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.jsonPath;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.status;

import java.math.BigDecimal;

import org.junit.jupiter.api.Test;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.boot.test.autoconfigure.web.servlet.WebMvcTest;
import org.springframework.http.MediaType;
import org.springframework.test.context.bean.override.mockito.MockitoBean;
import org.springframework.test.web.servlet.MockMvc;

import com.example.inventory.dto.ProductRequest;
import com.example.inventory.dto.ProductResponse;
import com.example.inventory.exception.ConflictException;
import com.example.inventory.exception.ResourceNotFoundException;
import com.example.inventory.service.ProductService;

/** Web-layer tests: checks status codes, validation and error JSON. The service is a mock. */
@WebMvcTest(ProductController.class)
class ProductControllerTest {

    @Autowired
    private MockMvc mockMvc;

    @MockitoBean
    private ProductService productService;

    private static final String VALID_PRODUCT =
            "{\"name\":\"Laptop\",\"description\":\"14 inch\",\"price\":899.99,\"quantity\":20,\"categoryId\":1}";

    private ProductResponse sampleResponse() {
        return new ProductResponse(1L, "Laptop", "14 inch", new BigDecimal("899.99"), 20,
                1L, "Electronics", null, null);
    }

    @Test
    void createProduct_validRequest_returns201() throws Exception {
        when(productService.create(any(ProductRequest.class))).thenReturn(sampleResponse());

        mockMvc.perform(post("/api/products")
                        .contentType(MediaType.APPLICATION_JSON)
                        .content(VALID_PRODUCT))
                .andExpect(status().isCreated())
                .andExpect(jsonPath("$.name").value("Laptop"))
                .andExpect(jsonPath("$.categoryName").value("Electronics"));
    }

    @Test
    void createProduct_negativePrice_returns400WithFieldError() throws Exception {
        String body = "{\"name\":\"Laptop\",\"price\":-5,\"quantity\":20,\"categoryId\":1}";

        mockMvc.perform(post("/api/products")
                        .contentType(MediaType.APPLICATION_JSON)
                        .content(body))
                .andExpect(status().isBadRequest())
                .andExpect(jsonPath("$.error").value("Validation failed"))
                .andExpect(jsonPath("$.fieldErrors.price").value("Price cannot be negative"));
    }

    @Test
    void createProduct_missingName_returns400() throws Exception {
        String body = "{\"price\":10,\"quantity\":1,\"categoryId\":1}";

        mockMvc.perform(post("/api/products")
                        .contentType(MediaType.APPLICATION_JSON)
                        .content(body))
                .andExpect(status().isBadRequest())
                .andExpect(jsonPath("$.fieldErrors.name").value("Product name is required"));
    }

    @Test
    void createProduct_malformedJson_returns400() throws Exception {
        mockMvc.perform(post("/api/products")
                        .contentType(MediaType.APPLICATION_JSON)
                        .content("{ not json"))
                .andExpect(status().isBadRequest());
    }

    @Test
    void getProduct_missing_returns404() throws Exception {
        when(productService.findById(99L))
                .thenThrow(new ResourceNotFoundException("Product 99 not found"));

        mockMvc.perform(get("/api/products/99"))
                .andExpect(status().isNotFound())
                .andExpect(jsonPath("$.error").value("Product 99 not found"));
    }

    @Test
    void adjustStock_insufficient_returns409() throws Exception {
        when(productService.adjustStock(eq(1L), anyInt()))
                .thenThrow(new ConflictException("Insufficient stock: only 2 available"));

        mockMvc.perform(patch("/api/products/1/stock")
                        .contentType(MediaType.APPLICATION_JSON)
                        .content("{\"change\":-500}"))
                .andExpect(status().isConflict());
    }

    @Test
    void deleteProduct_returns204() throws Exception {
        mockMvc.perform(delete("/api/products/1"))
                .andExpect(status().isNoContent());
    }
}
