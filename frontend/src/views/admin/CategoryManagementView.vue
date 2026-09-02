<template>
  <div class="category-mgmt-page fade-in">
    <div class="page-header-row">
      <div>
        <h1>Quản lý Danh mục Sản phẩm</h1>
        <p>Thêm, sửa hoặc xoá các danh mục phân loại sản phẩm thời trang.</p>
      </div>
      <button @click="openCreateModal" class="btn btn-primary">➕ Thêm danh mục mới</button>
    </div>

    <!-- Categories List Table -->
    <div class="card table-card">
      <div v-if="loading" class="loader">Đang tải danh mục...</div>
      <div v-else class="table-wrapper">
        <table class="admin-table">
          <thead>
            <tr>
              <th>Hình ảnh</th>
              <th>Tên Danh mục</th>
              <th>Mô tả</th>
              <th>Số sản phẩm</th>
              <th>Hành động</th>
            </tr>
          </thead>
          <tbody>
            <tr v-if="categories.length === 0">
              <td colspan="5" class="text-center text-gray">Chưa có danh mục nào được tạo.</td>
            </tr>
            <tr v-else v-for="cat in categories" :key="cat.id">
              <td>
                <div class="cat-thumb">
                  <img :src="cat.imageUrl || 'https://images.unsplash.com/photo-1490481651871-ab68de25d43d?w=100'" alt="Cat Image">
                </div>
              </td>
              <td><strong>{{ cat.name }}</strong></td>
              <td>{{ cat.description || 'Chưa có mô tả' }}</td>
              <td>
                <span class="badge-count" :class="cat.productCount > 0 ? 'has-products' : 'no-products'">
                  📦 {{ cat.productCount || 0 }} sản phẩm
                </span>
              </td>
              <td>
                <div class="actions-group">
                  <button @click="openEditModal(cat)" class="btn-action edit-btn">
                    <svg xmlns="http://www.w3.org/2000/svg" width="14" height="14" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><path d="M11 4H4a2 2 0 0 0-2 2v14a2 2 0 0 0 2 2h14a2 2 0 0 0 2-2v-7"></path><path d="M18.5 2.5a2.121 2.121 0 0 1 3 3L12 15l-4 1 1-4 9.5-9.5z"></path></svg>
                    Sửa
                  </button>
                  <button @click="handleDeleteCategory(cat)" class="btn-action delete-btn" :title="cat.productCount > 0 ? 'Không thể xóa vì còn sản phẩm' : 'Xóa danh mục'">
                    <svg xmlns="http://www.w3.org/2000/svg" width="14" height="14" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><polyline points="3 6 5 6 21 6"></polyline><path d="M19 6l-1 14a2 2 0 0 1-2 2H8a2 2 0 0 1-2-2L5 6"></path><path d="M10 11v6"></path><path d="M14 11v6"></path><path d="M9 6V4h6v2"></path></svg>
                    Xoá
                  </button>
                </div>
              </td>
            </tr>
          </tbody>
        </table>
      </div>
    </div>

    <!-- Modal Form (Create / Edit) -->
    <Teleport to="body">
      <div v-if="showModal" class="modal-overlay" @click.self="showModal = false">
        <div class="modal-content card">
          <div class="modal-header">
            <h2>{{ isEditMode ? 'Cập nhật Danh mục' : 'Thêm Danh mục mới' }}</h2>
            <button @click="showModal = false" class="close-modal">&times;</button>
          </div>

          <!-- Modal Error Alert -->
          <div v-if="modalError" class="alert alert-error" style="margin-bottom: 15px;">
            ⚠ {{ modalError }}
          </div>

          <form @submit.prevent="saveCategory" class="modal-form" novalidate>
            <div class="form-group" :class="{ 'has-error': errors.name }">
              <label for="m-name">Tên danh mục *</label>
              <input 
                type="text" 
                id="m-name" 
                v-model="catForm.name" 
                @input="errors.name = ''"
                placeholder="Ví dụ: Áo Thun, Quần Jean..."
                class="form-control"
                :class="{ 'is-invalid': errors.name }"
              >
              <span v-if="errors.name" class="field-error">⚠ {{ errors.name }}</span>
            </div>

            <div class="form-group">
              <label for="m-desc">Mô tả ngắn</label>
              <textarea 
                id="m-desc" 
                v-model="catForm.description" 
                rows="3" 
                maxlength="500"
                placeholder="Nhập vài dòng mô tả ngắn..."
                class="form-control"
              ></textarea>
            </div>

            <div class="form-group">
              <label>Hình ảnh danh mục</label>
              <div class="image-upload-wrapper">
                <div class="img-preview" v-if="catForm.imageUrl">
                  <img :src="catForm.imageUrl" alt="Preview">
                  <button type="button" @click="catForm.imageUrl = ''" class="remove-preview-btn">&times;</button>
                </div>
                <div class="upload-trigger" v-else>
                  <input type="file" @change="uploadImage" accept="image/jpeg,image/png,image/webp" class="file-input-hide" id="img-upload">
                  <label for="img-upload" class="upload-label">
                    <svg xmlns="http://www.w3.org/2000/svg" width="20" height="20" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><rect x="3" y="3" width="18" height="18" rx="2" ry="2"></rect><circle cx="8.5" cy="8.5" r="1.5"></circle><polyline points="21 15 16 10 5 21"></polyline></svg>
                    <span>Tải ảnh lên (Tối đa 5MB)</span>
                  </label>
                </div>
                <p v-if="uploading" class="uploading-text">Đang tải ảnh lên...</p>
              </div>
            </div>

            <div class="modal-actions">
              <button type="button" @click="showModal = false" class="btn btn-outline">Huỷ bỏ</button>
              <button type="submit" class="btn btn-primary" :disabled="uploading">
                {{ isEditMode ? 'Cập nhật' : 'Thêm mới' }}
              </button>
            </div>
          </form>
        </div>
      </div>
    </Teleport>
  </div>
