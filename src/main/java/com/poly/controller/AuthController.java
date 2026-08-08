package com.poly.controller;

import com.poly.entity.User;
import com.poly.repository.UserRepository;
import com.poly.utils.PasswordUtils;
import jakarta.servlet.http.HttpSession;
import lombok.Data;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.http.HttpStatus;
import org.springframework.http.ResponseEntity;
import org.springframework.web.bind.annotation.*;

import java.util.Map;
import java.util.Optional;

@RestController
@RequestMapping("/api/auth")
public class AuthController {

    @Autowired
    private UserRepository userRepository;

    @Data
    public static class LoginRequest {
        private String username;
        private String password;
    }

    @Data
    public static class PasswordChangeRequest {
        private String oldPassword;
        private String newPassword;
    }

    @PostMapping("/login")
    public ResponseEntity<?> login(@RequestBody LoginRequest request, HttpSession session) {
        Optional<User> userOpt = userRepository.findByUsername(request.getUsername());
        if (userOpt.isPresent()) {
            User user = userOpt.get();
            if (PasswordUtils.check(request.getPassword(), user.getPassword())) {
                if ("INACTIVE".equals(user.getStatus())) {
                    return ResponseEntity.status(HttpStatus.FORBIDDEN)
                            .body(Map.of("message", "Tài khoản của bạn đã bị khóa. Vui lòng liên hệ hỗ trợ."));
                }
                session.setAttribute("currentUser", user);
                return ResponseEntity.ok(user);
            }
        }
        return ResponseEntity.status(HttpStatus.UNAUTHORIZED)
                .body(Map.of("message", "Tên đăng nhập hoặc mật khẩu không chính xác."));
    }

    @PostMapping("/register")
    public ResponseEntity<?> register(@RequestBody User user) {
        if (userRepository.findByUsername(user.getUsername()).isPresent()) {
            return ResponseEntity.badRequest().body(Map.of("message", "Tên đăng nhập đã tồn tại trong hệ thống."));
        }
        if (userRepository.findByEmail(user.getEmail()).isPresent()) {
            return ResponseEntity.badRequest().body(Map.of("message", "Email đã được sử dụng bởi một tài khoản khác."));
        }

        user.setPassword(PasswordUtils.hash(user.getPassword()));
        user.setRole("CUSTOMER");
        user.setStatus("ACTIVE");
        
        User savedUser = userRepository.save(user);
        return ResponseEntity.status(HttpStatus.CREATED).body(savedUser);
    }

    @PostMapping("/logout")
    public ResponseEntity<?> logout(HttpSession session) {
        session.invalidate();
        return ResponseEntity.ok(Map.of("message", "Đăng xuất thành công."));
    }

    @GetMapping("/me")
    public ResponseEntity<?> getMe(HttpSession session) {
        User currentUser = (User) session.getAttribute("currentUser");
        if (currentUser == null) {
            return ResponseEntity.status(HttpStatus.UNAUTHORIZED)
                    .body(Map.of("message", "Chưa đăng nhập."));
        }
        // Fetch fresh copy from database
        Optional<User> freshUser = userRepository.findById(currentUser.getId());
        if (freshUser.isPresent()) {
            session.setAttribute("currentUser", freshUser.get());
            return ResponseEntity.ok(freshUser.get());
        }
        return ResponseEntity.status(HttpStatus.UNAUTHORIZED)
                .body(Map.of("message", "Người dùng không tồn tại."));
    }

    @PutMapping("/profile")
    public ResponseEntity<?> updateProfile(@RequestBody User userUpdates, HttpSession session) {
        User currentUser = (User) session.getAttribute("currentUser");
        if (currentUser == null) {
            return ResponseEntity.status(HttpStatus.UNAUTHORIZED)
                    .body(Map.of("message", "Chưa đăng nhập."));
        }

        Optional<User> userOpt = userRepository.findById(currentUser.getId());
        if (userOpt.isPresent()) {
            User existing = userOpt.get();
            
            // Check email uniqueness if email is modified
            if (!existing.getEmail().equalsIgnoreCase(userUpdates.getEmail())) {
                if (userRepository.findByEmail(userUpdates.getEmail()).isPresent()) {
                    return ResponseEntity.badRequest().body(Map.of("message", "Email này đã được sử dụng bởi người khác."));
                }
            }

            existing.setFullName(userUpdates.getFullName());
            existing.setEmail(userUpdates.getEmail());
            existing.setPhone(userUpdates.getPhone());
            existing.setAddress(userUpdates.getAddress());

            User saved = userRepository.save(existing);
            session.setAttribute("currentUser", saved);
            return ResponseEntity.ok(saved);
        }
        return ResponseEntity.status(HttpStatus.NOT_FOUND).body(Map.of("message", "Không tìm thấy người dùng."));
    }

    @Data
    public static class ResetPasswordRequest {
        private String identifier; // username or email
        private String oldPassword; // optional old password
        private String newPassword;
    }

