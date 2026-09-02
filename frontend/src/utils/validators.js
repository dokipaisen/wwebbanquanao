/**
 * Trendify Central Validation Utility
 * Module kiểm tra và chuẩn hóa dữ liệu toàn diện cho toàn bộ hệ thống
 */

// Regex kiểm tra username: 4-20 ký tự, bắt đầu bằng chữ hoặc số, chỉ gồm chữ không dấu, số và gạch dưới
export const USERNAME_REGEX = /^[a-zA-Z0-9][a-zA-Z0-9_]{3,19}$/;

// Regex kiểm tra email chuẩn RFC 5322 cơ bản
export const EMAIL_REGEX = /^[a-zA-Z0-9._%+-]+@[a-zA-Z0-9.-]+\.[a-zA-Z]{2,}$/;

// Regex kiểm tra số điện thoại di động Việt Nam (10 số, đầu 03, 05, 07, 08, 09)
export const VN_PHONE_REGEX = /^(03|05|07|08|09)\d{8}$/;

// Danh sách các tên miền email phổ biến để phát hiện typo
const COMMON_EMAIL_DOMAINS = {
  'gmai.com': 'gmail.com',
  'gamil.com': 'gmail.com',
  'gnail.com': 'gmail.com',
  'gmial.com': 'gmail.com',
  'gmaill.com': 'gmail.com',
  'yaho.com': 'yahoo.com',
  'yahooo.com': 'yahoo.com',
  'hotmai.com': 'hotmail.com',
  'outlok.com': 'outlook.com',
  'iclod.com': 'icloud.com'
};

/**
 * Kiểm tra tên đăng nhập (Username)
 */
export function validateUsername(username) {
  if (!username || !username.trim()) {
    return { valid: false, message: 'Tên đăng nhập không được để trống.' };
  }
  const clean = username.trim();
  if (clean.length < 4 || clean.length > 20) {
    return { valid: false, message: 'Tên đăng nhập phải từ 4 đến 20 ký tự.' };
  }
  if (/\s/.test(clean)) {
    return { valid: false, message: 'Tên đăng nhập không được chứa khoảng trắng.' };
  }
  if (!/^[a-zA-Z0-9]/.test(clean)) {
    return { valid: false, message: 'Tên đăng nhập phải bắt đầu bằng chữ cái hoặc chữ số.' };
  }
  if (!USERNAME_REGEX.test(clean)) {
    return { valid: false, message: 'Chỉ chấp nhận chữ cái không dấu, số và dấu gạch dưới (_).' };
  }
  return { valid: true, message: '' };
}

/**
 * Kiểm tra họ và tên
 */
export function validateFullName(name) {
  if (!name || !name.trim()) {
    return { valid: false, message: 'Họ và tên không được để trống.' };
  }
  const clean = name.trim().replace(/\s+/g, ' ');
  if (clean.length < 2) {
    return { valid: false, message: 'Họ và tên quá ngắn (tối thiểu 2 ký tự).' };
  }
  if (clean.length > 50) {
    return { valid: false, message: 'Họ và tên không được vượt quá 50 ký tự.' };
  }
  // Cho phép chữ cái tiếng Việt có dấu và khoảng trắng, không cho phép số và ký tự đặc biệt
  const nameRegex = /^[a-zA-ZÀÁÂÃÈÉÊÌÍÒÓÔÕÙÚĂĐĨŨƠàáâãèéêìíòóôõùúăđĩũơƯĂẠẢẤẦẨẪẬẮẰẲẴẶẸẺẼỀỀỂưăạảấầẩẫậắằẳẵặẹẻẽềềểỄỆỈỊỌỎỐỒỔỖỘỚỜỞỠỢỤỦỨỪễệỉịọỏốồổỗộớờởỡợụủứừỬỮỰỲỴÝỶỸửữựỳỵỷỹ\s]+$/;
  if (!nameRegex.test(clean)) {
    return { valid: false, message: 'Họ và tên chỉ được chứa chữ cái, không chứa số hoặc ký tự lạ.' };
  }
  return { valid: true, message: '' };
}

/**
 * Kiểm tra địa chỉ Email
 */
