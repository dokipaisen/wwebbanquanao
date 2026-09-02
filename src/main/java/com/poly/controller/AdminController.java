package com.poly.controller;

import com.poly.entity.*;
import com.poly.repository.*;
import com.poly.utils.PasswordUtils;
import jakarta.servlet.http.HttpSession;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.format.annotation.DateTimeFormat;
import org.springframework.http.HttpStatus;
import org.springframework.http.ResponseEntity;
import org.springframework.transaction.annotation.Transactional;
import org.springframework.web.bind.annotation.*;
import org.springframework.web.multipart.MultipartFile;

import java.io.File;
import java.io.IOException;
import java.math.BigDecimal;
import java.sql.Timestamp;
import java.time.LocalDate;
import java.time.LocalDateTime;
import java.time.LocalTime;
import java.util.*;
import org.springframework.context.event.EventListener;
import org.springframework.jdbc.core.JdbcTemplate;

@RestController
@RequestMapping("/api/admin")
public class AdminController {

    @Autowired
    private UserRepository userRepository;

    @Autowired
    private CategoryRepository categoryRepository;

    @Autowired
    private ProductRepository productRepository;

    @Autowired
    private ProductImageRepository productImageRepository;

    @Autowired
    private ProductVariantRepository productVariantRepository;

    @Autowired
    private OrderRepository orderRepository;

    @Autowired
    private OrderItemRepository orderItemRepository;

    @Autowired
    private PromotionRepository promotionRepository;

    @Autowired
    private BannerRepository bannerRepository;

    // Helper to check admin/staff session and role
    private boolean checkRole(HttpSession session, List<String> allowedRoles) {
        User currentUser = (User) session.getAttribute("currentUser");
        if (currentUser == null) return false;
        return allowedRoles.contains(currentUser.getRole());
    }

    private User getSessionUser(HttpSession session) {
        return (User) session.getAttribute("currentUser");
    }

    // --- Upload File API ---
    @PostMapping("/upload")
    public ResponseEntity<?> uploadFile(@RequestParam("file") MultipartFile file, HttpSession session) {
        if (!checkRole(session, List.of("ADMIN", "EMPLOYEE"))) {
            return ResponseEntity.status(HttpStatus.FORBIDDEN).body(Map.of("message", "Không có quyền thực hiện."));
        }

        if (file.isEmpty()) {
            return ResponseEntity.badRequest().body(Map.of("message", "File rỗng."));
        }

        if (file.getSize() > 5 * 1024 * 1024) {
            return ResponseEntity.badRequest().body(Map.of("message", "Kích thước tệp quá lớn. Vui lòng tải ảnh dưới 5MB."));
        }

        String originalFilename = file.getOriginalFilename();
        String fileExtension = originalFilename != null && originalFilename.contains(".") ? originalFilename.substring(originalFilename.lastIndexOf(".")).toLowerCase() : "";
        if (!List.of(".jpg", ".jpeg", ".png", ".webp").contains(fileExtension)) {
            return ResponseEntity.badRequest().body(Map.of("message", "Định dạng file không được hỗ trợ. Chỉ chấp nhận ảnh .jpg, .jpeg, .png, .webp."));
        }

        try {
            File uploadDir = new File("uploads");
            if (!uploadDir.exists()) {
                uploadDir.mkdirs();
            }

            String originalFilename = file.getOriginalFilename();
            String fileExtension = originalFilename != null && originalFilename.contains(".") ? originalFilename.substring(originalFilename.lastIndexOf(".")) : ".jpg";
            String newFilename = UUID.randomUUID().toString() + fileExtension;
            
            File dest = new File(uploadDir.getAbsolutePath() + File.separator + newFilename);
            file.transferTo(dest);

            String url = "/uploads/" + newFilename;
            return ResponseEntity.ok(Map.of("url", url));
        } catch (IOException e) {
            e.printStackTrace();
            return ResponseEntity.status(HttpStatus.INTERNAL_SERVER_ERROR).body(Map.of("message", "Lỗi tải tệp lên."));
        }
    }

