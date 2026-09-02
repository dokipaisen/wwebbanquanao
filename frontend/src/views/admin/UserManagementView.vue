<template>
  <div class="user-mgmt-page fade-in">
    <div class="page-header-row">
      <div>
        <h1>Quản lý Người dùng & Nhân viên</h1>
        <p>Phân quyền tài khoản (Admin, Nhân viên, Khách hàng) và quản trị trạng thái khóa.</p>
      </div>
      <button @click="openCreateModal" class="btn btn-primary">Thêm tài khoản mới</button>
    </div>

    <!-- Users Table -->
    <div class="card table-card">
      <div v-if="loading" class="loader">Đang tải danh sách người dùng...</div>
      
      <div v-else class="table-wrapper">
        <table class="admin-table">
          <thead>
            <tr>
              <th>Username</th>
              <th>Họ và tên</th>
              <th>Email</th>
              <th>Số điện thoại</th>
              <th>Vai trò (Role)</th>
              <th>Trạng thái</th>
              <th>Hành động</th>
            </tr>
          </thead>
          <tbody>
            <tr v-if="users.length === 0">
              <td colspan="7" class="text-center text-gray">Không tìm thấy tài khoản nào.</td>
            </tr>
            <tr v-else v-for="u in users" :key="u.id">
              <td><strong>{{ u.username }}</strong></td>
              <td>{{ u.fullName }}</td>
              <td>{{ u.email }}</td>
              <td>{{ u.phone || 'Chưa cung cấp' }}</td>
              <td>
                <span class="role-badge" :class="u.role.toLowerCase()">
                  {{ u.role }}
                </span>
              </td>
              <td>
                <span class="badge" :class="u.status === 'ACTIVE' ? 'badge-success' : 'badge-danger'">
                  {{ u.status === 'ACTIVE' ? 'Hoạt động' : 'Bị khoá' }}
                </span>
              </td>
              <td>
                <div class="actions-group">
                  <button @click="openEditModal(u)" class="btn-action edit-btn">Sửa</button>
                </div>
              </td>
            </tr>
          </tbody>
        </table>
      </div>
    </div>

    <!-- Modal Form (Create / Edit) -->
    <div v-if="showModal" class="modal-overlay">
      <div class="modal-content card">
        <div class="modal-header">
          <h2>{{ isEditMode ? 'Cập nhật tài khoản' : 'Thêm tài khoản mới' }}</h2>
          <button @click="showModal = false" class="close-modal">&times;</button>
        </div>

        <!-- Modal Error Alert -->
        <div v-if="modalError" class="alert alert-error" style="margin-bottom: 15px;">
          ⚠ {{ modalError }}
        </div>

        <form @submit.prevent="saveUser" class="modal-form" novalidate>
          <div class="form-group" :class="{ 'has-error': errors.username }">
            <label for="u-username">Tên đăng nhập (Username) *</label>
            <input 
              type="text" 
              id="u-username" 
              v-model="userForm.username" 
              @input="errors.username = ''"
              class="form-control"
              :class="{ 'is-invalid': errors.username }"
              :disabled="isEditMode"
              placeholder="Từ 4-20 ký tự, không dấu..."
            >
            <span v-if="errors.username" class="field-error">⚠ {{ errors.username }}</span>
          </div>

          <div class="form-group" :class="{ 'has-error': errors.password }" v-if="!isEditMode">
            <label for="u-password">Mật khẩu *</label>
            <div class="pwd-input-group">
              <input 
                :type="showAdminPassword ? 'text' : 'password'" 
                id="u-password" 
                v-model="userForm.password" 
                @input="errors.password = ''"
                class="form-control"
                :class="{ 'is-invalid': errors.password }"
                placeholder="Tối thiểu 8 ký tự..."
              >
              <button type="button" class="pwd-toggle-btn" @click="showAdminPassword = !showAdminPassword" title="Ẩn/Hiện">
                <span v-if="showAdminPassword">👁️</span>
                <span v-else>👁️‍🗨️</span>
              </button>
            </div>
            <span v-if="errors.password" class="field-error">⚠ {{ errors.password }}</span>
          </div>
          <div class="form-group" :class="{ 'has-error': errors.password }" v-else>
            <label for="u-password-edit">Đổi mật khẩu mới (để trống nếu giữ nguyên)</label>
            <div class="pwd-input-group">
              <input 
                :type="showAdminPassword ? 'text' : 'password'" 
                id="u-password-edit" 
                v-model="userForm.password" 
                @input="errors.password = ''"
                class="form-control"
                :class="{ 'is-invalid': errors.password }"
                placeholder="Nhập mật khẩu mới (tối thiểu 8 ký tự)..."
              >
              <button type="button" class="pwd-toggle-btn" @click="showAdminPassword = !showAdminPassword" title="Ẩn/Hiện">
                <span v-if="showAdminPassword">👁️</span>
                <span v-else>👁️‍🗨️</span>
              </button>
            </div>
            <span v-if="errors.password" class="field-error">⚠ {{ errors.password }}</span>
          </div>

          <div class="form-group" :class="{ 'has-error': errors.fullName }">
            <label for="u-fullname">Họ và tên *</label>
            <input 
              type="text" 
              id="u-fullname" 
              v-model="userForm.fullName" 
              @input="errors.fullName = ''"
              class="form-control"
              :class="{ 'is-invalid': errors.fullName }"
              placeholder="Ví dụ: Nguyễn Văn A..."
            >
            <span v-if="errors.fullName" class="field-error">⚠ {{ errors.fullName }}</span>
          </div>

          <div class="form-group" :class="{ 'has-error': errors.email }">
            <label for="u-email">Email *</label>
            <input 
              type="email" 
              id="u-email" 
              v-model="userForm.email" 
              @input="errors.email = ''"
              class="form-control"
              :class="{ 'is-invalid': errors.email }"
              placeholder="user@example.com..."
            >
            <span v-if="errors.email" class="field-error">⚠ {{ errors.email }}</span>
          </div>

          <div class="form-group" :class="{ 'has-error': errors.phone }">
            <label for="u-phone">Số điện thoại</label>
            <input 
              type="tel" 
              id="u-phone" 
              v-model="userForm.phone" 
              @input="filterUserPhone"
              class="form-control"
              :class="{ 'is-invalid': errors.phone }"
              placeholder="Ví dụ: 0987654321..."
            >
            <span v-if="errors.phone" class="field-error">⚠ {{ errors.phone }}</span>
          </div>

          <div class="form-group" :class="{ 'has-error': errors.address }">
            <label for="u-address">Địa chỉ</label>
            <input 
              type="text" 
              id="u-address" 
              v-model="userForm.address" 
              @input="errors.address = ''"
              class="form-control"
              :class="{ 'is-invalid': errors.address }"
              placeholder="Địa chỉ cư trú..."
            >
            <span v-if="errors.address" class="field-error">⚠ {{ errors.address }}</span>
          </div>

          <div class="form-group">
            <label for="u-role">Vai trò (Role) *</label>
            <select id="u-role" v-model="userForm.role" required class="form-control">
              <option value="CUSTOMER">CUSTOMER (Khách hàng)</option>
              <option value="EMPLOYEE">EMPLOYEE (Nhân viên bán hàng)</option>
              <option value="ADMIN">ADMIN (Quản trị hệ thống)</option>
            </select>
          </div>

          <div class="form-group">
            <label for="u-status">Trạng thái *</label>
            <select id="u-status" v-model="userForm.status" required class="form-control">
              <option value="ACTIVE">ACTIVE (Hoạt động)</option>
              <option value="INACTIVE">INACTIVE (Khoá tài khoản)</option>
            </select>
          </div>

          <div class="modal-actions">
            <button type="button" @click="showModal = false" class="btn btn-outline">Huỷ bỏ</button>
            <button type="submit" class="btn btn-primary">Lưu thông tin</button>
          </div>
        </form>
      </div>
    </div>
  </div>
