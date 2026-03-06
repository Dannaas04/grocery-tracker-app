using System;

namespace FreshTrack.Models
{
   

    public class UserDTO
    {
        public int Id { get; set; }
        public string Name { get; set; }
        public string Email { get; set; }
    }

    public class LoginRequest
    {
        public string Email { get; set; }
        public string Password { get; set; }
    }

    public class SignupRequest
    {
        public string Name { get; set; }
        public string Email { get; set; }
        public string Password { get; set; }
    }

    public class ApiResponse<T>
    {
        public bool Success { get; set; }
        public string Message { get; set; }
        public T Data { get; set; }
    }

    public class InventoryItemDTO
    {
        public int Id { get; set; }
        public int UserId { get; set; }
        public string Name { get; set; }
        public decimal Quantity { get; set; }
        public string Unit { get; set; }
        public string Category { get; set; }
        public DateTime ExpiryDate { get; set; }
        public string Barcode { get; set; }
        public DateTime CreatedAt { get; set; }
        public DateTime? UpdatedAt { get; set; }
        public DateTime? DeletedAt { get; set; }

        public int DaysLeft
        {
            get { return (ExpiryDate.Date - DateTime.Today).Days; }
        }

        public string Status
        {
            get
            {
                int days = DaysLeft;
                if (days < 0) return "Expired";
                if (days <= 3) return "Expiring Soon";
                return "Fresh";
            }
        }
    }

    public class ShoppingItemDTO
    {
        public int Id { get; set; }
        public int UserId { get; set; }
        public string Name { get; set; }
        public string Quantity { get; set; }
        public string Category { get; set; }
        public bool Completed { get; set; }
        public DateTime CreatedAt { get; set; }
    }

    public class InventoryStatsDTO
    {
        public int Total { get; set; }
        public int Expiring { get; set; }
        public int Expired { get; set; }
        public decimal MoneySaved { get; set; }
        public int PercentChange { get; set; }
        public int MoneyPercentChange { get; set; }
    }

    public class ShoppingStatsDTO
    {
        public int Total { get; set; }
        public int Completed { get; set; }
        public int Pending { get; set; }
    }

    public class CreateInventoryRequest
    {
        public string Name { get; set; }
        public decimal Quantity { get; set; }
        public string Unit { get; set; }
        public string Category { get; set; }
        public DateTime ExpiryDate { get; set; }
        public string Barcode { get; set; }
    }

    public class CreateShoppingRequest
    {
        public string Name { get; set; }
        public string Quantity { get; set; }
        public string Category { get; set; }
    }
}