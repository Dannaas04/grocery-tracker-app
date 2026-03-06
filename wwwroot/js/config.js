  
    const API_BASE_URL = '';

    const API = {
        AUTH: {
            LOGIN: `${API_BASE_URL}/AuthHandler.ashx?action=login`,
            SIGNUP: `${API_BASE_URL}/AuthHandler.ashx?action=signup`,
            LOGOUT: `${API_BASE_URL}/AuthHandler.ashx?action=logout`,
            VALIDATE: `${API_BASE_URL}/AuthHandler.ashx?action=validate`
        },
        INVENTORY: {
            ALL: `${API_BASE_URL}/InventoryHandler.ashx?action=all`,
            STATS: `${API_BASE_URL}/InventoryHandler.ashx?action=stats`,
            EXPIRING: `${API_BASE_URL}/InventoryHandler.ashx?action=expiring`,
            CREATE: `${API_BASE_URL}/InventoryHandler.ashx?action=create`,
            UPDATE: `${API_BASE_URL}/InventoryHandler.ashx?action=update`,
            DELETE: `${API_BASE_URL}/InventoryHandler.ashx?action=delete`
        },
        SHOPPING: {
            ALL: `${API_BASE_URL}/ShoppingHandler.ashx?action=all`,
            GROUPED: `${API_BASE_URL}/ShoppingHandler.ashx?action=grouped`,
            STATS: `${API_BASE_URL}/ShoppingHandler.ashx?action=stats`,
            CREATE: `${API_BASE_URL}/ShoppingHandler.ashx?action=create`,
            TOGGLE: `${API_BASE_URL}/ShoppingHandler.ashx?action=toggle`,
            DELETE: `${API_BASE_URL}/ShoppingHandler.ashx?action=delete`,
            AUTO_GENERATE: `${API_BASE_URL}/ShoppingHandler.ashx?action=auto-generate`
        }
    };

    
    function apiCall(url, method = 'GET', data = null) {
        return $.ajax({
            url: url,
            method: method,
            data: data ? JSON.stringify(data) : null,
            contentType: data ? 'application/json' : undefined,
            dataType: 'json'
        });
    }

    function requireLogin() {
        apiCall(API.AUTH.VALIDATE).fail(function () {
            window.location.href = 'Login.html';
        });
    }

    function formatDate(dateString) {
        if (!dateString) return 'No date';

        try {
            let date;

            
            if (typeof dateString === 'string' && dateString.startsWith('/Date(')) {
                const timestamp = parseInt(dateString.match(/\d+/)[0]);
                date = new Date(timestamp);
            }
            
            else if (typeof dateString === 'string' && dateString.includes('T')) {
                const dateStr = dateString.split('T')[0];
                const parts = dateStr.split('-');
                date = new Date(parseInt(parts[0]), parseInt(parts[1]) - 1, parseInt(parts[2]));
            }
            
            else {
                date = new Date(dateString);
            }

            
            if (isNaN(date.getTime())) {
                console.error('Invalid date string:', dateString);
                return 'Invalid Date';
            }

            const year = date.getFullYear();
            const month = String(date.getMonth() + 1).padStart(2, '0');
            const day = String(date.getDate()).padStart(2, '0');

            return `${month}/${day}/${year}`;
        } catch (e) {
            console.error('Date formatting error:', e, 'for date:', dateString);
            return 'Invalid Date';
        }
    }

    function getDaysLeft(expiryDate) {
        if (!expiryDate) return 0;

        try {
           
            const today = new Date();
            today.setHours(0, 0, 0, 0);

           
            let expiry;

            
            if (typeof expiryDate === 'string' && expiryDate.startsWith('/Date(')) {
                const timestamp = parseInt(expiryDate.match(/\d+/)[0]);
                expiry = new Date(timestamp);
            }
            
            else if (typeof expiryDate === 'string' && expiryDate.includes('T')) {
                const dateStr = expiryDate.split('T')[0];
                const parts = dateStr.split('-');
                expiry = new Date(parseInt(parts[0]), parseInt(parts[1]) - 1, parseInt(parts[2]));
            }
            
            else {
                expiry = new Date(expiryDate);
            }

            expiry.setHours(0, 0, 0, 0);

            if (isNaN(expiry.getTime())) {
                console.error('Invalid expiry date after parsing:', expiryDate);
                return 0;
            }

            const diffTime = expiry.getTime() - today.getTime();
            const diffDays = Math.floor(diffTime / (1000 * 60 * 60 * 24));

            return diffDays;
        } catch (e) {
            console.error('Error calculating days left:', e, 'for date:', expiryDate);
            return 0;
        }
    }

    function getStatusBadge(daysLeft) {
        if (daysLeft < 0) return '<span class="badge badge-expired">Expired</span>';
        if (daysLeft <= 3) return `<span class="badge badge-expiring">${daysLeft}d left</span>`;
        return `<span class="badge badge-fresh">${daysLeft}d left</span>`;
    }

    function getCategoryBadge(category) {
        const categoryClass = category.toLowerCase().replace(' ', '-');
        return `<span class="badge badge-${categoryClass}">${category}</span>`;
    }