    // --- Statistics API (Only ADMIN) ---
    @GetMapping("/statistics")
    public ResponseEntity<?> getStatistics(
            @RequestParam(name = "startDate", required = false) @DateTimeFormat(iso = DateTimeFormat.ISO.DATE) LocalDate startDate,
            @RequestParam(name = "endDate", required = false) @DateTimeFormat(iso = DateTimeFormat.ISO.DATE) LocalDate endDate,
            @RequestParam(name = "month", required = false) Integer month,
            @RequestParam(name = "year", required = false) Integer year,
            HttpSession session
    ) {
        if (!checkRole(session, List.of("ADMIN"))) {
            return ResponseEntity.status(HttpStatus.FORBIDDEN).body(Map.of("message", "Chức năng này yêu cầu quyền Admin."));
        }

        List<Order> orders = orderRepository.findAll();
        BigDecimal totalRevenue = BigDecimal.ZERO;
        long totalOrders = 0;

        for (Order o : orders) {
            if ("CANCELLED".equals(o.getStatus())) continue;
            
            LocalDateTime odt = o.getCreatedAt().toLocalDateTime();
            boolean match = true;

            if (startDate != null && odt.toLocalDate().isBefore(startDate)) match = false;
            if (endDate != null && odt.toLocalDate().isAfter(endDate)) match = false;
            if (month != null && odt.getMonthValue() != month) match = false;
            if (year != null && odt.getYear() != year) match = false;

            if (match) {
                totalRevenue = totalRevenue.add(o.getTotalAmount());
                totalOrders++;
            }
        }

        // Employee performance grouping
        Map<String, Map<String, Object>> staffPerformance = new HashMap<>();
        for (Order o : orders) {
            if ("CANCELLED".equals(o.getStatus()) || o.getEmployeeId() == null) continue;
            
            LocalDateTime odt = o.getCreatedAt().toLocalDateTime();
            boolean match = true;

            if (startDate != null && odt.toLocalDate().isBefore(startDate)) match = false;
            if (endDate != null && odt.toLocalDate().isAfter(endDate)) match = false;
            if (month != null && odt.getMonthValue() != month) match = false;
            if (year != null && odt.getYear() != year) match = false;

            if (match) {
                Optional<User> staffOpt = userRepository.findById(o.getEmployeeId());
                if (staffOpt.isPresent()) {
                    String name = staffOpt.get().getFullName();
                    Map<String, Object> perf = staffPerformance.computeIfAbsent(name, k -> new HashMap<>(Map.of("revenue", BigDecimal.ZERO, "ordersCount", 0L)));
                    perf.put("revenue", ((BigDecimal) perf.get("revenue")).add(o.getTotalAmount()));
                    perf.put("ordersCount", ((long) perf.get("ordersCount")) + 1);
                }
            }
        }

        Map<String, Object> stats = new HashMap<>();
        stats.put("totalRevenue", totalRevenue);
        stats.put("totalOrders", totalOrders);
        stats.put("staffPerformance", staffPerformance);

        return ResponseEntity.ok(stats);
    }

    // --- Order Management API (ADMIN & EMPLOYEE) ---
    @GetMapping("/orders")
    public ResponseEntity<?> getFilteredOrders(
            @RequestParam(name = "employeeId", required = false) Integer employeeId,
            @RequestParam(name = "startDate", required = false) @DateTimeFormat(iso = DateTimeFormat.ISO.DATE) LocalDate startDate,
            @RequestParam(name = "endDate", required = false) @DateTimeFormat(iso = DateTimeFormat.ISO.DATE) LocalDate endDate,
            @RequestParam(name = "month", required = false) Integer month,
            @RequestParam(name = "year", required = false) Integer year,
            HttpSession session
    ) {
        if (!checkRole(session, List.of("ADMIN", "EMPLOYEE"))) {
            return ResponseEntity.status(HttpStatus.FORBIDDEN).body(Map.of("message", "Không có quyền thực hiện."));
        }

        List<Order> allOrders = orderRepository.findAll();
        List<Order> filtered = new ArrayList<>();

        for (Order o : allOrders) {
            LocalDateTime odt = o.getCreatedAt().toLocalDateTime();
            boolean match = true;

            if (employeeId != null && !employeeId.equals(o.getEmployeeId())) match = false;
            if (startDate != null && odt.toLocalDate().isBefore(startDate)) match = false;
            if (endDate != null && odt.toLocalDate().isAfter(endDate)) match = false;
            if (month != null && odt.getMonthValue() != month) match = false;
            if (year != null && odt.getYear() != year) match = false;

            if (match) {
                filtered.add(o);
            }
        }

        // Sort descending by created_at
        filtered.sort((o1, o2) -> o2.getCreatedAt().compareTo(o1.getCreatedAt()));
        return ResponseEntity.ok(filtered);
    }

