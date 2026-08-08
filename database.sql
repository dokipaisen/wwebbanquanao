-- Kịch bản khởi tạo Cơ sở Dữ liệu SQL Server cho Website Bán Quần Áo
-- Bạn có thể chạy trực tiếp kịch bản này trong SQL Server Management Studio (SSMS)

-- 1. Tạo Database
IF NOT EXISTS (SELECT * FROM sys.databases WHERE name = 'clothingstore_db')
BEGIN
    CREATE DATABASE clothingstore_db;
END
GO

USE clothingstore_db;
GO

-- Xóa các bảng nếu tồn tại để tránh xung đột (xóa theo thứ tự khóa ngoại)
IF OBJECT_ID('chat_messages', 'U') IS NOT NULL DROP TABLE chat_messages;
IF OBJECT_ID('banners', 'U') IS NOT NULL DROP TABLE banners;
IF OBJECT_ID('reviews', 'U') IS NOT NULL DROP TABLE reviews;
IF OBJECT_ID('order_items', 'U') IS NOT NULL DROP TABLE order_items;
IF OBJECT_ID('orders', 'U') IS NOT NULL DROP TABLE orders;
IF OBJECT_ID('promotions', 'U') IS NOT NULL DROP TABLE promotions;
IF OBJECT_ID('cart_items', 'U') IS NOT NULL DROP TABLE cart_items;
IF OBJECT_ID('product_variants', 'U') IS NOT NULL DROP TABLE product_variants;
IF OBJECT_ID('product_images', 'U') IS NOT NULL DROP TABLE product_images;
IF OBJECT_ID('products', 'U') IS NOT NULL DROP TABLE products;
IF OBJECT_ID('categories', 'U') IS NOT NULL DROP TABLE categories;
IF OBJECT_ID('users', 'U') IS NOT NULL DROP TABLE users;
GO

-- 2. Tạo Bảng Users (Người dùng, Nhân viên, Admin)
CREATE TABLE users (
    id INT IDENTITY(1,1) PRIMARY KEY,
    username VARCHAR(50) UNIQUE NOT NULL,
    password VARCHAR(255) NOT NULL,
    full_name NVARCHAR(100) NOT NULL,
    email VARCHAR(100) UNIQUE NOT NULL,
    phone VARCHAR(15),
    address NVARCHAR(255),
    role VARCHAR(20) DEFAULT 'CUSTOMER', -- 'ADMIN', 'EMPLOYEE', 'CUSTOMER'
    status NVARCHAR(20) DEFAULT 'ACTIVE', -- 'ACTIVE', 'INACTIVE'
    created_at DATETIME DEFAULT GETDATE()
);

-- 2.1. Tạo Bảng Chat_Messages (Lịch sử hội thoại AI & Live Chat)
CREATE TABLE chat_messages (
    id INT IDENTITY(1,1) PRIMARY KEY,
    chat_session_id VARCHAR(100) NOT NULL,
    sender VARCHAR(50) NOT NULL, -- 'USER', 'AI', 'STAFF'
    sender_name NVARCHAR(100),
    message NVARCHAR(MAX) NOT NULL,
    is_read BIT DEFAULT 0,
    mode VARCHAR(20) DEFAULT 'AI', -- 'AI', 'STAFF'
    created_at DATETIME DEFAULT GETDATE()
);

-- 3. Tạo Bảng Categories (Danh mục sản phẩm)
CREATE TABLE categories (
    id INT IDENTITY(1,1) PRIMARY KEY,
    name NVARCHAR(100) NOT NULL,
    description NVARCHAR(255),
    image_url VARCHAR(255)
);

-- 4. Tạo Bảng Products (Sản phẩm chính)
CREATE TABLE products (
    id INT IDENTITY(1,1) PRIMARY KEY,
    name NVARCHAR(200) NOT NULL,
    description NVARCHAR(MAX),
    price DECIMAL(18,2) NOT NULL,
    original_price DECIMAL(18,2),
    rating DECIMAL(3,2) DEFAULT 5.0,
    brand NVARCHAR(100),
    image_url VARCHAR(255) NOT NULL,
    category_id INT FOREIGN KEY REFERENCES categories(id) ON DELETE SET NULL,
    status NVARCHAR(20) DEFAULT 'ACTIVE',
    created_at DATETIME DEFAULT GETDATE()
);

-- 5. Tạo Bảng Product_Images (Ảnh phụ sản phẩm)
CREATE TABLE product_images (
    id INT IDENTITY(1,1) PRIMARY KEY,
    product_id INT FOREIGN KEY REFERENCES products(id) ON DELETE CASCADE,
    image_url VARCHAR(255) NOT NULL
);

-- 6. Tạo Bảng Product_Variants (Biến thể sản phẩm: Size/Color và số lượng tồn kho)
CREATE TABLE product_variants (
    id INT IDENTITY(1,1) PRIMARY KEY,
    product_id INT FOREIGN KEY REFERENCES products(id) ON DELETE CASCADE,
    size VARCHAR(10) NOT NULL, -- S, M, L, XL, XXL
    color NVARCHAR(50) NOT NULL, -- Đen, Trắng, Hồng, Xanh, Xám...
    stock INT DEFAULT 0,
    sku VARCHAR(50) UNIQUE
);

-- 7. Tạo Bảng Cart_Items (Giỏ hàng của Người dùng)
CREATE TABLE cart_items (
    id INT IDENTITY(1,1) PRIMARY KEY,
    user_id INT FOREIGN KEY REFERENCES users(id) ON DELETE CASCADE,
    product_id INT FOREIGN KEY REFERENCES products(id),
    variant_id INT FOREIGN KEY REFERENCES product_variants(id),
    quantity INT NOT NULL CHECK (quantity > 0)
);

-- 8. Tạo Bảng Promotions (Mã giảm giá/Vouchers)
CREATE TABLE promotions (
    id INT IDENTITY(1,1) PRIMARY KEY,
    code VARCHAR(50) UNIQUE NOT NULL,
    discount_type VARCHAR(20) NOT NULL, -- 'PERCENTAGE', 'FIXED_AMOUNT'
    discount_value DECIMAL(18,2) NOT NULL,
    min_order_value DECIMAL(18,2) DEFAULT 0,
    max_discount DECIMAL(18,2),
    start_date DATETIME,
    end_date DATETIME,
    active BIT DEFAULT 1
);

-- 9. Tạo Bảng Orders (Đơn hàng)
CREATE TABLE orders (
    id INT IDENTITY(1,1) PRIMARY KEY,
    order_code VARCHAR(50) UNIQUE NOT NULL,
    user_id INT FOREIGN KEY REFERENCES users(id) ON DELETE SET NULL,
    full_name NVARCHAR(100) NOT NULL,
    phone VARCHAR(15) NOT NULL,
    address NVARCHAR(255) NOT NULL,
    notes NVARCHAR(255),
    payment_method VARCHAR(50) DEFAULT 'COD', -- 'COD', 'BANK_TRANSFER'
    payment_status VARCHAR(50) DEFAULT 'UNPAID', -- 'UNPAID', 'PAID'
    shipping_fee DECIMAL(18,2) DEFAULT 0,
    discount_amount DECIMAL(18,2) DEFAULT 0,
    total_amount DECIMAL(18,2) NOT NULL,
    status VARCHAR(50) DEFAULT 'PENDING', -- 'PENDING', 'CONFIRMED', 'PROCESSING', 'SHIPPING', 'DELIVERED', 'CANCELLED'
    employee_id INT FOREIGN KEY REFERENCES users(id) ON DELETE NO ACTION,
    created_at DATETIME DEFAULT GETDATE()
);

-- 10. Tạo Bảng Order_Items (Chi tiết sản phẩm trong đơn hàng)
CREATE TABLE order_items (
    id INT IDENTITY(1,1) PRIMARY KEY,
    order_id INT FOREIGN KEY REFERENCES orders(id) ON DELETE CASCADE,
    product_id INT FOREIGN KEY REFERENCES products(id) ON DELETE NO ACTION,
    variant_id INT FOREIGN KEY REFERENCES product_variants(id) ON DELETE NO ACTION,
    product_name NVARCHAR(200) NOT NULL,
    size VARCHAR(10),
    color NVARCHAR(50),
    price DECIMAL(18,2) NOT NULL,
    quantity INT NOT NULL,
    total_price DECIMAL(18,2) NOT NULL
);

-- 11. Tạo Bảng Reviews (Đánh giá & Bình luận)
CREATE TABLE reviews (
    id INT IDENTITY(1,1) PRIMARY KEY,
    user_id INT FOREIGN KEY REFERENCES users(id),
    product_id INT FOREIGN KEY REFERENCES products(id) ON DELETE CASCADE,
    rating INT CHECK (rating BETWEEN 1 AND 5),
    comment NVARCHAR(MAX),
    created_at DATETIME DEFAULT GETDATE()
);

-- 12. Tạo Bảng Banners (Banners chạy quảng cáo slideshow)
CREATE TABLE banners (
    id INT IDENTITY(1,1) PRIMARY KEY,
    title NVARCHAR(100),
    image_url VARCHAR(255) NOT NULL,
    link_url VARCHAR(255),
    active BIT DEFAULT 1,
    display_order INT DEFAULT 0
);
GO

