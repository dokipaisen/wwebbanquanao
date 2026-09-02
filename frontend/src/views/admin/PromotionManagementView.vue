<template>
  <div class="promo-mgmt-page fade-in">
    <div class="page-header-row">
      <div>
        <h1>Quản lý Khuyến mãi & Vouchers</h1>
        <p>Tạo và quản lý các mã giảm giá áp dụng cho khách hàng.</p>
      </div>
      <button @click="openCreateModal" class="btn btn-primary">Tạo voucher mới</button>
    </div>

    <!-- Promotions Table -->
    <div class="card table-card">
      <div v-if="loading" class="loader">Đang tải danh sách khuyến mãi...</div>
      
      <div v-else class="table-wrapper">
        <table class="admin-table">
          <thead>
            <tr>
              <th>Mã Code</th>
              <th>Loại giảm giá</th>
              <th>Giá trị</th>
              <th>Đơn hàng tối thiểu</th>
              <th>Giảm tối đa</th>
              <th>Thời hạn</th>
              <th>Trạng thái</th>
              <th>Hành động</th>
            </tr>
          </thead>
          <tbody>
            <tr v-if="promotions.length === 0">
              <td colspan="8" class="text-center text-gray">Chưa có mã giảm giá nào được tạo.</td>
            </tr>
            <tr v-else v-for="promo in promotions" :key="promo.id">
              <td><strong><code>{{ promo.code }}</code></strong></td>
              <td>{{ promo.discountType === 'PERCENTAGE' ? 'Phần trăm (%)' : 'Số tiền cụ thể (đ)' }}</td>
              <td class="gold-bold">
                {{ promo.discountType === 'PERCENTAGE' ? promo.discountValue + '%' : formatCurrency(promo.discountValue) }}
              </td>
              <td>{{ formatCurrency(promo.minOrderValue) }}</td>
              <td>{{ promo.maxDiscount ? formatCurrency(promo.maxDiscount) : 'Không giới hạn' }}</td>
              <td>
                <span class="expiry-txt">
                  Từ: {{ formatDate(promo.startDate) }}<br>
                  Đến: {{ formatDate(promo.endDate) }}
                </span>
              </td>
              <td>
                <span class="badge" :class="promo.active ? 'badge-success' : 'badge-danger'">
                  {{ promo.active ? 'Kích hoạt' : 'Tạm dừng' }}
                </span>
              </td>
              <td>
                <div class="actions-group">
                  <button @click="openEditModal(promo)" class="btn-action edit-btn">Sửa</button>
                  <button @click="handleDeletePromotion(promo.id)" class="btn-action delete-btn">Xoá</button>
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
          <h2>{{ isEditMode ? 'Cập nhật Voucher' : 'Tạo Voucher mới' }}</h2>
          <button @click="showModal = false" class="close-modal">&times;</button>
        </div>

        <!-- Modal Error Alert -->
        <div v-if="modalError" class="alert alert-error" style="margin-bottom: 15px;">
          ⚠ {{ modalError }}
        </div>

        <form @submit.prevent="savePromotion" class="modal-form" novalidate>
          <div class="form-group" :class="{ 'has-error': errors.code }">
            <label for="m-code">Mã giảm giá (Code) *</label>
            <input 
              type="text" 
              id="m-code" 
              v-model="promoForm.code" 
              @input="handleCodeInput"
              placeholder="Ví dụ: SUMMER26, TRENDIFY50..."
              class="form-control"
              :class="{ 'is-invalid': errors.code }"
              :disabled="isEditMode"
            >
            <span v-if="errors.code" class="field-error">⚠ {{ errors.code }}</span>
          </div>

          <div class="form-group">
            <label for="m-type">Loại giảm giá *</label>
            <select id="m-type" v-model="promoForm.discountType" required class="form-control">
              <option value="PERCENTAGE">PERCENTAGE (Phần trăm đơn hàng)</option>
              <option value="FIXED_AMOUNT">FIXED_AMOUNT (Số tiền cụ thể)</option>
            </select>
          </div>

          <div class="form-group" :class="{ 'has-error': errors.discountValue }">
            <label for="m-val">Giá trị giảm giá * ({{ promoForm.discountType === 'PERCENTAGE' ? '%' : 'VND' }})</label>
            <input 
              type="number" 
              id="m-val" 
              min="1"
              :max="promoForm.discountType === 'PERCENTAGE' ? 100 : undefined"
              v-model.number="promoForm.discountValue" 
              @input="errors.discountValue = ''"
              class="form-control"
              :class="{ 'is-invalid': errors.discountValue }"
              placeholder="Nhập giá trị giảm..."
            >
            <span v-if="errors.discountValue" class="field-error">⚠ {{ errors.discountValue }}</span>
          </div>

          <div class="form-group" :class="{ 'has-error': errors.minOrderValue }">
            <label for="m-minVal">Giá trị đơn hàng tối thiểu (VND)</label>
            <input 
              type="number" 
              id="m-minVal" 
              min="0"
              v-model.number="promoForm.minOrderValue" 
              @input="errors.minOrderValue = ''"
              class="form-control"
              :class="{ 'is-invalid': errors.minOrderValue }"
              placeholder="0..."
            >
            <span v-if="errors.minOrderValue" class="field-error">⚠ {{ errors.minOrderValue }}</span>
          </div>

          <div class="form-group" :class="{ 'has-error': errors.maxDiscount }" v-if="promoForm.discountType === 'PERCENTAGE'">
            <label for="m-maxDisc">Số tiền giảm tối đa (VND)</label>
            <input 
              type="number" 
              id="m-maxDisc" 
              min="0"
              v-model.number="promoForm.maxDiscount" 
              @input="errors.maxDiscount = ''"
              class="form-control"
              :class="{ 'is-invalid': errors.maxDiscount }"
              placeholder="Để trống nếu không giới hạn..."
            >
            <span v-if="errors.maxDiscount" class="field-error">⚠ {{ errors.maxDiscount }}</span>
          </div>

          <div class="form-group" :class="{ 'has-error': errors.dateRange }">
            <label for="m-start">Ngày bắt đầu hiệu lực</label>
            <input 
              type="datetime-local" 
              id="m-start" 
              v-model="promoForm.startDate" 
              @change="errors.dateRange = ''"
              class="form-control"
              :class="{ 'is-invalid': errors.dateRange }"
            >
          </div>

          <div class="form-group" :class="{ 'has-error': errors.dateRange }">
            <label for="m-end">Ngày hết hạn</label>
            <input 
              type="datetime-local" 
              id="m-end" 
              v-model="promoForm.endDate" 
              @change="errors.dateRange = ''"
              class="form-control"
              :class="{ 'is-invalid': errors.dateRange }"
            >
            <span v-if="errors.dateRange" class="field-error">⚠ {{ errors.dateRange }}</span>
          </div>

          <div class="form-group checkbox-group">
            <label class="checkbox-label">
              <input type="checkbox" v-model="promoForm.active">
              Kích hoạt hoạt động
            </label>
          </div>

          <div class="modal-actions">
            <button type="button" @click="showModal = false" class="btn btn-outline">Huỷ bỏ</button>
            <button type="submit" class="btn btn-primary">Lưu mã giảm giá</button>
          </div>
        </form>
      </div>
    </div>
  </div>