    @PutMapping("/orders/{id}/status")
    public ResponseEntity<?> updateOrderStatus(
            @PathVariable(name = "id") Integer id,
            @RequestParam(name = "status") String status,
            @RequestParam(name = "paymentStatus") String paymentStatus,
            HttpSession session
    ) {
        if (!checkRole(session, List.of("ADMIN", "EMPLOYEE"))) {
            return ResponseEntity.status(HttpStatus.FORBIDDEN).body(Map.of("message", "Không có quyền thực hiện."));
        }

        Optional<Order> orderOpt = orderRepository.findById(id);
        if (orderOpt.isPresent()) {
            Order order = orderOpt.get();
            order.setStatus(status);
            order.setPaymentStatus(paymentStatus);
            order.setEmployeeId(getSessionUser(session).getId());
            Order saved = orderRepository.save(order);
            return ResponseEntity.ok(saved);
        }
        return ResponseEntity.status(HttpStatus.NOT_FOUND).body(Map.of("message", "Không tìm thấy đơn hàng."));
    }

    // --- Product Management CRUD API ---
    @PostMapping("/products")
    @Transactional
    public ResponseEntity<?> createProduct(@RequestBody Product product, HttpSession session) {
        if (!checkRole(session, List.of("ADMIN", "EMPLOYEE"))) {
            return ResponseEntity.status(HttpStatus.FORBIDDEN).body(Map.of("message", "Không có quyền thực hiện."));
        }

        if (product.getName() == null || product.getName().trim().length() < 3) {
            return ResponseEntity.badRequest().body(Map.of("message", "Tên sản phẩm phải có từ 3 đến 150 ký tự."));
        }
        if (product.getPrice() == null || product.getPrice().compareTo(BigDecimal.ZERO) <= 0) {
            return ResponseEntity.badRequest().body(Map.of("message", "Giá bán sản phẩm phải lớn hơn 0 VND."));
        }
        if (product.getOriginalPrice() != null && product.getOriginalPrice().compareTo(BigDecimal.ZERO) > 0 && product.getOriginalPrice().compareTo(product.getPrice()) < 0) {
            return ResponseEntity.badRequest().body(Map.of("message", "Giá gốc không được nhỏ hơn giá bán."));
        }
        if (product.getCategoryId() == null) {
            return ResponseEntity.badRequest().body(Map.of("message", "Vui lòng chọn danh mục cho sản phẩm."));
        }
        if (product.getImageUrl() == null || product.getImageUrl().trim().isEmpty()) {
            return ResponseEntity.badRequest().body(Map.of("message", "Vui lòng tải lên ảnh đại diện cho sản phẩm."));
        }

        if (product.getRating() == null) product.setRating(BigDecimal.valueOf(5.0));
        if (product.getStatus() == null) product.setStatus("ACTIVE");

        Product saved = productRepository.save(product);
        return ResponseEntity.status(HttpStatus.CREATED).body(saved);
    }

    @PutMapping("/products/{id}")
    @Transactional
    public ResponseEntity<?> updateProduct(@PathVariable(name = "id") Integer id, @RequestBody Product productUpdates, HttpSession session) {
        if (!checkRole(session, List.of("ADMIN", "EMPLOYEE"))) {
            return ResponseEntity.status(HttpStatus.FORBIDDEN).body(Map.of("message", "Không có quyền thực hiện."));
        }

        if (productUpdates.getName() == null || productUpdates.getName().trim().length() < 3) {
            return ResponseEntity.badRequest().body(Map.of("message", "Tên sản phẩm phải có từ 3 đến 150 ký tự."));
        }
        if (productUpdates.getPrice() == null || productUpdates.getPrice().compareTo(BigDecimal.ZERO) <= 0) {
            return ResponseEntity.badRequest().body(Map.of("message", "Giá bán sản phẩm phải lớn hơn 0 VND."));
        }
        if (productUpdates.getOriginalPrice() != null && productUpdates.getOriginalPrice().compareTo(BigDecimal.ZERO) > 0 && productUpdates.getOriginalPrice().compareTo(productUpdates.getPrice()) < 0) {
            return ResponseEntity.badRequest().body(Map.of("message", "Giá gốc không được nhỏ hơn giá bán."));
        }

        Optional<Product> prodOpt = productRepository.findById(id);
        if (prodOpt.isPresent()) {
            Product existing = prodOpt.get();
            existing.setName(productUpdates.getName().trim());
            existing.setDescription(productUpdates.getDescription());
            existing.setPrice(productUpdates.getPrice());
            existing.setOriginalPrice(productUpdates.getOriginalPrice());
            existing.setBrand(productUpdates.getBrand());
            existing.setImageUrl(productUpdates.getImageUrl());
            existing.setCategoryId(productUpdates.getCategoryId());
            existing.setStatus(productUpdates.getStatus());
            
            Product saved = productRepository.save(existing);
            return ResponseEntity.ok(saved);
        }
        return ResponseEntity.status(HttpStatus.NOT_FOUND).body(Map.of("message", "Không tìm thấy sản phẩm."));
    }

