<template>
  <div class="product-mgmt-page fade-in">
    <div class="page-header-row">
      <div>
        <h1>Quản lý Sản phẩm</h1>
        <p>CRUD sản phẩm chính, quản lý ảnh phụ và lập biến thể kích thước/màu sắc.</p>
      </div>
      <button @click="openCreateModal" class="btn btn-primary">➕ Thêm sản phẩm mới</button>
    </div>

    <!-- Product list search bar -->
    <div class="card search-card">
      <div class="search-inputs">
        <input 
          type="text" 
          v-model="searchKeyword" 
          placeholder="Tìm theo tên sản phẩm hoặc thương hiệu..."
          class="form-control"
          @input="fetchProducts"
        >
        <select v-model="selectedCategory" class="form-control" @change="fetchProducts">
          <option :value="null">Tất cả danh mục</option>
          <option v-for="cat in categories" :key="cat.id" :value="cat.id">{{ cat.name }}</option>
        </select>
      </div>
    </div>

    <!-- Products Table -->
    <div class="card table-card">
      <div v-if="loading" class="loader">Đang tải danh sách sản phẩm...</div>
      <div v-else class="table-wrapper">
        <table class="admin-table">
          <thead>
            <tr>
              <th>Hình ảnh</th>
              <th>Tên sản phẩm</th>
              <th>Thương hiệu</th>
              <th>Danh mục</th>
              <th>Giá bán</th>
              <th>Trạng thái</th>
              <th>Hành động</th>
            </tr>
          </thead>
          <tbody>
            <tr v-if="products.length === 0">
              <td colspan="7" class="text-center text-gray">Không tìm thấy sản phẩm nào.</td>
            </tr>
            <tr v-else v-for="prod in products" :key="prod.id">
              <td>
                <div class="prod-thumb">
                  <img :src="prod.imageUrl" alt="Product thumbnail">
                </div>
              </td>
              <td><strong>{{ prod.name }}</strong></td>
              <td>{{ prod.brand }}</td>
              <td><span class="cat-tag">🏷️ {{ prod.categoryName || 'Chưa phân loại' }}</span></td>
              <td class="gold-bold">{{ formatCurrency(prod.price) }}</td>
              <td>
                <span class="badge" :class="prod.status === 'ACTIVE' ? 'badge-success' : 'badge-danger'">
                  {{ prod.status === 'ACTIVE' ? 'Đang bán' : 'Ngừng bán' }}
                </span>
              </td>
              <td>
                <div class="actions-group">
                  <button @click="openEditModal(prod)" class="btn-action edit-btn">
                    <svg xmlns="http://www.w3.org/2000/svg" width="14" height="14" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><path d="M11 4H4a2 2 0 0 0-2 2v14a2 2 0 0 0 2 2h14a2 2 0 0 0 2-2v-7"></path><path d="M18.5 2.5a2.121 2.121 0 0 1 3 3L12 15l-4 1 1-4 9.5-9.5z"></path></svg>
                    Sửa
                  </button>
                  <button @click="handleDeleteProduct(prod)" class="btn-action delete-btn">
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

    <!-- Edit/Create Product Modal (Full-featured layout) -->
    <Teleport to="body">
      <div v-if="showModal" class="modal-overlay">
        <div class="modal-content-lg card">
          <div class="modal-header">
            <h2>{{ isEditMode ? 'Cập nhật Sản phẩm' : 'Thêm Sản phẩm mới' }}</h2>
            <button @click="showModal = false" class="close-modal">&times;</button>
          </div>
  
          <!-- Modal Error Alert -->
          <div v-if="modalError" class="alert alert-error" style="margin-bottom: 15px;">
            ⚠ {{ modalError }}
          </div>

          <form @submit.prevent="saveProduct" class="modal-form" novalidate>
            <!-- Two-column main inputs -->
            <div class="form-columns">
              <div class="form-col">
                <div class="form-group" :class="{ 'has-error': errors.name }">
                  <label for="p-name">Tên sản phẩm *</label>
                  <input 
                    type="text" 
                    id="p-name" 
                    v-model="prodForm.name" 
                    @input="errors.name = ''"
                    class="form-control"
                    :class="{ 'is-invalid': errors.name }"
                    placeholder="Tên sản phẩm từ 3-150 ký tự..."
                  >
                  <span v-if="errors.name" class="field-error">⚠ {{ errors.name }}</span>
                </div>
  
                <div class="form-group">
                  <label for="p-brand">Thương hiệu</label>
                  <input type="text" id="p-brand" v-model="prodForm.brand" class="form-control" placeholder="Ví dụ: Trendify, Nike, Zara...">
                </div>
  
                <div class="form-group" :class="{ 'has-error': errors.categoryId }">
                  <label for="p-category">Danh mục *</label>
                  <select 
                    id="p-category" 
                    v-model="prodForm.categoryId" 
                    @change="errors.categoryId = ''"
                    class="form-control"
                    :class="{ 'is-invalid': errors.categoryId }"
                  >
                    <option :value="null" disabled>-- Chọn danh mục --</option>
                    <option v-for="cat in categories" :key="cat.id" :value="cat.id">{{ cat.name }}</option>
                  </select>
                  <span v-if="errors.categoryId" class="field-error">⚠ {{ errors.categoryId }}</span>
                </div>
  
                <div class="form-group">
                  <label for="p-desc">Mô tả sản phẩm</label>
                  <textarea id="p-desc" v-model="prodForm.description" rows="4" maxlength="2000" class="form-control" placeholder="Mô tả chi tiết sản phẩm..."></textarea>
                </div>
              </div>
  
              <div class="form-col">
                <div class="form-group" :class="{ 'has-error': errors.price }">
                  <label for="p-price">Giá bán (VND) *</label>
                  <input 
                    type="number" 
                    id="p-price" 
                    min="1000"
                    v-model.number="prodForm.price" 
                    @input="errors.price = ''"
                    class="form-control"
                    :class="{ 'is-invalid': errors.price }"
                    placeholder="Ví dụ: 250000..."
                  >
                  <span v-if="errors.price" class="field-error">⚠ {{ errors.price }}</span>
                </div>
  
                <div class="form-group" :class="{ 'has-error': errors.originalPrice }">
                  <label for="p-origPrice">Giá gốc (VND)</label>
                  <input 
                    type="number" 
                    id="p-origPrice" 
                    min="0"
                    v-model.number="prodForm.originalPrice" 
                    @input="errors.originalPrice = ''"
                    class="form-control"
                    :class="{ 'is-invalid': errors.originalPrice }"
                    placeholder="Giá niêm yết trước giảm (nếu có)..."
                  >
                  <span v-if="errors.originalPrice" class="field-error">⚠ {{ errors.originalPrice }}</span>
                </div>
  
                <div class="form-group">
                  <label for="p-status">Trạng thái</label>
                  <select id="p-status" v-model="prodForm.status" class="form-control">
                    <option value="ACTIVE">ACTIVE (Đang bán)</option>
                    <option value="INACTIVE">INACTIVE (Ngừng bán)</option>
                  </select>
                </div>
  
                <div class="form-group" :class="{ 'has-error': errors.imageUrl }">
                  <label>Ảnh đại diện sản phẩm *</label>
                  <div class="image-upload-wrapper">
                    <div class="img-preview" v-if="prodForm.imageUrl">
                      <img :src="prodForm.imageUrl" alt="Preview">
                      <button type="button" @click="prodForm.imageUrl = ''" class="remove-preview-btn">&times;</button>
                    </div>
                    <div class="upload-trigger" v-else>
                      <input type="file" @change="uploadMainImage" accept="image/jpeg,image/png,image/webp" class="file-input-hide" id="main-img-upload">
                      <label for="main-img-upload" class="upload-label">
                        <svg xmlns="http://www.w3.org/2000/svg" width="20" height="20" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><rect x="3" y="3" width="18" height="18" rx="2" ry="2"></rect><circle cx="8.5" cy="8.5" r="1.5"></circle><polyline points="21 15 16 10 5 21"></polyline></svg>
                        <span>Tải ảnh chính (Tối đa 5MB)</span>
                      </label>
                    </div>
                    <p v-if="mainUploading" class="uploading-text">Đang tải ảnh...</p>
                  </div>
                  <span v-if="errors.imageUrl" class="field-error">⚠ {{ errors.imageUrl }}</span>
                </div>
              </div>
            </div>
  
            <!-- Secondary Images & Variants Config (Only visible in Edit Mode to keep flow simple) -->
            <div v-if="isEditMode" class="advanced-configs">
              <div class="details-divider"></div>
              
              <!-- Secondary Images Config -->
              <div class="config-widget">
                <h3>Ảnh phụ sản phẩm</h3>
                <div class="sec-images-row">
                  <div class="sec-img-item" v-for="img in secondaryImages" :key="img.id">
                    <img :src="img.imageUrl" alt="Sec image">
                  </div>
                  <div class="sec-img-upload-btn">
                    <input type="file" @change="uploadSecondaryImage" accept="image/jpeg,image/png,image/webp" class="file-input-hide" id="sec-img-upload">
                    <label for="sec-img-upload" class="sec-upload-label">+</label>
                  </div>
                </div>
                <button type="button" @click="clearSecondaryImages" class="btn btn-outline btn-sm clear-sec-btn">Xoá toàn bộ ảnh phụ</button>
              </div>
  
              <div class="details-divider"></div>
  
              <!-- Variants Table Manager -->
              <div class="config-widget">
                <div class="config-header">
                  <h3>Quản lý Biến thể (Sizes & Colors)</h3>
                  <button type="button" @click="addVariantRow" class="btn btn-outline btn-sm">➕ Thêm dòng biến thể</button>
                </div>
                <span v-if="errors.variants" class="field-error" style="display:block; margin-bottom: 10px;">⚠ {{ errors.variants }}</span>
  
                <table class="variant-mgmt-table">
                  <thead>
                    <tr>
                      <th>Size (S, M, L, XL...) *</th>
                      <th>Màu sắc *</th>
                      <th>Số lượng tồn kho *</th>
                      <th>Mã SKU</th>
                      <th>Xóa</th>
                    </tr>
                  </thead>
                  <tbody>
                    <tr v-for="(v, index) in prodForm.variants" :key="index">
                      <td><input type="text" v-model="v.size" required class="form-control tab-input" placeholder="Ví dụ: M..."></td>
                      <td><input type="text" v-model="v.color" required class="form-control tab-input" placeholder="Ví dụ: Đen..."></td>
                      <td><input type="number" min="0" v-model.number="v.stock" required class="form-control tab-input" placeholder="0"></td>
                      <td><input type="text" v-model="v.sku" class="form-control tab-input" placeholder="SKU..."></td>
                      <td><button type="button" @click="removeVariantRow(index)" class="del-var-row-btn">&times;</button></td>
                    </tr>
                  </tbody>
                </table>
              </div>
            </div>
  
            <div class="modal-actions">
              <button type="button" @click="showModal = false" class="btn btn-outline">Huỷ bỏ</button>
              <button type="submit" class="btn btn-primary" :disabled="mainUploading || secUploading">
                Lưu sản phẩm
              </button>
            </div>
          </form>
        </div>
      </div>
    </Teleport>

    <!-- Custom Delete Confirmation Modal -->
    <Teleport to="body">
      <div v-if="showDeleteConfirm" class="modal-overlay">
        <div class="modal-content-sm card">
          <div class="modal-header">
            <h2>Xác nhận xoá</h2>
            <button @click="showDeleteConfirm = false" class="close-modal">&times;</button>
          </div>
          <div class="modal-body" style="margin: 20px 0;">
            <p>Bạn có chắc chắn muốn xoá hoàn toàn sản phẩm <strong>{{ productToDeleteName }}</strong>?</p>
            <p style="color: var(--gray); font-size: 13px; margin-top: 8px;">Hành động này sẽ xoá toàn bộ biến thể và ảnh phụ liên quan.</p>
          </div>
          <div class="modal-actions">
            <button @click="showDeleteConfirm = false" class="btn btn-outline">Huỷ bỏ</button>
            <button @click="confirmDeleteProduct" class="btn btn-danger">Xoá ngay</button>
          </div>
        </div>
      </div>
    </Teleport>

    <!-- Toast Notifications -->
    <Teleport to="body">
      <div v-if="notification.show" class="toast-notification" :class="notification.type">
        {{ notification.message }}
      </div>
    </Teleport>
  </div>