    @PostMapping("/forgot-password/reset")
    public ResponseEntity<?> resetForgotPassword(@RequestBody ResetPasswordRequest request) {
        if (request.getIdentifier() == null || request.getIdentifier().trim().isEmpty() ||
            request.getNewPassword() == null || request.getNewPassword().trim().isEmpty()) {
            return ResponseEntity.badRequest().body(Map.of("message", "Vui lòng nhập Tên đăng nhập/Email và Mật khẩu mới."));
        }

        String input = request.getIdentifier().trim();
        Optional<User> userOpt = userRepository.findByUsername(input);
        if (userOpt.isEmpty()) {
            userOpt = userRepository.findByEmail(input);
        }

        if (userOpt.isEmpty()) {
            return ResponseEntity.badRequest().body(Map.of("message", "Không tìm thấy tài khoản tương ứng trong hệ thống."));
        }

        User user = userOpt.get();

        // If old password is specified, verify it
        if (request.getOldPassword() != null && !request.getOldPassword().trim().isEmpty()) {
            if (!PasswordUtils.check(request.getOldPassword().trim(), user.getPassword())) {
                return ResponseEntity.badRequest().body(Map.of("message", "Mật khẩu cũ không chính xác."));
            }
        }

        // Update password
        user.setPassword(PasswordUtils.hash(request.getNewPassword().trim()));
        userRepository.save(user);

        return ResponseEntity.ok(Map.of("message", "Đặt lại mật khẩu thành công! Bạn có thể đăng nhập ngay bây giờ."));
    }

    @Data
    public static class GoogleLoginRequest {
        private String email;
        private String name;
        private String googleId;
        private String picture;
    }

    @PostMapping("/google")
    public ResponseEntity<?> loginWithGoogle(@RequestBody GoogleLoginRequest request, HttpSession session) {
        try {
            if (request.getEmail() == null || request.getEmail().trim().isEmpty()) {
                return ResponseEntity.badRequest().body(Map.of("message", "Email từ tài khoản Google không hợp lệ."));
            }

            String email = request.getEmail().trim().toLowerCase();
            Optional<User> userOpt = userRepository.findByEmail(email);
            User user;

            if (userOpt.isPresent()) {
                user = userOpt.get();
                if ("INACTIVE".equals(user.getStatus())) {
                    return ResponseEntity.status(HttpStatus.FORBIDDEN)
                            .body(Map.of("message", "Tài khoản của bạn đã bị khóa. Vui lòng liên hệ hỗ trợ."));
                }
            } else {
                // Auto-register new customer account for Google user
                user = new User();
                String rawUsername = email.contains("@") ? email.substring(0, email.indexOf("@")) : email;
                // Sanitize username (alphanumeric and underscores, max 40 chars)
                String baseUsername = rawUsername.replaceAll("[^a-zA-Z0-9_]", "");
                if (baseUsername.isEmpty()) {
                    baseUsername = "user" + (new java.util.Random().nextInt(89999) + 10000);
                }
                if (baseUsername.length() > 35) {
                    baseUsername = baseUsername.substring(0, 35);
                }

                String username = baseUsername;
                int suffix = 1;
                while (userRepository.findByUsername(username).isPresent()) {
                    username = baseUsername + suffix++;
                }

                user.setUsername(username);
                user.setEmail(email);
                String fullName = request.getName();
                if (fullName == null || fullName.trim().isEmpty()) {
                    fullName = baseUsername;
                }
                if (fullName.length() > 95) {
                    fullName = fullName.substring(0, 95);
                }
                user.setFullName(fullName);
                user.setPassword(PasswordUtils.hash("GOOGLE_OAUTH_" + java.util.UUID.randomUUID().toString()));
                user.setRole("CUSTOMER");
                user.setStatus("ACTIVE");

                user = userRepository.save(user);
            }

            session.setAttribute("currentUser", user);
            return ResponseEntity.ok(user);
        } catch (Exception e) {
            e.printStackTrace();
            return ResponseEntity.status(HttpStatus.INTERNAL_SERVER_ERROR)
                    .body(Map.of("message", "Lỗi xử lý đăng nhập Google: " + (e.getMessage() != null ? e.getMessage() : "Hệ thống bận")));
        }
    }

    @PutMapping("/change-password")
    public ResponseEntity<?> changePassword(@RequestBody PasswordChangeRequest request, HttpSession session) {
        User currentUser = (User) session.getAttribute("currentUser");
        if (currentUser == null) {
            return ResponseEntity.status(HttpStatus.UNAUTHORIZED)
                    .body(Map.of("message", "Chưa đăng nhập."));
        }

        Optional<User> userOpt = userRepository.findById(currentUser.getId());
        if (userOpt.isPresent()) {
            User user = userOpt.get();
            if (!PasswordUtils.check(request.getOldPassword(), user.getPassword())) {
                return ResponseEntity.badRequest().body(Map.of("message", "Mật khẩu cũ không chính xác."));
            }
            user.setPassword(PasswordUtils.hash(request.getNewPassword()));
            userRepository.save(user);
            return ResponseEntity.ok(Map.of("message", "Đổi mật khẩu thành công."));
        }
        return ResponseEntity.status(HttpStatus.NOT_FOUND).body(Map.of("message", "Không tìm thấy người dùng."));
    }
}
