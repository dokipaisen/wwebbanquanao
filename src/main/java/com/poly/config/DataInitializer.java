package com.poly.config;

import com.poly.entity.Category;
import com.poly.entity.Product;
import com.poly.repository.CategoryRepository;
import com.poly.repository.ProductRepository;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.boot.context.event.ApplicationReadyEvent;
import org.springframework.context.event.EventListener;
import org.springframework.stereotype.Component;

import org.springframework.transaction.annotation.Transactional;

import java.util.HashMap;
import java.util.List;
import java.util.Map;

@Component
public class DataInitializer {

    @Autowired
    private CategoryRepository categoryRepository;

    @Autowired
    private ProductRepository productRepository;

    @EventListener(ApplicationReadyEvent.class)
    @Transactional
    public void initData() {
        if (categoryRepository.count() == 0) {
            Category c1 = categoryRepository.save(new Category(null, "Áo Thun", "Các loại áo thun thời trang nam nữ cổ tròn, cổ bẻ", "https://images.unsplash.com/photo-1521572267360-ee0c2909d518?w=600&auto=format&fit=crop", null));
            Category c2 = categoryRepository.save(new Category(null, "Áo Sơ Mi", "Áo sơ mi công sở, sơ mi đi chơi thanh lịch", "https://images.unsplash.com/photo-1596755094514-f87e34085b2c?w=600&auto=format&fit=crop", null));
            Category c3 = categoryRepository.save(new Category(null, "Quần Jean", "Quần jean denim bền đẹp, cá tính", "https://images.unsplash.com/photo-1542272604-787c3835535d?w=600&auto=format&fit=crop", null));
            Category c4 = categoryRepository.save(new Category(null, "Áo Khoác", "Áo khoác gió, khoác dù, khoác dạ ấm áp", "https://images.unsplash.com/photo-1548036328-c9fa89d128fa?w=600&auto=format&fit=crop", null));
            Category c5 = categoryRepository.save(new Category(null, "Váy Đầm", "Váy đầm thời trang nữ tính quý phái", "https://images.unsplash.com/photo-1572804013309-59a88b7e92f1?w=600&auto=format&fit=crop", null));

            List<Product> products = productRepository.findAll();
            for (Product p : products) {
                if (p.getCategoryId() == null) {
                    String name = p.getName().toLowerCase();
                    if (name.contains("áo thun") || name.contains("polo")) {
                        p.setCategoryId(c1.getId());
                    } else if (name.contains("sơ mi")) {
                        p.setCategoryId(c2.getId());
                    } else if (name.contains("quần jean") || name.contains("denim")) {
                        p.setCategoryId(c3.getId());
                    } else if (name.contains("áo khoác") || name.contains("hoodie") || name.contains("bomber")) {
                        p.setCategoryId(c4.getId());
                    } else if (name.contains("váy") || name.contains("đầm")) {
                        p.setCategoryId(c5.getId());
                    }
                    productRepository.save(p);
                }
            }
        } else {
            List<Category> categories = categoryRepository.findAll();
            Map<String, Integer> catMap = new HashMap<>();
            for (Category c : categories) {
                catMap.put(c.getName().toLowerCase(), c.getId());
            }

            List<Product> products = productRepository.findAll();
            for (Product p : products) {
                if (p.getCategoryId() == null && !categories.isEmpty()) {
                    String name = p.getName().toLowerCase();
                    if (name.contains("áo thun") || name.contains("polo")) {
                        p.setCategoryId(catMap.getOrDefault("áo thun", categories.get(0).getId()));
                    } else if (name.contains("sơ mi")) {
                        p.setCategoryId(catMap.getOrDefault("áo sơ mi", categories.get(0).getId()));
                    } else if (name.contains("quần jean") || name.contains("denim")) {
                        p.setCategoryId(catMap.getOrDefault("quần jean", categories.get(0).getId()));
                    } else if (name.contains("áo khoác") || name.contains("hoodie") || name.contains("bomber")) {
                        p.setCategoryId(catMap.getOrDefault("áo khoác", categories.get(0).getId()));
                    } else if (name.contains("váy") || name.contains("đầm")) {
                        p.setCategoryId(catMap.getOrDefault("váy đầm", categories.get(0).getId()));
                    } else {
                        p.setCategoryId(categories.get(0).getId());
                    }
                    productRepository.save(p);
                }
            }
        }
    }
}