</template>

<script>
import { ref, reactive, onMounted } from 'vue';
import { validateVoucherCode, scrollToFirstError } from '../../utils/validators';
import axios from 'axios';

export default {
  name: 'PromotionManagementView',
  setup() {
    const promotions = ref([]);
    const loading = ref(true);
    
    const showModal = ref(false);
    const isEditMode = ref(false);
    const editId = ref(null);
    const modalError = ref('');

    const promoForm = reactive({
      code: '',
      discountType: 'PERCENTAGE',
      discountValue: '',
      minOrderValue: 0,
      maxDiscount: '',
      startDate: '',
      endDate: '',
      active: true
    });

    const errors = reactive({
      code: '',
      discountValue: '',
      minOrderValue: '',
      maxDiscount: '',
      dateRange: ''
    });

    const handleCodeInput = () => {
      promoForm.code = promoForm.code.toUpperCase().replace(/\s+/g, '');
      errors.code = '';
    };

    const validatePromoForm = () => {
      errors.code = '';
      errors.discountValue = '';
      errors.minOrderValue = '';
      errors.maxDiscount = '';
      errors.dateRange = '';
      let isValid = true;

      const cRes = validateVoucherCode(promoForm.code);
      if (!cRes.valid) {
        errors.code = cRes.message;
        isValid = false;
      }

      if (promoForm.discountValue === null || promoForm.discountValue === '' || promoForm.discountValue <= 0) {
        errors.discountValue = 'Giá trị giảm giá phải lớn hơn 0.';
        isValid = false;
      } else if (promoForm.discountType === 'PERCENTAGE' && promoForm.discountValue > 100) {
        errors.discountValue = 'Giảm giá theo phần trăm không được vượt quá 100%.';
        isValid = false;
      }

      if (promoForm.minOrderValue !== null && promoForm.minOrderValue < 0) {
        errors.minOrderValue = 'Giá trị đơn hàng tối thiểu không được âm.';
        isValid = false;
      }

      if (promoForm.maxDiscount !== null && promoForm.maxDiscount !== '' && promoForm.maxDiscount <= 0) {
        errors.maxDiscount = 'Số tiền giảm tối đa phải lớn hơn 0.';
        isValid = false;
      }

      if (promoForm.startDate && promoForm.endDate) {
        if (new Date(promoForm.startDate) >= new Date(promoForm.endDate)) {
          errors.dateRange = 'Ngày hết hạn phải diễn ra sau ngày bắt đầu hiệu lực.';
          isValid = false;
        }
      }

      return isValid;
    };

    const fetchPromotions = async () => {
      loading.value = true;
      try {
        const response = await axios.get('/api/admin/promotions');
        promotions.value = response.data;
      } catch (err) {
        console.error('Lỗi tải khuyến mãi:', err);
      } finally {
        loading.value = false;
      }
    };

    const openCreateModal = () => {
      isEditMode.value = false;
      editId.value = null;
      modalError.value = '';
      promoForm.code = '';
      promoForm.discountType = 'PERCENTAGE';
      promoForm.discountValue = '';
      promoForm.minOrderValue = 0;
      promoForm.maxDiscount = '';
      promoForm.startDate = '';
      promoForm.endDate = '';
      promoForm.active = true;
      Object.keys(errors).forEach(k => errors[k] = '');
      showModal.value = true;
    };

    const openEditModal = (promo) => {
      isEditMode.value = true;
      editId.value = promo.id;
      modalError.value = '';
      promoForm.code = promo.code;
      promoForm.discountType = promo.discountType;
      promoForm.discountValue = promo.discountValue;
      promoForm.minOrderValue = promo.minOrderValue || 0;
      promoForm.maxDiscount = promo.maxDiscount || '';
      
      // Format timestamps for local datetime input
      promoForm.startDate = promo.startDate ? promo.startDate.substring(0, 16) : '';
      promoForm.endDate = promo.endDate ? promo.endDate.substring(0, 16) : '';
      
      promoForm.active = promo.active;
      Object.keys(errors).forEach(k => errors[k] = '');
      showModal.value = true;
    };

    const savePromotion = async () => {
      modalError.value = '';
      if (!validatePromoForm()) {
        scrollToFirstError('.modal-content');
        return;
      }

      try {
        const payload = {
          code: promoForm.code.trim().toUpperCase(),
          discountType: promoForm.discountType,
          discountValue: promoForm.discountValue,
          minOrderValue: promoForm.minOrderValue || 0,
          maxDiscount: promoForm.maxDiscount || null,
          startDate: promoForm.startDate ? promoForm.startDate + ':00' : null,
          endDate: promoForm.endDate ? promoForm.endDate + ':00' : null,
          active: promoForm.active
        };

        if (isEditMode.value) {
          await axios.put(`/api/admin/promotions/${editId.value}`, payload);
        } else {
          await axios.post('/api/admin/promotions', payload);
        }

        showModal.value = false;
        fetchPromotions();
      } catch (err) {
        console.error(err);
        modalError.value = err.response?.data?.message || 'Lỗi lưu khuyến mãi.';
        scrollToFirstError('.modal-content');
      }
    };

    const handleDeletePromotion = async (id) => {
      if (confirm('Bạn có chắc chắn muốn xoá mã giảm giá này?')) {
        try {
          await axios.delete(`/api/admin/promotions/${id}`);
          fetchPromotions();
        } catch (err) {
          console.error(err);
        }
      }
    };

    const formatCurrency = (val) => {
      if (!val) return '0đ';
      return new Intl.NumberFormat('vi-VN', { style: 'currency', currency: 'VND' }).format(val);
    };

    const formatDate = (dateStr) => {
      if (!dateStr) return 'Vô hạn';
      const d = new Date(dateStr);
      return d.toLocaleDateString('vi-VN', { year: 'numeric', month: '2-digit', day: '2-digit', hour: '2-digit', minute: '2-digit' });
    };

    onMounted(() => {
      fetchPromotions();
    });

    return {
      promotions,
      loading,
      showModal,
      isEditMode,
      promoForm,
      errors,
      modalError,
      handleCodeInput,
      openCreateModal,
      openEditModal,
      savePromotion,
      handleDeletePromotion,
      formatCurrency,
      formatDate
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

.expiry-txt {
  font-size: 11px;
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

.delete-btn {
  color: #e74c3c;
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

.checkbox-group {
  margin-top: 10px;
}

.checkbox-label {
  display: flex;
  align-items: center;
  gap: 8px;
  font-weight: 600;
  font-size: 14px;
  cursor: pointer;
}

.text-center { text-align: center; }
.text-gray { color: var(--gray); }

.loader {
  text-align: center;
  padding: 40px;
}
</style>