export function validateEmail(email) {
  if (!email || !email.trim()) {
    return { valid: false, message: 'Địa chỉ email không được để trống.' };
  }
  const clean = email.trim();
  if (clean.length > 100) {
    return { valid: false, message: 'Email quá dài (tối đa 100 ký tự).' };
  }
  if (!EMAIL_REGEX.test(clean)) {
    return { valid: false, message: 'Định dạng email không hợp lệ (Ví dụ: name@gmail.com).' };
  }
  return { valid: true, message: '' };
}

/**
 * Gợi ý sửa lỗi chính tả tên miền email (Typo Suggestion)
 */
export function detectEmailTypo(email) {
  if (!email || !email.includes('@')) return null;
  const parts = email.trim().split('@');
  if (parts.length === 2) {
    const domain = parts[1].toLowerCase();
    if (COMMON_EMAIL_DOMAINS[domain]) {
      return `${parts[0]}@${COMMON_EMAIL_DOMAINS[domain]}`;
    }
  }
  return null;
}

/**
 * Kiểm tra 5 tiêu chí chi tiết của mật khẩu
 */
export function checkPasswordCriteria(password) {
  const pwd = password || '';
  return {
    hasMinLength: pwd.length >= 8,
    hasUpperCase: /[A-Z]/.test(pwd),
    hasLowerCase: /[a-z]/.test(pwd),
    hasNumber: /[0-9]/.test(pwd),
    hasSpecialChar: /[!@#$%^&*()_+\-=\[\]{}|;:,.<>?]/.test(pwd)
  };
}

/**
 * Tính toán độ mạnh mật khẩu (Score 0 -> 4)
 */
export function calculatePasswordStrength(password) {
  if (!password) {
    return { score: 0, level: 'none', label: 'Chưa nhập', percent: 0, color: '#e0e0e0' };
  }

  const criteria = checkPasswordCriteria(password);
  let score = 0;
  if (criteria.hasMinLength) score++;
  if (criteria.hasUpperCase) score++;
  if (criteria.hasLowerCase) score++;
  if (criteria.hasNumber) score++;
  if (criteria.hasSpecialChar) score++;

  if (password.length >= 12 && score >= 4) score = 5;

  if (score <= 2) {
    return { score: 1, level: 'weak', label: 'Yếu', percent: 25, color: '#e53e3e' };
  } else if (score === 3) {
    return { score: 2, level: 'medium', label: 'Trung bình', percent: 50, color: '#dd6b20' };
  } else if (score === 4) {
    return { score: 3, level: 'good', label: 'Khá mạnh', percent: 75, color: '#d69e2e' };
  } else {
    return { score: 4, level: 'strong', label: 'Rất mạnh', percent: 100, color: '#38a169' };
  }
}

/**
 * Kiểm tra mật khẩu chung
 */
export function validatePassword(password, username = '') {
  if (!password) {
    return { valid: false, message: 'Mật khẩu không được để trống.' };
  }
  if (password.length < 8) {
    return { valid: false, message: 'Mật khẩu phải có tối thiểu 8 ký tự.' };
  }
  if (password.length > 100) {
    return { valid: false, message: 'Mật khẩu không được vượt quá 100 ký tự.' };
  }
  if (username && password.toLowerCase() === username.toLowerCase()) {
    return { valid: false, message: 'Mật khẩu không được trùng với tên đăng nhập.' };
  }
  const commonWeak = ['12345678', 'password', '123456789', 'admin123', 'qwertyuiop'];
  if (commonWeak.includes(password.toLowerCase())) {
    return { valid: false, message: 'Mật khẩu này quá đơn giản và dễ đoán, vui lòng chọn mật khẩu khác.' };
  }
  return { valid: true, message: '' };
}

/**
 * Kiểm tra khớp mật khẩu xác nhận
 */
export function validateConfirmPassword(password, confirmPassword) {
  if (!confirmPassword) {
    return { valid: false, message: 'Vui lòng nhập lại mật khẩu xác nhận.' };
  }
  if (password !== confirmPassword) {
    return { valid: false, message: 'Mật khẩu xác nhận không trùng khớp.' };
  }
  return { valid: true, message: '' };
}

/**
 * Kiểm tra số điện thoại (Việt Nam)
 */
export function validatePhone(phone, required = false) {
  if (!phone || !phone.trim()) {
    if (required) {
      return { valid: false, message: 'Số điện thoại không được để trống.' };
    }
    return { valid: true, message: '' };
  }
  const clean = phone.trim().replace(/[\s.-]/g, '');
  if (!/^\d+$/.test(clean)) {
    return { valid: false, message: 'Số điện thoại chỉ được chứa ký tự số.' };
  }
  if (clean.length !== 10) {
    return { valid: false, message: 'Số điện thoại phải gồm đúng 10 chữ số (Ví dụ: 0987654321).' };
  }
  if (!VN_PHONE_REGEX.test(clean)) {
    return { valid: false, message: 'Đầu số không hợp lệ (Phải bắt đầu bằng 03, 05, 07, 08 hoặc 09).' };
  }
  return { valid: true, message: '' };
}

/**
 * Kiểm tra địa chỉ
 */
export function validateAddress(address, required = false, minLength = 6) {
  if (!address || !address.trim()) {
    if (required) {
      return { valid: false, message: 'Địa chỉ không được để trống.' };
    }
    return { valid: true, message: '' };
  }
  const clean = address.trim();
  if (clean.length < minLength) {
    return { valid: false, message: `Địa chỉ quá ngắn (Cần tối thiểu ${minLength} ký tự cụ thể).` };
  }
  if (clean.length > 255) {
    return { valid: false, message: 'Địa chỉ không được vượt quá 255 ký tự.' };
  }
  return { valid: true, message: '' };
}

/**
 * Kiểm tra giá bán & giá gốc
 */
export function validatePrice(price, originalPrice = null) {
  if (price === null || price === undefined || price === '') {
    return { valid: false, message: 'Giá bán không được để trống.' };
  }
  const p = Number(price);
  if (isNaN(p) || p <= 0) {
    return { valid: false, message: 'Giá bán phải là số dương lớn hơn 0 VND.' };
  }
  if (originalPrice !== null && originalPrice !== undefined && originalPrice !== '') {
    const op = Number(originalPrice);
    if (!isNaN(op) && op > 0 && op < p) {
      return { valid: false, message: 'Giá gốc không được nhỏ hơn giá bán khuyến mãi.' };
    }
  }
  return { valid: true, message: '' };
}

/**
 * Kiểm tra khoảng giá lọc sản phẩm (Shop filter)
 */
export function validatePriceRange(minPrice, maxPrice) {
  const min = minPrice ? Number(minPrice) : null;
  const max = maxPrice ? Number(maxPrice) : null;

  if (min !== null && min < 0) {
    return { valid: false, message: 'Giá bắt đầu không được là số âm.' };
  }
  if (max !== null && max < 0) {
    return { valid: false, message: 'Giá kết thúc không được là số âm.' };
  }
  if (min !== null && max !== null && min > max) {
    return { valid: false, message: 'Khoảng giá không hợp lệ: Giá "Từ" không thể lớn hơn giá "Đến".' };
  }
  return { valid: true, message: '' };
}

/**
 * Kiểm tra số lượng mua / tồn kho
 */
export function validateQuantity(qty, stock = 999) {
  const q = Number(qty);
  if (isNaN(q) || !Number.isInteger(q) || q < 1) {
    return { valid: false, message: 'Số lượng phải là số nguyên dương lớn hơn hoặc bằng 1.' };
  }
  if (q > stock) {
    return { valid: false, message: `Rất tiếc, kho chỉ còn tối đa ${stock} sản phẩm.` };
  }
  return { valid: true, message: '' };
}

/**
 * Kiểm tra nội dung đánh giá sản phẩm (Review)
 */
export function validateReview(rating, comment) {
  const r = Number(rating);
  if (isNaN(r) || r < 1 || r > 5) {
    return { valid: false, message: 'Vui lòng chọn số sao đánh giá (1 đến 5 sao).' };
  }
  if (!comment || !comment.trim()) {
    return { valid: false, message: 'Vui lòng viết đôi lời nhận xét về sản phẩm.' };
  }
  const cleanComment = comment.trim();
  if (cleanComment.length < 10) {
    return { valid: false, message: 'Nhận xét quá ngắn (Tối thiểu 10 ký tự để chia sẻ trải nghiệm hữu ích).' };
  }
  if (cleanComment.length > 500) {
    return { valid: false, message: 'Nhận xét không được vượt quá 500 ký tự.' };
  }
  return { valid: true, message: '' };
}

/**
 * Kiểm tra dữ liệu khuyến mãi (Promotion Voucher)
 */
export function validatePromotion(promo) {
  if (!promo.code || !promo.code.trim()) {
    return { valid: false, message: 'Mã voucher không được để trống.' };
  }
  const code = promo.code.trim().toUpperCase();
  if (!/^[A-Z0-9_-]{3,20}$/.test(code)) {
    return { valid: false, message: 'Mã voucher chỉ gồm chữ in hoa, số, dấu gạch nối, độ dài 3-20 ký tự.' };
  }
  if (!promo.discountType || !['PERCENTAGE', 'FIXED_AMOUNT'].includes(promo.discountType)) {
    return { valid: false, message: 'Vui lòng chọn loại giảm giá hợp lệ.' };
  }
  const val = Number(promo.discountValue);
  if (isNaN(val) || val <= 0) {
    return { valid: false, message: 'Giá trị giảm giá phải lớn hơn 0.' };
  }
  if (promo.discountType === 'PERCENTAGE' && (val < 1 || val > 100)) {
    return { valid: false, message: 'Phần trăm giảm giá phải từ 1% đến 100%.' };
  }
  if (promo.minOrderValue !== undefined && promo.minOrderValue !== null) {
    if (Number(promo.minOrderValue) < 0) {
      return { valid: false, message: 'Đơn hàng tối thiểu không được là số âm.' };
    }
  }
  if (promo.startDate && promo.endDate) {
    const start = new Date(promo.startDate).getTime();
    const end = new Date(promo.endDate).getTime();
    if (end <= start) {
      return { valid: false, message: 'Ngày kết thúc phải diễn ra sau ngày bắt đầu hiệu lực.' };
    }
  }
  return { valid: true, message: '' };
}

/**
 * Kiểm tra file hình ảnh upload
 */
export function validateImageFile(file, maxMb = 5) {
  if (!file) {
    return { valid: false, message: 'Chưa chọn tệp hình ảnh.' };
  }
  const allowedExtensions = ['image/jpeg', 'image/png', 'image/webp', 'image/jpg'];
  if (!allowedExtensions.includes(file.type.toLowerCase())) {
    return { valid: false, message: 'Định dạng tệp không hợp lệ. Chỉ chấp nhận ảnh JPG, PNG hoặc WEBP.' };
  }
  const maxBytes = maxMb * 1024 * 1024;
  if (file.size > maxBytes) {
    return { valid: false, message: `Kích thước tệp quá lớn (${(file.size / (1024 * 1024)).toFixed(1)}MB). Vui lòng chọn ảnh nhỏ hơn ${maxMb}MB.` };
  }
  return { valid: true, message: '' };
}

/**
 * Kiểm tra tin nhắn chat
 */
export function validateChatMessage(msg, maxLength = 500) {
  if (!msg || !msg.trim()) {
    return { valid: false, message: 'Tin nhắn không được để trống.' };
  }
  if (msg.trim().length > maxLength) {
    return { valid: false, message: `Tin nhắn quá dài (Tối đa ${maxLength} ký tự).` };
  }
  return { valid: true, message: '' };
}

/**
 * Cuộn trang mượt mà và focus vào ô lỗi đầu tiên
 */
export function scrollToFirstError(containerSelector = null) {
  setTimeout(() => {
    const parent = containerSelector ? document.querySelector(containerSelector) : document;
    if (!parent) return;
    const firstInvalid = parent.querySelector('.is-invalid, .has-error input, .has-error select, .has-error textarea');
    if (firstInvalid) {
      firstInvalid.scrollIntoView({ behavior: 'smooth', block: 'center' });
      firstInvalid.focus();
      // Kích hoạt animation rung
      firstInvalid.classList.remove('form-shake');
      void firstInvalid.offsetWidth; // Force reflow
      firstInvalid.classList.add('form-shake');
    }
  }, 50);
}

/**
 * Kiểm tra mã Voucher (Code)
 */
export function validateVoucherCode(code) {
  if (!code || !code.trim()) {
    return { valid: false, message: 'Vui lòng nhập mã giảm giá.' };
  }
  const clean = code.trim().toUpperCase();
  if (clean.length < 3 || clean.length > 20) {
    return { valid: false, message: 'Mã giảm giá phải từ 3 đến 20 ký tự.' };
  }
  if (!/^[A-Z0-9_-]+$/.test(clean)) {
    return { valid: false, message: 'Mã giảm giá chỉ được gồm chữ cái in hoa, số và gạch nối.' };
  }
  return { valid: true, message: '' };
}

/**
 * Kiểm tra nội dung nhận xét đánh giá sản phẩm
 */
export function validateReviewComment(comment) {
  if (!comment || !comment.trim()) {
    return { valid: false, message: 'Vui lòng nhập nội dung đánh giá.' };
  }
  const clean = comment.trim();
  if (clean.length < 10) {
    return { valid: false, message: 'Nội dung nhận xét tối thiểu 10 ký tự.' };
  }
  if (clean.length > 500) {
    return { valid: false, message: 'Nội dung nhận xét không được vượt quá 500 ký tự.' };
  }
  return { valid: true, message: '' };
}

/**
 * Kiểm tra tên sản phẩm
 */
export function validateProductName(name) {
  if (!name || !name.trim()) {
    return { valid: false, message: 'Tên sản phẩm không được để trống.' };
  }
  const clean = name.trim();
  if (clean.length < 3 || clean.length > 150) {
    return { valid: false, message: 'Tên sản phẩm phải từ 3 đến 150 ký tự.' };
  }
  return { valid: true, message: '' };
}

/**
 * Kiểm tra giá bán sản phẩm
 */
export function validateProductPrice(price) {
  if (price === null || price === undefined || price === '') {
    return { valid: false, message: 'Giá bán không được để trống.' };
  }
  const p = Number(price);
  if (isNaN(p) || p <= 0) {
    return { valid: false, message: 'Giá bán phải là số dương lớn hơn 0 VND.' };
  }
  return { valid: true, message: '' };
}

/**
 * Kiểm tra giá gốc sản phẩm
 */
export function validateOriginalPrice(originalPrice, price) {
  if (originalPrice === null || originalPrice === undefined || originalPrice === '') {
    return { valid: true, message: '' };
  }
  const op = Number(originalPrice);
  if (isNaN(op) || op < 0) {
    return { valid: false, message: 'Giá gốc không được là số âm.' };
  }
  if (price !== null && price !== undefined && price !== '') {
    const p = Number(price);
    if (!isNaN(p) && op > 0 && op < p) {
      return { valid: false, message: 'Giá gốc không được nhỏ hơn giá bán khuyến mãi.' };
    }
  }
  return { valid: true, message: '' };
}

/**
 * Kiểm tra tên danh mục
 */
export function validateCategoryName(name) {
  if (!name || !name.trim()) {
    return { valid: false, message: 'Tên danh mục không được để trống.' };
  }
  const clean = name.trim();
  if (clean.length < 2 || clean.length > 50) {
    return { valid: false, message: 'Tên danh mục phải từ 2 đến 50 ký tự.' };
  }
  return { valid: true, message: '' };
}

/**
 * Kiểm tra tiêu đề banner
 */
export function validateBannerTitle(title) {
  if (!title || !title.trim()) {
    return { valid: false, message: 'Tiêu đề banner không được để trống.' };
  }
  const clean = title.trim();
  if (clean.length < 3 || clean.length > 150) {
    return { valid: false, message: 'Tiêu đề banner phải từ 3 đến 150 ký tự.' };
  }
  return { valid: true, message: '' };
}