-- 13. CHÈN DỮ LIỆU MẪU (SEED DATA)
-- Chèn Users (Mật khẩu mặc định là '123456' đã được băm BCrypt: $2a$10$UqS9l9m6VlGkFk6wFfN3x.hD/b40J1a1/uQ6j8T2E2FqK8E.jD7N.)
-- Lưu ý: Thực tế Spring Security sẽ băm mật khẩu, ở đây chèn sẵn bản băm của 'admin123' ($2a$10$e0mygLyzH2yfZ2KspFf.e.9R22.O4uHUpH4p4PZ1f.oW8x6oH2bJy) và 'user123' ($2a$10$e0mygLyzH2yfZ2KspFf.e.9R22.O4uHUpH4p4PZ1f.oW8x6oH2bJy)
INSERT INTO users (username, password, full_name, email, phone, address, role, status)
VALUES 
('admin', '$2a$10$e0mygLyzH2yfZ2KspFf.e.9R22.O4uHUpH4p4PZ1f.oW8x6oH2bJy', N'Quản Trị Viên', 'admin@clothingstore.com', '0987654321', N'Hà Nội, Việt Nam', 'ADMIN', 'ACTIVE'),
('employee', '$2a$10$e0mygLyzH2yfZ2KspFf.e.9R22.O4uHUpH4p4PZ1f.oW8x6oH2bJy', N'Nguyễn Nhân Viên', 'staff@clothingstore.com', '0912345678', N'Đà Nẵng, Việt Nam', 'EMPLOYEE', 'ACTIVE'),
('customer', '$2a$10$e0mygLyzH2yfZ2KspFf.e.9R22.O4uHUpH4p4PZ1f.oW8x6oH2bJy', N'Trần Khách Hàng', 'customer@gmail.com', '0901122334', N'TP. Hồ Chí Minh, Việt Nam', 'CUSTOMER', 'ACTIVE');

-- Chèn Danh mục
INSERT INTO categories (name, description, image_url)
VALUES 
(N'Áo Thun', N'Các loại áo thun thời trang nam nữ cổ tròn, cổ bẻ', 'https://images.unsplash.com/photo-1521572267360-ee0c2909d518?w=600&auto=format&fit=crop'),
(N'Áo Sơ Mi', N'Áo sơ mi công sở, sơ mi đi chơi thanh lịch', 'https://images.unsplash.com/photo-1596755094514-f87e34085b2c?w=600&auto=format&fit=crop'),
(N'Quần Jean', N'Quần jean denim bền đẹp, cá tính', 'https://images.unsplash.com/photo-1542272604-787c3835535d?w=600&auto=format&fit=crop'),
(N'Áo Khoác', N'Áo khoác gió, khoác dù, khoác dạ ấm áp', 'https://images.unsplash.com/photo-1548036328-c9fa89d128fa?w=600&auto=format&fit=crop'),
(N'Váy Đầm', N'Váy đầm thời trang nữ tính quý phái', 'https://images.unsplash.com/photo-1572804013309-59a88b7e92f1?w=600&auto=format&fit=crop');

-- Chèn Sản phẩm
INSERT INTO products (name, description, price, original_price, rating, brand, image_url, category_id)
VALUES 
(N'Áo Thun Cotton Basic Trendify', N'Chất liệu 100% cotton co giãn 4 chiều, thấm hút mồ hôi tốt. Kiểu dáng trẻ trung năng động.', 150000.00, 199000.00, 4.8, 'Trendify', 'https://images.unsplash.com/photo-1521572267360-ee0c2909d518?w=500&auto=format&fit=crop', 1),
(N'Áo Sơ Mi Oxford Dài Tay', N'Vải Oxford cao cấp chống nhăn, thích hợp cho cả công sở và đi tiệc.', 299000.00, 399000.00, 4.7, 'Oxford Men', 'https://images.unsplash.com/photo-1596755094514-f87e34085b2c?w=500&auto=format&fit=crop', 2),
(N'Quần Jean Slim Fit Denim', N'Kiểu dáng ôm nhẹ trẻ trung, màu xanh chàm cổ điển cực dễ phối đồ.', 350000.00, 450000.00, 4.9, 'Denim Lab', 'https://images.unsplash.com/photo-1542272604-787c3835535d?w=500&auto=format&fit=crop', 3),
(N'Áo Khoác Gió Thể Thao Waterproof', N'Cản gió và chống nước nhẹ, thích hợp chạy bộ và đi phượt.', 420000.00, 550000.00, 4.6, 'WindShield', 'https://images.unsplash.com/photo-1548036328-c9fa89d128fa?w=500&auto=format&fit=crop', 4),
(N'Váy Đầm Hoa Nhí Dáng Xoè Nữ', N'Thiết kế xoè nhẹ nhàng nữ tính, chất vải voan lụa mềm mại bay bổng.', 380000.00, 480000.00, 4.8, 'Graceful', 'https://images.unsplash.com/photo-1595777457583-95e059d581b8?w=500&auto=format&fit=crop', 5),
(N'Áo Thun Nam Cổ Tròn Basic Cotton', N'Chất liệu cotton mềm mại, thoáng mát, thích hợp mặc hàng ngày.', 160000.00, 220000.00, 4.7, 'Trendify', 'https://images.unsplash.com/photo-1583743814966-8936f5b7be1a?w=500&auto=format&fit=crop', 1),
(N'Áo Thun Polo Premium Trẻ Trung', N'Kiểu dáng polo thanh lịch, cổ bẻ đứng phom, chất vải cá sấu co giãn.', 220000.00, 300000.00, 4.8, 'Trendify', 'https://images.unsplash.com/photo-1581655353564-df123a1eb820?w=500&auto=format&fit=crop', 1),
(N'Áo Sơ Mi Linen Cổ Tàu Thoáng Mát', N'Chất liệu linen tự nhiên bay bổng, thấm hút tốt, phom dáng rộng thoải mái.', 280000.00, 380000.00, 4.6, 'Linen Space', 'https://images.unsplash.com/photo-1598033129183-c4f50c736f10?w=500&auto=format&fit=crop', 2),
(N'Áo Sơ Mi Flannel Kẻ Caro Unisex', N'Họa tiết caro cá tính, chất vải flannel dày dặn ấm áp, có thể mặc khoác ngoài.', 320000.00, 450000.00, 4.7, 'UrbanStyle', 'https://images.unsplash.com/photo-1617137968427-85924c800a22?w=500&auto=format&fit=crop', 2),
(N'Quần Jean Nam Regular Fit Cao Cấp', N'Dáng quần đứng thẳng rộng rãi hơn slim fit, mang lại sự thoải mái tối đa.', 370000.00, 490000.00, 4.8, 'Denim Lab', 'https://images.unsplash.com/photo-1584273143981-41c073dfe8f8?w=500&auto=format&fit=crop', 3),
(N'Quần Jean Rách Gối Streetwear', N'Thiết kế rách gối bụi bặm, phong cách năng động cho giới trẻ.', 390000.00, 520000.00, 4.9, 'Denim Lab', 'https://images.unsplash.com/photo-1511105612662-2dc3c0f65998?w=500&auto=format&fit=crop', 3),
(N'Áo Khoác Bomber Da Lộn Sang Trọng', N'Chất da lộn cao cấp, lớp lót dù bên trong ấm áp, thiết kế lịch lãm.', 590000.00, 850000.00, 4.9, 'UrbanStyle', 'https://images.unsplash.com/photo-1551028719-00167b16eac5?w=500&auto=format&fit=crop', 4),
(N'Áo Khoác Hoodie Nỉ Bông Hàn Quốc', N'Áo nỉ bông ấm áp có mũ trùm đầu, phom rộng phong cách Hàn Quốc.', 270000.00, 390000.00, 4.7, 'Trendify', 'https://images.unsplash.com/photo-1556821840-3a63f95609a7?w=500&auto=format&fit=crop', 4),
(N'Váy Đầm Maxi Đi Biển Voan Tơ', N'Vải voan tơ mềm mịn bay bổng, họa tiết nhã nhặn, tôn dáng người mặc.', 450000.00, 600000.00, 4.8, 'Graceful', 'https://images.unsplash.com/photo-1572804013309-59a88b7e92f1?w=500&auto=format&fit=crop', 5),
(N'Váy Đầm Body Cổ Vuông Thanh Lịch', N'Chất vải thun gân dày dặn ôm sát cơ thể, tôn đường cong quyến rũ.', 390000.00, 550000.00, 4.7, 'Graceful', 'https://images.unsplash.com/photo-1585487000160-6ebcfceb0d03?w=500&auto=format&fit=crop', 5);

-- Chèn Biến thể (Variants - Cần thiết cho thời trang)
-- Áo thun (id: 1)
INSERT INTO product_variants (product_id, size, color, stock, sku) VALUES 
(1, 'S', N'Trắng', 50, 'AT-COTTON-WHITE-S'),
(1, 'M', N'Trắng', 75, 'AT-COTTON-WHITE-M'),
(1, 'L', N'Trắng', 60, 'AT-COTTON-WHITE-L'),
(1, 'M', N'Đen', 80, 'AT-COTTON-BLACK-M'),
(1, 'L', N'Đen', 45, 'AT-COTTON-BLACK-L');

