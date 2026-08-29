package com.poly.controller;

import com.poly.entity.Category;
import com.poly.repository.CategoryRepository;
import com.poly.repository.ProductRepository;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RestController;

import java.util.List;

@RestController
@RequestMapping("/api/categories")
public class CategoryController {

    @Autowired
    private CategoryRepository categoryRepository;

    @Autowired
    private ProductRepository productRepository;

    @GetMapping
    public List<Category> getAllCategories() {
        List<Category> categories = categoryRepository.findAll();
        for (Category c : categories) {
            c.setProductCount(productRepository.countByCategoryId(c.getId()));
        }
        return categories;
    }
}
