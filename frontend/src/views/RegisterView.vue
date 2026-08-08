<template>
  <div class="register-page fade-in">
    <div class="container form-container card">
      <h2>Đăng ký tài khoản</h2>
      <p class="subtitle">Trở thành thành viên của gia đình Trendify</p>

      <!-- Error banner -->
      <div v-if="authStore.error" class="alert alert-error">
        {{ authStore.error }}
      </div>

      <form @submit.prevent="submitRegister">
        <div class="form-group">
          <label for="username">Tên đăng nhập *</label>
          <input 
            type="text" 
            id="username" 
            v-model="userForm.username" 
            required 
            placeholder="Tên đăng nhập duy nhất..."
            class="form-control"
          >
        </div>

        <div class="form-group">
          <label for="password">Mật khẩu *</label>
          <input 
            type="password" 
            id="password" 
            v-model="userForm.password" 
            required 
            placeholder="Mật khẩu bảo mật..."
            class="form-control"
          >
        </div>

        <div class="form-group">
          <label for="fullName">Họ và tên *</label>
          <input 
            type="text" 
            id="fullName" 
            v-model="userForm.fullName" 
            required 
            placeholder="Nhập đầy đủ họ tên..."
            class="form-control"
          >
        </div>

        <div class="form-group">
          <label for="email">Địa chỉ Email *</label>
          <input 
            type="email" 
            id="email" 
            v-model="userForm.email" 
            required 
            placeholder="ví dụ: customer@gmail.com"
            class="form-control"
          >
        </div>

        <div class="form-group">
          <label for="phone">Số điện thoại</label>
          <input 
            type="tel" 
            id="phone" 
            v-model="userForm.phone" 
            placeholder="Nhập số điện thoại..."
            class="form-control"
          >
        </div>

        <div class="form-group">
          <label for="address">Địa chỉ mặc định</label>
          <input 
            type="text" 
            id="address" 
            v-model="userForm.address" 
            placeholder="Nhập địa chỉ nhà..."
            class="form-control"
          >
        </div>

        <button type="submit" class="btn btn-primary register-btn" :disabled="authStore.loading">
          {{ authStore.loading ? 'Đang xử lý...' : 'Đăng Ký Tài Khoản' }}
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
import { reactive, onMounted } from 'vue';
import { useRouter } from 'vue-router';
import { useAuthStore } from '../stores/auth';
import { useCartStore } from '../stores/cart';

export default {
  name: 'RegisterView',
  setup() {
    const router = useRouter();
    const authStore = useAuthStore();
    const cartStore = useCartStore();

    const userForm = reactive({
      username: '',
      password: '',
      fullName: '',
      email: '',
      phone: '',
      address: ''
    });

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

    const submitRegister = async () => {
      try {
        await authStore.register({ ...userForm });
        router.push('/login');
      } catch (err) {
        // Handled by store
      }
    };

    const handleGoogleRegister = async () => {
      try {
        let email = prompt('Nhập Email Google của bạn (Ví dụ: customer@gmail.com):');
        if (!email || !email.trim()) return;
        email = email.trim();
        const name = email.split('@')[0];

        const user = await authStore.loginWithGoogle({
          email: email,
          name: name,
          googleId: 'GOOGLE_' + Date.now()
        });

        await cartStore.mergeCartOnLogin();
        router.push('/');
      } catch (err) {
        // Handled by store
      }
    };

    onMounted(() => {
      authStore.clearMessages();
      setTimeout(initGoogleIdentityServices, 500);
    });

    return {
      authStore,
      userForm,
      submitRegister,
      handleGoogleRegister
    };
  }
};
</script>

<style scoped>
.register-page {
  padding: 60px 0;
  display: flex;
  justify-content: center;
  align-items: center;
}

.form-container {
  max-width: 500px;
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

.register-btn {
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
</style>