    @DeleteMapping("/products/{id}")
    @Transactional
    public ResponseEntity<?> deleteProduct(@PathVariable(name = "id") Integer id, HttpSession session) {
        if (!checkRole(session, List.of("ADMIN", "EMPLOYEE"))) {
            return ResponseEntity.status(HttpStatus.FORBIDDEN).body(Map.of("message", "Không có quyền thực hiện."));
        }

        if (productRepository.existsById(id)) {
            productRepository.deleteById(id);
            return ResponseEntity.ok(Map.of("message", "Xóa sản phẩm thành công."));
        }
        return ResponseEntity.status(HttpStatus.NOT_FOUND).body(Map.of("message", "Không tìm thấy sản phẩm."));
    }

    // --- Product Image Management ---
    @PostMapping("/products/{id}/images")
    public ResponseEntity<?> addProductImage(@PathVariable(name = "id") Integer id, @RequestParam(name = "imageUrl") String imageUrl, HttpSession session) {
        if (!checkRole(session, List.of("ADMIN", "EMPLOYEE"))) {
            return ResponseEntity.status(HttpStatus.FORBIDDEN).body(Map.of("message", "Không có quyền thực hiện."));
        }

        ProductImage img = new ProductImage();
        img.setProductId(id);
        img.setImageUrl(imageUrl);
        ProductImage saved = productImageRepository.save(img);
        return ResponseEntity.status(HttpStatus.CREATED).body(saved);
    }

    @DeleteMapping("/products/{id}/images")
    @Transactional
    public ResponseEntity<?> clearProductImages(@PathVariable(name = "id") Integer id, HttpSession session) {
        if (!checkRole(session, List.of("ADMIN", "EMPLOYEE"))) {
            return ResponseEntity.status(HttpStatus.FORBIDDEN).body(Map.of("message", "Không có quyền thực hiện."));
        }
        productImageRepository.deleteByProductId(id);
        return ResponseEntity.ok(Map.of("message", "Xóa ảnh phụ thành công."));
    }

    // --- Product Variant Management ---
    @PostMapping("/products/{id}/variants")
    @Transactional
    public ResponseEntity<?> saveProductVariants(@PathVariable(name = "id") Integer id, @RequestBody List<ProductVariant> variants, HttpSession session) {
        if (!checkRole(session, List.of("ADMIN", "EMPLOYEE"))) {
            return ResponseEntity.status(HttpStatus.FORBIDDEN).body(Map.of("message", "Không có quyền thực hiện."));
        }

        // Validate variants: empty size/color, negative stock, and duplicate (size + color)
        java.util.Set<String> seenCombos = new java.util.HashSet<>();
        for (ProductVariant pv : variants) {
            if (pv.getSize() == null || pv.getSize().trim().isEmpty() ||
                pv.getColor() == null || pv.getColor().trim().isEmpty()) {
                return ResponseEntity.badRequest().body(Map.of("message", "Vui lòng nhập đầy đủ Size và Màu sắc cho toàn bộ các dòng biến thể."));
            }
            if (pv.getStock() == null || pv.getStock() < 0) {
                return ResponseEntity.badRequest().body(Map.of("message", "Số lượng tồn kho phải là số nguyên không âm (>= 0)."));
            }
            String comboKey = pv.getSize().trim().toUpperCase() + "_" + pv.getColor().trim().toUpperCase();
            if (seenCombos.contains(comboKey)) {
                return ResponseEntity.badRequest().body(Map.of("message", "Phát hiện biến thể bị trùng lặp: Size \"" + pv.getSize().trim() + "\" và Màu \"" + pv.getColor().trim() + "\" đã tồn tại."));
            }
            seenCombos.add(comboKey);
        }

        // Remove old variants
        List<ProductVariant> existing = productVariantRepository.findByProductId(id);
        productVariantRepository.deleteAll(existing);

        // Save new variants
        for (ProductVariant pv : variants) {
            pv.setSize(pv.getSize().trim());
            pv.setColor(pv.getColor().trim());
            pv.setProductId(id);
            pv.setId(null); // Force new creation
            productVariantRepository.save(pv);
        }

        return ResponseEntity.ok(Map.of("message", "Lưu biến thể sản phẩm thành công."));
    }