</template>

<script>
import { ref, reactive, onMounted } from 'vue';
import {
  validateProductName,
  validateProductPrice,
  validateOriginalPrice,
  validateImageFile,
  scrollToFirstError
} from '../../utils/validators';
import axios from 'axios';

export default {
  name: 'ProductManagementView',
  setup() {
    const products = ref([]);
    const categories = ref([]);
    const secondaryImages = ref([]);
    const loading = ref(true);
    
    const searchKeyword = ref('');
    const selectedCategory = ref(null);

    const showModal = ref(false);
    const isEditMode = ref(false);
    const mainUploading = ref(false);
    const secUploading = ref(false);
    const editId = ref(null);
    const modalError = ref('');

    const showDeleteConfirm = ref(false);
    const productToDeleteId = ref(null);
    const productToDeleteName = ref(null);

    const notification = reactive({
      show: false,
      message: '',
      type: 'success'
    });

    const prodForm = reactive({
      name: '',
      brand: '',
      categoryId: null,
      description: '',
      price: '',
      originalPrice: '',
      imageUrl: '',
      status: 'ACTIVE',
      variants: []
    });

    const errors = reactive({
      name: '',
      price: '',
      originalPrice: '',
      categoryId: '',
      imageUrl: '',
      variants: ''
    });

    const showToast = (message, type = 'success') => {
      notification.message = message;
      notification.type = type;
      notification.show = true;
      setTimeout(() => {
        notification.show = false;
      }, 3000);
    };

    const fetchCategories = async () => {
      try {
        const response = await axios.get('/api/categories');
        categories.value = response.data;
      } catch (err) {
        console.error('Lỗi tải danh mục:', err);
      }
    };

    const fetchProducts = async () => {
      loading.value = true;
      try {
        const params = {};
        if (searchKeyword.value) params.keyword = searchKeyword.value;
        if (selectedCategory.value) params.categoryId = selectedCategory.value;

        const response = await axios.get('/api/products', { params });
        products.value = response.data;
      } catch (err) {
        console.error('Lỗi tải sản phẩm:', err);
      } finally {
        loading.value = false;
      }
    };

    const fetchSecondaryData = async (id) => {
      try {
        const res = await axios.get(`/api/products/${id}`);
        secondaryImages.value = res.data.images || [];
        prodForm.variants = res.data.variants || [];
      } catch (err) {
        console.error(err);
      }
    };

    const openCreateModal = () => {
      isEditMode.value = false;
      editId.value = null;
      modalError.value = '';
      prodForm.name = '';
      prodForm.brand = '';
      prodForm.description = '';
      prodForm.price = '';
      prodForm.originalPrice = '';
      prodForm.imageUrl = '';
      prodForm.status = 'ACTIVE';
      prodForm.variants = [];
      if (categories.value.length > 0) {
        prodForm.categoryId = categories.value[0].id;
      }
      Object.keys(errors).forEach(k => errors[k] = '');
      showModal.value = true;
    };

    const openEditModal = async (prod) => {
      isEditMode.value = true;
      editId.value = prod.id;
      modalError.value = '';
      prodForm.name = prod.name;
      prodForm.brand = prod.brand || '';
      prodForm.categoryId = prod.categoryId;
      prodForm.description = prod.description || '';
      prodForm.price = prod.price;
      prodForm.originalPrice = prod.originalPrice || '';
      prodForm.imageUrl = prod.imageUrl;
      prodForm.status = prod.status;
      prodForm.variants = [];
      Object.keys(errors).forEach(k => errors[k] = '');
      
      showModal.value = true;
      await fetchSecondaryData(prod.id);
    };

    const uploadMainImage = async (event) => {
      const file = event.target.files[0];
      if (!file) return;

      const fRes = validateImageFile(file);
      if (!fRes.valid) {
        modalError.value = fRes.message;
        errors.imageUrl = fRes.message;
        return;
      }
      errors.imageUrl = '';
      modalError.value = '';

      const formData = new FormData();
      formData.append('file', file);
      
      mainUploading.value = true;
      try {
        const response = await axios.post('/api/admin/upload', formData, {
          headers: { 'Content-Type': 'multipart/form-data' }
        });
        prodForm.imageUrl = response.data.url;
      } catch (err) {
        console.error(err);
        modalError.value = err.response?.data?.message || 'Tải ảnh lên thất bại!';
      } finally {
        mainUploading.value = false;
      }
    };

    const uploadSecondaryImage = async (event) => {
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

      secUploading.value = true;
      try {
        const response = await axios.post('/api/admin/upload', formData, {
          headers: { 'Content-Type': 'multipart/form-data' }
        });
        await axios.post(`/api/admin/products/${editId.value}/images?imageUrl=${response.data.url}`);
        await fetchSecondaryData(editId.value);
      } catch (err) {
        console.error(err);
        modalError.value = err.response?.data?.message || 'Không thể tải ảnh phụ!';
      } finally {
        secUploading.value = false;
      }
    };

    const clearSecondaryImages = async () => {
      if (confirm('Xoá tất cả ảnh phụ của sản phẩm này?')) {
        try {
          await axios.delete(`/api/admin/products/${editId.value}/images`);
          secondaryImages.value = [];
        } catch (err) {
          console.error(err);
        }
      }
    };

    const addVariantRow = () => {
      errors.variants = '';
      prodForm.variants.push({
        size: 'M',
        color: 'Trắng',
        stock: 50,
        sku: 'SKU-' + Date.now().toString().substring(8)
      });
    };

    const removeVariantRow = (idx) => {
      errors.variants = '';
      prodForm.variants.splice(idx, 1);
    };

    const validateProductForm = () => {
      errors.name = '';
      errors.price = '';
      errors.originalPrice = '';
      errors.categoryId = '';
      errors.imageUrl = '';
      errors.variants = '';
      let isValid = true;

      const nRes = validateProductName(prodForm.name);
      if (!nRes.valid) {
        errors.name = nRes.message;
        isValid = false;
      }

      const pRes = validateProductPrice(prodForm.price);
      if (!pRes.valid) {
        errors.price = pRes.message;
        isValid = false;
      }

      const opRes = validateOriginalPrice(prodForm.originalPrice, prodForm.price);
      if (!opRes.valid) {
        errors.originalPrice = opRes.message;
        isValid = false;
      }

      if (!prodForm.categoryId) {
        errors.categoryId = 'Vui lòng chọn danh mục cho sản phẩm.';
        isValid = false;
      }

      if (!prodForm.imageUrl) {
        errors.imageUrl = 'Vui lòng tải lên ảnh đại diện sản phẩm.';
        isValid = false;
      }

      // If variants table is present
      if (isEditMode.value && prodForm.variants && prodForm.variants.length > 0) {
        const seenCombinations = new Set();
        for (let i = 0; i < prodForm.variants.length; i++) {
          const v = prodForm.variants[i];
          if (!v.size || !v.size.trim()) {
            errors.variants = `Dòng biến thể số ${i + 1} chưa nhập Size.`;
            isValid = false;
            break;
          }
          if (!v.color || !v.color.trim()) {
            errors.variants = `Dòng biến thể số ${i + 1} chưa nhập Màu sắc.`;
            isValid = false;
            break;
          }
          if (v.stock === null || v.stock === undefined || v.stock < 0) {
            errors.variants = `Dòng biến thể số ${i + 1} tồn kho không hợp lệ (phải >= 0).`;
            isValid = false;
            break;
          }
          const comboKey = v.size.trim().toUpperCase() + '___' + v.color.trim().toUpperCase();
          if (seenCombinations.has(comboKey)) {
            errors.variants = `Dòng biến thể số ${i + 1} có size "${v.size.trim()}" và màu "${v.color.trim()}" bị trùng lặp với dòng khác.`;
            isValid = false;
            break;
          }
          seenCombinations.add(comboKey);
        }
      }

      return isValid;
    };

    const saveProduct = async () => {
      modalError.value = '';
      if (!validateProductForm()) {
        scrollToFirstError('.modal-content-lg');
        return;
      }

      try {
        let savedProd;
        if (isEditMode.value) {
          const res = await axios.put(`/api/admin/products/${editId.value}`, {
            name: prodForm.name.trim(),
            brand: prodForm.brand ? prodForm.brand.trim() : null,
            categoryId: prodForm.categoryId,
            description: prodForm.description ? prodForm.description.trim() : null,
            price: prodForm.price,
            originalPrice: prodForm.originalPrice || null,
            imageUrl: prodForm.imageUrl,
            status: prodForm.status
          });
          savedProd = res.data;

          // Save variants
          await axios.post(`/api/admin/products/${editId.value}/variants`, prodForm.variants);
        } else {
          const res = await axios.post('/api/admin/products', {
            name: prodForm.name.trim(),
            brand: prodForm.brand ? prodForm.brand.trim() : null,
            categoryId: prodForm.categoryId,
            description: prodForm.description ? prodForm.description.trim() : null,
            price: prodForm.price,
            originalPrice: prodForm.originalPrice || null,
            imageUrl: prodForm.imageUrl,
            status: prodForm.status
          });
          savedProd = res.data;
        }

        showModal.value = false;
        showToast(isEditMode.value ? 'Cập nhật sản phẩm thành công!' : 'Thêm sản phẩm mới thành công!');
        fetchProducts();
      } catch (err) {
        console.error(err);
        modalError.value = err.response?.data?.message || 'Không thể lưu sản phẩm.';
        scrollToFirstError('.modal-content-lg');
      }
    };

    const handleDeleteProduct = (prod) => {
      productToDeleteId.value = prod.id;
      productToDeleteName.value = prod.name;
      showDeleteConfirm.value = true;
    };

    const confirmDeleteProduct = async () => {
      if (!productToDeleteId.value) return;

      try {
        await axios.delete(`/api/admin/products/${productToDeleteId.value}`);
        showToast(`Đã xoá sản phẩm "${productToDeleteName.value}" thành công!`);
        fetchProducts();
      } catch (err) {
        console.error(err);
        showToast('Có lỗi xảy ra khi xoá sản phẩm.', 'error');
      } finally {
        showDeleteConfirm.value = false;
        productToDeleteId.value = null;
        productToDeleteName.value = null;
      }
    };

    const formatCurrency = (val) => {
      if (!val) return '0đ';
      return new Intl.NumberFormat('vi-VN', { style: 'currency', currency: 'VND' }).format(val);
    };

    onMounted(() => {
      fetchCategories();
      fetchProducts();
    });

    return {
      products,
      categories,
      secondaryImages,
      loading,
      searchKeyword,
      selectedCategory,
      showModal,
      isEditMode,
      prodForm,
      errors,
      modalError,
      mainUploading,
      secUploading,
      openCreateModal,
      openEditModal,
      uploadMainImage,
      uploadSecondaryImage,
      clearSecondaryImages,
      addVariantRow,
      removeVariantRow,
      saveProduct,
      handleDeleteProduct,
      confirmDeleteProduct,
      showDeleteConfirm,
      productToDeleteName,
      notification,
      formatCurrency,
      fetchProducts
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

.search-card {
  margin-bottom: 30px;
}

.search-inputs {
  display: grid;
  grid-template-columns: 2fr 1fr;
  gap: 20px;
}

.prod-thumb {
  width: 50px;
  height: 50px;
  border-radius: var(--radius-sm);
  overflow: hidden;
  border: 1px solid var(--border);
  background-color: var(--gray-light);
}

.prod-thumb img {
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

/* Modal Styling - Extra Large size for products config */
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

.modal-content-lg {
  width: 900px;
  max-height: 90vh;
  overflow-y: auto;
  padding: 40px;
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

.form-columns {
  display: grid;
  grid-template-columns: 1fr 1fr;
  gap: 30px;
}

.advanced-configs {
  margin-top: 30px;
}

.details-divider {
  height: 1px;
  background: var(--border);
  margin: 24px 0;
}

.config-widget h3 {
  font-size: 16px;
  margin-bottom: 16px;
  color: var(--primary);
}

.config-header {
  display: flex;
  justify-content: space-between;
  align-items: center;
  margin-bottom: 16px;
}

.sec-images-row {
  display: flex;
  gap: 12px;
  flex-wrap: wrap;
  margin-bottom: 12px;
}

.sec-img-item {
  width: 80px;
  height: 80px;
  border-radius: var(--radius-sm);
  overflow: hidden;
  border: 1px solid var(--border);
}

.sec-img-item img {
  width: 100%;
  height: 100%;
  object-fit: cover;
}

.sec-img-upload-btn {
  width: 80px;
  height: 80px;
  border: 2px dashed var(--border);
  border-radius: var(--radius-sm);
}

.sec-upload-label {
  display: flex;
  align-items: center;
  justify-content: center;
  width: 100%;
  height: 100%;
  font-size: 24px;
  color: var(--gray);
  cursor: pointer;
}

.clear-sec-btn {
  margin-top: 8px;
}

/* Variant management table styling */
.variant-mgmt-table {
  width: 100%;
  border-collapse: collapse;
}

.variant-mgmt-table th, .variant-mgmt-table td {
  padding: 10px;
  border: 1px solid var(--border);
}

.variant-mgmt-table th {
  background: var(--gray-light);
  font-size: 13px;
  text-align: left;
}

.tab-input {
  padding: 6px 12px;
  font-size: 13px;
  border-radius: var(--radius-sm);
}

.del-var-row-btn {
  background: transparent;
  border: none;
  color: #e74c3c;
  font-size: 20px;
  cursor: pointer;
}

.modal-actions {
  display: flex;
  justify-content: flex-end;
  gap: 16px;
  margin-top: 30px;
}

/* Image Upload styles */
.image-upload-wrapper {
  border: 2px dashed var(--border);
  border-radius: var(--radius);
  padding: 16px;
  text-align: center;
  background-color: var(--gray-light);
}

.img-preview {
  position: relative;
  max-height: 120px;
  overflow: hidden;
}

.img-preview img {
  max-width: 100%;
  max-height: 120px;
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
}

.file-input-hide { display: none; }
.upload-label {
  display: block;
  cursor: pointer;
  font-weight: 600;
  color: var(--primary);
  padding: 16px;
}

.uploading-text {
  font-size: 12px;
  color: var(--primary);
}

.text-center { text-align: center; }
.text-gray { color: var(--gray); }

.loader {
  text-align: center;
  padding: 60px;
}

.modal-content-sm {
  width: 450px;
  padding: 30px;
}

.toast-notification {
  position: fixed;
  bottom: 20px;
  right: 20px;
  padding: 16px 24px;
  border-radius: var(--radius);
  color: var(--white);
  font-weight: 600;
  box-shadow: var(--shadow-lg);
  z-index: 9999;
  animation: slideIn 0.3s ease forwards;
}
.toast-notification.success {
  background-color: #2ecc71;
}
.toast-notification.error {
  background-color: #e74c3c;
}
@keyframes slideIn {
  from { transform: translateX(100%); opacity: 0; }
  to { transform: translateX(0); opacity: 1; }
}

.cat-tag {
  display: inline-block;
  padding: 3px 8px;
  background-color: #f0f4f8;
  color: #334e68;
  border-radius: 6px;
  font-size: 12px;
  font-weight: 500;
}
</style>


