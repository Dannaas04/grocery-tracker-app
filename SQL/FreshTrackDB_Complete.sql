-- =============================================
-- FreshTrack Database - Complete Setup Script
-- =============================================
-- Run this script in Azure Data Studio or SSMS
-- It will create the database and all data from scratch
-- =============================================

-- Drop database if exists (optional - comment out if you want to keep existing data)
-- USE master;
-- GO
-- DROP DATABASE IF EXISTS FreshTrackDB;
-- GO

-- Create database
CREATE DATABASE FreshTrackDB;
GO

USE FreshTrackDB;
GO

-- =============================================
-- TABLE 1: Users
-- =============================================
CREATE TABLE Users (
    Id INT PRIMARY KEY IDENTITY(1,1),
    Name NVARCHAR(255) NOT NULL,
    Email NVARCHAR(255) NOT NULL UNIQUE,
    PasswordHash NVARCHAR(255) NOT NULL,
    CreatedAt DATETIME DEFAULT GETDATE(),
    UpdatedAt DATETIME NULL
);
GO

-- Create index on Email for faster lookups
CREATE INDEX IX_Users_Email ON Users(Email);
GO

-- =============================================
-- TABLE 2: Sessions
-- =============================================
CREATE TABLE Sessions (
    Id INT PRIMARY KEY IDENTITY(1,1),
    UserId INT NOT NULL,
    Token NVARCHAR(255) NOT NULL,
    ExpiresAt DATETIME NOT NULL,
    CreatedAt DATETIME DEFAULT GETDATE(),
    FOREIGN KEY (UserId) REFERENCES Users(Id) ON DELETE CASCADE
);
GO

CREATE INDEX IX_Sessions_Token ON Sessions(Token);
CREATE INDEX IX_Sessions_UserId ON Sessions(UserId);
GO

-- =============================================
-- TABLE 3: Inventory
-- =============================================
CREATE TABLE Inventory (
    Id INT PRIMARY KEY IDENTITY(1,1),
    UserId INT NOT NULL,
    Name NVARCHAR(255) NOT NULL,
    Quantity DECIMAL(10,2) NOT NULL,
    Unit NVARCHAR(50) NOT NULL,
    Category NVARCHAR(100) NOT NULL,
    ExpiryDate DATE NOT NULL,
    Barcode NVARCHAR(100) NULL,
    CreatedAt DATETIME DEFAULT GETDATE(),
    UpdatedAt DATETIME NULL,
    DeletedAt DATETIME NULL,
    FOREIGN KEY (UserId) REFERENCES Users(Id) ON DELETE CASCADE
);
GO

CREATE INDEX IX_Inventory_UserId ON Inventory(UserId);
CREATE INDEX IX_Inventory_ExpiryDate ON Inventory(ExpiryDate);
CREATE INDEX IX_Inventory_Category ON Inventory(Category);
GO

-- =============================================
-- TABLE 4: ShoppingList
-- =============================================
CREATE TABLE ShoppingList (
    Id INT PRIMARY KEY IDENTITY(1,1),
    UserId INT NOT NULL,
    Name NVARCHAR(255) NOT NULL,
    Quantity NVARCHAR(100) NULL,
    Category NVARCHAR(100) NOT NULL,
    Completed BIT DEFAULT 0,
    CreatedAt DATETIME DEFAULT GETDATE(),
    FOREIGN KEY (UserId) REFERENCES Users(Id) ON DELETE CASCADE
);
GO

CREATE INDEX IX_ShoppingList_UserId ON ShoppingList(UserId);
CREATE INDEX IX_ShoppingList_Category ON ShoppingList(Category);
GO

-- =============================================
-- INSERT SAMPLE DATA
-- =============================================

-- Insert demo user
-- Password: "password123" (SHA256 hashed)
INSERT INTO Users (Name, Email, PasswordHash, CreatedAt)
VALUES ('John Doe', 'john@example.com', 'ef92b778bafe771e89245b89ecbc08a44a4e166c06659911881f383d4473e94f', GETDATE());
GO

DECLARE @UserId INT = 1; -- John Doe's ID

-- Insert sample inventory items
INSERT INTO Inventory (UserId, Name, Quantity, Unit, Category, ExpiryDate, Barcode, CreatedAt)
VALUES 
-- Expired item
(@UserId, 'Ground Beef', 400.00, 'g', 'Meat', DATEADD(DAY, -2, CAST(GETDATE() AS DATE)), NULL, GETDATE()),

