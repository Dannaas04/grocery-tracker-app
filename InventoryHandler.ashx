<%@ WebHandler Language="C#" Class="InventoryHandler" %>

using System;
using System.Web;
using System.Web.SessionState;
using System.Data;
using System.Data.SqlClient;
using System.Web.Script.Serialization;
using System.IO;
using System.Collections.Generic;
using FreshTrack.Data;
using FreshTrack.Models;



public class InventoryHandler : IHttpHandler, IRequiresSessionState
{

    public void ProcessRequest(HttpContext context)
    {
        context.Response.ContentType = "application/json";
        
       
        if (context.Session["UserId"] == null)
        {
            SendResponse(context, new ApiResponse<object> 
            { 
                Success = false, 
                Message = "Not authenticated" 
            });
            return;
        }
        
        string action = context.Request.QueryString["action"];
        
        switch (action)
        {
            case "all":
                GetAllItems(context);
                break;
            case "stats":
                GetStats(context);
                break;
            case "expiring":
                GetExpiringItems(context);
                break;
            case "create":
                CreateItem(context);
                break;
            case "update":
                UpdateItem(context);
                break;
            case "delete":
                DeleteItem(context);
                break;
            default:
                SendResponse(context, new ApiResponse<object> 
                { 
                    Success = false, 
                    Message = "Invalid action" 
                });
                break;
        }
    }
    
    private void GetAllItems(HttpContext context)
    {
        try
        {
            int userId = Convert.ToInt32(context.Session["UserId"]);
            
           
            string query = @"SELECT * FROM Inventory 
                           WHERE UserId = @UserId AND DeletedAt IS NULL 
                           ORDER BY ExpiryDate ASC";
            
            DataTable dt = DatabaseHelper.ExecuteQuery(query, 
                new SqlParameter("@UserId", userId));
            
            List<InventoryItemDTO> items = new List<InventoryItemDTO>();
            
            foreach (DataRow row in dt.Rows)
            {
                items.Add(new InventoryItemDTO
                {
                    Id = Convert.ToInt32(row["Id"]),
                    UserId = Convert.ToInt32(row["UserId"]),
                    Name = row["Name"].ToString(),
                    Quantity = Convert.ToDecimal(row["Quantity"]),
                    Unit = row["Unit"].ToString(),
                    Category = row["Category"].ToString(),
                    ExpiryDate = Convert.ToDateTime(row["ExpiryDate"]),
                    Barcode = row["Barcode"] != DBNull.Value ? row["Barcode"].ToString() : null,
                    CreatedAt = Convert.ToDateTime(row["CreatedAt"])
                });
            }
            
            SendResponse(context, new ApiResponse<List<InventoryItemDTO>>
            {
                Success = true,
                Data = items
            });
        }
        catch (Exception ex)
        {
            SendResponse(context, new ApiResponse<object> 
            { 
                Success = false, 
                Message = "Error: " + ex.Message 
            });
        }
    }
    
    private void GetStats(HttpContext context)
    {
        try
        {
            int userId = Convert.ToInt32(context.Session["UserId"]);
            
            
            string totalQuery = @"SELECT COUNT(*) FROM Inventory 
                                WHERE UserId = @UserId AND DeletedAt IS NULL";
            
            string expiringQuery = @"SELECT COUNT(*) FROM Inventory 
                                    WHERE UserId = @UserId AND DeletedAt IS NULL 
                                    AND DATEDIFF(DAY, GETDATE(), ExpiryDate) <= 3 
                                    AND ExpiryDate >= CAST(GETDATE() AS DATE)";
            
            string expiredQuery = @"SELECT COUNT(*) FROM Inventory 
                                   WHERE UserId = @UserId AND DeletedAt IS NULL 
                                   AND ExpiryDate < CAST(GETDATE() AS DATE)";
            
            int total = Convert.ToInt32(DatabaseHelper.ExecuteScalar(totalQuery, 
                new SqlParameter("@UserId", userId)));
            
            int expiring = Convert.ToInt32(DatabaseHelper.ExecuteScalar(expiringQuery, 
                new SqlParameter("@UserId", userId)));
            
            int expired = Convert.ToInt32(DatabaseHelper.ExecuteScalar(expiredQuery, 
                new SqlParameter("@UserId", userId)));
            
            SendResponse(context, new ApiResponse<InventoryStatsDTO>
            {
                Success = true,
                Data = new InventoryStatsDTO
                {
                    Total = total,
                    Expiring = expiring,
                    Expired = expired,
                    MoneySaved = 45,
                    PercentChange = 12,
                    MoneyPercentChange = 8
                }
            });
        }
        catch (Exception ex)
        {
            SendResponse(context, new ApiResponse<object> 
            { 
                Success = false, 
                Message = "Error: " + ex.Message 
            });
        }
    }
    
