/**
 * EcoWaste Bank - Main JavaScript
 * Handles interactive features, animations, and API calls
 */

// ========== GLOBAL VARIABLES ==========
const API_URL = 'backend/api/';
let currentUser = null;

// ========== DOM CONTENT LOADED ==========
document.addEventListener('DOMContentLoaded', function() {
    initializeApp();
});

// ========== INITIALIZE APP ==========
function initializeApp() {
    // Mobile menu toggle
    const mobileMenuBtn = document.getElementById('mobileMenuBtn');
    const mobileMenu = document.getElementById('mobileMenu');
    
    if (mobileMenuBtn) {
        mobileMenuBtn.addEventListener('click', function() {
            mobileMenu.classList.toggle('hidden');
        });
    }
    
    // Scroll to top button
    const scrollToTopBtn = document.getElementById('scrollToTop');
    
    if (scrollToTopBtn) {
        window.addEventListener('scroll', function() {
            if (window.pageYOffset > 300) {
                scrollToTopBtn.classList.remove('hidden');
            } else {
                scrollToTopBtn.classList.add('hidden');
            }
            
            // Navbar scroll effect
            const navbar = document.getElementById('navbar');
            if (window.pageYOffset > 50 && navbar) {
                navbar.classList.add('navbar-scrolled');
            } else if (navbar) {
                navbar.classList.remove('navbar-scrolled');
            }
        });
        
        scrollToTopBtn.addEventListener('click', function() {
            window.scrollTo({
                top: 0,
                behavior: 'smooth'
            });
        });
    }
    
    // Initialize counters
    initializeCounters();
    
    // Initialize charts
    initializeCharts();
    
    // Check authentication
    checkAuthentication();
    
    // Smooth scroll for anchor links
    document.querySelectorAll('a[href^="#"]').forEach(anchor => {
        anchor.addEventListener('click', function (e) {
            e.preventDefault();
            const target = document.querySelector(this.getAttribute('href'));
            if (target) {
                target.scrollIntoView({
                    behavior: 'smooth',
                    block: 'start'
                });
            }
        });
    });
}

// ========== COUNTER ANIMATION ==========
function initializeCounters() {
    const counters = document.querySelectorAll('.counter');
    
    const observerOptions = {
        threshold: 0.5,
        rootMargin: '0px'
    };
    
    const observer = new IntersectionObserver(function(entries) {
        entries.forEach(entry => {
            if (entry.isIntersecting) {
                const counter = entry.target;
                const target = parseInt(counter.getAttribute('data-target'));
                const duration = 2000;
                const step = target / (duration / 16);
                let current = 0;
                
                const updateCounter = () => {
                    current += step;
                    if (current < target) {
                        counter.textContent = Math.floor(current);
                        requestAnimationFrame(updateCounter);
                    } else {
                        counter.textContent = target;
                    }
                };
                
                updateCounter();
                observer.unobserve(counter);
            }
        });
    }, observerOptions);
    
    counters.forEach(counter => observer.observe(counter));
}