-- Sơ mi (id: 2)
INSERT INTO product_variants (product_id, size, color, stock, sku) VALUES 
(2, 'M', N'Xanh Nhạt', 30, 'SM-OXFORD-BLUE-M'),
(2, 'L', N'Xanh Nhạt', 25, 'SM-OXFORD-BLUE-L'),
(2, 'XL', N'Xanh Nhạt', 15, 'SM-OXFORD-BLUE-XL'),
(2, 'M', N'Trắng', 40, 'SM-OXFORD-WHITE-M'),
(2, 'L', N'Trắng', 35, 'SM-OXFORD-WHITE-L');

-- Quần jean (id: 3)
INSERT INTO product_variants (product_id, size, color, stock, sku) VALUES 
(3, 'S', N'Xanh Đậm', 20, 'QJ-DENIM-DBLUE-S'),
(3, 'M', N'Xanh Đậm', 30, 'QJ-DENIM-DBLUE-M'),
(3, 'L', N'Xanh Đậm', 25, 'QJ-DENIM-DBLUE-L'),
(3, 'XL', N'Xanh Đậm', 20, 'QJ-DENIM-DBLUE-XL');

-- Áo khoác (id: 4)
INSERT INTO product_variants (product_id, size, color, stock, sku) VALUES 
(4, 'M', N'Đen', 40, 'AK-SPORT-BLACK-M'),
(4, 'L', N'Đen', 35, 'AK-SPORT-BLACK-L'),
(4, 'XL', N'Đen', 20, 'AK-SPORT-BLACK-XL');

-- Váy đầm (id: 5)
INSERT INTO product_variants (product_id, size, color, stock, sku) VALUES 
(5, 'S', N'Vàng', 20, 'VD-HOANHI-YELLOW-S'),
(5, 'M', N'Vàng', 25, 'VD-HOANHI-YELLOW-M'),
(5, 'L', N'Vàng', 15, 'VD-HOANHI-YELLOW-L');

-- Áo thun nam basic (id: 6)
INSERT INTO product_variants (product_id, size, color, stock, sku) VALUES 
(6, 'S', N'Xám', 30, 'AT-BASIC-GRAY-S'),
(6, 'M', N'Xám', 40, 'AT-BASIC-GRAY-M'),
(6, 'L', N'Xám', 35, 'AT-BASIC-GRAY-L'),
(6, 'XL', N'Xám', 20, 'AT-BASIC-GRAY-XL');

-- Áo thun Polo (id: 7)
INSERT INTO product_variants (product_id, size, color, stock, sku) VALUES 
(7, 'M', N'Xanh Navy', 50, 'AT-POLO-NAVY-M'),
(7, 'L', N'Xanh Navy', 45, 'AT-POLO-NAVY-L'),
(7, 'XL', N'Xanh Navy', 30, 'AT-POLO-NAVY-XL');

-- Áo sơ mi Linen (id: 8)
INSERT INTO product_variants (product_id, size, color, stock, sku) VALUES 
(8, 'M', N'Be', 30, 'SM-LINEN-BEIGE-M'),
(8, 'L', N'Be', 30, 'SM-LINEN-BEIGE-L'),
(8, 'XL', N'Be', 20, 'SM-LINEN-BEIGE-XL');

-- Áo sơ mi Flannel (id: 9)
INSERT INTO product_variants (product_id, size, color, stock, sku) VALUES 
(9, 'M', N'Đỏ Đen', 35, 'SM-FLANNEL-REDBLACK-M'),
(9, 'L', N'Đỏ Đen', 35, 'SM-FLANNEL-REDBLACK-L'),
(9, 'XL', N'Đỏ Đen', 25, 'SM-FLANNEL-REDBLACK-XL');

-- Quần jean regular (id: 10)
INSERT INTO product_variants (product_id, size, color, stock, sku) VALUES 
(10, 'S', N'Xanh Nhạt', 25, 'QJ-REGULAR-LBLUE-S'),
(10, 'M', N'Xanh Nhạt', 35, 'QJ-REGULAR-LBLUE-M'),
(10, 'L', N'Xanh Nhạt', 30, 'QJ-REGULAR-LBLUE-L'),
(10, 'XL', N'Xanh Nhạt', 15, 'QJ-REGULAR-LBLUE-XL');

-- Quần jean rách gối (id: 11)
INSERT INTO product_variants (product_id, size, color, stock, sku) VALUES 
(11, 'S', N'Đen Rách', 20, 'QJ-RIP-BLACK-S'),
(11, 'M', N'Đen Rách', 30, 'QJ-RIP-BLACK-M'),
(11, 'L', N'Đen Rách', 25, 'QJ-RIP-BLACK-L'),
(11, 'XL', N'Đen Rách', 15, 'QJ-RIP-BLACK-XL');

-- Áo khoác bomber (id: 12)
INSERT INTO product_variants (product_id, size, color, stock, sku) VALUES 
(12, 'M', N'Nâu', 25, 'AK-BOMBER-BROWN-M'),
(12, 'L', N'Nâu', 25, 'AK-BOMBER-BROWN-L'),
(12, 'XL', N'Nâu', 15, 'AK-BOMBER-BROWN-XL');

-- Áo khoác Hoodie (id: 13)
INSERT INTO product_variants (product_id, size, color, stock, sku) VALUES 
(13, 'M', N'Xám Tiêu', 40, 'AK-HOODIE-GRAY-M'),
(13, 'L', N'Xám Tiêu', 45, 'AK-HOODIE-GRAY-L'),
(13, 'XL', N'Xám Tiêu', 30, 'AK-HOODIE-GRAY-XL');

-- Váy đầm maxi (id: 14)
INSERT INTO product_variants (product_id, size, color, stock, sku) VALUES 
(14, 'S', N'Trắng Hoa', 15, 'VD-MAXI-WHITE-S'),
(14, 'M', N'Trắng Hoa', 20, 'VD-MAXI-WHITE-M'),
(14, 'L', N'Trắng Hoa', 15, 'VD-MAXI-WHITE-L');

-- Váy body (id: 15)
INSERT INTO product_variants (product_id, size, color, stock, sku) VALUES 
(15, 'S', N'Đen', 25, 'VD-BODY-BLACK-S'),
(15, 'M', N'Đen', 30, 'VD-BODY-BLACK-M'),
(15, 'L', N'Đen', 20, 'VD-BODY-BLACK-L');


-- Banners
INSERT INTO banners (title, image_url, link_url, active, display_order)
VALUES 
(N'Bộ Sưu Tập Mùa Hè 2026', 'https://images.unsplash.com/photo-1469334031218-e382a71b716b?w=1600&auto=format&fit=crop', '/shop', 1, 1),
(N'Giảm Giá Đến 50% Lễ Hội Mua Sắm', 'https://images.unsplash.com/photo-1483985988355-763728e1935b?w=1600&auto=format&fit=crop', '/shop?sale=true', 1, 2);

-- Promotions
INSERT INTO promotions (code, discount_type, discount_value, min_order_value, max_discount, start_date, end_date, active)
VALUES 
('SUMMER26', 'PERCENTAGE', 10.00, 200000.00, 50000.00, '2026-06-01', '2026-08-31', 1),
('TRENDIFY50', 'FIXED_AMOUNT', 50000.00, 300000.00, 50000.00, '2026-06-01', '2026-12-31', 1);
GO


