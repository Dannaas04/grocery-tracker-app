
$(document).ready(function () {
    requireLogin();

    apiCall(API.AUTH.VALIDATE, 'GET')  
        .done(function (response) {
            if (response.Success && response.Data && response.Data.User) {
               
                loadDashboard(response.Data.User);
                
            } else {
               
                window.location.replace('Login.html');
            }
        })
        .fail(function () {
            window.location.replace('Login.html');
        });

    

    $('#logout-btn').on('click', function () {
        if (confirm('Are you sure you want to logout?')) {
            apiCall(API.AUTH.LOGOUT, 'POST')
                .done(function (response) {
                    if (response.Success) {
                       
                        window.location.replace('Login.html');
                    } else {
                        alert('Logout failed. Try again.');
                    }
                })
                .fail(function () {
                    alert('Connection error. Could not logout.');
                });
        }
    });


    
    $('#add-item-btn').on('click', function () {
        window.location.href = 'Inventory.html';
    });

    function loadDashboard(user) {
        updateUserInfo(user);  
        loadStats();
        loadExpiringItems();
        loadShoppingStats();
    }

    function updateUserInfo(user) {
        const firstName = user.Name.split(' ')[0];
        const hour = new Date().getHours();
        let greeting = 'Good morning';
        if (hour >= 12 && hour < 18) greeting = 'Good afternoon';
        if (hour >= 18) greeting = 'Good evening';

        $('#greeting').text(`${greeting}, ${firstName}! 👋`);
        $('#user-name').text(user.Name);

        const initials = user.Name.split(' ').map(w => w[0]).join('').toUpperCase();
        $('#user-avatar').text(initials);
    }

    function loadStats() {
        apiCall(API.INVENTORY.STATS)
            .done(function (response) {
                if (response.Success && response.Data) {
                    const stats = response.Data;
                    $('#total-items').text(stats.Total);
                    $('#expiring-items').text(stats.Expiring);
                    $('#expired-items').text(stats.Expired);
                    $('#money-saved').text('$' + stats.MoneySaved);
                }
            })
            .fail(function () {
                console.error('Failed to load stats');
            });
    }

    function loadExpiringItems() {
        apiCall(API.INVENTORY.EXPIRING + '&days=7')
            .done(function (response) {
                if (response.Success && response.Data) {
                    renderExpiringItems(response.Data);
                }
            })
            .fail(function () {
                console.error('Failed to load expiring items');
            });
    }

    function renderExpiringItems(items) {
        const $container = $('#expiring-list');
        $container.empty();

        if (items.length === 0) {
            $container.html('<p style="text-align: center; padding: 2rem; color: #64748b;">No items expiring soon! 🎉</p>');
            return;
        }

        items.slice(0, 3).forEach(function (item) {
            const daysLeft = getDaysLeft(item.ExpiryDate);
            const statusBadge = getStatusBadge(daysLeft);
            const categoryBadge = getCategoryBadge(item.Category);

            const $item = $(`
                <div class="shopping-item" style="margin-bottom: 0.75rem;">
                    <div style="flex: 1;">
                        <div style="font-weight: 600; margin-bottom: 0.25rem;">${item.Name}</div>
                        <div style="display: flex; gap: 0.5rem; align-items: center;">
                            ${categoryBadge}
                            ${statusBadge}
                        </div>
                    </div>
                    <div style="text-align: right; color: #64748b;">
                        <div>${item.Quantity} ${item.Unit}</div>
                        <div style="font-size: 0.875rem;">Expires: ${formatDate(item.ExpiryDate)}</div>
                    </div>
                </div>
            `);

            $container.append($item);
        });
    }

    function loadShoppingStats() {
        apiCall(API.SHOPPING.STATS)
            .done(function (response) {
                if (response.Success && response.Data) {
                    const total = response.Data.Pending || response.Data.Total;
                    $('#shopping-count').text(total + ' items');
                }
            })
            .fail(function () {
                console.error('Failed to load shopping stats');
            });
    }
});