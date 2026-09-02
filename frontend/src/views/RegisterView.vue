<template>
  <div class="register-page fade-in">
    <div class="container form-container card">
      <h2>Đăng ký tài khoản</h2>
      <p class="subtitle">Trở thành thành viên của gia đình Trendify</p>

      <!-- Error banner từ Backend -->
      <div v-if="authStore.error" class="alert alert-error">
        {{ authStore.error }}
      </div>

      <form @submit.prevent="submitRegister" novalidate>
        <!-- Username -->
        <div class="form-group" :class="{ 'has-error': errors.username && touched.username }">
          <label for="username">Tên đăng nhập *</label>
          <input 
            type="text" 
            id="username" 
            v-model="userForm.username" 
            @blur="handleBlur('username')"
            @input="handleInput('username')"
            placeholder="Tên đăng nhập từ 4-20 ký tự..."
            class="form-control"
            :class="{ 
              'is-invalid': errors.username && touched.username, 
              'is-valid': !errors.username && touched.username && userForm.username && isUsernameAvailable 
            }"
          >
          <span v-if="errors.username && touched.username" class="field-error">
            ⚠ {{ errors.username }}
          </span>
          <span v-else-if="touched.username && userForm.username && isUsernameAvailable" class="field-success">
            ✓ Tên đăng nhập khả dụng
          </span>
        </div>

        <!-- Full Name -->
        <div class="form-group" :class="{ 'has-error': errors.fullName && touched.fullName }">
          <label for="fullName">Họ và tên *</label>
          <input 
            type="text" 
            id="fullName" 
            v-model="userForm.fullName" 
            @blur="handleBlur('fullName')"
            @input="handleInput('fullName')"
            placeholder="Ví dụ: Nguyễn Văn An..."
            class="form-control"
            :class="{ 
              'is-invalid': errors.fullName && touched.fullName, 
              'is-valid': !errors.fullName && touched.fullName && userForm.fullName 
            }"
          >
          <span v-if="errors.fullName && touched.fullName" class="field-error">
            ⚠ {{ errors.fullName }}
          </span>
        </div>

        <!-- Email -->
        <div class="form-group" :class="{ 'has-error': errors.email && touched.email }">
          <label for="email">Địa chỉ Email *</label>
          <input 
            type="email" 
            id="email" 
            v-model="userForm.email" 
            @blur="handleBlur('email')"
            @input="handleInput('email')"
            placeholder="ví dụ: customer@gmail.com"
            class="form-control"
            :class="{ 
              'is-invalid': errors.email && touched.email, 
              'is-valid': !errors.email && touched.email && userForm.email && isEmailAvailable 
            }"
          >
          <span v-if="errors.email && touched.email" class="field-error">
            ⚠ {{ errors.email }}
          </span>
          <span v-else-if="touched.email && userForm.email && isEmailAvailable" class="field-success">
            ✓ Email hợp lệ và khả dụng
          </span>

          <!-- Typo Suggestion -->
          <div v-if="emailTypoSuggestion" class="typo-suggestion" @click="applyEmailTypo">
            💡 Có phải bạn muốn nhập <strong>{{ emailTypoSuggestion }}</strong>? (Bấm để chọn)
          </div>
        </div>

        <!-- Password -->
        <div class="form-group" :class="{ 'has-error': errors.password && touched.password }">
          <label for="password">Mật khẩu *</label>
          <div class="pwd-input-group">
            <input 
              :type="showPassword ? 'text' : 'password'" 
              id="password" 
              v-model="userForm.password" 
              @blur="handleBlur('password')"
              @input="handleInput('password')"
              placeholder="Tối thiểu 8 ký tự..."
              class="form-control"
              :class="{ 
                'is-invalid': errors.password && touched.password, 
                'is-valid': !errors.password && touched.password && userForm.password 
              }"
            >
            <button type="button" class="pwd-toggle-btn" @click="showPassword = !showPassword" title="Ẩn/Hiện mật khẩu">
              <span v-if="showPassword">👁️</span>
              <span v-else>👁️‍🗨️</span>
            </button>
          </div>
          <span v-if="errors.password && touched.password" class="field-error">
            ⚠ {{ errors.password }}
          </span>

          <!-- Password Strength Meter -->
          <div class="pwd-strength-container" v-if="userForm.password">
            <div class="pwd-strength-bar">
              <div 
                class="pwd-strength-fill" 
                :style="{ width: pwdStrength.percent + '%', backgroundColor: pwdStrength.color }"
              ></div>
            </div>
            <div class="pwd-strength-meta">
              <span>Độ mạnh mật khẩu:</span>
              <strong :style="{ color: pwdStrength.color }">{{ pwdStrength.label }}</strong>
            </div>
          </div>

          <!-- Interactive Password Checklist -->
          <ul class="pwd-checklist" v-if="userForm.password || touched.password">
            <li class="pwd-check-item" :class="{ met: pwdCriteria.hasMinLength }">
              <span class="pwd-check-icon">{{ pwdCriteria.hasMinLength ? '✓' : '○' }}</span>
              Tối thiểu 8 ký tự
            </li>
            <li class="pwd-check-item" :class="{ met: pwdCriteria.hasUpperCase }">
              <span class="pwd-check-icon">{{ pwdCriteria.hasUpperCase ? '✓' : '○' }}</span>
              Ít nhất 1 chữ hoa (A-Z)
            </li>
            <li class="pwd-check-item" :class="{ met: pwdCriteria.hasLowerCase }">
              <span class="pwd-check-icon">{{ pwdCriteria.hasLowerCase ? '✓' : '○' }}</span>
              Ít nhất 1 chữ thường (a-z)
            </li>
            <li class="pwd-check-item" :class="{ met: pwdCriteria.hasNumber }">
              <span class="pwd-check-icon">{{ pwdCriteria.hasNumber ? '✓' : '○' }}</span>
              Ít nhất 1 chữ số (0-9)
            </li>
            <li class="pwd-check-item" :class="{ met: pwdCriteria.hasSpecialChar }">
              <span class="pwd-check-icon">{{ pwdCriteria.hasSpecialChar ? '✓' : '○' }}</span>
              Ít nhất 1 ký tự đặc biệt (!@#$...)
            </li>
          </ul>
        </div>

        <!-- Confirm Password -->
        <div class="form-group" :class="{ 'has-error': errors.confirmPassword && touched.confirmPassword }">
          <label for="confirmPassword">Xác nhận lại mật khẩu *</label>
          <div class="pwd-input-group">
            <input 
              :type="showConfirmPassword ? 'text' : 'password'" 
              id="confirmPassword" 
              v-model="userForm.confirmPassword" 
              @blur="handleBlur('confirmPassword')"
              @input="handleInput('confirmPassword')"
              placeholder="Nhập lại mật khẩu..."
              class="form-control"
              :class="{ 
                'is-invalid': errors.confirmPassword && touched.confirmPassword, 
                'is-valid': !errors.confirmPassword && touched.confirmPassword && userForm.confirmPassword 
              }"
            >
            <button type="button" class="pwd-toggle-btn" @click="showConfirmPassword = !showConfirmPassword" title="Ẩn/Hiện mật khẩu">
              <span v-if="showConfirmPassword">👁️</span>
              <span v-else>👁️‍🗨️</span>
            </button>
          </div>
          <span v-if="errors.confirmPassword && touched.confirmPassword" class="field-error">
            ⚠ {{ errors.confirmPassword }}
          </span>
          <span v-else-if="!errors.confirmPassword && touched.confirmPassword && userForm.confirmPassword" class="field-success">
            ✓ Mật khẩu xác nhận trùng khớp
          </span>
        </div>

        <!-- Phone -->
        <div class="form-group" :class="{ 'has-error': errors.phone && touched.phone }">
          <label for="phone">Số điện thoại (Không bắt buộc)</label>
          <input 
            type="tel" 
            id="phone" 
            v-model="userForm.phone" 
            @blur="handleBlur('phone')"
            @input="filterPhoneInput"
            placeholder="Ví dụ: 0987654321..."
            class="form-control"
            :class="{ 
              'is-invalid': errors.phone && touched.phone, 
              'is-valid': !errors.phone && touched.phone && userForm.phone 
            }"
          >
          <span v-if="errors.phone && touched.phone" class="field-error">
            ⚠ {{ errors.phone }}
          </span>
        </div>

        <!-- Address -->
        <div class="form-group" :class="{ 'has-error': errors.address && touched.address }">
          <label for="address">Địa chỉ nhận hàng (Không bắt buộc)</label>
          <input 
            type="text" 
            id="address" 
            v-model="userForm.address" 
            @blur="handleBlur('address')"
            @input="handleInput('address')"
            placeholder="Số nhà, tên đường, phường/xã..."
            class="form-control"
            :class="{ 
              'is-invalid': errors.address && touched.address, 
              'is-valid': !errors.address && touched.address && userForm.address 
            }"
          >
          <span v-if="errors.address && touched.address" class="field-error">
            ⚠ {{ errors.address }}
          </span>
        </div>

        <!-- Terms and Conditions Checkbox -->
        <div class="form-group terms-group" :class="{ 'has-error': errors.termsAccepted && touched.termsAccepted }">
          <label class="terms-label">
            <input 
              type="checkbox" 
              id="termsAccepted"
              v-model="userForm.termsAccepted"
              @change="handleTermsChange"
            >
            <span>Tôi đã đọc và đồng ý với <strong>Điều khoản dịch vụ</strong> & <strong>Chính sách bảo mật</strong> của Trendify *</span>
          </label>
          <span v-if="errors.termsAccepted && touched.termsAccepted" class="field-error">
            ⚠ {{ errors.termsAccepted }}
          </span>
        </div>

        <!-- Submit button -->
        <button type="submit" class="btn btn-primary register-btn" :disabled="authStore.loading">
          <span v-if="authStore.loading" class="spinner-sm"></span>
          {{ authStore.loading ? 'Đang xử lý đăng ký...' : 'Đăng Ký Tài Khoản' }}
        </button>

        <div class="divider">
          <span>hoặc</span>
        </div>

        <!-- Google Official Button Container -->
        <div id="googleBtnContainerRegister" class="google-btn-wrapper"></div>
      </form>

      <div class="form-footer">
        <p>Bạn đã có tài khoản? <router-link to="/login">Đăng nhập</router-link></p>
      </div>
    </div>
  </div>