-- 13. Khởi tạo Nhân viên & Khách hàng mẫu thực tế cho năm 2026
SET IDENTITY_INSERT users ON;
INSERT INTO users (id, username, password, full_name, email, phone, address, role, status, created_at) VALUES
(14, 'employee2', '$2a$10$e0mygLyzH2yfZ2KspFf.e.9R22.O4uHUpH4p4PZ1f.oW8x6oH2bJy', N'Trần Văn Hùng', 'hung.tran@clothingstore.com', '0912999888', N'Hà Nội, Việt Nam', 'EMPLOYEE', 'ACTIVE', '2026-01-01 08:00:00'),
(15, 'employee3', '$2a$10$e0mygLyzH2yfZ2KspFf.e.9R22.O4uHUpH4p4PZ1f.oW8x6oH2bJy', N'Lê Thị Mai', 'mai.le@clothingstore.com', '0934888777', N'Đà Nẵng, Việt Nam', 'EMPLOYEE', 'ACTIVE', '2026-01-01 08:00:00'),
(16, 'employee4', '$2a$10$e0mygLyzH2yfZ2KspFf.e.9R22.O4uHUpH4p4PZ1f.oW8x6oH2bJy', N'Phạm Quốc Huy', 'huy.pham@clothingstore.com', '0977666555', N'TP. Hồ Chí Minh, Việt Nam', 'EMPLOYEE', 'ACTIVE', '2026-01-01 08:00:00'),
(4, 'nguyễn_văn_an', '$2a$10$wE99qIvg0yV23WjJz.T2gO25eP1OqG.kR5sH7Vn02w8h5v.2aX9yG', N'Nguyễn Văn An', 'nguyễn_văn_an@gmail.com', '0905123456', N'123 Lê Lợi, Q.1, TP.HCM', 'CUSTOMER', 'ACTIVE', '2026-01-02 08:00:00'),
(5, 'trần_thị_bích', '$2a$10$wE99qIvg0yV23WjJz.T2gO25eP1OqG.kR5sH7Vn02w8h5v.2aX9yG', N'Trần Thị Bích', 'trần_thị_bích@gmail.com', '0918234567', N'45 Nguyễn Huệ, Q.1, TP.HCM', 'CUSTOMER', 'ACTIVE', '2026-01-02 08:00:00'),
(6, 'lê_hoàng_nam', '$2a$10$wE99qIvg0yV23WjJz.T2gO25eP1OqG.kR5sH7Vn02w8h5v.2aX9yG', N'Lê Hoàng Nam', 'lê_hoàng_nam@gmail.com', '0934567890', N'88 Cầu Giấy, Hà Nội', 'CUSTOMER', 'ACTIVE', '2026-01-02 08:00:00'),
(7, 'phạm_quốc_bảo', '$2a$10$wE99qIvg0yV23WjJz.T2gO25eP1OqG.kR5sH7Vn02w8h5v.2aX9yG', N'Phạm Quốc Bảo', 'phạm_quốc_bảo@gmail.com', '0978112233', N'12 Trần Phú, Đà Nẵng', 'CUSTOMER', 'ACTIVE', '2026-01-02 08:00:00'),
(8, 'đặng_minh_thu', '$2a$10$wE99qIvg0yV23WjJz.T2gO25eP1OqG.kR5sH7Vn02w8h5v.2aX9yG', N'Đặng Minh Thu', 'đặng_minh_thu@gmail.com', '0989445566', N'67 Nguyễn Trãi, Q.5, TP.HCM', 'CUSTOMER', 'ACTIVE', '2026-01-02 08:00:00'),
(9, 'vũ_hoàng_long', '$2a$10$wE99qIvg0yV23WjJz.T2gO25eP1OqG.kR5sH7Vn02w8h5v.2aX9yG', N'Vũ Hoàng Long', 'vũ_hoàng_long@gmail.com', '0903889900', N'15 Hàng Bài, Hà Nội', 'CUSTOMER', 'ACTIVE', '2026-01-02 08:00:00'),
(10, 'nguyễn_hải_yến', '$2a$10$wE99qIvg0yV23WjJz.T2gO25eP1OqG.kR5sH7Vn02w8h5v.2aX9yG', N'Nguyễn Hải Yến', 'nguyễn_hải_yến@gmail.com', '0912334455', N'99 Phan Xích Long, Q.Phú Nhuận, TP.HCM', 'CUSTOMER', 'ACTIVE', '2026-01-02 08:00:00'),
(11, 'bùi_khánh_linh', '$2a$10$wE99qIvg0yV23WjJz.T2gO25eP1OqG.kR5sH7Vn02w8h5v.2aX9yG', N'Bùi Khánh Linh', 'bùi_khánh_linh@gmail.com', '0945667788', N'34 Kim Mã, Hà Nội', 'CUSTOMER', 'ACTIVE', '2026-01-02 08:00:00'),
(12, 'đỗ_quang_huy', '$2a$10$wE99qIvg0yV23WjJz.T2gO25eP1OqG.kR5sH7Vn02w8h5v.2aX9yG', N'Đỗ Quang Huy', 'đỗ_quang_huy@gmail.com', '0967889900', N'56 Nguyễn Văn Linh, Đà Nẵng', 'CUSTOMER', 'ACTIVE', '2026-01-02 08:00:00'),
(13, 'hoàng_thu_trang', '$2a$10$wE99qIvg0yV23WjJz.T2gO25eP1OqG.kR5sH7Vn02w8h5v.2aX9yG', N'Hoàng Thu Trang', 'hoàng_thu_trang@gmail.com', '0988123123', N'220 Điện Biên Phủ, Q.3, TP.HCM', 'CUSTOMER', 'ACTIVE', '2026-01-02 08:00:00');
SET IDENTITY_INSERT users OFF;
GO