// ========== INITIALIZE CHARTS ==========
function initializeCharts() {
    // Waste trend chart on homepage
    const wasteChart = document.getElementById('wasteChart');
    
    if (wasteChart) {
        const ctx = wasteChart.getContext('2d');
        new Chart(ctx, {
            type: 'line',
            data: {
                labels: ['Jan', 'Feb', 'Mar', 'Apr', 'Mei', 'Jun'],
                datasets: [{
                    label: 'Sampah Terkumpul (kg)',
                    data: [450, 520, 680, 750, 820, 950],
                    borderColor: '#ffffff',
                    backgroundColor: 'rgba(255, 255, 255, 0.1)',
                    tension: 0.4,
                    fill: true,
                    pointRadius: 6,
                    pointHoverRadius: 8,
                    pointBackgroundColor: '#ffffff',
                    pointBorderColor: '#10B981',
                    pointBorderWidth: 3
                }]
            },
            options: {
                responsive: true,
                maintainAspectRatio: false,
                plugins: {
                    legend: {
                        display: true,
                        labels: {
                            color: '#ffffff',
                            font: {
                                size: 14
                            }
                        }
                    },
                    tooltip: {
                        backgroundColor: 'rgba(0, 0, 0, 0.8)',
                        padding: 12,
                        titleFont: {
                            size: 14
                        },
                        bodyFont: {
                            size: 14
                        }
                    }
                },
                scales: {
                    y: {
                        beginAtZero: true,
                        ticks: {
                            color: '#ffffff'
                        },
                        grid: {
                            color: 'rgba(255, 255, 255, 0.1)'
                        }
                    },
                    x: {
                        ticks: {
                            color: '#ffffff'
                        },
                        grid: {
                            color: 'rgba(255, 255, 255, 0.1)'
                        }
                    }
                }
            }
        });
    }
}

// ========== AUTHENTICATION ==========
async function checkAuthentication() {
    // First check localStorage
    const storedUser = localStorage.getItem('user');
    const storedToken = localStorage.getItem('token');
    
    if (storedUser && storedToken) {
        try {
            currentUser = JSON.parse(storedUser);
            updateUIForAuthenticatedUser();
        } catch (error) {
            console.error('Failed to parse stored user:', error);
            localStorage.removeItem('user');
            localStorage.removeItem('token');
        }
    }
    
    // Then verify with backend
    try {
        const response = await fetch(API_URL + 'auth.php?action=check', {
            credentials: 'include',
            headers: {
                'Authorization': 'Bearer ' + (storedToken || '')
            }
        });
        
        // Handle 401 gracefully
        if (response.status === 401) {
            if (storedUser) {
                localStorage.removeItem('user');
                localStorage.removeItem('token');
                currentUser = null;
            }
            return;
        }
        
        const data = await response.json();
        
        if (data.authenticated) {
            currentUser = data.user;
            localStorage.setItem('user', JSON.stringify(data.user));
            updateUIForAuthenticatedUser();
        } else if (storedUser) {
            // Clear invalid stored data
            localStorage.removeItem('user');
            localStorage.removeItem('token');
            currentUser = null;
        }
    } catch (error) {
        console.error('Auth check failed:', error);
    }
}

function updateUIForAuthenticatedUser() {
    // Update navigation for authenticated users
    const loginLink = document.querySelector('a[href="login.html"]');
    const registerLink = document.querySelector('a[href="register.html"]');
    
    if (loginLink && registerLink && currentUser) {
        const dashboardUrl = getDashboardUrl(currentUser.role);
        loginLink.textContent = currentUser.full_name;
        loginLink.href = dashboardUrl;
        registerLink.textContent = 'Dashboard';
        registerLink.href = dashboardUrl;
    }
}

function getDashboardUrl(role) {
    switch(role) {
        case 'nasabah':
            return 'dashboard-nasabah.html';
        case 'petugas':
            return 'dashboard-petugas.html';
        case 'admin':
            return 'dashboard-admin.html';
        default:
            return 'login.html';
    }
}

// ========== FORM VALIDATION ==========
function validateForm(formId) {
    const form = document.getElementById(formId);
    if (!form) return false;
    
    let isValid = true;
    const inputs = form.querySelectorAll('input[required], select[required], textarea[required]');
    
    inputs.forEach(input => {
        if (!input.value.trim()) {
            showInputError(input, 'Field ini wajib diisi');
            isValid = false;
        } else {
            clearInputError(input);
            
            // Validate email
            if (input.type === 'email' && !validateEmail(input.value)) {
                showInputError(input, 'Format email tidak valid');
                isValid = false;
            }
            
            // Validate phone
            if (input.type === 'tel' && !validatePhone(input.value)) {
                showInputError(input, 'Format nomor telepon tidak valid');
                isValid = false;
            }
            
            // Validate password match
            if (input.name === 'confirm_password') {
                const password = form.querySelector('input[name="password"]');
                if (password && input.value !== password.value) {
                    showInputError(input, 'Password tidak cocok');
                    isValid = false;
                }
            }
        }
    });
    
    return isValid;
}