</template>

<script>
import { reactive, ref, computed, onMounted } from 'vue';
import { useRouter } from 'vue-router';
import { useAuthStore } from '../stores/auth';
import { useCartStore } from '../stores/cart';
import {
  validateUsername,
  validateFullName,
  validateEmail,
  detectEmailTypo,
  validatePassword,
  checkPasswordCriteria,
  calculatePasswordStrength,
  validateConfirmPassword,
  validatePhone,
  validateAddress,
  scrollToFirstError
} from '../utils/validators';

export default {
  name: 'RegisterView',
  setup() {
    const router = useRouter();
    const authStore = useAuthStore();
    const cartStore = useCartStore();

    const showPassword = ref(false);
    const showConfirmPassword = ref(false);
    const isUsernameAvailable = ref(null);
    const isEmailAvailable = ref(null);
    const emailTypoSuggestion = ref(null);

    let usernameDebounceTimer = null;
    let emailDebounceTimer = null;

    const userForm = reactive({
      username: '',
      password: '',
      confirmPassword: '',
      fullName: '',
      email: '',
      phone: '',
      address: '',
      termsAccepted: false
    });

    const touched = reactive({
      username: false,
      password: false,
      confirmPassword: false,
      fullName: false,
      email: false,
      phone: false,
      address: false,
      termsAccepted: false
    });

    const errors = reactive({
      username: '',
      password: '',
      confirmPassword: '',
      fullName: '',
      email: '',
      phone: '',
      address: '',
      termsAccepted: ''
    });

    const pwdCriteria = computed(() => checkPasswordCriteria(userForm.password));
    const pwdStrength = computed(() => calculatePasswordStrength(userForm.password));

    // Validate single field
    const validateField = (field) => {
      switch (field) {
        case 'username': {
          const res = validateUsername(userForm.username);
          errors.username = res.valid ? '' : res.message;
          if (res.valid) {
            triggerUsernameAvailabilityCheck();
          } else {
            isUsernameAvailable.value = null;
          }
          break;
        }
        case 'fullName': {
          const res = validateFullName(userForm.fullName);
          errors.fullName = res.valid ? '' : res.message;
          break;
        }
        case 'email': {
          const res = validateEmail(userForm.email);
          errors.email = res.valid ? '' : res.message;
          emailTypoSuggestion.value = detectEmailTypo(userForm.email);
          if (res.valid) {
            triggerEmailAvailabilityCheck();
          } else {
            isEmailAvailable.value = null;
          }
          break;
        }
        case 'password': {
          const res = validatePassword(userForm.password, userForm.username);
          errors.password = res.valid ? '' : res.message;
          if (touched.confirmPassword && userForm.confirmPassword) {
            const confRes = validateConfirmPassword(userForm.password, userForm.confirmPassword);
            errors.confirmPassword = confRes.valid ? '' : confRes.message;
          }
          break;
        }
        case 'confirmPassword': {
          const res = validateConfirmPassword(userForm.password, userForm.confirmPassword);
          errors.confirmPassword = res.valid ? '' : res.message;
          break;
        }
        case 'phone': {
          const res = validatePhone(userForm.phone, false);
          errors.phone = res.valid ? '' : res.message;
          break;
        }
        case 'address': {
          const res = validateAddress(userForm.address, false, 6);
          errors.address = res.valid ? '' : res.message;
          break;
        }
        case 'termsAccepted': {
          errors.termsAccepted = userForm.termsAccepted ? '' : 'Vui lòng đồng ý với Điều khoản dịch vụ & Chính sách bảo mật.';
          break;
        }
      }
    };

    const handleBlur = (field) => {
      touched[field] = true;
      validateField(field);
    };

    const handleInput = (field) => {
      if (touched[field]) {
        validateField(field);
      }
    };

    const handleTermsChange = () => {
      touched.termsAccepted = true;
      validateField('termsAccepted');
    };

    const filterPhoneInput = () => {
      // Chỉ cho phép nhập số
      userForm.phone = userForm.phone.replace(/[^\d]/g, '');
      if (touched.phone) {
        validateField('phone');
      }
    };

    const applyEmailTypo = () => {
      if (emailTypoSuggestion.value) {
        userForm.email = emailTypoSuggestion.value;
        emailTypoSuggestion.value = null;
        touched.email = true;
        validateField('email');
      }
    };

    // Debounced check username
    const triggerUsernameAvailabilityCheck = () => {
      clearTimeout(usernameDebounceTimer);
      usernameDebounceTimer = setTimeout(async () => {
        if (!userForm.username || errors.username) return;
        const res = await authStore.checkUsernameAvailable(userForm.username);
        if (!res.available) {
          errors.username = res.message;
          isUsernameAvailable.value = false;
        } else {
          isUsernameAvailable.value = true;
        }
      }, 400);
    };

    // Debounced check email
    const triggerEmailAvailabilityCheck = () => {
      clearTimeout(emailDebounceTimer);
      emailDebounceTimer = setTimeout(async () => {
        if (!userForm.email || errors.email) return;
        const res = await authStore.checkEmailAvailable(userForm.email);
        if (!res.available) {
          errors.email = res.message;
          isEmailAvailable.value = false;
        } else {
          isEmailAvailable.value = true;
        }
      }, 400);
    };

    const validateAll = () => {
      Object.keys(touched).forEach(key => touched[key] = true);
      ['username', 'fullName', 'email', 'password', 'confirmPassword', 'phone', 'address', 'termsAccepted'].forEach(validateField);
      return !Object.values(errors).some(err => err !== '');
    };

    const submitRegister = async () => {
      if (!validateAll()) {
        scrollToFirstError('.form-container');
        return;
      }

      try {
        await authStore.register({
          username: userForm.username.trim(),
          password: userForm.password,
          fullName: userForm.fullName.trim(),
          email: userForm.email.trim(),
          phone: userForm.phone.trim(),
          address: userForm.address.trim()
        });
        router.push('/login');
      } catch (err) {
        scrollToFirstError('.form-container');
      }
    };

    // Google Identity integration
    const parseJwt = (token) => {
      try {
        const base64Url = token.split('.')[1];
        const base64 = base64Url.replace(/-/g, '+').replace(/_/g, '/');
        const jsonPayload = decodeURIComponent(atob(base64).split('').map(function(c) {
            return '%' + ('00' + c.charCodeAt(0).toString(16)).slice(-2);
        }).join(''));
        return JSON.parse(jsonPayload);
      } catch (e) {
        return null;
      }
    };

    const handleGoogleCallback = async (response) => {
      if (response && response.credential) {
        const payload = parseJwt(response.credential);
        if (payload && payload.email) {
          try {
            await authStore.loginWithGoogle({
              email: payload.email,
              name: payload.name || payload.given_name || payload.email.split('@')[0],
              googleId: payload.sub,
              picture: payload.picture
            });

            await cartStore.mergeCartOnLogin();
            router.push('/');
          } catch (err) {
            console.error('Google Auth Failed:', err);
          }
        }
      }
    };

    const initGoogleIdentityServices = () => {
      if (window.google && window.google.accounts) {
        try {
          window.google.accounts.id.initialize({
            client_id: "1015384596618-skcldocksf813176h5ol3gpg9t40udav.apps.googleusercontent.com",
            callback: handleGoogleCallback
          });

          const btnContainer = document.getElementById("googleBtnContainerRegister");
          if (btnContainer) {
            window.google.accounts.id.renderButton(
              btnContainer,
              { theme: "outline", size: "large", width: "100%", text: "signup_with" }
            );
          }
        } catch (err) {
          console.warn('Google Identity initialization skipped:', err);
        }
      }
    };

    onMounted(() => {
      authStore.clearMessages();
      setTimeout(initGoogleIdentityServices, 500);
    });

    return {
      authStore,
      userForm,
      touched,
      errors,
      showPassword,
      showConfirmPassword,
      isUsernameAvailable,
      isEmailAvailable,
      emailTypoSuggestion,
      pwdCriteria,
      pwdStrength,
      handleBlur,
      handleInput,
      handleTermsChange,
      filterPhoneInput,
      applyEmailTypo,
      submitRegister
    };
  }
};
</script>