-- 14. Khởi tạo 60 Đơn hàng mẫu thực tế cho 12 tháng năm 2026 (Có Nhân viên phụ trách employee_id)
SET IDENTITY_INSERT orders ON;
INSERT INTO orders (id, order_code, user_id, full_name, phone, address, notes, payment_method, payment_status, shipping_fee, discount_amount, total_amount, status, employee_id, created_at) VALUES
(1, 'TDF1767233649', 4, N'Nguyễn Văn An', '0905123456', N'123 Lê Lợi, Q.1, TP.HCM', N'Giao giờ hành chính giúp em', 'BANK_TRANSFER', 'PAID', 0.00, 0.00, 1120000.00, 'DELIVERED', 15, '2026-01-03 20:36:27'),
(2, 'TDF1767250204', 10, N'Nguyễn Hải Yến', '0912334455', N'99 Phan Xích Long, Q.Phú Nhuận, TP.HCM', N'Giao giờ hành chính giúp em', 'COD', 'PAID', 0.00, 0.00, 290000.00, 'DELIVERED', 2, '2026-01-20 14:14:10'),
(3, 'TDF1767244451', 4, N'Nguyễn Văn An', '0905123456', N'123 Lê Lợi, Q.1, TP.HCM', NULL, 'BANK_TRANSFER', 'PAID', 0.00, 0.00, 1730000.00, 'SHIPPING', 15, '2026-01-14 17:40:26'),
(4, 'TDF1767258773', 12, N'Đỗ Quang Huy', '0967889900', N'56 Nguyễn Văn Linh, Đà Nẵng', NULL, 'BANK_TRANSFER', 'PAID', 0.00, 0.00, 1000000.00, 'CONFIRMED', 2, '2026-01-28 20:51:21'),
(5, 'TDF1767231460', 13, N'Hoàng Thu Trang', '0988123123', N'220 Điện Biên Phủ, Q.3, TP.HCM', NULL, 'BANK_TRANSFER', 'PAID', 0.00, 30000.00, 470000.00, 'CONFIRMED', 15, '2026-01-01 11:47:15'),
(6, 'TDF1767266110', 7, N'Phạm Quốc Bảo', '0978112233', N'12 Trần Phú, Đà Nẵng', NULL, 'BANK_TRANSFER', 'PAID', 0.00, 30000.00, 280000.00, 'SHIPPING', 16, '2026-02-06 10:44:38'),
(7, 'TDF1767274622', 9, N'Vũ Hoàng Long', '0903889900', N'15 Hàng Bài, Hà Nội', N'Giao giờ hành chính giúp em', 'COD', 'PAID', 0.00, 30000.00, 1730000.00, 'DELIVERED', 15, '2026-02-14 18:36:10'),
(8, 'TDF1767261524', 12, N'Đỗ Quang Huy', '0967889900', N'56 Nguyễn Văn Linh, Đà Nẵng', NULL, 'COD', 'PAID', 0.00, 0.00, 770000.00, 'DELIVERED', 16, '2026-02-01 13:26:40'),
(9, 'TDF1767287249', 7, N'Phạm Quốc Bảo', '0978112233', N'12 Trần Phú, Đà Nẵng', NULL, 'BANK_TRANSFER', 'PAID', 0.00, 0.00, 1690000.00, 'PROCESSING', 2, '2026-02-27 18:13:58'),
(10, 'TDF1767284991', 10, N'Nguyễn Hải Yến', '0912334455', N'99 Phan Xích Long, Q.Phú Nhuận, TP.HCM', N'Giao giờ hành chính giúp em', 'BANK_TRANSFER', 'PAID', 0.00, 0.00, 2470000.00, 'DELIVERED', 2, '2026-02-24 10:39:52'),
(11, 'TDF1767308378', 9, N'Vũ Hoàng Long', '0903889900', N'15 Hàng Bài, Hà Nội', N'Giao giờ hành chính giúp em', 'BANK_TRANSFER', 'PAID', 0.00, 30000.00, 1350000.00, 'PROCESSING', 2, '2026-03-18 19:33:24'),
(12, 'TDF1767309667', 7, N'Phạm Quốc Bảo', '0978112233', N'12 Trần Phú, Đà Nẵng', NULL, 'BANK_TRANSFER', 'PAID', 0.00, 0.00, 1880000.00, 'DELIVERED', 15, '2026-03-19 11:15:48'),
(13, 'TDF1767298451', 9, N'Vũ Hoàng Long', '0903889900', N'15 Hàng Bài, Hà Nội', NULL, 'BANK_TRANSFER', 'PAID', 0.00, 0.00, 2500000.00, 'CONFIRMED', 16, '2026-03-08 16:18:49'),
(14, 'TDF1767301961', 7, N'Phạm Quốc Bảo', '0978112233', N'12 Trần Phú, Đà Nẵng', N'Giao giờ hành chính giúp em', 'BANK_TRANSFER', 'PAID', 0.00, 30000.00, 860000.00, 'DELIVERED', 16, '2026-03-11 20:58:22'),
(15, 'TDF1767299700', 8, N'Đặng Minh Thu', '0989445566', N'67 Nguyễn Trãi, Q.5, TP.HCM', NULL, 'BANK_TRANSFER', 'PAID', 0.00, 30000.00, 1310000.00, 'DELIVERED', 2, '2026-03-09 16:48:30'),
(16, 'TDF1767328149', 11, N'Bùi Khánh Linh', '0945667788', N'34 Kim Mã, Hà Nội', NULL, 'BANK_TRANSFER', 'PAID', 0.00, 0.00, 580000.00, 'PROCESSING', 15, '2026-04-08 19:39:42'),
(17, 'TDF1767338326', 6, N'Lê Hoàng Nam', '0934567890', N'88 Cầu Giấy, Hà Nội', NULL, 'BANK_TRANSFER', 'PAID', 0.00, 0.00, 1140000.00, 'DELIVERED', 16, '2026-04-18 08:40:44'),
(18, 'TDF1767334789', 8, N'Đặng Minh Thu', '0989445566', N'67 Nguyễn Trãi, Q.5, TP.HCM', N'Giao giờ hành chính giúp em', 'BANK_TRANSFER', 'PAID', 0.00, 0.00, 840000.00, 'PROCESSING', 14, '2026-04-14 13:37:12'),
(19, 'TDF1767330205', 12, N'Đỗ Quang Huy', '0967889900', N'56 Nguyễn Văn Linh, Đà Nẵng', NULL, 'COD', 'PAID', 0.00, 30000.00, 980000.00, 'DELIVERED', 14, '2026-04-10 15:39:24'),
(20, 'TDF1767322257', 11, N'Bùi Khánh Linh', '0945667788', N'34 Kim Mã, Hà Nội', N'Giao giờ hành chính giúp em', 'BANK_TRANSFER', 'PAID', 0.00, 0.00, 770000.00, 'CONFIRMED', 2, '2026-04-02 17:37:58'),
(21, 'TDF1767351142', 5, N'Trần Thị Bích', '0918234567', N'45 Nguyễn Huệ, Q.1, TP.HCM', N'Giao giờ hành chính giúp em', 'COD', 'PAID', 0.00, 30000.00, 1150000.00, 'DELIVERED', 16, '2026-05-01 08:36:51'),
(22, 'TDF1767360866', 8, N'Đặng Minh Thu', '0989445566', N'67 Nguyễn Trãi, Q.5, TP.HCM', NULL, 'COD', 'PAID', 0.00, 30000.00, 590000.00, 'DELIVERED', 2, '2026-05-10 18:51:30'),
(23, 'TDF1767363848', 10, N'Nguyễn Hải Yến', '0912334455', N'99 Phan Xích Long, Q.Phú Nhuận, TP.HCM', NULL, 'BANK_TRANSFER', 'PAID', 0.00, 0.00, 1770000.00, 'DELIVERED', 14, '2026-05-13 09:41:12'),
(24, 'TDF1767363853', 9, N'Vũ Hoàng Long', '0903889900', N'15 Hàng Bài, Hà Nội', N'Giao giờ hành chính giúp em', 'COD', 'PAID', 0.00, 0.00, 540000.00, 'DELIVERED', 14, '2026-05-13 08:16:42'),
(25, 'TDF1767366200', 10, N'Nguyễn Hải Yến', '0912334455', N'99 Phan Xích Long, Q.Phú Nhuận, TP.HCM', N'Giao giờ hành chính giúp em', 'BANK_TRANSFER', 'PAID', 0.00, 30000.00, 810000.00, 'DELIVERED', 14, '2026-05-16 10:10:20'),
(26, 'TDF1767382784', 10, N'Nguyễn Hải Yến', '0912334455', N'99 Phan Xích Long, Q.Phú Nhuận, TP.HCM', N'Giao giờ hành chính giúp em', 'BANK_TRANSFER', 'PAID', 0.00, 30000.00, 120000.00, 'CONFIRMED', 2, '2026-06-02 10:17:39'),
(27, 'TDF1767391435', 7, N'Phạm Quốc Bảo', '0978112233', N'12 Trần Phú, Đà Nẵng', NULL, 'BANK_TRANSFER', 'PAID', 0.00, 0.00, 670000.00, 'CONFIRMED', 16, '2026-06-11 18:19:15'),
(28, 'TDF1767398530', 7, N'Phạm Quốc Bảo', '0978112233', N'12 Trần Phú, Đà Nẵng', N'Giao giờ hành chính giúp em', 'COD', 'UNPAID', 0.00, 0.00, 1860000.00, 'CONFIRMED', 14, '2026-06-18 20:10:48'),
(29, 'TDF1767401555', 9, N'Vũ Hoàng Long', '0903889900', N'15 Hàng Bài, Hà Nội', N'Giao giờ hành chính giúp em', 'BANK_TRANSFER', 'PAID', 0.00, 0.00, 1180000.00, 'CONFIRMED', 2, '2026-06-21 12:15:34'),
(30, 'TDF1767404496', 7, N'Phạm Quốc Bảo', '0978112233', N'12 Trần Phú, Đà Nẵng', N'Giao giờ hành chính giúp em', 'BANK_TRANSFER', 'PAID', 0.00, 30000.00, 350000.00, 'SHIPPING', 14, '2026-06-24 13:37:59'),
(31, 'TDF1767414175', 9, N'Vũ Hoàng Long', '0903889900', N'15 Hàng Bài, Hà Nội', N'Giao giờ hành chính giúp em', 'BANK_TRANSFER', 'PAID', 0.00, 30000.00, 920000.00, 'DELIVERED', 14, '2026-07-04 10:55:48'),
(32, 'TDF1767427437', 13, N'Hoàng Thu Trang', '0988123123', N'220 Điện Biên Phủ, Q.3, TP.HCM', N'Giao giờ hành chính giúp em', 'COD', 'UNPAID', 0.00, 30000.00, 900000.00, 'CONFIRMED', 15, '2026-07-17 20:45:17'),
(33, 'TDF1767435496', 5, N'Trần Thị Bích', '0918234567', N'45 Nguyễn Huệ, Q.1, TP.HCM', N'Giao giờ hành chính giúp em', 'BANK_TRANSFER', 'PAID', 0.00, 30000.00, 220000.00, 'CONFIRMED', 2, '2026-07-25 15:34:32'),
(34, 'TDF1767436896', 10, N'Nguyễn Hải Yến', '0912334455', N'99 Phan Xích Long, Q.Phú Nhuận, TP.HCM', NULL, 'BANK_TRANSFER', 'PAID', 0.00, 30000.00, 1180000.00, 'DELIVERED', 14, '2026-07-26 09:21:44'),
(35, 'TDF1767431711', 13, N'Hoàng Thu Trang', '0988123123', N'220 Điện Biên Phủ, Q.3, TP.HCM', N'Giao giờ hành chính giúp em', 'BANK_TRANSFER', 'PAID', 0.00, 0.00, 1350000.00, 'DELIVERED', 2, '2026-07-21 18:44:55'),
(36, 'TDF1767454949', 11, N'Bùi Khánh Linh', '0945667788', N'34 Kim Mã, Hà Nội', NULL, 'BANK_TRANSFER', 'PAID', 0.00, 30000.00, 590000.00, 'CONFIRMED', 2, '2026-08-14 09:19:20'),
(37, 'TDF1767443818', 12, N'Đỗ Quang Huy', '0967889900', N'56 Nguyễn Văn Linh, Đà Nẵng', N'Giao giờ hành chính giúp em', 'COD', 'PAID', 0.00, 0.00, 420000.00, 'DELIVERED', 15, '2026-08-03 11:15:38'),
(38, 'TDF1767466758', 4, N'Nguyễn Văn An', '0905123456', N'123 Lê Lợi, Q.1, TP.HCM', NULL, 'BANK_TRANSFER', 'PAID', 0.00, 30000.00, 1000000.00, 'SHIPPING', 16, '2026-08-26 19:40:49'),
(39, 'TDF1767463975', 9, N'Vũ Hoàng Long', '0903889900', N'15 Hàng Bài, Hà Nội', NULL, 'COD', 'PAID', 0.00, 30000.00, 360000.00, 'DELIVERED', 16, '2026-08-23 12:28:36'),
(40, 'TDF1767441953', 7, N'Phạm Quốc Bảo', '0978112233', N'12 Trần Phú, Đà Nẵng', N'Giao giờ hành chính giúp em', 'BANK_TRANSFER', 'PAID', 0.00, 0.00, 1090000.00, 'SHIPPING', 16, '2026-08-01 13:28:58'),
(41, 'TDF1767495337', 11, N'Bùi Khánh Linh', '0945667788', N'34 Kim Mã, Hà Nội', NULL, 'COD', 'PAID', 0.00, 30000.00, 1460000.00, 'DELIVERED', 15, '2026-09-25 14:52:21'),
(42, 'TDF1767496280', 13, N'Hoàng Thu Trang', '0988123123', N'220 Điện Biên Phủ, Q.3, TP.HCM', N'Giao giờ hành chính giúp em', 'COD', 'PAID', 0.00, 0.00, 290000.00, 'DELIVERED', 16, '2026-09-26 20:51:27'),
(43, 'TDF1767475862', 9, N'Vũ Hoàng Long', '0903889900', N'15 Hàng Bài, Hà Nội', NULL, 'COD', 'UNPAID', 0.00, 0.00, 270000.00, 'CONFIRMED', 2, '2026-09-05 10:51:20'),
(44, 'TDF1767486330', 12, N'Đỗ Quang Huy', '0967889900', N'56 Nguyễn Văn Linh, Đà Nẵng', NULL, 'COD', 'UNPAID', 0.00, 0.00, 500000.00, 'CONFIRMED', 2, '2026-09-16 10:27:32'),
(45, 'TDF1767498114', 4, N'Nguyễn Văn An', '0905123456', N'123 Lê Lợi, Q.1, TP.HCM', NULL, 'BANK_TRANSFER', 'PAID', 0.00, 0.00, 380000.00, 'DELIVERED', 16, '2026-09-28 14:54:15'),
(46, 'TDF1767524133', 7, N'Phạm Quốc Bảo', '0978112233', N'12 Trần Phú, Đà Nẵng', N'Giao giờ hành chính giúp em', 'COD', 'PAID', 0.00, 30000.00, 670000.00, 'DELIVERED', 16, '2026-10-24 20:47:54'),
(47, 'TDF1767521657', 11, N'Bùi Khánh Linh', '0945667788', N'34 Kim Mã, Hà Nội', N'Giao giờ hành chính giúp em', 'BANK_TRANSFER', 'PAID', 0.00, 0.00, 680000.00, 'DELIVERED', 16, '2026-10-21 08:32:51'),
(48, 'TDF1767520165', 12, N'Đỗ Quang Huy', '0967889900', N'56 Nguyễn Văn Linh, Đà Nẵng', NULL, 'COD', 'UNPAID', 0.00, 0.00, 350000.00, 'SHIPPING', 2, '2026-10-20 15:42:36'),
(49, 'TDF1767504300', 10, N'Nguyễn Hải Yến', '0912334455', N'99 Phan Xích Long, Q.Phú Nhuận, TP.HCM', N'Giao giờ hành chính giúp em', 'BANK_TRANSFER', 'PAID', 0.00, 30000.00, 1140000.00, 'PROCESSING', 16, '2026-10-04 14:14:32'),
(50, 'TDF1767527831', 5, N'Trần Thị Bích', '0918234567', N'45 Nguyễn Huệ, Q.1, TP.HCM', NULL, 'BANK_TRANSFER', 'PAID', 0.00, 0.00, 250000.00, 'CONFIRMED', 16, '2026-10-27 18:51:38'),
(51, 'TDF1767543720', 12, N'Đỗ Quang Huy', '0967889900', N'56 Nguyễn Văn Linh, Đà Nẵng', NULL, 'BANK_TRANSFER', 'PAID', 0.00, 0.00, 580000.00, 'DELIVERED', 16, '2026-11-13 19:31:33'),
(52, 'TDF1767532427', 12, N'Đỗ Quang Huy', '0967889900', N'56 Nguyễn Văn Linh, Đà Nẵng', NULL, 'BANK_TRANSFER', 'PAID', 0.00, 30000.00, 1160000.00, 'CONFIRMED', 15, '2026-11-02 11:28:30'),
(53, 'TDF1767558907', 12, N'Đỗ Quang Huy', '0967889900', N'56 Nguyễn Văn Linh, Đà Nẵng', NULL, 'BANK_TRANSFER', 'PAID', 0.00, 0.00, 1400000.00, 'DELIVERED', 14, '2026-11-28 12:59:20'),
(54, 'TDF1767558338', 5, N'Trần Thị Bích', '0918234567', N'45 Nguyễn Huệ, Q.1, TP.HCM', NULL, 'BANK_TRANSFER', 'PAID', 0.00, 30000.00, 670000.00, 'DELIVERED', 16, '2026-11-28 15:16:49'),
(55, 'TDF1767550814', 13, N'Hoàng Thu Trang', '0988123123', N'220 Điện Biên Phủ, Q.3, TP.HCM', NULL, 'COD', 'PAID', 0.00, 30000.00, 1690000.00, 'DELIVERED', 15, '2026-11-20 11:59:28'),
(56, 'TDF1767572258', 6, N'Lê Hoàng Nam', '0934567890', N'88 Cầu Giấy, Hà Nội', N'Giao giờ hành chính giúp em', 'BANK_TRANSFER', 'PAID', 0.00, 0.00, 310000.00, 'DELIVERED', 14, '2026-12-12 19:47:18'),
(57, 'TDF1767579126', 8, N'Đặng Minh Thu', '0989445566', N'67 Nguyễn Trãi, Q.5, TP.HCM', NULL, 'BANK_TRANSFER', 'PAID', 0.00, 0.00, 350000.00, 'DELIVERED', 14, '2026-12-19 17:13:58'),
(58, 'TDF1767568545', 4, N'Nguyễn Văn An', '0905123456', N'123 Lê Lợi, Q.1, TP.HCM', N'Giao giờ hành chính giúp em', 'BANK_TRANSFER', 'PAID', 0.00, 0.00, 290000.00, 'DELIVERED', 2, '2026-12-08 08:32:23'),
(59, 'TDF1767565695', 5, N'Trần Thị Bích', '0918234567', N'45 Nguyễn Huệ, Q.1, TP.HCM', NULL, 'BANK_TRANSFER', 'PAID', 0.00, 30000.00, 1650000.00, 'DELIVERED', 16, '2026-12-05 11:53:29'),
(60, 'TDF1767579617', 13, N'Hoàng Thu Trang', '0988123123', N'220 Điện Biên Phủ, Q.3, TP.HCM', N'Giao giờ hành chính giúp em', 'COD', 'PAID', 0.00, 0.00, 390000.00, 'DELIVERED', 14, '2026-12-19 10:22:24');
SET IDENTITY_INSERT orders OFF;
GO

