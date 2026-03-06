
async function loadDashboard() {
    try {
        
        const statsResponse = await fetch('/InventoryHandler.ashx?action=stats');
        const statsData = await statsResponse.json();
        
        if (statsData.Success) {
            document.getElementById('totalItems').textContent = statsData.Data.TotalItems;
            document.getElementById('expiringSoon').textContent = statsData.Data.ExpiringSoonCount;
            document.getElementById('expired').textContent = statsData.Data.ExpiredCount;
            document.getElementById('moneySaved').textContent = '$' + statsData.Data.MoneySaved;
        }
        
       
        const shoppingStatsResponse = await fetch('/ShoppingListHandler.ashx?action=stats');
        const shoppingStatsData = await shoppingStatsResponse.json();
        
        if (shoppingStatsData.Success) {
            document.getElementById('shoppingListCount').textContent = shoppingStatsData.Data.ToBuyCount;
        }
        
        
        await loadExpiringItems();
        
    } catch (error) {
        console.error('Error loading dashboard:', error);
    }
}

async function loadExpiringItems() {
    try {
        const response = await fetch('/InventoryHandler.ashx?action=list');
        const data = await response.json();
        
        if (data.Success) {
            const expiringItems = data.Data.filter(item => 
                item.Status === 'Expiring Soon' || item.Status === 'Expired'
            ).slice(0, 3);
            
            const container = document.getElementById('expiringItemsList');
            container.innerHTML = '';
            
            expiringItems.forEach(item => {
                const statusClass = item.Status === 'Expired' ? 'expired' : 'expiring';
                const statusText = item.Status === 'Expired' ? 'Expired' : item.DaysLeft + 'd left';
                
                container.innerHTML += `
                    <div class="expiring-item">
                        <div>
                            <div class="item-name">${item.Name}</div>
                            <div class="item-quantity">${item.Quantity} ${item.Unit}</div>
                        </div>
                        <div>
                            <span class="badge badge-${item.Category.toLowerCase()}">${item.Category}</span>
                            <span class="badge badge-${statusClass}">${statusText}</span>
                        </div>
                    </div>
                `;
            });
        }
    } catch (error) {
        console.error('Error loading expiring items:', error);
    }
}


let currentFilter = 'All Categories';
let currentSearch = '';

async function loadInventory() {
    try {
        let url = `/InventoryHandler.ashx?action=list`;
        if (currentFilter !== 'All Categories') {
            url += `&category=${encodeURIComponent(currentFilter)}`;
        }
        if (currentSearch) {
            url += `&search=${encodeURIComponent(currentSearch)}`;
        }
        
        const response = await fetch(url);
        const data = await response.json();
        
        if (data.Success) {
            displayInventory(data.Data);
        }
    } catch (error) {
        console.error('Error loading inventory:', error);
    }
}

