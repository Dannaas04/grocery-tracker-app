<%@ WebHandler Language="C#" Class="AuthHandler" %>

using System;
using System.Web;
using System.Web.SessionState;
using System.Data;
using System.Data.SqlClient;
using System.Web.Script.Serialization;
using System.IO;
using System.Security.Cryptography;
using System.Text;
using FreshTrack.Data;
using FreshTrack.Models;




public class AuthHandler : IHttpHandler, IRequiresSessionState
{
   public void ProcessRequest(HttpContext context)
{
    
    context.Response.Cache.SetCacheability(HttpCacheability.NoCache);
    context.Response.Cache.SetNoStore();
    context.Response.Cache.SetExpires(DateTime.UtcNow.AddSeconds(-1));
    context.Response.Cache.SetRevalidation(HttpCacheRevalidation.AllCaches);

   
    context.Response.ContentType = "application/json";
    context.Response.AddHeader("Access-Control-Allow-Origin", "*");

    string action = context.Request.QueryString["action"];

        if (action == "checkLogin")
    {
        bool loggedIn = context.Session["UserId"] != null;
        context.Response.Write("{\"loggedIn\": " + loggedIn.ToString().ToLower() + "}");
        return;
    }
    switch (action)
    {
        case "login":
            HandleLogin(context);
            break;
        case "signup":
            HandleSignup(context);
            break;
        case "logout":
            HandleLogout(context);
            break;
        case "validate":
            ValidateSession(context);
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

    
    private void HandleLogin(HttpContext context)
    {
        try
        {
            
            var request = GetRequestBody<LoginRequest>(context);
            
            if (string.IsNullOrEmpty(request.Email) || string.IsNullOrEmpty(request.Password))
            {
                SendResponse(context, new ApiResponse<object> 
                { 
                    Success = false, 
                    Message = "Email and password required" 
                });
                return;
            }
            
            
            string query = "SELECT * FROM Users WHERE Email = @Email";
            DataTable dt = DatabaseHelper.ExecuteQuery(query, 
                new SqlParameter("@Email", request.Email));
            
            if (dt.Rows.Count == 0)
            {
                SendResponse(context, new ApiResponse<object> 
                { 
                    Success = false, 
                    Message = "Invalid credentials" 
                });
                return;
            }
            
            DataRow userRow = dt.Rows[0];
            string storedPasswordHash = userRow["PasswordHash"].ToString();
            
            
            if (VerifyPassword(request.Password, storedPasswordHash))
            {
                int userId = Convert.ToInt32(userRow["Id"]);
                string userName = userRow["Name"].ToString();
                
                
                context.Session["UserId"] = userId;
                context.Session["UserName"] = userName;
                context.Session["Email"] = request.Email;
                context.Session["ExpiresAt"] = DateTime.Now.AddMinutes(10);
                
                SendResponse(context, new ApiResponse<object>
                {
                    Success = true,
                    Message = "Login successful",
                    Data = new 
                    { 
                        User = new UserDTO
                        { 
                            Id = userId, 
                            Name = userName, 
                            Email = request.Email 
                        } 
                    }
                });
            }
            else
            {
                SendResponse(context, new ApiResponse<object> 
                { 
                    Success = false, 
                    Message = "Invalid credentials" 
                });
            }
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
    
    private void HandleSignup(HttpContext context)
    {
        try
        {
            var request = GetRequestBody<SignupRequest>(context);
            
            if (string.IsNullOrEmpty(request.Name) || string.IsNullOrEmpty(request.Email) || string.IsNullOrEmpty(request.Password))
            {
                SendResponse(context, new ApiResponse<object> 
                { 
                    Success = false, 
                    Message = "All fields are required" 
                });
                return;
            }
            
            if (request.Password.Length < 6)
            {
                SendResponse(context, new ApiResponse<object> 
                { 
                    Success = false, 
                    Message = "Password must be at least 6 characters" 
                });
                return;
            }
            
            
            string checkQuery = "SELECT COUNT(*) FROM Users WHERE Email = @Email";
            int count = Convert.ToInt32(DatabaseHelper.ExecuteScalar(checkQuery, 
                new SqlParameter("@Email", request.Email)));
            
            if (count > 0)
            {
                SendResponse(context, new ApiResponse<object> 
                { 
                    Success = false, 
                    Message = "Email already registered" 
                });
                return;
            }
            
            
            string hashedPassword = HashPassword(request.Password);
            
            string insertQuery = @"INSERT INTO Users (Name, Email, PasswordHash) 
                                 VALUES (@Name, @Email, @PasswordHash);
                                 SELECT CAST(SCOPE_IDENTITY() AS INT);";
            
            int newUserId = Convert.ToInt32(DatabaseHelper.ExecuteScalar(insertQuery,
                new SqlParameter("@Name", request.Name),
                new SqlParameter("@Email", request.Email),
                new SqlParameter("@PasswordHash", hashedPassword)));
            
            
            context.Session["UserId"] = newUserId;
            context.Session["UserName"] = request.Name;
            context.Session["Email"] = request.Email;
            context.Session["ExpiresAt"] = DateTime.Now.AddMinutes(10);
            
            SendResponse(context, new ApiResponse<object>
            {
                Success = true,
                Message = "Account created successfully",
                Data = new 
                { 
                    User = new UserDTO
                    { 
                        Id = newUserId, 
                        Name = request.Name, 
                        Email = request.Email 
                    } 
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
    
    private void HandleLogout(HttpContext context)
    {
        
        context.Session.Clear();
        context.Session.Abandon();
      
        
        SendResponse(context, new ApiResponse<object>
        {
            Success = true,
            Message = "Logged out successfully"
        });
    }
    
    private void ValidateSession(HttpContext context)
    {
        
        if (context.Session["UserId"] == null || context.Session["ExpiresAt"] == null)
        {
            SendResponse(context, new ApiResponse<object> 
            { 
                Success = false, 
                Message = "Not authenticated" 
            });
            return;
        }
        
        DateTime expiresAt = (DateTime)context.Session["ExpiresAt"];
        
        
        if (DateTime.Now > expiresAt)
        {
            context.Session.Clear();
                
            
            context.Session.Abandon();
          
            SendResponse(context, new ApiResponse<object> 
            { 
                Success = false, 
                Message = "Session expired" 
            });
            return;
        }
        
       
        
        SendResponse(context, new ApiResponse<object>
        {
            Success = true,
            Data = new 
            { 
                User = new UserDTO
                { 
                    Id = Convert.ToInt32(context.Session["UserId"]), 
                    Name = context.Session["UserName"].ToString(),
                    Email = context.Session["Email"].ToString()
                } 
            }
        });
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
    
    
    private string HashPassword(string password)
    {
        using (SHA256 sha256 = SHA256.Create())
        {
            byte[] bytes = sha256.ComputeHash(Encoding.UTF8.GetBytes(password));
            StringBuilder builder = new StringBuilder();
            foreach (byte b in bytes)
            {
                builder.Append(b.ToString("x2"));
            }
            return builder.ToString();
        }
    }
    
    private bool VerifyPassword(string password, string hash)
    {
        string passwordHash = HashPassword(password);
        return passwordHash == hash;
    }
    
    public bool IsReusable { get { return false; } }
}