    // --- Category Management CRUD API (ADMIN & EMPLOYEE) ---
    @PostMapping("/categories")
    public ResponseEntity<?> createCategory(@RequestBody Category category, HttpSession session) {
        if (!checkRole(session, List.of("ADMIN", "EMPLOYEE"))) {
            return ResponseEntity.status(HttpStatus.FORBIDDEN).body(Map.of("message", "Không có quyền thực hiện."));
        }
        if (category.getName() == null || category.getName().trim().length() < 2) {
            return ResponseEntity.badRequest().body(Map.of("message", "Tên danh mục phải có từ 2 đến 50 ký tự."));
        }
        category.setName(category.getName().trim());
        Category saved = categoryRepository.save(category);
        return ResponseEntity.status(HttpStatus.CREATED).body(saved);
    }

    @PutMapping("/categories/{id}")
    public ResponseEntity<?> updateCategory(@PathVariable(name = "id") Integer id, @RequestBody Category categoryUpdates, HttpSession session) {
        if (!checkRole(session, List.of("ADMIN", "EMPLOYEE"))) {
            return ResponseEntity.status(HttpStatus.FORBIDDEN).body(Map.of("message", "Không có quyền thực hiện."));
        }

        if (categoryUpdates.getName() == null || categoryUpdates.getName().trim().length() < 2) {
            return ResponseEntity.badRequest().body(Map.of("message", "Tên danh mục phải có từ 2 đến 50 ký tự."));
        }

        Optional<Category> catOpt = categoryRepository.findById(id);
        if (catOpt.isPresent()) {
            Category existing = catOpt.get();
            existing.setName(categoryUpdates.getName().trim());
            existing.setDescription(categoryUpdates.getDescription());
            existing.setImageUrl(categoryUpdates.getImageUrl());
            Category saved = categoryRepository.save(existing);
            return ResponseEntity.ok(saved);
        }
        return ResponseEntity.status(HttpStatus.NOT_FOUND).body(Map.of("message", "Không tìm thấy danh mục."));
    }

    @DeleteMapping("/categories/{id}")
    public ResponseEntity<?> deleteCategory(@PathVariable(name = "id") Integer id, HttpSession session) {
        if (!checkRole(session, List.of("ADMIN", "EMPLOYEE"))) {
            return ResponseEntity.status(HttpStatus.FORBIDDEN).body(Map.of("message", "Không có quyền thực hiện."));
        }

        if (!categoryRepository.existsById(id)) {
            return ResponseEntity.status(HttpStatus.NOT_FOUND).body(Map.of("message", "Không tìm thấy danh mục."));
        }

        long productCount = productRepository.countByCategoryId(id);
        if (productCount > 0) {
            return ResponseEntity.badRequest().body(Map.of(
                "message", "Không thể xóa danh mục này vì vẫn đang chứa " + productCount + " sản phẩm. Vui lòng di chuyển hoặc xóa các sản phẩm thuộc danh mục này trước!"
            ));
        }

        categoryRepository.deleteById(id);
        return ResponseEntity.ok(Map.of("message", "Xóa danh mục thành công."));
    }

    // --- User Management CRUD API (Only ADMIN) ---
    @GetMapping("/users")
    public ResponseEntity<?> getAllUsers(HttpSession session) {
        if (!checkRole(session, List.of("ADMIN"))) {
            return ResponseEntity.status(HttpStatus.FORBIDDEN).body(Map.of("message", "Không có quyền thực hiện."));
        }
        List<User> users = userRepository.findAll();
        // Clear passwords in payload
        for (User u : users) {
            u.setPassword(null);
        }
        return ResponseEntity.ok(users);
    }

