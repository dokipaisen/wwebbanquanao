<template>
  <div class="login-page fade-in">
    <div class="container form-container card">
      <h2>Đăng nhập tài khoản</h2>
      <p class="subtitle">Chào mừng bạn quay lại với Trendify</p>

      <!-- Success / Info Message -->
      <div v-if="successMessage" class="alert alert-success">
        {{ successMessage }}
      </div>

      <!-- Error banner -->
      <div v-if="authStore.error" class="alert alert-error">
        {{ authStore.error }}
      </div>

      <form @submit.prevent="submitLogin" novalidate>
        <div class="form-group" :class="{ 'has-error': loginErrors.username }">
          <label for="username">Tên đăng nhập</label>
          <input 
            type="text" 
            id="username" 
            v-model="username" 
            @input="loginErrors.username = ''"
            placeholder="Tên đăng nhập của bạn..."
            class="form-control"
            :class="{ 'is-invalid': loginErrors.username }"
          >
          <span v-if="loginErrors.username" class="field-error">⚠ {{ loginErrors.username }}</span>
        </div>

        <div class="form-group" :class="{ 'has-error': loginErrors.password }">
          <div class="label-row">
            <label for="password">Mật khẩu</label>
            <a href="#" @click.prevent="openForgotModal" class="forgot-link">Quên mật khẩu?</a>
          </div>
          <div class="pwd-input-group">
            <input 
              :type="showLoginPassword ? 'text' : 'password'" 
              id="password" 
              v-model="password" 
              @input="loginErrors.password = ''"
              placeholder="Mật khẩu..."
              class="form-control"
              :class="{ 'is-invalid': loginErrors.password }"
            >
            <button type="button" class="pwd-toggle-btn" @click="showLoginPassword = !showLoginPassword" title="Ẩn/Hiện mật khẩu">
              <span v-if="showLoginPassword">👁️</span>
              <span v-else>👁️‍🗨️</span>
            </button>
          </div>
          <span v-if="loginErrors.password" class="field-error">⚠ {{ loginErrors.password }}</span>
        </div>

        <button type="submit" class="btn btn-primary login-btn" :disabled="authStore.loading">
          {{ authStore.loading ? 'Đang xử lý...' : 'Đăng Nhập' }}
        </button>

        <div class="divider">
          <span>hoặc</span>
        </div>

        <!-- Google Identity Services Official Button Container -->
        <div id="googleBtnContainer" class="google-btn-wrapper"></div>
      </form>

      <div class="form-footer">
        <p>Bạn chưa có tài khoản? <router-link to="/register">Đăng ký ngay</router-link></p>
      </div>
    </div>

    <!-- Modal Đổi / Quên Mật Khẩu -->
    <div v-if="showForgotModal" class="modal-overlay" @click.self="closeForgotModal">
      <div class="modal-card card">
        <div class="modal-header">
          <h3>Đặt lại mật khẩu</h3>
          <button class="close-btn" @click="closeForgotModal">&times;</button>
        </div>

        <!-- Alert trong Modal -->
        <div v-if="forgotError" class="alert alert-error">
          {{ forgotError }}
        </div>
        <div v-if="forgotSuccess" class="alert alert-success">
          {{ forgotSuccess }}
        </div>

        <form @submit.prevent="handleResetPassword">
          <p class="modal-desc">Nhập thông tin tài khoản và mật khẩu mới để đặt lại.</p>
          
          <div class="form-group">
            <label>Tên đăng nhập hoặc Email</label>
            <input 
              type="text" 
              v-model="forgotIdentifier" 
              required 
              placeholder="Nhập email hoặc tên đăng nhập..."
              class="form-control"
            >
          </div>

          <div class="form-group">
            <label>Mật khẩu cũ (Không bắt buộc)</label>
            <input 
              type="password" 
              v-model="forgotOldPassword" 
              placeholder="Nhập mật khẩu cũ nếu có..."
              class="form-control"
            >
          </div>

          <div class="form-group">
            <label>Mật khẩu mới (Tối thiểu 8 ký tự) *</label>
            <div class="pwd-input-group">
              <input 
                :type="showForgotNewPassword ? 'text' : 'password'" 
                v-model="forgotNewPassword" 
                placeholder="Nhập mật khẩu mới..."
                class="form-control"
              >
              <button type="button" class="pwd-toggle-btn" @click="showForgotNewPassword = !showForgotNewPassword" title="Ẩn/Hiện mật khẩu">
                <span v-if="showForgotNewPassword">👁️</span>
                <span v-else>👁️‍🗨️</span>
              </button>
            </div>
            <!-- Strength meter -->
            <div class="pwd-strength-container" v-if="forgotNewPassword">
              <div class="pwd-strength-bar">
                <div 
                  class="pwd-strength-fill" 
                  :style="{ width: forgotNewPwdStrength.percent + '%', backgroundColor: forgotNewPwdStrength.color }"
                ></div>
              </div>
              <div class="pwd-strength-meta">
                <span>Độ mạnh mật khẩu:</span>
                <strong :style="{ color: forgotNewPwdStrength.color }">{{ forgotNewPwdStrength.label }}</strong>
              </div>
            </div>
          </div>

          <div class="modal-actions">
            <button type="button" class="btn btn-secondary" @click="closeForgotModal">Hủy</button>
            <button type="submit" class="btn btn-primary" :disabled="forgotLoading">
              {{ forgotLoading ? 'Đang xử lý...' : 'Xác nhận đặt lại mật khẩu' }}
            </button>
          </div>
        </form>
      </div>
    </div>
  </div>