function showInputError(input, message) {
    input.classList.add('error');
    
    let errorDiv = input.nextElementSibling;
    if (!errorDiv || !errorDiv.classList.contains('form-error')) {
        errorDiv = document.createElement('div');
        errorDiv.className = 'form-error';
        input.parentNode.insertBefore(errorDiv, input.nextSibling);
    }
    errorDiv.textContent = message;
}

function clearInputError(input) {
    input.classList.remove('error');
    const errorDiv = input.nextElementSibling;
    if (errorDiv && errorDiv.classList.contains('form-error')) {
        errorDiv.remove();
    }
}

function validateEmail(email) {
    const re = /^[^\s@]+@[^\s@]+\.[^\s@]+$/;
    return re.test(email);
}

function validatePhone(phone) {
    const re = /^[0-9]{10,13}$/;
    return re.test(phone.replace(/[\s-]/g, ''));
}

// ========== API FUNCTIONS ==========
async function apiCall(endpoint, method = 'GET', data = null) {
    try {
        const options = {
            method: method,
            headers: {
                'Content-Type': 'application/json'
            },
            credentials: 'include'
        };
        
        // Add Authorization header if token exists
        const token = localStorage.getItem('token');
        if (token) {
            options.headers['Authorization'] = 'Bearer ' + token;
        }
        
        if (data) {
            options.body = JSON.stringify(data);
        }
        
        const response = await fetch(API_URL + endpoint, options);
        
        // Parse response body
        const text = await response.text();
        let result;
        try {
            result = JSON.parse(text);
        } catch (e) {
            console.error('Failed to parse JSON:', text);
            // Return error object instead of throwing
            return { 
                success: false, 
                error: 'Invalid response from server',
                _parseError: true 
            };
        }
        
        // Always return the result object, let calling code decide how to handle it
        // Don't throw errors for HTTP error status codes
        if (!response.ok) {
            console.warn('API response not OK:', response.status, response.statusText);
            console.warn('Response body:', result);
        }
        
        console.log('API call complete:', endpoint, result);
        return result;
    } catch (error) {
        console.error('API call failed:', error);
        throw error;
    }
}

// ========== LOGIN FUNCTION ==========
async function handleLogin(event) {
    event.preventDefault();
    
    const form = event.target;
    if (!validateForm(form.id)) return;
    
    const username = form.username.value;
    const password = form.password.value;
    
    showLoading();
    
    try {
        console.log('Attempting login for user:', username);
        const response = await apiCall('auth.php?action=login', 'POST', {
            username: username,
            password: password
        });
        
        console.log('Login response:', response);
        hideLoading();
        
        if (response.success) {
            // Store user info and token in localStorage
            localStorage.setItem('token', response.token);
            localStorage.setItem('user', JSON.stringify(response.user));
            
            showAlert('success', 'Login berhasil! Mengalihkan...');
            setTimeout(() => {
                window.location.href = getDashboardUrl(response.user.role);
            }, 1500);
        } else {
            showAlert('danger', response.error || 'Login gagal');
        }
    } catch (error) {
        console.error('Login error:', error);
        hideLoading();
        showAlert('danger', 'Terjadi kesalahan saat login: ' + error.message);
    }
}