-- Expiring soon (1-3 days)
(@UserId, 'Chicken Breast', 500.00, 'g', 'Meat', DATEADD(DAY, 1, CAST(GETDATE() AS DATE)), NULL, GETDATE()),
(@UserId, 'Fresh Spinach', 1.00, 'bag', 'Produce', DATEADD(DAY, 2, CAST(GETDATE() AS DATE)), NULL, GETDATE()),
(@UserId, 'Organic Milk', 2.00, 'L', 'Dairy', DATEADD(DAY, 3, CAST(GETDATE() AS DATE)), NULL, GETDATE()),

-- Fresh items (4+ days)
(@UserId, 'Bananas', 6.00, 'pcs', 'Produce', DATEADD(DAY, 4, CAST(GETDATE() AS DATE)), NULL, GETDATE()),
(@UserId, 'Tomatoes', 4.00, 'pcs', 'Produce', DATEADD(DAY, 5, CAST(GETDATE() AS DATE)), NULL, GETDATE()),
(@UserId, 'Cheddar Cheese', 250.00, 'g', 'Dairy', DATEADD(DAY, 7, CAST(GETDATE() AS DATE)), NULL, GETDATE()),
(@UserId, 'Whole Wheat Bread', 1.00, 'loaf', 'Pantry', DATEADD(DAY, 7, CAST(GETDATE() AS DATE)), NULL, GETDATE()),
(@UserId, 'Greek Yogurt', 4.00, 'cups', 'Dairy', DATEADD(DAY, 14, CAST(GETDATE() AS DATE)), NULL, GETDATE()),
(@UserId, 'Orange Juice', 1.00, 'L', 'Beverages', DATEADD(DAY, 30, CAST(GETDATE() AS DATE)), NULL, GETDATE()),
(@UserId, 'Butter', 250.00, 'g', 'Dairy', DATEADD(DAY, 21, CAST(GETDATE() AS DATE)), NULL, GETDATE()),
(@UserId, 'Eggs', 12.00, 'pcs', 'Dairy', DATEADD(DAY, 10, CAST(GETDATE() AS DATE)), NULL, GETDATE());
GO

-- Insert sample shopping list items
INSERT INTO ShoppingList (UserId, Name, Quantity, Category, Completed, CreatedAt)
VALUES 
(@UserId, 'Avocados', '3 pcs', 'Produce', 0, GETDATE()),
(@UserId, 'Whole Milk', '1 gallon', 'Dairy', 0, GETDATE()),
(@UserId, 'Butter', '1 block', 'Dairy', 0, GETDATE()),
(@UserId, 'Bread', '1 loaf', 'Pantry', 1, GETDATE()),
(@UserId, 'Coffee', '1 bag', 'Pantry', 1, GETDATE());
GO

-- =============================================
-- VERIFY DATA
-- =============================================
PRINT '========================================';
PRINT 'Database setup complete!';
PRINT '========================================';
PRINT '';

-- Show users
PRINT 'Users:';
SELECT Id, Name, Email, CreatedAt FROM Users;
PRINT '';

-- Show inventory count
PRINT 'Inventory Items:';
SELECT COUNT(*) AS TotalItems FROM Inventory WHERE DeletedAt IS NULL;
SELECT 
    Category,
    COUNT(*) AS ItemCount
FROM Inventory 
WHERE DeletedAt IS NULL
GROUP BY Category
ORDER BY Category;
PRINT '';

-- Show inventory summary
PRINT 'Inventory Status:';
SELECT 
    CASE 
        WHEN ExpiryDate < CAST(GETDATE() AS DATE) THEN 'Expired'
        WHEN DATEDIFF(DAY, GETDATE(), ExpiryDate) <= 3 THEN 'Expiring Soon'
        ELSE 'Fresh'
    END AS Status,
    COUNT(*) AS Count
FROM Inventory
WHERE DeletedAt IS NULL
GROUP BY 
    CASE 
        WHEN ExpiryDate < CAST(GETDATE() AS DATE) THEN 'Expired'
        WHEN DATEDIFF(DAY, GETDATE(), ExpiryDate) <= 3 THEN 'Expiring Soon'
        ELSE 'Fresh'
    END;
PRINT '';

-- Show shopping list
PRINT 'Shopping List Items:';
SELECT COUNT(*) AS TotalItems FROM ShoppingList;
SELECT 
    Category,
    COUNT(*) AS ItemCount
FROM ShoppingList
GROUP BY Category
ORDER BY Category;
PRINT '';

PRINT '========================================';
PRINT 'Demo Login:';
PRINT 'Email: john@example.com';
PRINT 'Password: password123';
PRINT '========================================';
GO