function displayInventory(items) {
    const container = document.getElementById('inventoryGrid');
    container.innerHTML = '';
    
    items.forEach(item => {
        const statusClass = item.Status === 'Expired' ? 'expired' : 
                           item.Status === 'Expiring Soon' ? 'expiring' : 'fresh';
        const statusText = item.Status === 'Expired' ? 'Expired' : 
                          item.Status === 'Expiring Soon' ? item.DaysLeft + 'd left' : 
                          item.DaysLeft + 'd left';
        
        const card = document.createElement('div');
        card.className = 'inventory-card';
        card.innerHTML = `
            <div class="card-header">
                <span class="badge badge-${item.Category.toLowerCase()}">${item.Category}</span>
                <span class="badge badge-${statusClass}">${statusText}</span>
            </div>
            <h3>${item.Name}</h3>
            <p class="quantity">${item.Quantity} ${item.Unit}</p>
            <p class="expiry">Expires: ${formatDate(item.ExpiryDate)}</p>
            <div class="card-actions">
                <button onclick="editItem(${item.Id})" class="btn-icon" title="Edit">
                    <svg width="16" height="16" fill="currentColor" viewBox="0 0 16 16">
                        <path d="M12.146.146a.5.5 0 0 1 .708 0l3 3a.5.5 0 0 1 0 .708l-10 10a.5.5 0 0 1-.168.11l-5 2a.5.5 0 0 1-.65-.65l2-5a.5.5 0 0 1 .11-.168l10-10zM11.207 2.5 13.5 4.793 14.793 3.5 12.5 1.207 11.207 2.5zm1.586 3L10.5 3.207 4 9.707V10h.5a.5.5 0 0 1 .5.5v.5h.5a.5.5 0 0 1 .5.5v.5h.293l6.5-6.5zm-9.761 5.175-.106.106-1.528 3.821 3.821-1.528.106-.106A.5.5 0 0 1 5 12.5V12h-.5a.5.5 0 0 1-.5-.5V11h-.5a.5.5 0 0 1-.468-.325z"/>
                    </svg>
                </button>
                <button onclick="deleteItem(${item.Id})" class="btn-icon" title="Delete">
                    <svg width="16" height="16" fill="currentColor" viewBox="0 0 16 16">
                        <path d="M5.5 5.5A.5.5 0 0 1 6 6v6a.5.5 0 0 1-1 0V6a.5.5 0 0 1 .5-.5zm2.5 0a.5.5 0 0 1 .5.5v6a.5.5 0 0 1-1 0V6a.5.5 0 0 1 .5-.5zm3 .5a.5.5 0 0 0-1 0v6a.5.5 0 0 0 1 0V6z"/>
                        <path fill-rule="evenodd" d="M14.5 3a1 1 0 0 1-1 1H13v9a2 2 0 0 1-2 2H5a2 2 0 0 1-2-2V4h-.5a1 1 0 0 1-1-1V2a1 1 0 0 1 1-1H6a1 1 0 0 1 1-1h2a1 1 0 0 1 1 1h3.5a1 1 0 0 1 1 1v1zM4.118 4 4 4.059V13a1 1 0 0 0 1 1h6a1 1 0 0 0 1-1V4.059L11.882 4H4.118zM2.5 3V2h11v1h-11z"/>
                    </svg>
                </button>
            </div>
        `;
        container.appendChild(card);
    });
}

async function addInventoryItem(formData) {
    try {
        const response = await fetch('/InventoryHandler.ashx?action=add', {
            method: 'POST',
            headers: { 'Content-Type': 'application/json' },
            body: JSON.stringify(formData)
        });
        
        const data = await response.json();
        if (data.Success) {
            alert('Item added successfully!');
            closeModal();
            loadInventory();
        } else {
            alert('Error: ' + data.Message);
        }
    } catch (error) {
        console.error('Error adding item:', error);
        alert('Error adding item');
    }
}

async function updateInventoryItem(id, formData) {
    try {
        const response = await fetch(`/InventoryHandler.ashx?action=update&id=${id}`, {
            method: 'POST',
            headers: { 'Content-Type': 'application/json' },
            body: JSON.stringify(formData)
        });
        
        const data = await response.json();
        if (data.Success) {
            alert('Item updated successfully!');
            closeModal();
            loadInventory();
        } else {
            alert('Error: ' + data.Message);
        }
    } catch (error) {
        console.error('Error updating item:', error);
    }
}

async function deleteItem(id) {
    if (!confirm('Are you sure you want to delete this item?')) return;
    
    try {
        const response = await fetch(`/InventoryHandler.ashx?action=delete&id=${id}`);
        const data = await response.json();
        
        if (data.Success) {
            alert('Item deleted successfully!');
            loadInventory();
        }
    } catch (error) {
        console.error('Error deleting item:', error);
    }
}


async function loadShoppingList() {
    try {
        const response = await fetch('/ShoppingListHandler.ashx?action=list');
        const data = await response.json();
        
        if (data.Success) {
            displayShoppingList(data.Data);
            updateShoppingStats(data.Data);
        }
    } catch (error) {
        console.error('Error loading shopping list:', error);
    }
}