</template>

<script>
import { ref, reactive, onMounted } from 'vue';
import { validateCategoryName, validateImageFile, scrollToFirstError } from '../../utils/validators';
import axios from 'axios';

export default {
  name: 'CategoryManagementView',
  setup() {
    const categories = ref([]);
    const loading = ref(true);
    const showModal = ref(false);
    const isEditMode = ref(false);
    const uploading = ref(false);
    const editId = ref(null);
    const modalError = ref('');

    const catForm = reactive({
      name: '',
      description: '',
      imageUrl: ''
    });

    const errors = reactive({
      name: ''
    });

    const fetchCategories = async () => {
      loading.value = true;
      try {
        const response = await axios.get('/api/categories');
        categories.value = response.data;
      } catch (err) {
        console.error('Lỗi tải danh mục:', err);
      } finally {
        loading.value = false;
      }
    };

    const openCreateModal = () => {
      isEditMode.value = false;
      editId.value = null;
      modalError.value = '';
      catForm.name = '';
      catForm.description = '';
      catForm.imageUrl = '';
      errors.name = '';
      showModal.value = true;
    };

    const openEditModal = (cat) => {
      isEditMode.value = true;
      editId.value = cat.id;
      modalError.value = '';
      catForm.name = cat.name;
      catForm.description = cat.description || '';
      catForm.imageUrl = cat.imageUrl || '';
      errors.name = '';
      showModal.value = true;
    };

    const uploadImage = async (event) => {
      const file = event.target.files[0];
      if (!file) return;

      const fRes = validateImageFile(file);
      if (!fRes.valid) {
        modalError.value = fRes.message;
        return;
      }
      modalError.value = '';

      const formData = new FormData();
      formData.append('file', file);
      
      uploading.value = true;
      try {
        const response = await axios.post('/api/admin/upload', formData, {
          headers: { 'Content-Type': 'multipart/form-data' }
        });
        catForm.imageUrl = response.data.url;
      } catch (err) {
        console.error('Lỗi upload ảnh:', err);
        modalError.value = err.response?.data?.message || 'Tải ảnh lên thất bại!';
      } finally {
        uploading.value = false;
      }
    };

    const saveCategory = async () => {
      modalError.value = '';
      errors.name = '';

      const nRes = validateCategoryName(catForm.name);
      if (!nRes.valid) {
        errors.name = nRes.message;
        scrollToFirstError('.modal-content');
        return;
      }

      try {
        const payload = {
          name: catForm.name.trim(),
          description: catForm.description ? catForm.description.trim() : null,
          imageUrl: catForm.imageUrl || null
        };
        if (isEditMode.value) {
          await axios.put(`/api/admin/categories/${editId.value}`, payload);
        } else {
          await axios.post('/api/admin/categories', payload);
        }
        showModal.value = false;
        fetchCategories();
      } catch (err) {
        console.error('Lỗi lưu danh mục:', err);
        modalError.value = err.response?.data?.message || 'Không thể lưu danh mục.';
        scrollToFirstError('.modal-content');
      }
    };

    const handleDeleteCategory = async (cat) => {
      if (cat.productCount > 0) {
        alert(`❌ Không thể xoá danh mục "${cat.name}" vì đang chứa ${cat.productCount} sản phẩm!\nVui lòng chuyển hoặc xóa các sản phẩm thuộc danh mục này trước.`);
        return;
      }
      if (confirm(`Bạn có chắc chắn muốn xoá danh mục "${cat.name}"?`)) {
        try {
          const res = await axios.delete(`/api/admin/categories/${cat.id}`);
          alert(res.data?.message || 'Xóa danh mục thành công.');
          fetchCategories();
        } catch (err) {
          console.error(err);
          alert(err.response?.data?.message || 'Không thể xoá danh mục.');
        }
      }
    };

    onMounted(() => {
      fetchCategories();
    });

    return {
      categories,
      loading,
      showModal,
      isEditMode,
      catForm,
      errors,
      modalError,
      uploading,
      openCreateModal,
      openEditModal,
      uploadImage,
      saveCategory,
      handleDeleteCategory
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

.cat-thumb {
  width: 50px;
  height: 50px;
  border-radius: var(--radius-sm);
  overflow: hidden;
  border: 1px solid var(--border);
  background-color: var(--gray-light);
}

.cat-thumb img {
  width: 100%;
  height: 100%;
  object-fit: cover;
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

/* Modal Styles */
.modal-overlay {
  position: fixed;
  top: 0;
  left: 0;
  width: 100vw;
  height: 100vh;
  background-color: rgba(0, 0, 0, 0.65);
  backdrop-filter: blur(4px);
  display: flex;
  align-items: center;
  justify-content: center;
  z-index: 99999;
  padding: 20px;
  box-sizing: border-box;
}

.modal-content {
  width: 100%;
  max-width: 520px;
  max-height: 85vh;
  background: #ffffff;
  border-radius: 12px;
  padding: 30px;
  box-shadow: 0 15px 35px rgba(0, 0, 0, 0.3);
  overflow-y: auto;
  position: relative;
  margin: auto;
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

/* Image Upload section styles */
.image-upload-wrapper {
  border: 2px dashed var(--border);
  border-radius: var(--radius);
  padding: 16px;
  text-align: center;
  background-color: var(--gray-light);
  position: relative;
}

.img-preview {
  position: relative;
  max-height: 150px;
  overflow: hidden;
  border-radius: var(--radius-sm);
}

.img-preview img {
  max-width: 100%;
  max-height: 150px;
  object-fit: contain;
}

.remove-preview-btn {
  position: absolute;
  top: 5px;
  right: 5px;
  background: rgba(0,0,0,0.7);
  color: var(--white);
  border: none;
  border-radius: 50%;
  width: 25px;
  height: 25px;
  cursor: pointer;
  font-size: 16px;
  display: flex;
  align-items: center;
  justify-content: center;
}

.file-input-hide {
  display: none;
}

.upload-label {
  display: block;
  cursor: pointer;
  font-weight: 600;
  color: var(--primary);
  padding: 20px;
}

.uploading-text {
  font-size: 12px;
  color: var(--primary);
  margin-top: 8px;
}

.text-center { text-align: center; }
.text-gray { color: var(--gray); }

.loader {
  text-align: center;
  padding: 40px;
}

.badge-count {
  display: inline-block;
  padding: 4px 10px;
  border-radius: 20px;
  font-size: 12px;
  font-weight: 600;
}

.badge-count.has-products {
  background-color: #e3f2fd;
  color: #1565c0;
}

.badge-count.no-products {
  background-color: #f5f5f5;
  color: #757575;
}
</style>