</template>

<script>
import { ref, reactive, onMounted } from 'vue';
import {
  validateUsername,
  validateFullName,
  validateEmail,
  validatePassword,
  validatePhone,
  validateAddress,
  scrollToFirstError
} from '../../utils/validators';
import axios from 'axios';

export default {
  name: 'UserManagementView',
  setup() {
    const users = ref([]);
    const loading = ref(true);
    
    const showModal = ref(false);
    const isEditMode = ref(false);
    const editId = ref(null);
    const showAdminPassword = ref(false);
    const modalError = ref('');

    const userForm = reactive({
      username: '',
      password: '',
      fullName: '',
      email: '',
      phone: '',
      address: '',
      role: 'CUSTOMER',
      status: 'ACTIVE'
    });

    const errors = reactive({
      username: '',
      password: '',
      fullName: '',
      email: '',
      phone: '',
      address: ''
    });

    const filterUserPhone = () => {
      userForm.phone = userForm.phone.replace(/[^\d]/g, '');
      errors.phone = '';
    };

    const validateUserForm = () => {
      errors.username = '';
      errors.password = '';
      errors.fullName = '';
      errors.email = '';
      errors.phone = '';
      errors.address = '';
      let isValid = true;

      if (!isEditMode.value) {
        const uRes = validateUsername(userForm.username);
        if (!uRes.valid) {
          errors.username = uRes.message;
          isValid = false;
        }

        const pRes = validatePassword(userForm.password, userForm.username);
        if (!pRes.valid) {
          errors.password = pRes.message;
          isValid = false;
        }
      } else {
        if (userForm.password && userForm.password.trim()) {
          const pRes = validatePassword(userForm.password, userForm.username);
          if (!pRes.valid) {
            errors.password = pRes.message;
            isValid = false;
          }
        }
      }

      const fRes = validateFullName(userForm.fullName);
      if (!fRes.valid) {
        errors.fullName = fRes.message;
        isValid = false;
      }

      const eRes = validateEmail(userForm.email);
      if (!eRes.valid) {
        errors.email = eRes.message;
        isValid = false;
      }

      if (userForm.phone) {
        const phRes = validatePhone(userForm.phone, false);
        if (!phRes.valid) {
          errors.phone = phRes.message;
          isValid = false;
        }
      }

      if (userForm.address) {
        const aRes = validateAddress(userForm.address, false, 6);
        if (!aRes.valid) {
          errors.address = aRes.message;
          isValid = false;
        }
      }

      return isValid;
    };

    const fetchUsers = async () => {
      loading.value = true;
      try {
        const response = await axios.get('/api/admin/users');
        users.value = response.data;
      } catch (err) {
        console.error('Lỗi tải người dùng:', err);
      } finally {
        loading.value = false;
      }
    };

    const openCreateModal = () => {
      isEditMode.value = false;
      editId.value = null;
      modalError.value = '';
      showAdminPassword.value = false;
      userForm.username = '';
      userForm.password = '';
      userForm.fullName = '';
      userForm.email = '';
      userForm.phone = '';
      userForm.address = '';
      userForm.role = 'CUSTOMER';
      userForm.status = 'ACTIVE';
      Object.keys(errors).forEach(k => errors[k] = '');
      showModal.value = true;
    };

    const openEditModal = (u) => {
      isEditMode.value = true;
      editId.value = u.id;
      modalError.value = '';
      showAdminPassword.value = false;
      userForm.username = u.username;
      userForm.password = '';
      userForm.fullName = u.fullName;
      userForm.email = u.email;
      userForm.phone = u.phone || '';
      userForm.address = u.address || '';
      userForm.role = u.role;
      userForm.status = u.status;
      Object.keys(errors).forEach(k => errors[k] = '');
      showModal.value = true;
    };

    const saveUser = async () => {
      modalError.value = '';
      if (!validateUserForm()) {
        scrollToFirstError('.modal-content');
        return;
      }

      try {
        const payload = {
          ...userForm,
          username: userForm.username.trim(),
          fullName: userForm.fullName.trim(),
          email: userForm.email.trim(),
          phone: userForm.phone.trim(),
          address: userForm.address.trim()
        };
        if (isEditMode.value) {
          if (!payload.password || !payload.password.trim()) {
            delete payload.password;
          }
          await axios.put(`/api/admin/users/${editId.value}`, payload);
        } else {
          await axios.post('/api/admin/users', payload);
        }

        showModal.value = false;
        fetchUsers();
      } catch (err) {
        modalError.value = err.response?.data?.message || 'Có lỗi xảy ra.';
        scrollToFirstError('.modal-content');
      }
    };

    onMounted(() => {
      fetchUsers();
    });

    return {
      users,
      loading,
      showModal,
      isEditMode,
      userForm,
      errors,
      showAdminPassword,
      modalError,
      filterUserPhone,
      openCreateModal,
      openEditModal,
      saveUser
    };
  }
};
</script>