    private void GetExpiringItems(HttpContext context)
    {
        try
        {
            int userId = Convert.ToInt32(context.Session["UserId"]);
            int days = 7; 
            
            if (context.Request.QueryString["days"] != null)
            {
                int.TryParse(context.Request.QueryString["days"], out days);
            }
            
            
            string query = @"SELECT * FROM Inventory 
                           WHERE UserId = @UserId AND DeletedAt IS NULL 
                           AND DATEDIFF(DAY, GETDATE(), ExpiryDate) <= @Days 
                           ORDER BY ExpiryDate ASC";
            
            DataTable dt = DatabaseHelper.ExecuteQuery(query, 
                new SqlParameter("@UserId", userId),
                new SqlParameter("@Days", days));
            
            List<InventoryItemDTO> items = new List<InventoryItemDTO>();
            
            foreach (DataRow row in dt.Rows)
            {
                items.Add(new InventoryItemDTO
                {
                    Id = Convert.ToInt32(row["Id"]),
                    Name = row["Name"].ToString(),
                    Quantity = Convert.ToDecimal(row["Quantity"]),
                    Unit = row["Unit"].ToString(),
                    Category = row["Category"].ToString(),
                    ExpiryDate = Convert.ToDateTime(row["ExpiryDate"])
                });
            }
            
            SendResponse(context, new ApiResponse<List<InventoryItemDTO>>
            {
                Success = true,
                Data = items
            });
        }
        catch (Exception ex)
        {
            SendResponse(context, new ApiResponse<object> 
            { 
                Success = false, 
                Message = "Error: " + ex.Message 
            });
        }
    }
    
    private void CreateItem(HttpContext context)
    {
        try
        {
            int userId = Convert.ToInt32(context.Session["UserId"]);
            var request = GetRequestBody<CreateInventoryRequest>(context);
            
            
            string query = @"INSERT INTO Inventory (UserId, Name, Quantity, Unit, Category, ExpiryDate, Barcode) 
                           VALUES (@UserId, @Name, @Quantity, @Unit, @Category, @ExpiryDate, @Barcode)";
            
            DatabaseHelper.ExecuteNonQuery(query,
                new SqlParameter("@UserId", userId),
                new SqlParameter("@Name", request.Name),
                new SqlParameter("@Quantity", request.Quantity),
                new SqlParameter("@Unit", request.Unit),
                new SqlParameter("@Category", request.Category),
                new SqlParameter("@ExpiryDate", request.ExpiryDate),
                new SqlParameter("@Barcode", (object)request.Barcode ?? DBNull.Value));
            
            SendResponse(context, new ApiResponse<object>
            {
                Success = true,
                Message = "Item added successfully"
            });
        }
        catch (Exception ex)
        {
            SendResponse(context, new ApiResponse<object> 
            { 
                Success = false, 
                Message = "Error: " + ex.Message 
            });
        }
    }
    
    private void UpdateItem(HttpContext context)
    {
        try
        {
            int userId = Convert.ToInt32(context.Session["UserId"]);
            int id = Convert.ToInt32(context.Request.QueryString["id"]);
            var request = GetRequestBody<CreateInventoryRequest>(context);
            
            
            string query = @"UPDATE Inventory 
                           SET Name = @Name, Quantity = @Quantity, Unit = @Unit, 
                               Category = @Category, ExpiryDate = @ExpiryDate, 
                               Barcode = @Barcode, UpdatedAt = GETDATE() 
                           WHERE Id = @Id AND UserId = @UserId";
            
            DatabaseHelper.ExecuteNonQuery(query,
                new SqlParameter("@Id", id),
                new SqlParameter("@UserId", userId),
                new SqlParameter("@Name", request.Name),
                new SqlParameter("@Quantity", request.Quantity),
                new SqlParameter("@Unit", request.Unit),
                new SqlParameter("@Category", request.Category),
                new SqlParameter("@ExpiryDate", request.ExpiryDate),
                new SqlParameter("@Barcode", (object)request.Barcode ?? DBNull.Value));
            
            SendResponse(context, new ApiResponse<object>
            {
                Success = true,
                Message = "Item updated successfully"
            });
        }
        catch (Exception ex)
        {
            SendResponse(context, new ApiResponse<object> 
            { 
                Success = false, 
                Message = "Error: " + ex.Message 
            });
        }
    }
    
    private void DeleteItem(HttpContext context)
    {
        try
        {
            int userId = Convert.ToInt32(context.Session["UserId"]);
            int id = Convert.ToInt32(context.Request.QueryString["id"]);
            
           
            string query = @"UPDATE Inventory SET DeletedAt = GETDATE() 
                           WHERE Id = @Id AND UserId = @UserId";
            
            DatabaseHelper.ExecuteNonQuery(query,
                new SqlParameter("@Id", id),
                new SqlParameter("@UserId", userId));
            
            SendResponse(context, new ApiResponse<object>
            {
                Success = true,
                Message = "Item deleted successfully"
            });
        }
        catch (Exception ex)
        {
            SendResponse(context, new ApiResponse<object> 
            { 
                Success = false, 
                Message = "Error: " + ex.Message 
            });
        }
    }
    
    private T GetRequestBody<T>(HttpContext context)
    {
        using (StreamReader reader = new StreamReader(context.Request.InputStream))
        {
            string json = reader.ReadToEnd();
            JavaScriptSerializer serializer = new JavaScriptSerializer();
            return serializer.Deserialize<T>(json);
        }
    }
    
    private void SendResponse(HttpContext context, object data)
    {
        JavaScriptSerializer serializer = new JavaScriptSerializer();
        context.Response.Write(serializer.Serialize(data));
    }
    
    public bool IsReusable { get { return false; } }
}
