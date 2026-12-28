package com.example.inventory.service;

import static org.junit.jupiter.api.Assertions.assertEquals;
import static org.junit.jupiter.api.Assertions.assertThrows;
import static org.mockito.ArgumentMatchers.any;
import static org.mockito.Mockito.never;
import static org.mockito.Mockito.verify;
import static org.mockito.Mockito.when;

import java.math.BigDecimal;
import java.util.Optional;

import org.junit.jupiter.api.Test;
import org.junit.jupiter.api.extension.ExtendWith;
import org.mockito.InjectMocks;
import org.mockito.Mock;
import org.mockito.junit.jupiter.MockitoExtension;
import org.springframework.test.util.ReflectionTestUtils;

import com.example.inventory.dto.ProductRequest;
import com.example.inventory.dto.ProductResponse;
import com.example.inventory.exception.ConflictException;
import com.example.inventory.exception.ResourceNotFoundException;
import com.example.inventory.model.Category;
import com.example.inventory.model.Product;
import com.example.inventory.repository.CategoryRepository;
import com.example.inventory.repository.ProductRepository;

/** Unit tests: the repositories are mocks, so no database is needed. */
@ExtendWith(MockitoExtension.class)
class ProductServiceTest {

    @Mock
    private ProductRepository productRepository;

    @Mock
    private CategoryRepository categoryRepository;

    @InjectMocks
    private ProductService productService;

    private Product sampleProduct(int quantity) {
        Category category = new Category();
        ReflectionTestUtils.setField(category, "id", 1L);
        category.setName("Electronics");

        Product product = new Product();
        ReflectionTestUtils.setField(product, "id", 1L);
        product.setName("Laptop");
        product.setPrice(new BigDecimal("899.99"));
        product.setQuantity(quantity);
        product.setCategory(category);
        return product;
    }

    @Test
    void adjustStock_removesStock() {
        when(productRepository.findById(1L)).thenReturn(Optional.of(sampleProduct(20)));
        when(productRepository.save(any(Product.class))).thenAnswer(inv -> inv.getArgument(0));

        ProductResponse result = productService.adjustStock(1L, -3);

        assertEquals(17, result.quantity());
    }

    @Test
    void adjustStock_addsStock() {
        when(productRepository.findById(1L)).thenReturn(Optional.of(sampleProduct(20)));
        when(productRepository.save(any(Product.class))).thenAnswer(inv -> inv.getArgument(0));

        ProductResponse result = productService.adjustStock(1L, 5);

        assertEquals(25, result.quantity());
    }

    @Test
    void adjustStock_notEnoughStock_throwsConflict() {
        when(productRepository.findById(1L)).thenReturn(Optional.of(sampleProduct(2)));

        assertThrows(ConflictException.class, () -> productService.adjustStock(1L, -5));
        verify(productRepository, never()).save(any(Product.class));
    }

    @Test
    void findById_missingProduct_throwsNotFound() {
        when(productRepository.findById(99L)).thenReturn(Optional.empty());

        assertThrows(ResourceNotFoundException.class, () -> productService.findById(99L));
    }

    @Test
    void create_unknownCategory_throwsNotFound() {
        when(categoryRepository.findById(5L)).thenReturn(Optional.empty());
        ProductRequest request = new ProductRequest("Phone", null, new BigDecimal("10.00"), 1, 5L);

        assertThrows(ResourceNotFoundException.class, () -> productService.create(request));
        verify(productRepository, never()).save(any(Product.class));
    }
}
