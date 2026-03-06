<%@ WebHandler Language="C#" Class="ShoppingHandler" %>

using System;
using System.Web;
using System.Web.SessionState;
using System.Data;
using System.Data.SqlClient;
using System.Web.Script.Serialization;
using System.IO;
using System.Collections.Generic;
using System.Linq;
using FreshTrack.Data;
using FreshTrack.Models;


public class ShoppingHandler : IHttpHandler, IRequiresSessionState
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
            case "grouped":
                GetGroupedItems(context);
                break;
            case "stats":
                GetStats(context);
                break;
            case "create":
                CreateItem(context);
                break;
            case "toggle":
                ToggleItem(context);
                break;
            case "delete":
                DeleteItem(context);
                break;
            case "auto-generate":
                AutoGenerate(context);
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
            
            
            string query = @"SELECT * FROM ShoppingList 
                           WHERE UserId = @UserId 
                           ORDER BY Completed ASC, Category ASC, Name ASC";
            
            DataTable dt = DatabaseHelper.ExecuteQuery(query, 
                new SqlParameter("@UserId", userId));
            
            List<ShoppingItemDTO> items = new List<ShoppingItemDTO>();
            
            foreach (DataRow row in dt.Rows)
            {
                items.Add(new ShoppingItemDTO
                {
                    Id = Convert.ToInt32(row["Id"]),
                    UserId = Convert.ToInt32(row["UserId"]),
                    Name = row["Name"].ToString(),
                    Quantity = row["Quantity"] != DBNull.Value ? row["Quantity"].ToString() : "",
                    Category = row["Category"].ToString(),
                    Completed = Convert.ToBoolean(row["Completed"]),
                    CreatedAt = Convert.ToDateTime(row["CreatedAt"])
                });
            }
            
            SendResponse(context, new ApiResponse<List<ShoppingItemDTO>>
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
    
    private void GetGroupedItems(HttpContext context)
    {
        try
        {
            int userId = Convert.ToInt32(context.Session["UserId"]);
            
            
            string query = @"SELECT * FROM ShoppingList 
                           WHERE UserId = @UserId 
                           ORDER BY Category ASC, Completed ASC, Name ASC";
            
            DataTable dt = DatabaseHelper.ExecuteQuery(query, 
                new SqlParameter("@UserId", userId));
            
           
            var items = new List<ShoppingItemDTO>();
            
            foreach (DataRow row in dt.Rows)
            {
                items.Add(new ShoppingItemDTO
                {
                    Id = Convert.ToInt32(row["Id"]),
                    Name = row["Name"].ToString(),
                    Quantity = row["Quantity"] != DBNull.Value ? row["Quantity"].ToString() : "",
                    Category = row["Category"].ToString(),
                    Completed = Convert.ToBoolean(row["Completed"])
                });
            }
            
            
            var grouped = items.GroupBy(i => i.Category)
                              .Select(g => new 
                              {
                                  Category = g.Key,
                                  Items = g.ToList(),
                                  Count = g.Count()
                              })
                              .ToList();
            
            SendResponse(context, new ApiResponse<object>
            {
                Success = true,
                Data = grouped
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
            
            
            string totalQuery = @"SELECT COUNT(*) FROM ShoppingList WHERE UserId = @UserId";
            string completedQuery = @"SELECT COUNT(*) FROM ShoppingList 
                                     WHERE UserId = @UserId AND Completed = 1";
            
            int total = Convert.ToInt32(DatabaseHelper.ExecuteScalar(totalQuery, 
                new SqlParameter("@UserId", userId)));
            
            int completed = Convert.ToInt32(DatabaseHelper.ExecuteScalar(completedQuery, 
                new SqlParameter("@UserId", userId)));
            
            SendResponse(context, new ApiResponse<ShoppingStatsDTO>
            {
                Success = true,
                Data = new ShoppingStatsDTO
                {
                    Total = total,
                    Completed = completed,
                    Pending = total - completed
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
    
    private void CreateItem(HttpContext context)
    {
        try
        {
            int userId = Convert.ToInt32(context.Session["UserId"]);
            var request = GetRequestBody<CreateShoppingRequest>(context);
            
           
            string query = @"INSERT INTO ShoppingList (UserId, Name, Quantity, Category, Completed) 
                           VALUES (@UserId, @Name, @Quantity, @Category, 0)";
            
            DatabaseHelper.ExecuteNonQuery(query,
                new SqlParameter("@UserId", userId),
                new SqlParameter("@Name", request.Name),
                new SqlParameter("@Quantity", (object)request.Quantity ?? DBNull.Value),
                new SqlParameter("@Category", request.Category));
            
            SendResponse(context, new ApiResponse<object>
            {
                Success = true,
                Message = "Item added to shopping list"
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
    
    private void ToggleItem(HttpContext context)
    {
        try
        {
            int userId = Convert.ToInt32(context.Session["UserId"]);
            int id = Convert.ToInt32(context.Request.QueryString["id"]);
            
            
            string query = @"UPDATE ShoppingList 
                           SET Completed = CASE WHEN Completed = 1 THEN 0 ELSE 1 END 
                           WHERE Id = @Id AND UserId = @UserId";
            
            DatabaseHelper.ExecuteNonQuery(query,
                new SqlParameter("@Id", id),
                new SqlParameter("@UserId", userId));
            
            SendResponse(context, new ApiResponse<object>
            {
                Success = true,
                Message = "Item status updated"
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
            
            
            string query = @"DELETE FROM ShoppingList WHERE Id = @Id AND UserId = @UserId";
            
            DatabaseHelper.ExecuteNonQuery(query,
                new SqlParameter("@Id", id),
                new SqlParameter("@UserId", userId));
            
            SendResponse(context, new ApiResponse<object>
            {
                Success = true,
                Message = "Item deleted"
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
    
    private void AutoGenerate(HttpContext context)
    {
        try
        {
            int userId = Convert.ToInt32(context.Session["UserId"]);
            
            
            string query = @"INSERT INTO ShoppingList (UserId, Name, Quantity, Category, Completed)
                           SELECT UserId, Name, CAST(Quantity AS NVARCHAR) + ' ' + Unit, Category, 0
                           FROM Inventory
                           WHERE UserId = @UserId 
                           AND DeletedAt IS NULL
                           AND DATEDIFF(DAY, GETDATE(), ExpiryDate) <= 3
                           AND NOT EXISTS (
                               SELECT 1 FROM ShoppingList 
                               WHERE ShoppingList.UserId = Inventory.UserId 
                               AND ShoppingList.Name = Inventory.Name
                           )";
            
            int count = DatabaseHelper.ExecuteNonQuery(query,
                new SqlParameter("@UserId", userId));
            
            SendResponse(context, new ApiResponse<object>
            {
                Success = true,
                Message = count + " items added to shopping list"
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