-- 15. Khởi tạo Chi tiết Đơn hàng mẫu
INSERT INTO order_items (order_id, product_id, variant_id, product_name, size, color, price, quantity, total_price) VALUES
(1, 6, 21, N'Áo Thun Nam Basic Co Giãn 4 Chiều', 'S', N'Xám', 150000.00, 1, 150000.00),
(1, 15, 52, N'Váy Đầm Body Cổ Vuông Thanh Lịch', 'M', N'Đen', 390000.00, 2, 780000.00),
(1, 1, 2, N'Áo Thun Cotton Form Rộng Premium', 'M', N'Trắng', 190000.00, 1, 190000.00),
(2, 2, 9, N'Áo Sơ Mi Nam Oxford Dài Tay', 'M', N'Trắng', 290000.00, 1, 290000.00),
(3, 13, 46, N'Áo Khoác Hoodie Nỉ Bông Hàn Quốc', 'L', N'Xám Tiêu', 270000.00, 1, 270000.00),
(3, 8, 29, N'Áo Sơ Mi Linen Cổ Tàu Phong Cách Vintage', 'L', N'Be', 310000.00, 2, 620000.00),
(3, 4, 16, N'Áo Khoác Gió Thể Thao 2 Lớp', 'L', N'Đen', 420000.00, 2, 840000.00),
(4, 3, 12, N'Quần Jean Nam Slimfit Co Giãn', 'M', N'Xanh Đậm', 350000.00, 2, 700000.00),
(4, 6, 21, N'Áo Thun Nam Basic Co Giãn 4 Chiều', 'S', N'Xám', 150000.00, 2, 300000.00),
(5, 7, 25, N'Áo Polo Nam Co Giãn Cao Cấp', 'M', N'Xanh Navy', 250000.00, 2, 500000.00),
(6, 8, 28, N'Áo Sơ Mi Linen Cổ Tàu Phong Cách Vintage', 'M', N'Be', 310000.00, 1, 310000.00),
(7, 12, 42, N'Áo Khoác Bomber Da Lộn Sang Trọng', 'M', N'Nâu', 590000.00, 2, 1180000.00),
(7, 2, 6, N'Áo Sơ Mi Nam Oxford Dài Tay', 'M', N'Xanh Nhạt', 290000.00, 2, 580000.00),
(8, 1, 2, N'Áo Thun Cotton Form Rộng Premium', 'M', N'Trắng', 190000.00, 2, 380000.00),
(8, 11, 38, N'Quần Jean Rách Gối Streetwear', 'M', N'Đen Rách', 390000.00, 1, 390000.00),
(9, 13, 46, N'Áo Khoác Hoodie Nỉ Bông Hàn Quốc', 'L', N'Xám Tiêu', 270000.00, 2, 540000.00),
(9, 5, 18, N'Váy Đầm Dáng Xòe Họa Tiết Hoa Nhí', 'S', N'Vàng', 380000.00, 2, 760000.00),
(9, 15, 51, N'Váy Đầm Body Cổ Vuông Thanh Lịch', 'S', N'Đen', 390000.00, 1, 390000.00),
(10, 12, 43, N'Áo Khoác Bomber Da Lộn Sang Trọng', 'L', N'Nâu', 590000.00, 2, 1180000.00),
(10, 15, 52, N'Váy Đầm Body Cổ Vuông Thanh Lịch', 'M', N'Đen', 390000.00, 1, 390000.00),
(10, 14, 48, N'Váy Đầm Maxi Đi Biển Voan Tơ', 'S', N'Trắng Hoa', 450000.00, 2, 900000.00),
(11, 4, 16, N'Áo Khoác Gió Thể Thao 2 Lớp', 'L', N'Đen', 420000.00, 2, 840000.00),
(11, 15, 51, N'Váy Đầm Body Cổ Vuông Thanh Lịch', 'S', N'Đen', 390000.00, 1, 390000.00),
(11, 6, 21, N'Áo Thun Nam Basic Co Giãn 4 Chiều', 'S', N'Xám', 150000.00, 1, 150000.00),
(12, 3, 11, N'Quần Jean Nam Slimfit Co Giãn', 'S', N'Xanh Đậm', 350000.00, 2, 700000.00),
(12, 13, 46, N'Áo Khoác Hoodie Nỉ Bông Hàn Quốc', 'L', N'Xám Tiêu', 270000.00, 2, 540000.00),
(12, 9, 31, N'Áo Sơ Mi Flannel Kẻ Caro Unisex', 'M', N'Đỏ Đen', 320000.00, 2, 640000.00),
(13, 10, 34, N'Quần Jean Nam Regular Fit Cao Cấp', 'S', N'Xanh Nhạt', 370000.00, 2, 740000.00),
(13, 2, 7, N'Áo Sơ Mi Nam Oxford Dài Tay', 'L', N'Xanh Nhạt', 290000.00, 2, 580000.00),
(13, 12, 43, N'Áo Khoác Bomber Da Lộn Sang Trọng', 'L', N'Nâu', 590000.00, 2, 1180000.00),
(14, 7, 26, N'Áo Polo Nam Co Giãn Cao Cấp', 'L', N'Xanh Navy', 250000.00, 1, 250000.00),
(14, 9, 32, N'Áo Sơ Mi Flannel Kẻ Caro Unisex', 'L', N'Đỏ Đen', 320000.00, 2, 640000.00),
(15, 5, 19, N'Váy Đầm Dáng Xòe Họa Tiết Hoa Nhí', 'M', N'Vàng', 380000.00, 2, 760000.00),
(15, 2, 6, N'Áo Sơ Mi Nam Oxford Dài Tay', 'M', N'Xanh Nhạt', 290000.00, 2, 580000.00),
(16, 2, 6, N'Áo Sơ Mi Nam Oxford Dài Tay', 'M', N'Xanh Nhạt', 290000.00, 2, 580000.00),
(17, 14, 49, N'Váy Đầm Maxi Đi Biển Voan Tơ', 'M', N'Trắng Hoa', 450000.00, 1, 450000.00),
(17, 1, 3, N'Áo Thun Cotton Form Rộng Premium', 'L', N'Trắng', 190000.00, 2, 380000.00),
(17, 8, 28, N'Áo Sơ Mi Linen Cổ Tàu Phong Cách Vintage', 'M', N'Be', 310000.00, 1, 310000.00),
(18, 4, 15, N'Áo Khoác Gió Thể Thao 2 Lớp', 'M', N'Đen', 420000.00, 2, 840000.00),
(19, 10, 35, N'Quần Jean Nam Regular Fit Cao Cấp', 'M', N'Xanh Nhạt', 370000.00, 1, 370000.00),
(19, 9, 31, N'Áo Sơ Mi Flannel Kẻ Caro Unisex', 'M', N'Đỏ Đen', 320000.00, 2, 640000.00),
(20, 3, 11, N'Quần Jean Nam Slimfit Co Giãn', 'S', N'Xanh Đậm', 350000.00, 1, 350000.00),
(20, 4, 15, N'Áo Khoác Gió Thể Thao 2 Lớp', 'M', N'Đen', 420000.00, 1, 420000.00),
(21, 12, 43, N'Áo Khoác Bomber Da Lộn Sang Trọng', 'L', N'Nâu', 590000.00, 2, 1180000.00),
(22, 13, 46, N'Áo Khoác Hoodie Nỉ Bông Hàn Quốc', 'L', N'Xám Tiêu', 270000.00, 1, 270000.00),
(22, 3, 12, N'Quần Jean Nam Slimfit Co Giãn', 'M', N'Xanh Đậm', 350000.00, 1, 350000.00),
(23, 15, 51, N'Váy Đầm Body Cổ Vuông Thanh Lịch', 'S', N'Đen', 390000.00, 2, 780000.00),
(23, 2, 7, N'Áo Sơ Mi Nam Oxford Dài Tay', 'L', N'Xanh Nhạt', 290000.00, 1, 290000.00),
(23, 3, 12, N'Quần Jean Nam Slimfit Co Giãn', 'M', N'Xanh Đậm', 350000.00, 2, 700000.00),
(24, 13, 45, N'Áo Khoác Hoodie Nỉ Bông Hàn Quốc', 'M', N'Xám Tiêu', 270000.00, 2, 540000.00),
(25, 4, 16, N'Áo Khoác Gió Thể Thao 2 Lớp', 'L', N'Đen', 420000.00, 2, 840000.00),
(26, 6, 22, N'Áo Thun Nam Basic Co Giãn 4 Chiều', 'M', N'Xám', 150000.00, 1, 150000.00),
(27, 7, 25, N'Áo Polo Nam Co Giãn Cao Cấp', 'M', N'Xanh Navy', 250000.00, 1, 250000.00),
(27, 6, 21, N'Áo Thun Nam Basic Co Giãn 4 Chiều', 'S', N'Xám', 150000.00, 1, 150000.00),
(27, 13, 45, N'Áo Khoác Hoodie Nỉ Bông Hàn Quốc', 'M', N'Xám Tiêu', 270000.00, 1, 270000.00),
(28, 6, 21, N'Áo Thun Nam Basic Co Giãn 4 Chiều', 'S', N'Xám', 150000.00, 2, 300000.00),
(28, 15, 51, N'Váy Đầm Body Cổ Vuông Thanh Lịch', 'S', N'Đen', 390000.00, 2, 780000.00),
(28, 11, 39, N'Quần Jean Rách Gối Streetwear', 'L', N'Đen Rách', 390000.00, 2, 780000.00),
(29, 12, 42, N'Áo Khoác Bomber Da Lộn Sang Trọng', 'M', N'Nâu', 590000.00, 2, 1180000.00),
(30, 5, 18, N'Váy Đầm Dáng Xòe Họa Tiết Hoa Nhí', 'S', N'Vàng', 380000.00, 1, 380000.00),
(31, 1, 3, N'Áo Thun Cotton Form Rộng Premium', 'L', N'Trắng', 190000.00, 1, 190000.00),
(31, 5, 19, N'Váy Đầm Dáng Xòe Họa Tiết Hoa Nhí', 'M', N'Vàng', 380000.00, 2, 760000.00),
(32, 13, 46, N'Áo Khoác Hoodie Nỉ Bông Hàn Quốc', 'L', N'Xám Tiêu', 270000.00, 2, 540000.00),
(32, 15, 51, N'Váy Đầm Body Cổ Vuông Thanh Lịch', 'S', N'Đen', 390000.00, 1, 390000.00),
(33, 7, 25, N'Áo Polo Nam Co Giãn Cao Cấp', 'M', N'Xanh Navy', 250000.00, 1, 250000.00),
(34, 14, 48, N'Váy Đầm Maxi Đi Biển Voan Tơ', 'S', N'Trắng Hoa', 450000.00, 1, 450000.00),
(34, 5, 18, N'Váy Đầm Dáng Xòe Họa Tiết Hoa Nhí', 'S', N'Vàng', 380000.00, 2, 760000.00),
(35, 13, 45, N'Áo Khoác Hoodie Nỉ Bông Hàn Quốc', 'M', N'Xám Tiêu', 270000.00, 1, 270000.00),
(35, 11, 39, N'Quần Jean Rách Gối Streetwear', 'L', N'Đen Rách', 390000.00, 2, 780000.00),
(35, 6, 21, N'Áo Thun Nam Basic Co Giãn 4 Chiều', 'S', N'Xám', 150000.00, 2, 300000.00),
(36, 8, 28, N'Áo Sơ Mi Linen Cổ Tàu Phong Cách Vintage', 'M', N'Be', 310000.00, 2, 620000.00),
(37, 4, 15, N'Áo Khoác Gió Thể Thao 2 Lớp', 'M', N'Đen', 420000.00, 1, 420000.00),
(38, 7, 25, N'Áo Polo Nam Co Giãn Cao Cấp', 'M', N'Xanh Navy', 250000.00, 1, 250000.00),
(38, 15, 51, N'Váy Đầm Body Cổ Vuông Thanh Lịch', 'S', N'Đen', 390000.00, 1, 390000.00),
(38, 11, 38, N'Quần Jean Rách Gối Streetwear', 'M', N'Đen Rách', 390000.00, 1, 390000.00),
(39, 15, 51, N'Váy Đầm Body Cổ Vuông Thanh Lịch', 'S', N'Đen', 390000.00, 1, 390000.00),
(40, 13, 46, N'Áo Khoác Hoodie Nỉ Bông Hàn Quốc', 'L', N'Xám Tiêu', 270000.00, 1, 270000.00),
(40, 10, 34, N'Quần Jean Nam Regular Fit Cao Cấp', 'S', N'Xanh Nhạt', 370000.00, 1, 370000.00),
(40, 14, 49, N'Váy Đầm Maxi Đi Biển Voan Tơ', 'M', N'Trắng Hoa', 450000.00, 1, 450000.00),
(41, 7, 25, N'Áo Polo Nam Co Giãn Cao Cấp', 'M', N'Xanh Navy', 250000.00, 2, 500000.00),
(41, 3, 13, N'Quần Jean Nam Slimfit Co Giãn', 'L', N'Xanh Đậm', 350000.00, 1, 350000.00),
(41, 9, 32, N'Áo Sơ Mi Flannel Kẻ Caro Unisex', 'L', N'Đỏ Đen', 320000.00, 2, 640000.00),
(42, 2, 9, N'Áo Sơ Mi Nam Oxford Dài Tay', 'M', N'Trắng', 290000.00, 1, 290000.00),
(43, 13, 45, N'Áo Khoác Hoodie Nỉ Bông Hàn Quốc', 'M', N'Xám Tiêu', 270000.00, 1, 270000.00),
(44, 7, 26, N'Áo Polo Nam Co Giãn Cao Cấp', 'L', N'Xanh Navy', 250000.00, 2, 500000.00),
(45, 1, 3, N'Áo Thun Cotton Form Rộng Premium', 'L', N'Trắng', 190000.00, 2, 380000.00),
(46, 3, 13, N'Quần Jean Nam Slimfit Co Giãn', 'L', N'Xanh Đậm', 350000.00, 2, 700000.00),
(47, 11, 39, N'Quần Jean Rách Gối Streetwear', 'L', N'Đen Rách', 390000.00, 1, 390000.00),
(47, 2, 6, N'Áo Sơ Mi Nam Oxford Dài Tay', 'M', N'Xanh Nhạt', 290000.00, 1, 290000.00),
(48, 3, 12, N'Quần Jean Nam Slimfit Co Giãn', 'M', N'Xanh Đậm', 350000.00, 1, 350000.00),
(49, 2, 6, N'Áo Sơ Mi Nam Oxford Dài Tay', 'M', N'Xanh Nhạt', 290000.00, 2, 580000.00),
(49, 12, 42, N'Áo Khoác Bomber Da Lộn Sang Trọng', 'M', N'Nâu', 590000.00, 1, 590000.00),
(50, 7, 25, N'Áo Polo Nam Co Giãn Cao Cấp', 'M', N'Xanh Navy', 250000.00, 1, 250000.00),
(51, 2, 6, N'Áo Sơ Mi Nam Oxford Dài Tay', 'M', N'Xanh Nhạt', 290000.00, 2, 580000.00),
(52, 8, 28, N'Áo Sơ Mi Linen Cổ Tàu Phong Cách Vintage', 'M', N'Be', 310000.00, 2, 620000.00),
(52, 6, 21, N'Áo Thun Nam Basic Co Giãn 4 Chiều', 'S', N'Xám', 150000.00, 1, 150000.00),
(52, 4, 16, N'Áo Khoác Gió Thể Thao 2 Lớp', 'L', N'Đen', 420000.00, 1, 420000.00),
(53, 8, 29, N'Áo Sơ Mi Linen Cổ Tàu Phong Cách Vintage', 'L', N'Be', 310000.00, 2, 620000.00),
(53, 11, 39, N'Quần Jean Rách Gối Streetwear', 'L', N'Đen Rách', 390000.00, 2, 780000.00),
(54, 3, 13, N'Quần Jean Nam Slimfit Co Giãn', 'L', N'Xanh Đậm', 350000.00, 2, 700000.00),
(55, 13, 45, N'Áo Khoác Hoodie Nỉ Bông Hàn Quốc', 'M', N'Xám Tiêu', 270000.00, 2, 540000.00),
(55, 12, 42, N'Áo Khoác Bomber Da Lộn Sang Trọng', 'M', N'Nâu', 590000.00, 2, 1180000.00),
(56, 8, 29, N'Áo Sơ Mi Linen Cổ Tàu Phong Cách Vintage', 'L', N'Be', 310000.00, 1, 310000.00),
(57, 3, 12, N'Quần Jean Nam Slimfit Co Giãn', 'M', N'Xanh Đậm', 350000.00, 1, 350000.00),
(58, 2, 9, N'Áo Sơ Mi Nam Oxford Dài Tay', 'M', N'Trắng', 290000.00, 1, 290000.00),
(59, 12, 42, N'Áo Khoác Bomber Da Lộn Sang Trọng', 'M', N'Nâu', 590000.00, 2, 1180000.00),
(59, 7, 26, N'Áo Polo Nam Co Giãn Cao Cấp', 'L', N'Xanh Navy', 250000.00, 2, 500000.00),
(60, 11, 38, N'Quần Jean Rách Gối Streetwear', 'M', N'Đen Rách', 390000.00, 1, 390000.00);
GO