// ========== REGISTER FUNCTION ==========
async function handleRegister(event) {
    event.preventDefault();
    
    const form = event.target;
    if (!validateForm(form.id)) return;
    
    const formData = {
        username: form.username.value,
        email: form.email.value,
        password: form.password.value,
        full_name: form.full_name.value,
        phone: form.phone.value,
        address: form.address.value
    };
    
    showLoading();
    
    try {
        const response = await apiCall('auth.php?action=register', 'POST', formData);
        
        hideLoading();
        
        if (response.success) {
            showAlert('success', 'Registrasi berhasil! Silakan login.');
            setTimeout(() => {
                window.location.href = 'login.html';
            }, 2000);
        } else {
            showAlert('danger', response.error || response.message || 'Registrasi gagal');
        }
    } catch (error) {
        hideLoading();
        console.error('Registration error:', error);
        showAlert('danger', error.message || 'Terjadi kesalahan saat registrasi');
    }
}

// ========== LOGOUT FUNCTION ==========
async function handleLogout() {
    if (confirm('Apakah Anda yakin ingin logout?')) {
        showLoading();
        
        try {
            const response = await apiCall('auth.php?action=logout');
            
            hideLoading();
            
            // Clear localStorage
            localStorage.removeItem('token');
            localStorage.removeItem('user');
            currentUser = null;
            
            if (response.success) {
                showAlert('success', 'Logout berhasil');
                setTimeout(() => {
                    window.location.href = 'index.html';
                }, 1000);
            }
        } catch (error) {
            hideLoading();
            // Clear localStorage even if API call fails
            localStorage.removeItem('token');
            localStorage.removeItem('user');
            currentUser = null;
            showAlert('danger', 'Terjadi kesalahan saat logout');
        }
    }
}

// ========== UI HELPERS ==========
function showLoading() {
    const loadingHTML = `
        <div class="loading-overlay" id="loadingOverlay">
            <div class="spinner"></div>
        </div>
    `;
    document.body.insertAdjacentHTML('beforeend', loadingHTML);
}

function hideLoading() {
    const overlay = document.getElementById('loadingOverlay');
    if (overlay) {
        overlay.remove();
    }
}

function showAlert(type, message) {
    const alertHTML = `
        <div class="alert alert-${type}" style="position: fixed; top: 80px; right: 20px; z-index: 10000; min-width: 300px; animation: slideInUp 0.3s ease;">
            <i class="fas fa-${getAlertIcon(type)}"></i>
            <span>${message}</span>
        </div>
    `;
    
    document.body.insertAdjacentHTML('beforeend', alertHTML);
    
    setTimeout(() => {
        const alert = document.querySelector('.alert:last-of-type');
        if (alert) {
            alert.style.opacity = '0';
            setTimeout(() => alert.remove(), 300);
        }
    }, 3000);
}

function getAlertIcon(type) {
    switch(type) {
        case 'success': return 'check-circle';
        case 'danger': return 'exclamation-circle';
        case 'warning': return 'exclamation-triangle';
        case 'info': return 'info-circle';
        default: return 'bell';
    }
}

// ========== MODAL FUNCTIONS ==========
function openModal(modalId) {
    const modal = document.getElementById(modalId);
    if (modal) {
        modal.classList.add('active');
    }
}

function closeModal(modalId) {
    const modal = document.getElementById(modalId);
    if (modal) {
        modal.classList.remove('active');
    }
}

// Close modal when clicking outside
window.addEventListener('click', function(event) {
    if (event.target.classList.contains('modal')) {
        event.target.classList.remove('active');
    }
});

// ========== FORMAT HELPERS ==========
function formatCurrency(amount) {
    return new Intl.NumberFormat('id-ID', {
        style: 'currency',
        currency: 'IDR',
        minimumFractionDigits: 0
    }).format(amount);
}

function formatNumber(number) {
    return new Intl.NumberFormat('id-ID').format(number);
}

function formatDate(dateString) {
    const date = new Date(dateString);
    return new Intl.DateTimeFormat('id-ID', {
        day: '2-digit',
        month: 'long',
        year: 'numeric'
    }).format(date);
}

