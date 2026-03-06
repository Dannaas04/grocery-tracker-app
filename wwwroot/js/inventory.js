$(document).ready(function () {
    requireLogin();
    loadUserInfo();
    loadInventory();

    let allItems = [];
    let currentEditId = null;

   
    const today = new Date().toISOString().split('T')[0];
    $('#item-expiry').attr('min', today);

    
    $('#logout-btn').on('click', function () {
        if (confirm('Are you sure you want to logout?')) {
            apiCall(API.AUTH.LOGOUT, 'POST')
                .always(() => window.location.href = 'Login.html');
        }
    });

    
    $('#add-item-btn').on('click', function () {
        currentEditId = null;
        $('#modal-title').text('Add New Item');
        $('#item-form')[0].reset();

       
        const tomorrow = new Date();
        tomorrow.setDate(tomorrow.getDate() + 1);
        const year = tomorrow.getFullYear();
        const month = String(tomorrow.getMonth() + 1).padStart(2, '0');
        const day = String(tomorrow.getDate()).padStart(2, '0');
        $('#item-expiry').val(`${year}-${month}-${day}`);

        $('#item-modal').css('display', 'flex').hide().fadeIn(300);
    });

    
    $('#cancel-btn').on('click', function () {
        $('#item-modal').fadeOut(300);
    });

    
    $('#search-input').on('input', function () {
        filterAndRender();
    });

    
    $('#category-filter').on('change', function () {
        filterAndRender();
    });

    
    $('#grid-view-btn, #list-view-btn').on('click', function () {
        $('.view-btn').removeClass('active');
        $(this).addClass('active');
        filterAndRender();
    });

  
    $('#item-form').on('submit', function (e) {
        e.preventDefault();

       
        const name = $('#item-name').val().trim();
        const quantity = parseFloat($('#item-quantity').val());
        const unit = $('#item-unit').val();
        const category = $('#item-category').val();
        const expiryDateInput = $('#item-expiry').val();
        const barcode = $('#item-barcode').val().trim();

        
        if (!name) {
            alert('Please enter item name');
            $('#item-name').focus();
            return;
        }

        if (!quantity || quantity <= 0 || isNaN(quantity)) {
            alert('Please enter a valid quantity');
            $('#item-quantity').focus();
            return;
        }

        if (!unit) {
            alert('Please select a unit');
            $('#item-unit').focus();
            return;
        }

        if (!category) {
            alert('Please select a category');
            $('#item-category').focus();
            return;
        }

       
        if (!expiryDateInput) {
            alert('Please select an expiry date');
            $('#item-expiry').focus();
            return;
        }

       
        const dateObj = new Date(expiryDateInput + 'T00:00:00');
        if (isNaN(dateObj.getTime())) {
            alert('Invalid date format. Please select a valid date.');
            $('#item-expiry').focus();
            return;
        }

        
        const today = new Date();
        today.setHours(0, 0, 0, 0);
        if (dateObj < today) {
            if (!confirm('This date is in the past. Are you sure you want to continue?')) {
                return;
            }
        }

        
        const year = dateObj.getFullYear();
        const month = String(dateObj.getMonth() + 1).padStart(2, '0');
        const day = String(dateObj.getDate()).padStart(2, '0');
        const formattedDate = `${year}-${month}-${day}T00:00:00`;

        console.log('Submitting item with date:', formattedDate);

        const item = {
            Name: name,
            Quantity: quantity,
            Unit: unit,
            Category: category,
            ExpiryDate: formattedDate,
            Barcode: barcode || null
        };

        console.log('Item data:', item);

        if (currentEditId) {
            updateItem(currentEditId, item);
        } else {
            createItem(item);
        }
    });

    function loadUserInfo() {
        apiCall(API.AUTH.VALIDATE)
            .done(function (response) {
                if (response.Success && response.Data && response.Data.User) {
                    const user = response.Data.User;
                    $('#user-name').text(user.Name);
                    const initials = user.Name.split(' ').map(w => w[0]).join('').toUpperCase();
                    $('#user-avatar').text(initials);
                }
            });
    }

    function loadInventory() {
        console.log('Loading inventory...');

        apiCall(API.INVENTORY.ALL)
            .done(function (response) {
                console.log('Inventory response:', response);

                if (response.Success && response.Data) {
                    console.log('Items loaded:', response.Data.length);
                    allItems = response.Data;
                    filterAndRender();
                } else {
                    console.error('Failed to load inventory:', response.Message);
                    alert('Failed to load inventory: ' + (response.Message || 'Unknown error'));
                }
            })
            .fail(function (xhr, status, error) {
                console.error('Failed to load inventory:', xhr);
                console.error('Status:', status);
                console.error('Error:', error);
                console.error('Response:', xhr.responseText);

                alert('Failed to load inventory. Check console for details. Error: ' + error);
            });
    }

    function filterAndRender() {
        const searchTerm = $('#search-input').val().toLowerCase();
        const categoryFilter = $('#category-filter').val();

        let filtered = allItems.filter(item => {
            const matchesSearch = item.Name.toLowerCase().includes(searchTerm);
            const matchesCategory = !categoryFilter || item.Category === categoryFilter;
            return matchesSearch && matchesCategory;
        });

        $('#item-count').text(filtered.length + ' items in your inventory');
        renderItems(filtered);
    }

    function renderItems(items) {
        const $container = $('#inventory-grid');
        $container.empty();

        if (items.length === 0) {
            $container.html('<p style="text-align: center; padding: 3rem; color: #64748b; grid-column: 1/-1;">No items found</p>');
            return;
        }

        console.log('Rendering items:', items.length);
        if (items.length > 0) {
            console.log('Sample item:', items[0]);
            console.log('Sample ExpiryDate:', items[0].ExpiryDate);
        }

        items.forEach(function (item) {
            const daysLeft = getDaysLeft(item.ExpiryDate);
            const statusBadge = getStatusBadge(daysLeft);
            const categoryBadge = getCategoryBadge(item.Category);

            console.log(`Item: ${item.Name}, ExpiryDate: ${item.ExpiryDate}, DaysLeft: ${daysLeft}`);

            const $card = $(`
                <div class="inventory-card">
                    <div class="card-header">
                        <div class="card-badges">
                            ${categoryBadge}
                            ${statusBadge}
                        </div>
                    </div>
                    <div class="card-title">${item.Name}</div>
                    <div class="card-quantity">${item.Quantity} ${item.Unit}</div>
                    <div class="card-expiry">Expires: ${formatDate(item.ExpiryDate)}</div>
                    <div class="card-actions">
                        <button class="btn-icon edit-btn" data-id="${item.Id}">✏️</button>
                        <button class="btn-icon btn-delete delete-btn" data-id="${item.Id}">🗑️</button>
                    </div>
                </div>
            `);

            $container.append($card);
        });

        
        $('.edit-btn').on('click', function () {
            const id = $(this).data('id');
            editItem(id);
        });

       
        $('.delete-btn').on('click', function () {
            const id = $(this).data('id');
            deleteItem(id);
        });
    }

    function createItem(item) {
        console.log('Creating item:', item);

        apiCall(API.INVENTORY.CREATE, 'POST', item)
            .done(function (response) {
                if (response.Success) {
                    $('#item-modal').fadeOut(300);
                    loadInventory();
                    alert('Item added successfully!');
                } else {
                    alert('Failed to create item: ' + response.Message);
                }
            })
            .fail(function (xhr) {
                console.error('Create failed:', xhr);
                const errorMsg = xhr.responseJSON ? xhr.responseJSON.Message : xhr.statusText;
                alert('Failed to create item: ' + errorMsg);
            });
    }

    function editItem(id) {
        const item = allItems.find(i => i.Id === id);
        if (!item) return;

        currentEditId = id;
        $('#modal-title').text('Edit Item');
        $('#item-name').val(item.Name);
        $('#item-quantity').val(item.Quantity);
        $('#item-unit').val(item.Unit);
        $('#item-category').val(item.Category);

        
        const expiryDate = new Date(item.ExpiryDate);
        const year = expiryDate.getFullYear();
        const month = String(expiryDate.getMonth() + 1).padStart(2, '0');
        const day = String(expiryDate.getDate()).padStart(2, '0');
        $('#item-expiry').val(`${year}-${month}-${day}`);

        $('#item-barcode').val(item.Barcode || '');

        $('#item-modal').css('display', 'flex').hide().fadeIn(300);
    }

    function updateItem(id, item) {
        console.log('Updating item:', item);

        apiCall(API.INVENTORY.UPDATE + '&id=' + id, 'POST', item)
            .done(function (response) {
                if (response.Success) {
                    $('#item-modal').fadeOut(300);
                    loadInventory();
                    alert('Item updated successfully!');
                } else {
                    alert('Failed to update item: ' + response.Message);
                }
            })
            .fail(function (xhr) {
                console.error('Update failed:', xhr);
                const errorMsg = xhr.responseJSON ? xhr.responseJSON.Message : xhr.statusText;
                alert('Failed to update item: ' + errorMsg);
            });
    }

    function deleteItem(id) {
        if (!confirm('Are you sure you want to delete this item?')) return;

        apiCall(API.INVENTORY.DELETE + '&id=' + id, 'POST')
            .done(function (response) {
                if (response.Success) {
                    loadInventory();
                    alert('Item deleted successfully!');
                } else {
                    alert('Failed to delete item: ' + response.Message);
                }
            })
            .fail(function (xhr) {
                console.error('Delete failed:', xhr);
                alert('Failed to delete item');
            });
    }
});