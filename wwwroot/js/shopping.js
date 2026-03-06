
$(document).ready(function() {
    requireLogin();
    loadUserInfo();
    loadShoppingList();
    
    
    $('#logout-btn').on('click', function() {
        if (confirm('Are you sure you want to logout?')) {
            apiCall(API.AUTH.LOGOUT, 'POST')
                .always(() => window.location.href = 'Login.html');
        }
    });
    
    
    $('#add-item-btn').on('click', function() {
        $('#item-form')[0].reset();
        $('#item-modal').css('display', 'flex').hide().fadeIn(300);
    });
    
    
    $('#cancel-btn').on('click', function() {
        $('#item-modal').fadeOut(300);
    });
    
   
    $('#auto-generate-btn').on('click', function() {
        if (!confirm('This will add expiring items to your shopping list. Continue?')) return;
        
        const $btn = $(this);
        const originalText = $btn.text();
        $btn.text('Generating...').prop('disabled', true);
        
        apiCall(API.SHOPPING.AUTO_GENERATE, 'POST')
            .done(function(response) {
                if (response.Success) {
                    alert(response.Message);
                    loadShoppingList();
                } else {
                    alert('Failed to generate list: ' + response.Message);
                }
            })
            .fail(function() {
                alert('Failed to generate list');
            })
            .always(function() {
                $btn.text(originalText).prop('disabled', false);
            });
    });
    
  
    $('#share-btn').on('click', function() {
        alert('Share feature coming soon!');
    });
    
    
    $('#item-form').on('submit', function(e) {
        e.preventDefault();
        
        const item = {
            Name: $('#item-name').val(),
            Quantity: $('#item-quantity').val() || '',
            Category: $('#item-category').val()
        };
        
        createItem(item);
    });
    
    function loadUserInfo() {
        apiCall(API.AUTH.VALIDATE)
            .done(function(response) {
                if (response.Success && response.Data && response.Data.User) {
                    const user = response.Data.User;
                    $('#user-name').text(user.Name);
                    const initials = user.Name.split(' ').map(w => w[0]).join('').toUpperCase();
                    $('#user-avatar').text(initials);
                }
            });
    }
    
    function loadShoppingList() {
        
        apiCall(API.SHOPPING.GROUPED)
            .done(function(response) {
                if (response.Success && response.Data) {
                    renderGroupedItems(response.Data);
                    updateStats();
                }
            })
            .fail(function() {
                alert('Failed to load shopping list');
            });
    }
    
    function renderGroupedItems(groups) {
        const $container = $('#shopping-list-container');
        $container.empty();
        
        if (groups.length === 0) {
            $container.html('<p style="text-align: center; padding: 3rem; color: #64748b;">Your shopping list is empty</p>');
            return;
        }
        
        groups.forEach(function(group) {
            const categoryBadge = getCategoryBadge(group.Category);
            
            const $section = $(`
                <div class="category-section">
                    <div class="category-header">
                        ${categoryBadge}
                        <span class="category-count">${group.Count} items</span>
                    </div>
                    <div class="shopping-items" data-category="${group.Category}"></div>
                </div>
            `);
            
            const $items = $section.find('.shopping-items');
            
            group.Items.forEach(function(item) {
                const completedClass = item.Completed ? 'completed' : '';
                const checkmark = item.Completed ? '✓' : '';
                
                const $item = $(`
                    <div class="shopping-item ${completedClass}" data-id="${item.Id}">
                        <div class="checkbox">${checkmark}</div>
                        <div class="item-name">${item.Name}</div>
                        <div class="item-quantity">${item.Quantity}</div>
                        <button class="btn-icon btn-delete delete-item-btn" data-id="${item.Id}">🗑️</button>
                    </div>
                `);
                
                $items.append($item);
            });
            
            $container.append($section);
        });
        
       
        $('.checkbox').on('click', function() {
            const $item = $(this).closest('.shopping-item');
            const id = $item.data('id');
            toggleItem(id);
        });
        
        
        $('.delete-item-btn').on('click', function() {
            const id = $(this).data('id');
            deleteItem(id);
        });
    }
    
    function updateStats() {
        apiCall(API.SHOPPING.STATS)
            .done(function(response) {
                if (response.Success && response.Data) {
                    const stats = response.Data;
                    $('#shopping-stats').text(
                        `${stats.Pending} items to buy • ${stats.Completed} completed`
                    );
                }
            });
    }
    
    function createItem(item) {
        apiCall(API.SHOPPING.CREATE, 'POST', item)
            .done(function(response) {
                if (response.Success) {
                    $('#item-modal').fadeOut(300);
                    loadShoppingList();
                } else {
                    alert('Failed to add item: ' + response.Message);
                }
            })
            .fail(function() {
                alert('Failed to add item');
            });
    }
    
    function toggleItem(id) {
        apiCall(API.SHOPPING.TOGGLE + '&id=' + id, 'POST')
            .done(function(response) {
                if (response.Success) {
                    loadShoppingList();
                } else {
                    alert('Failed to update item: ' + response.Message);
                }
            })
            .fail(function() {
                alert('Failed to update item');
            });
    }
    
    function deleteItem(id) {
        if (!confirm('Remove this item from the list?')) return;
        
        apiCall(API.SHOPPING.DELETE + '&id=' + id, 'POST')
            .done(function(response) {
                if (response.Success) {
                    loadShoppingList();
                } else {
                    alert('Failed to delete item: ' + response.Message);
                }
            })
            .fail(function() {
                alert('Failed to delete item');
            });
    }
});