    @PostMapping("/users")
    public ResponseEntity<?> createUser(@RequestBody User user, HttpSession session) {
        if (!checkRole(session, List.of("ADMIN"))) {
            return ResponseEntity.status(HttpStatus.FORBIDDEN).body(Map.of("message", "Không có quyền thực hiện."));
        }

        if (user.getUsername() == null || user.getUsername().trim().length() < 4) {
            return ResponseEntity.badRequest().body(Map.of("message", "Tên đăng nhập phải có tối thiểu 4 ký tự."));
        }
        if (user.getPassword() == null || user.getPassword().length() < 8) {
            return ResponseEntity.badRequest().body(Map.of("message", "Mật khẩu cho tài khoản mới phải có tối thiểu 8 ký tự."));
        }
        if (user.getEmail() == null || !user.getEmail().trim().matches("^[a-zA-Z0-9._%+-]+@[a-zA-Z0-9.-]+\\.[a-zA-Z]{2,}$")) {
            return ResponseEntity.badRequest().body(Map.of("message", "Định dạng email không hợp lệ."));
        }
        if (user.getFullName() == null || user.getFullName().trim().length() < 2) {
            return ResponseEntity.badRequest().body(Map.of("message", "Họ và tên phải có tối thiểu 2 ký tự."));
        }

        if (userRepository.findByUsername(user.getUsername().trim()).isPresent()) {
            return ResponseEntity.badRequest().body(Map.of("message", "Tên đăng nhập đã tồn tại."));
        }
        if (userRepository.findByEmail(user.getEmail().trim().toLowerCase()).isPresent()) {
            return ResponseEntity.badRequest().body(Map.of("message", "Email đã tồn tại."));
        }

        user.setUsername(user.getUsername().trim());
        user.setEmail(user.getEmail().trim().toLowerCase());
        user.setFullName(user.getFullName().trim());
        user.setPassword(PasswordUtils.hash(user.getPassword()));
        User saved = userRepository.save(user);
        saved.setPassword(null);
        return ResponseEntity.status(HttpStatus.CREATED).body(saved);
    }

    @PutMapping("/users/{id}")
    public ResponseEntity<?> updateUser(@PathVariable(name = "id") Integer id, @RequestBody User updates, HttpSession session) {
        if (!checkRole(session, List.of("ADMIN"))) {
            return ResponseEntity.status(HttpStatus.FORBIDDEN).body(Map.of("message", "Không có quyền thực hiện."));
        }

        if (updates.getFullName() == null || updates.getFullName().trim().length() < 2) {
            return ResponseEntity.badRequest().body(Map.of("message", "Họ và tên phải có tối thiểu 2 ký tự."));
        }
        if (updates.getEmail() == null || !updates.getEmail().trim().matches("^[a-zA-Z0-9._%+-]+@[a-zA-Z0-9.-]+\\.[a-zA-Z]{2,}$")) {
            return ResponseEntity.badRequest().body(Map.of("message", "Định dạng email không hợp lệ."));
        }

        Optional<User> userOpt = userRepository.findById(id);
        if (userOpt.isPresent()) {
            User existing = userOpt.get();
            String cleanEmail = updates.getEmail().trim().toLowerCase();
            
            if (!existing.getEmail().equalsIgnoreCase(cleanEmail)) {
                if (userRepository.findByEmail(cleanEmail).isPresent()) {
                    return ResponseEntity.badRequest().body(Map.of("message", "Email đã tồn tại."));
                }
            }

            existing.setFullName(updates.getFullName().trim());
            existing.setEmail(cleanEmail);
            existing.setPhone(updates.getPhone());
            existing.setAddress(updates.getAddress());
            existing.setRole(updates.getRole());
            existing.setStatus(updates.getStatus());

            if (updates.getPassword() != null && !updates.getPassword().trim().isEmpty()) {
                if (updates.getPassword().trim().length() < 8) {
                    return ResponseEntity.badRequest().body(Map.of("message", "Mật khẩu cập nhật phải có tối thiểu 8 ký tự."));
                }
                existing.setPassword(PasswordUtils.hash(updates.getPassword().trim()));
            }

            User saved = userRepository.save(existing);
            saved.setPassword(null);
            return ResponseEntity.ok(saved);
        }
        return ResponseEntity.status(HttpStatus.NOT_FOUND).body(Map.of("message", "Không tìm thấy tài khoản."));
    }

    // --- Promotion Management CRUD API (Only ADMIN) ---
    @GetMapping("/promotions")
    public ResponseEntity<?> getAllPromotions(HttpSession session) {
        if (!checkRole(session, List.of("ADMIN"))) {
            return ResponseEntity.status(HttpStatus.FORBIDDEN).body(Map.of("message", "Không có quyền thực hiện."));
        }
        return ResponseEntity.ok(promotionRepository.findAll());
    }