</template>

<script>
import { ref, reactive, computed, onMounted } from 'vue';
import { useRouter, useRoute } from 'vue-router';
import { useAuthStore } from '../stores/auth';
import { useCartStore } from '../stores/cart';
import { calculatePasswordStrength, scrollToFirstError } from '../utils/validators';
import axios from 'axios';

export default {
  name: 'LoginView',
  setup() {
    const router = useRouter();
    const route = useRoute();
    const authStore = useAuthStore();
    const cartStore = useCartStore();

    const username = ref('');
    const password = ref('');
    const successMessage = ref('');

    const showLoginPassword = ref(false);
    const showForgotNewPassword = ref(false);
    const loginErrors = reactive({
      username: '',
      password: ''
    });

    // Modal state
    const showForgotModal = ref(false);
    const forgotIdentifier = ref('');
    const forgotOldPassword = ref('');
    const forgotNewPassword = ref('');
    const forgotLoading = ref(false);
    const forgotError = ref('');
    const forgotSuccess = ref('');

    const forgotNewPwdStrength = computed(() => calculatePasswordStrength(forgotNewPassword.value));

    const openForgotModal = () => {
      showForgotModal.value = true;
      forgotIdentifier.value = username.value || '';
      forgotOldPassword.value = '';
      forgotNewPassword.value = '';
      forgotError.value = '';
      forgotSuccess.value = '';
    };

    const closeForgotModal = () => {
      showForgotModal.value = false;
    };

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
            const user = await authStore.loginWithGoogle({
              email: payload.email,
              name: payload.name || payload.given_name || payload.email.split('@')[0],
              googleId: payload.sub,
              picture: payload.picture
            });

            await cartStore.mergeCartOnLogin();

            const redirectPath = route.query.redirect;
            if (redirectPath) {
              router.push(redirectPath);
            } else {
              if (user.role === 'ADMIN' || user.role === 'EMPLOYEE') {
                router.push('/admin');
              } else {
                router.push('/');
              }
            }
          } catch (err) {
            console.error('Google Auth Failed:', err);
            authStore.error = err.response?.data?.message || err.message || 'Đăng nhập bằng Google thất bại.';
          }
        }
      }
    };

    const handleGoogleLoginFallback = async () => {
      try {
        let email = prompt('Nhập Email Google của bạn (Ví dụ: user@gmail.com):');
        if (!email || !email.trim()) return;
        email = email.trim();
        const name = email.split('@')[0];

        const user = await authStore.loginWithGoogle({
          email: email,
          name: name,
          googleId: 'GOOGLE_' + Date.now()
        });

        await cartStore.mergeCartOnLogin();

        const redirectPath = route.query.redirect;
        if (redirectPath) {
          router.push(redirectPath);
        } else {
          if (user.role === 'ADMIN' || user.role === 'EMPLOYEE') {
            router.push('/admin');
          } else {
            router.push('/');
          }
        }
      } catch (err) {
        // Handled by store
      }
    };

    const initGoogleIdentityServices = () => {
      if (window.google && window.google.accounts) {
        try {
          window.google.accounts.id.initialize({
            client_id: "1015384596618-skcldocksf813176h5ol3gpg9t40udav.apps.googleusercontent.com",
            callback: handleGoogleCallback
          });

          const btnContainer = document.getElementById("googleBtnContainer");
          if (btnContainer) {
            window.google.accounts.id.renderButton(
              btnContainer,
              { theme: "outline", size: "large", width: "100%", text: "signin_with" }
            );
          }
        } catch (err) {
          console.warn('Google Identity initialization skipped:', err);
        }
      }
    };

    const handleResetPassword = async () => {
      forgotError.value = '';
      forgotSuccess.value = '';

      if (!forgotIdentifier.value || !forgotIdentifier.value.trim()) {
        forgotError.value = 'Vui lòng nhập Tên đăng nhập hoặc Email.';
        return;
      }
      if (!forgotNewPassword.value || forgotNewPassword.value.length < 8) {
        forgotError.value = 'Mật khẩu mới phải có tối thiểu 8 ký tự.';
        return;
      }

      forgotLoading.value = true;
      try {
        const res = await axios.post('/api/auth/forgot-password/reset', {
          identifier: forgotIdentifier.value.trim(),
          oldPassword: forgotOldPassword.value ? forgotOldPassword.value.trim() : null,
          newPassword: forgotNewPassword.value
        });
        
        successMessage.value = res.data.message || 'Đặt lại mật khẩu thành công! Vui lòng đăng nhập.';
        username.value = forgotIdentifier.value.trim();
        password.value = '';
        closeForgotModal();
      } catch (err) {
        forgotError.value = err.response?.data?.message || 'Có lỗi xảy ra khi đặt lại mật khẩu.';
      } finally {
        forgotLoading.value = false;
      }
    };

    const submitLogin = async () => {
      loginErrors.username = '';
      loginErrors.password = '';
      let hasError = false;

      if (!username.value || !username.value.trim()) {
        loginErrors.username = 'Vui lòng nhập tên đăng nhập.';
        hasError = true;
      }
      if (!password.value) {
        loginErrors.password = 'Vui lòng nhập mật khẩu.';
        hasError = true;
      }
      if (hasError) {
        scrollToFirstError('.login-page .form-container');
        return;
      }

      try {
        const user = await authStore.login(username.value.trim(), password.value);
        
        // Merge guest cart items into user's cart in db
        await cartStore.mergeCartOnLogin();

        // Redirect based on roles or query redirect
        const redirectPath = route.query.redirect;
        if (redirectPath) {
          router.push(redirectPath);
        } else {
          if (user.role === 'ADMIN' || user.role === 'EMPLOYEE') {
            router.push('/admin');
          } else {
            router.push('/');
          }
        }
      } catch (err) {
        // Handled by store
      }
    };

    onMounted(() => {
      authStore.clearMessages();
      // Try init Google GIS after script loaded
      setTimeout(initGoogleIdentityServices, 500);
    });

    return {
      authStore,
      username,
      password,
      loginErrors,
      showLoginPassword,
      showForgotNewPassword,
      forgotNewPwdStrength,
      successMessage,
      submitLogin,
      handleGoogleLoginFallback,
      // Forgot password modal
      showForgotModal,
      forgotIdentifier,
      forgotOldPassword,
      forgotNewPassword,
      forgotLoading,
      forgotError,
      forgotSuccess,
      openForgotModal,
      closeForgotModal,
      handleResetPassword
    };
  }
};
</script>