function formatDateTime(dateString) {
    const date = new Date(dateString);
    return new Intl.DateTimeFormat('id-ID', {
        day: '2-digit',
        month: 'long',
        year: 'numeric',
        hour: '2-digit',
        minute: '2-digit'
    }).format(date);
}

// ========== EXPORT FUNCTIONS ==========
function exportToCSV(data, filename) {
    const csv = convertToCSV(data);
    const blob = new Blob([csv], { type: 'text/csv' });
    const url = window.URL.createObjectURL(blob);
    const a = document.createElement('a');
    a.href = url;
    a.download = filename + '.csv';
    a.click();
    window.URL.revokeObjectURL(url);
}

function convertToCSV(data) {
    if (!data || data.length === 0) return '';
    
    const headers = Object.keys(data[0]);
    const csvRows = [];
    
    // Add headers
    csvRows.push(headers.join(','));
    
    // Add data
    for (const row of data) {
        const values = headers.map(header => {
            const value = row[header];
            return `"${value}"`;
        });
        csvRows.push(values.join(','));
    }
    
    return csvRows.join('\n');
}

// ========== PRINT FUNCTION ==========
function printElement(elementId) {
    const element = document.getElementById(elementId);
    if (!element) return;
    
    const printWindow = window.open('', '', 'height=600,width=800');
    printWindow.document.write('<html><head><title>Print</title>');
    printWindow.document.write('<link rel="stylesheet" href="assets/css/style.css">');
    printWindow.document.write('</head><body>');
    printWindow.document.write(element.innerHTML);
    printWindow.document.write('</body></html>');
    printWindow.document.close();
    printWindow.print();
}

// ========== DARK MODE TOGGLE ==========
function toggleDarkMode() {
    document.body.classList.toggle('dark-mode');
    const isDarkMode = document.body.classList.contains('dark-mode');
    localStorage.setItem('darkMode', isDarkMode);
}

// Check and apply dark mode on load
if (localStorage.getItem('darkMode') === 'true') {
    document.body.classList.add('dark-mode');
}

// ========== UTILITY FUNCTIONS ==========
function debounce(func, wait) {
    let timeout;
    return function executedFunction(...args) {
        const later = () => {
            clearTimeout(timeout);
            func(...args);
        };
        clearTimeout(timeout);
        timeout = setTimeout(later, wait);
    };
}

function throttle(func, limit) {
    let inThrottle;
    return function() {
        const args = arguments;
        const context = this;
        if (!inThrottle) {
            func.apply(context, args);
            inThrottle = true;
            setTimeout(() => inThrottle = false, limit);
        }
    };
}

// ========== AUTHENTICATION HELPERS ==========
function isAuthenticated() {
    return localStorage.getItem('token') !== null && localStorage.getItem('user') !== null;
}

function getToken() {
    return localStorage.getItem('token') || '';
}

function getUserRole() {
    try {
        const user = JSON.parse(localStorage.getItem('user'));
        return user?.role || null;
    } catch {
        return null;
    }
}

function logout() {
    if (confirm('Apakah Anda yakin ingin keluar?')) {
        // Clear localStorage
        localStorage.removeItem('token');
        localStorage.removeItem('user');
        localStorage.removeItem('role');
        localStorage.clear();
        
        // Clear sessionStorage
        sessionStorage.clear();
        
        // Call logout API to clear server session
        fetch(API_URL + 'auth.php?action=logout', {
            method: 'POST',
            credentials: 'include'
        }).then(() => {
            // Redirect to login
            window.location.href = 'login.html';
        }).catch(() => {
            // Even if API call fails, still redirect
            window.location.href = 'login.html';
        });
    }
}

// ========== EXPORT FOR USE IN OTHER FILES ==========
if (typeof module !== 'undefined' && module.exports) {
    module.exports = {
        apiCall,
        formatCurrency,
        formatNumber,
        formatDate,
        formatDateTime,
        showAlert,
        showLoading,
        hideLoading,
        validateForm
    };
}