    @PostMapping("/promotions")
    public ResponseEntity<?> createPromotion(@RequestBody Promotion promotion, HttpSession session) {
        if (!checkRole(session, List.of("ADMIN"))) {
            return ResponseEntity.status(HttpStatus.FORBIDDEN).body(Map.of("message", "Không có quyền thực hiện."));
        }
        if (promotion.getCode() == null || promotion.getCode().trim().isEmpty()) {
            return ResponseEntity.badRequest().body(Map.of("message", "Mã giảm giá không được để trống."));
        }
        String cleanCode = promotion.getCode().trim().toUpperCase();
        if (promotionRepository.findByCode(cleanCode).isPresent()) {
            return ResponseEntity.badRequest().body(Map.of("message", "Mã giảm giá đã tồn tại."));
        }
        if (promotion.getDiscountValue() == null || promotion.getDiscountValue().compareTo(BigDecimal.ZERO) <= 0) {
            return ResponseEntity.badRequest().body(Map.of("message", "Giá trị giảm giá phải lớn hơn 0."));
        }
        if ("PERCENTAGE".equals(promotion.getDiscountType()) && promotion.getDiscountValue().compareTo(BigDecimal.valueOf(100)) > 0) {
            return ResponseEntity.badRequest().body(Map.of("message", "Phần trăm giảm giá không được vượt quá 100%."));
        }
        if (promotion.getStartDate() != null && promotion.getEndDate() != null && promotion.getEndDate().before(promotion.getStartDate())) {
            return ResponseEntity.badRequest().body(Map.of("message", "Ngày kết thúc phải sau ngày bắt đầu."));
        }

        promotion.setCode(cleanCode);
        Promotion saved = promotionRepository.save(promotion);
        return ResponseEntity.status(HttpStatus.CREATED).body(saved);
    }

    @PutMapping("/promotions/{id}")
    public ResponseEntity<?> updatePromotion(@PathVariable(name = "id") Integer id, @RequestBody Promotion promoUpdates, HttpSession session) {
        if (!checkRole(session, List.of("ADMIN"))) {
            return ResponseEntity.status(HttpStatus.FORBIDDEN).body(Map.of("message", "Không có quyền thực hiện."));
        }

        if (promoUpdates.getCode() == null || promoUpdates.getCode().trim().isEmpty()) {
            return ResponseEntity.badRequest().body(Map.of("message", "Mã giảm giá không được để trống."));
        }
        if (promoUpdates.getDiscountValue() == null || promoUpdates.getDiscountValue().compareTo(BigDecimal.ZERO) <= 0) {
            return ResponseEntity.badRequest().body(Map.of("message", "Giá trị giảm giá phải lớn hơn 0."));
        }
        if ("PERCENTAGE".equals(promoUpdates.getDiscountType()) && promoUpdates.getDiscountValue().compareTo(BigDecimal.valueOf(100)) > 0) {
            return ResponseEntity.badRequest().body(Map.of("message", "Phần trăm giảm giá không được vượt quá 100%."));
        }
        if (promoUpdates.getStartDate() != null && promoUpdates.getEndDate() != null && promoUpdates.getEndDate().before(promoUpdates.getStartDate())) {
            return ResponseEntity.badRequest().body(Map.of("message", "Ngày kết thúc phải sau ngày bắt đầu."));
        }

        Optional<Promotion> promoOpt = promotionRepository.findById(id);
        if (promoOpt.isPresent()) {
            Promotion existing = promoOpt.get();
            existing.setCode(promoUpdates.getCode().trim().toUpperCase());
            existing.setDiscountType(promoUpdates.getDiscountType());
            existing.setDiscountValue(promoUpdates.getDiscountValue());
            existing.setMinOrderValue(promoUpdates.getMinOrderValue());
            existing.setMaxDiscount(promoUpdates.getMaxDiscount());
            existing.setStartDate(promoUpdates.getStartDate());
            existing.setEndDate(promoUpdates.getEndDate());
            existing.setActive(promoUpdates.getActive());

            Promotion saved = promotionRepository.save(existing);
            return ResponseEntity.ok(saved);
        }
        return ResponseEntity.status(HttpStatus.NOT_FOUND).body(Map.of("message", "Không tìm thấy khuyến mãi."));
    }