<style scoped>
.login-page {
  padding: 80px 0;
  display: flex;
  justify-content: center;
  align-items: center;
}

.form-container {
  max-width: 450px;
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
  margin-bottom: 30px;
}

.label-row {
  display: flex;
  justify-content: space-between;
  align-items: center;
  margin-bottom: 6px;
}

.forgot-link {
  font-size: 13px;
  color: var(--primary);
  text-decoration: none;
  font-weight: 500;
}

.forgot-link:hover {
  text-decoration: underline;
}

.login-btn {
  width: 100%;
  margin-top: 15px;
  padding: 14px;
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

.btn-google {
  width: 100%;
  padding: 12px;
  background-color: #ffffff;
  color: #333333;
  border: 1px solid #dadce0;
  border-radius: 6px;
  font-weight: 600;
  display: flex;
  align-items: center;
  justify-content: center;
  gap: 10px;
  cursor: pointer;
  transition: background-color 0.2s, box-shadow 0.2s;
}

.btn-google:hover {
  background-color: #f8f9fa;
  box-shadow: 0 1px 3px rgba(60,64,67,0.3);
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

/* Modal Styling */
.modal-overlay {
  position: fixed;
  top: 0;
  left: 0;
  right: 0;
  bottom: 0;
  background: rgba(0, 0, 0, 0.5);
  display: flex;
  align-items: center;
  justify-content: center;
  z-index: 1000;
  padding: 20px;
}

.modal-card {
  max-width: 440px;
  width: 100%;
  background: #fff;
  border-radius: 12px;
  padding: 24px;
  box-shadow: 0 10px 25px rgba(0, 0, 0, 0.2);
}

.modal-header {
  display: flex;
  justify-content: space-between;
  align-items: center;
  margin-bottom: 16px;
}

.modal-header h3 {
  font-size: 20px;
  margin: 0;
}

.close-btn {
  background: none;
  border: none;
  font-size: 24px;
  cursor: pointer;
  color: var(--gray);
}

.modal-desc {
  font-size: 14px;
  color: #555;
  margin-bottom: 16px;
}

.modal-actions {
  display: flex;
  justify-content: flex-end;
  gap: 12px;
  margin-top: 20px;
}

.alert-success {
  background-color: #d4edda;
  color: #155724;
  padding: 12px;
  border-radius: 6px;
  margin-bottom: 16px;
  font-size: 14px;
}

.alert-error {
  background-color: #f8d7da;
  color: #721c24;
  padding: 12px;
  border-radius: 6px;
  margin-bottom: 16px;
  font-size: 14px;
}
</style>