function displayShoppingList(items) {
    const container = document.getElementById('shoppingListContainer');
    container.innerHTML = '';
    
    
    const categories = {};
    items.forEach(item => {
        if (!categories[item.Category]) {
            categories[item.Category] = [];
        }
        categories[item.Category].push(item);
    });
    
    Object.keys(categories).sort().forEach(category => {
        const categorySection = document.createElement('div');
        categorySection.className = 'category-section';
        
        const uncompleted = categories[category].filter(i => !i.IsCompleted).length;
        
        categorySection.innerHTML = `
            <div class="category-header">
                <span class="badge badge-${category.toLowerCase()}">${category}</span>
                <span class="item-count">${uncompleted} items</span>
            </div>
        `;
        
        categories[category].forEach(item => {
            const itemDiv = document.createElement('div');
            itemDiv.className = `shopping-item ${item.IsCompleted ? 'completed' : ''}`;
            itemDiv.innerHTML = `
                <div class="item-checkbox">
                    <input type="checkbox" ${item.IsCompleted ? 'checked' : ''} 
                           onchange="toggleShoppingItem(${item.Id})">
                    <span class="item-name">${item.ItemName} <span class="item-quantity">${item.Quantity} ${item.Unit}</span></span>
                </div>
                <button onclick="deleteShoppingItem(${item.Id})" class="btn-icon">
                    <svg width="16" height="16" fill="currentColor" viewBox="0 0 16 16">
                        <path d="M5.5 5.5A.5.5 0 0 1 6 6v6a.5.5 0 0 1-1 0V6a.5.5 0 0 1 .5-.5zm2.5 0a.5.5 0 0 1 .5.5v6a.5.5 0 0 1-1 0V6a.5.5 0 0 1 .5-.5zm3 .5a.5.5 0 0 0-1 0v6a.5.5 0 0 0 1 0V6z"/>
                        <path fill-rule="evenodd" d="M14.5 3a1 1 0 0 1-1 1H13v9a2 2 0 0 1-2 2H5a2 2 0 0 1-2-2V4h-.5a1 1 0 0 1-1-1V2a1 1 0 0 1 1-1H6a1 1 0 0 1 1-1h2a1 1 0 0 1 1 1h3.5a1 1 0 0 1 1 1v1zM4.118 4 4 4.059V13a1 1 0 0 0 1 1h6a1 1 0 0 0 1-1V4.059L11.882 4H4.118zM2.5 3V2h11v1h-11z"/>
                    </svg>
                </button>
            `;
            categorySection.appendChild(itemDiv);
        });
        
        container.appendChild(categorySection);
    });
}

function updateShoppingStats(items) {
    const total = items.length;
    const completed = items.filter(i => i.IsCompleted).length;
    const toBuy = total - completed;
    
    document.getElementById('shoppingStats').textContent = `${toBuy} items to buy • ${completed} completed`;
}

async function toggleShoppingItem(id) {
    try {
        const response = await fetch(`/ShoppingListHandler.ashx?action=toggle&id=${id}`);
        const data = await response.json();
        
        if (data.Success) {
            loadShoppingList();
        }
    } catch (error) {
        console.error('Error toggling item:', error);
    }
}

async function deleteShoppingItem(id) {
    try {
        const response = await fetch(`/ShoppingListHandler.ashx?action=delete&id=${id}`);
        const data = await response.json();
        
        if (data.Success) {
            loadShoppingList();
        }
    } catch (error) {
        console.error('Error deleting item:', error);
    }
}

async function generateShoppingList() {
    if (!confirm('Generate shopping list from expired and expiring items?')) return;
    
    try {
        const response = await fetch('/ShoppingListHandler.ashx?action=generate');
        const data = await response.json();
        
        if (data.Success) {
            alert(data.Message);
            loadShoppingList();
        }
    } catch (error) {
        console.error('Error generating list:', error);
    }
}

async function addShoppingItem(formData) {
    try {
        const response = await fetch('/ShoppingListHandler.ashx?action=add', {
            method: 'POST',
            headers: { 'Content-Type': 'application/json' },
            body: JSON.stringify(formData)
        });
        
        const data = await response.json();
        if (data.Success) {
            closeModal();
            loadShoppingList();
        }
    } catch (error) {
        console.error('Error adding item:', error);
    }
}


function formatDate(dateString) {
    const date = new Date(dateString);
    return date.toLocaleDateString('en-US', { month: 'short', day: 'numeric', year: 'numeric' });
}

function searchInventory(query) {
    currentSearch = query;
    loadInventory();
}

function filterByCategory(category) {
    currentFilter = category;
    loadInventory();
}


document.addEventListener('DOMContentLoaded', function() {
    const path = window.location.pathname;
    
    if (path.includes('Dashboard')) {
        loadDashboard();
    } else if (path.includes('Inventory')) {
        loadInventory();
    } else if (path.includes('ShoppingList')) {
        loadShoppingList();
    }
});