    @DeleteMapping("/promotions/{id}")
    public ResponseEntity<?> deletePromotion(@PathVariable(name = "id") Integer id, HttpSession session) {
        if (!checkRole(session, List.of("ADMIN"))) {
            return ResponseEntity.status(HttpStatus.FORBIDDEN).body(Map.of("message", "Không có quyền thực hiện."));
        }

        if (promotionRepository.existsById(id)) {
            promotionRepository.deleteById(id);
            return ResponseEntity.ok(Map.of("message", "Xóa khuyến mãi thành công."));
        }
        return ResponseEntity.status(HttpStatus.NOT_FOUND).body(Map.of("message", "Không tìm thấy khuyến mãi."));
    }

    // --- Banner Management API (ADMIN & EMPLOYEE) ---
    @GetMapping("/banners")
    public ResponseEntity<?> getAllBanners(HttpSession session) {
        if (!checkRole(session, List.of("ADMIN", "EMPLOYEE"))) {
            return ResponseEntity.status(HttpStatus.FORBIDDEN).body(Map.of("message", "Không có quyền thực hiện."));
        }
        return ResponseEntity.ok(bannerRepository.findAll());
    }

    @PostMapping("/banners")
    public ResponseEntity<?> createBanner(@RequestBody Banner banner, HttpSession session) {
        if (!checkRole(session, List.of("ADMIN", "EMPLOYEE"))) {
            return ResponseEntity.status(HttpStatus.FORBIDDEN).body(Map.of("message", "Không có quyền thực hiện."));
        }
        if (banner.getTitle() == null || banner.getTitle().trim().length() < 3) {
            return ResponseEntity.badRequest().body(Map.of("message", "Tiêu đề banner tối thiểu 3 ký tự."));
        }
        if (banner.getImageUrl() == null || banner.getImageUrl().trim().isEmpty()) {
            return ResponseEntity.badRequest().body(Map.of("message", "Vui lòng cung cấp hình ảnh cho banner."));
        }

        banner.setTitle(banner.getTitle().trim());
        if (banner.getActive() == null) banner.setActive(true);
        if (banner.getDisplayOrder() == null || banner.getDisplayOrder() < 0) banner.setDisplayOrder(0);
        Banner saved = bannerRepository.save(banner);
        return ResponseEntity.status(HttpStatus.CREATED).body(saved);
    }

    @PutMapping("/banners/{id}")
    public ResponseEntity<?> updateBanner(@PathVariable("id") Integer id, @RequestBody Banner bannerUpdates, HttpSession session) {
        if (!checkRole(session, List.of("ADMIN", "EMPLOYEE"))) {
            return ResponseEntity.status(HttpStatus.FORBIDDEN).body(Map.of("message", "Không có quyền thực hiện."));
        }
        if (bannerUpdates.getTitle() == null || bannerUpdates.getTitle().trim().length() < 3) {
            return ResponseEntity.badRequest().body(Map.of("message", "Tiêu đề banner tối thiểu 3 ký tự."));
        }
        if (bannerUpdates.getImageUrl() == null || bannerUpdates.getImageUrl().trim().isEmpty()) {
            return ResponseEntity.badRequest().body(Map.of("message", "Vui lòng cung cấp hình ảnh cho banner."));
        }

        Optional<Banner> bannerOpt = bannerRepository.findById(id);
        if (bannerOpt.isPresent()) {
            Banner existing = bannerOpt.get();
            existing.setTitle(bannerUpdates.getTitle().trim());
            existing.setImageUrl(bannerUpdates.getImageUrl());
            existing.setLinkUrl(bannerUpdates.getLinkUrl());
            existing.setActive(bannerUpdates.getActive());
            existing.setDisplayOrder(bannerUpdates.getDisplayOrder() != null && bannerUpdates.getDisplayOrder() >= 0 ? bannerUpdates.getDisplayOrder() : 0);
            Banner saved = bannerRepository.save(existing);
            return ResponseEntity.ok(saved);
        }
        return ResponseEntity.status(HttpStatus.NOT_FOUND).body(Map.of("message", "Không tìm thấy Banner."));
    }

    @DeleteMapping("/banners/{id}")
    public ResponseEntity<?> deleteBanner(@PathVariable("id") Integer id, HttpSession session) {
        if (!checkRole(session, List.of("ADMIN", "EMPLOYEE"))) {
            return ResponseEntity.status(HttpStatus.FORBIDDEN).body(Map.of("message", "Không có quyền thực hiện."));
        }
        if (bannerRepository.existsById(id)) {
            bannerRepository.deleteById(id);
            return ResponseEntity.ok(Map.of("message", "Xóa Banner thành công."));
        }
        return ResponseEntity.status(HttpStatus.NOT_FOUND).body(Map.of("message", "Không tìm thấy Banner."));
    }
}