-- 16. Khởi tạo Đánh giá & Bình luận sản phẩm từ khách hàng
INSERT INTO reviews (user_id, product_id, rating, comment, created_at) VALUES
(5, 15, 5, N'Váy body cổ vuông quyến rũ tôn dáng cực kỳ. Chất vải dày dặn có mút ngực tiện lợi.', '2026-01-24 13:25:24'),
(5, 2, 5, N'Mặc lên nhìn thanh lịch hẳn. Màu xanh nhạt bên ngoài đẹp hơn trên hình.', '2026-02-19 15:12:11'),
(7, 1, 4, N'Áo đẹp form rộng đúng phong cách trẻ trung. Giặt không bị dão hay xù lông.', '2026-04-17 18:11:45'),
(12, 3, 4, N'Chất denim dày dặn chuẩn xịn, đường kim mũi chỉ chắc chắn. Đáng tiền lắm.', '2026-07-08 16:47:27'),
(6, 1, 5, N'Áo thun cotton form rộng vải mặc cực kỳ mát và thoải mái. Màu trắng dầy dặn không bị mỏng nha!', '2026-07-11 13:19:23'),
(5, 5, 4, N'Đầm lên dáng đẹp, hoa nhí dễ thương. Giao hàng nhanh đóng gói cẩn thận.', '2026-02-13 10:32:32'),
(8, 14, 5, N'Đầm Maxi voan tơ đi biển siêu thướt tha, hình chụp sống ảo xuất sắc lắm ạ!', '2026-01-24 16:44:17'),
(5, 7, 5, N'Áo Polo cổ bẻ lịch sự, vải gai mắt chim dày dặn mặc đi làm đi chơi đều hợp.', '2026-05-27 19:49:33'),
(7, 13, 5, N'Hoodie nỉ bông dày dặn ấm áp, mũ trùm rộng rãi. Mùa lạnh mặc là hết ý.', '2026-02-02 19:24:59'),
(5, 5, 5, N'Váy đầm xòe hoa nhí xinh xỉu! Vải voan mềm mại dầy dặn mặc đi cưới ai cũng khen.', '2026-04-28 10:34:27'),
(9, 9, 4, N'Sơ mi Flannel kẻ caro unisex mặc khoác ngoài cá tính lắm. Phom rộng thoải mái.', '2026-03-12 14:23:52'),
(5, 4, 5, N'Áo 2 lớp siêu ấm, khóa kéo trơn trượt ngon lành. Shop tư vấn nhiệt tình.', '2026-03-18 20:25:20'),
(10, 9, 4, N'Sơ mi Flannel kẻ caro unisex mặc khoác ngoài cá tính lắm. Phom rộng thoải mái.', '2026-05-21 20:45:24'),
(4, 5, 4, N'Đầm lên dáng đẹp, hoa nhí dễ thương. Giao hàng nhanh đóng gói cẩn thận.', '2026-04-27 09:30:35'),
(5, 4, 5, N'Áo 2 lớp siêu ấm, khóa kéo trơn trượt ngon lành. Shop tư vấn nhiệt tình.', '2026-04-19 20:30:23'),
(11, 15, 5, N'Váy body cổ vuông quyến rũ tôn dáng cực kỳ. Chất vải dày dặn có mút ngực tiện lợi.', '2026-07-21 16:19:26'),
(7, 2, 5, N'Mặc lên nhìn thanh lịch hẳn. Màu xanh nhạt bên ngoài đẹp hơn trên hình.', '2026-05-24 18:37:47'),
(9, 7, 5, N'Áo Polo cổ bẻ lịch sự, vải gai mắt chim dày dặn mặc đi làm đi chơi đều hợp.', '2026-04-05 17:41:15'),
(5, 1, 5, N'Chất liệu 100% cotton chuẩn hình, giao hàng siêu nhanh. Sẽ ủng hộ shop dài dài.', '2026-03-21 11:53:37'),
(5, 14, 5, N'Đầm Maxi voan tơ đi biển siêu thướt tha, hình chụp sống ảo xuất sắc lắm ạ!', '2026-07-13 18:39:43'),
(12, 4, 5, N'Áo 2 lớp siêu ấm, khóa kéo trơn trượt ngon lành. Shop tư vấn nhiệt tình.', '2026-01-22 20:17:53'),
(8, 12, 5, N'Áo khoác Bomber da lộn mềm mịn, màu nâu sang trọng đẳng cấp. Rất đáng đồng tiền.', '2026-06-04 13:37:20'),
(4, 9, 4, N'Sơ mi Flannel kẻ caro unisex mặc khoác ngoài cá tính lắm. Phom rộng thoải mái.', '2026-05-17 21:21:42'),
(8, 2, 5, N'Áo sơ mi Oxford đứng phom, vải chống nhăn rất tiện đi làm văn phòng. 10/10 điểm!', '2026-04-05 14:58:20'),
(12, 12, 5, N'Áo khoác Bomber da lộn mềm mịn, màu nâu sang trọng đẳng cấp. Rất đáng đồng tiền.', '2026-01-20 14:41:11');
GO