<style scoped>
.page-header-row {
  display: flex;
  justify-content: space-between;
  align-items: center;
  margin-bottom: 30px;
}

.page-header-row h1 {
  font-size: 28px;
  margin-bottom: 4px;
}

.page-header-row p {
  color: var(--gray);
}

.role-badge {
  font-size: 11px;
  font-weight: 700;
  padding: 4px 10px;
  border-radius: 12px;
  text-transform: uppercase;
  display: inline-block;
}

.role-badge.admin {
  background-color: #fdedec;
  color: #e74c3c;
}

.role-badge.employee {
  background-color: #eaf2f8;
  color: #3498db;
}

.role-badge.customer {
  background-color: #f5f5f5;
  color: var(--gray-dark);
}

.actions-group {
  display: flex;
  gap: 12px;
}

.btn-action {
  border: none;
  background: transparent;
  font-size: 13px;
  font-weight: 600;
  cursor: pointer;
}

.edit-btn {
  color: #3498db;
}

/* Modal styling */
.modal-overlay {
  position: fixed;
  top: 0;
  left: 0;
  width: 100%;
  height: 100%;
  background: rgba(0,0,0,0.5);
  display: flex;
  align-items: center;
  justify-content: center;
  z-index: 1000;
}

.modal-content {
  width: 500px;
  padding: 30px;
}

.modal-header {
  display: flex;
  justify-content: space-between;
  align-items: center;
  margin-bottom: 24px;
  border-bottom: 2px solid var(--gray-light);
  padding-bottom: 12px;
}

.close-modal {
  background: transparent;
  border: none;
  font-size: 28px;
  cursor: pointer;
  padding: 0;
  color: var(--gray);
}

.modal-actions {
  display: flex;
  justify-content: flex-end;
  gap: 16px;
  margin-top: 24px;
}

.text-center { text-align: center; }
.text-gray { color: var(--gray); }

.loader {
  text-align: center;
  padding: 40px;
}
</style>