<style scoped>
.register-page {
  padding: 50px 0;
  display: flex;
  justify-content: center;
  align-items: center;
}

.form-container {
  max-width: 520px;
  width: 100%;
}

.form-container h2 {
  font-size: 28px;
  margin-bottom: 8px;
  text-align: center;
}

.subtitle {
  text-align: center;
  color: var(--gray);
  font-size: 14px;
  margin-bottom: 25px;
}

.terms-group {
  margin: 15px 0;
}

.terms-label {
  display: flex;
  align-items: flex-start;
  gap: 10px;
  font-size: 13px;
  color: #4a5568;
  cursor: pointer;
  line-height: 1.5;
}

.terms-label input[type="checkbox"] {
  margin-top: 3px;
  cursor: pointer;
}

.register-btn {
  width: 100%;
  margin-top: 15px;
  padding: 14px;
  font-weight: 600;
  display: flex;
  align-items: center;
  justify-content: center;
  gap: 8px;
}

.spinner-sm {
  width: 16px;
  height: 16px;
  border: 2px solid rgba(255, 255, 255, 0.3);
  border-top-color: #ffffff;
  border-radius: 50%;
  animation: spin 0.6s linear infinite;
}

@keyframes spin {
  to { transform: rotate(360deg); }
}

.divider {
  display: flex;
  align-items: center;
  text-align: center;
  margin: 20px 0;
}

.divider::before,
.divider::after {
  content: '';
  flex: 1;
  border-bottom: 1px solid #e0e0e0;
}

.divider span {
  padding: 0 12px;
  color: #777;
  font-size: 13px;
  text-transform: uppercase;
}

.google-btn-wrapper {
  margin-bottom: 12px;
  width: 100%;
  display: flex;
  justify-content: center;
}

.form-footer {
  text-align: center;
  margin-top: 24px;
  font-size: 14px;
}

.form-footer a {
  color: var(--primary);
  font-weight: 700;
}
</style>
