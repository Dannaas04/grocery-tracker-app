<%@ WebHandler Language="C#" Class="ChatbotHandler" %>

using System;
using System.Web;
using System.Web.SessionState;
using System.Data.SqlClient;
using System.Collections.Generic;
using System.Web.Script.Serialization;
using System.Net;
using System.Text;
using System.IO;

public class ChatbotHandler : IHttpHandler, IRequiresSessionState
{
    string OPENAI_API_KEY = Environment.GetEnvironmentVariable("OPENAI_API_KEY");
    private const string OPENAI_API_URL = "https://api.openai.com/v1/chat/completions";

    public void ProcessRequest(HttpContext context)
    {
        context.Response.ContentType = "application/json";
        
        System.Diagnostics.Debug.WriteLine("=== ChatbotHandler START ===");

        if (string.IsNullOrEmpty(OPENAI_API_KEY))
        {
            SendError(context, "OpenAI API key is not configured.");
            return;
        }

        try
        {
            string action = context.Request.QueryString["action"];
            System.Diagnostics.Debug.WriteLine($"Action: {action}");

            switch (action)
            {
                case "chat":
                    HandleChat(context);
                    break;
                case "get-inventory":
                    GetInventoryForChat(context);
                    break;
                default:
                    SendError(context, "Invalid action");
                    break;
            }
        }
        catch (Exception ex)
        {
            System.Diagnostics.Debug.WriteLine($"ERROR: {ex.Message}\n{ex.StackTrace}");
            SendError(context, "Error: " + ex.Message);
        }
        
        System.Diagnostics.Debug.WriteLine("=== ChatbotHandler END ===");
    }

    private void HandleChat(HttpContext context)
    {
        System.Diagnostics.Debug.WriteLine("HandleChat START");
        
        try
        {
           
            int userId = context.Session["UserId"] != null ? (int)context.Session["UserId"] : 1;
            System.Diagnostics.Debug.WriteLine($"UserId: {userId}");

            
            string requestBody;
            using (var reader = new StreamReader(context.Request.InputStream))
            {
                requestBody = reader.ReadToEnd();
            }
            
            System.Diagnostics.Debug.WriteLine($"Request body: {requestBody}");

            if (string.IsNullOrEmpty(requestBody))
            {
                SendError(context, "Empty request");
                return;
            }

            
            var serializer = new JavaScriptSerializer();
            var data = serializer.Deserialize<Dictionary<string, object>>(requestBody);
            
            if (!data.ContainsKey("message"))
            {
                SendError(context, "Missing message");
                return;
            }
            
            string userMessage = data["message"].ToString();
            System.Diagnostics.Debug.WriteLine($"User message: {userMessage}");

            
            List<InventoryItem> inventory = GetUserInventory(userId);
            string inventoryContext = BuildInventoryContext(inventory);
            System.Diagnostics.Debug.WriteLine($"Inventory items: {inventory.Count}");

            
            string systemPrompt = "You are a helpful recipe assistant. Suggest simple recipes using available groceries. Keep responses very short (2-3 sentences). Prioritize expiring items. You are a Recipe Assistant. ONLY answer questions about recipes, cooking, or ingredients. Do NOT answer questions about fashion, weather, or unrelated topics. If the user asks anything unrelated, politely say: 'Sorry, I can only help with recipes.'";
            
            string userPrompt = $@"Available Groceries:
{inventoryContext}

User Question: {userMessage}

Provide a brief, helpful response.";

            var openAiRequest = new
            {
                model = "gpt-4o-mini",
                messages = new object[]
                {
                    new { role = "system", content = systemPrompt },
                    new { role = "user", content = userPrompt }
                },
                temperature = 0.7,
                max_tokens = 150
            };

            string jsonRequest = serializer.Serialize(openAiRequest);
            System.Diagnostics.Debug.WriteLine("Calling OpenAI API...");

            
            string aiResponse = CallOpenAI(jsonRequest);
            
            if (string.IsNullOrEmpty(aiResponse))
            {
                SendError(context, "Empty response from AI");
                return;
            }

            System.Diagnostics.Debug.WriteLine($"AI response: {aiResponse}");
            SendSuccess(context, new { response = aiResponse });
            
            System.Diagnostics.Debug.WriteLine("HandleChat END - Success");
        }
        catch (Exception ex)
        {
            System.Diagnostics.Debug.WriteLine($"HandleChat ERROR: {ex.Message}\n{ex.StackTrace}");
            SendError(context, "Chat error: " + ex.Message);
        }
    }

    private string CallOpenAI(string jsonRequest)
    {
        try
        {
            
            HttpWebRequest request = (HttpWebRequest)WebRequest.Create(OPENAI_API_URL);
            request.Method = "POST";
            request.ContentType = "application/json";
            request.Headers.Add("Authorization", "Bearer " + OPENAI_API_KEY);
            request.Timeout = 25000; 
            
            
            ServicePointManager.SecurityProtocol = SecurityProtocolType.Tls12;

            
            byte[] requestBytes = Encoding.UTF8.GetBytes(jsonRequest);
            request.ContentLength = requestBytes.Length;
            
            using (Stream requestStream = request.GetRequestStream())
            {
                requestStream.Write(requestBytes, 0, requestBytes.Length);
            }

            System.Diagnostics.Debug.WriteLine("Waiting for OpenAI response...");

            
            string responseBody;
            using (HttpWebResponse response = (HttpWebResponse)request.GetResponse())
            {
                using (StreamReader reader = new StreamReader(response.GetResponseStream()))
                {
                    responseBody = reader.ReadToEnd();
                }
            }

            System.Diagnostics.Debug.WriteLine($"OpenAI raw response length: {responseBody.Length}");

           
            var serializer = new JavaScriptSerializer();
            var apiResponse = serializer.Deserialize<Dictionary<string, object>>(responseBody);

            if (apiResponse.ContainsKey("choices"))
            {
                var choices = apiResponse["choices"] as System.Collections.ArrayList;
                if (choices != null && choices.Count > 0)
                {
                    var firstChoice = choices[0] as Dictionary<string, object>;
                    if (firstChoice != null && firstChoice.ContainsKey("message"))
                    {
                        var message = firstChoice["message"] as Dictionary<string, object>;
                        if (message != null && message.ContainsKey("content"))
                        {
                            return message["content"].ToString();
                        }
                    }
                }
            }

            return null;
        }
        catch (WebException wex)
        {
            System.Diagnostics.Debug.WriteLine($"WebException: {wex.Message}");
            
            if (wex.Response != null)
            {
                using (StreamReader reader = new StreamReader(wex.Response.GetResponseStream()))
                {
                    string errorResponse = reader.ReadToEnd();
                    System.Diagnostics.Debug.WriteLine($"Error response: {errorResponse}");
                }
            }
            
            throw new Exception("OpenAI API call failed: " + wex.Message);
        }
        catch (Exception ex)
        {
            System.Diagnostics.Debug.WriteLine($"CallOpenAI error: {ex.Message}");
            throw;
        }
    }

    private void GetInventoryForChat(HttpContext context)
    {
        try
        {
            int userId = context.Session["UserId"] != null ? (int)context.Session["UserId"] : 1;
            List<InventoryItem> inventory = GetUserInventory(userId);
            SendSuccess(context, new { items = inventory });
        }
        catch (Exception ex)
        {
            SendError(context, "Inventory error: " + ex.Message);
        }
    }

    private List<InventoryItem> GetUserInventory(int userId)
    {
        var items = new List<InventoryItem>();
        
        try
        {
            string connectionString = System.Configuration.ConfigurationManager.ConnectionStrings["FreshTrackDB"].ConnectionString;

            using (SqlConnection conn = new SqlConnection(connectionString))
            {
                conn.Open();
                string query = @"SELECT Id, Name, Quantity, Unit, Category, ExpiryDate 
                               FROM Inventory
                               WHERE UserId = @UserId
                               AND DeletedAt IS NULL
                               ORDER BY ExpiryDate ASC";

                using (SqlCommand cmd = new SqlCommand(query, conn))
                {
                    cmd.Parameters.AddWithValue("@UserId", userId);
                    using (SqlDataReader reader = cmd.ExecuteReader())
                    {
                        while (reader.Read())
                        {
                            items.Add(new InventoryItem
                            {
                                Id = reader.GetInt32(0),
                                Name = reader.GetString(1),
                                Quantity = reader.GetDecimal(2),
                                Unit = reader.GetString(3),
                                Category = reader.GetString(4),
                                ExpiryDate = reader.GetDateTime(5)
                            });
                        }
                    }
                }
            }
        }
        catch (Exception ex)
        {
            System.Diagnostics.Debug.WriteLine($"GetUserInventory error: {ex.Message}");
            
        }

        return items;
    }

    private string BuildInventoryContext(List<InventoryItem> inventory)
    {
        if (inventory.Count == 0) return "No groceries available.";

        var sb = new StringBuilder();
        var now = DateTime.Now;

        foreach (var item in inventory)
        {
            int daysLeft = (item.ExpiryDate - now).Days;
            string urgency = daysLeft <= 3 ? " (EXPIRING SOON!)" : daysLeft <= 7 ? " (use soon)" : "";
            sb.AppendLine($"- {item.Name}: {item.Quantity} {item.Unit} ({item.Category}) - Expires in {daysLeft} days{urgency}");
        }

        return sb.ToString();
    }

    private void SendSuccess(HttpContext context, object data)
    {
        try
        {
            var serializer = new JavaScriptSerializer();
            serializer.MaxJsonLength = Int32.MaxValue; 
            
            string json = serializer.Serialize(new { Success = true, Data = data });
            System.Diagnostics.Debug.WriteLine($"JSON length: {json.Length}");
            System.Diagnostics.Debug.WriteLine($"Sending success: {json.Substring(0, Math.Min(100, json.Length))}...");
            
            context.Response.Clear();
            context.Response.ContentType = "application/json";
            context.Response.Charset = "utf-8";
            context.Response.Write(json);
            context.Response.Flush();
        }
        catch (Exception ex)
        {
            System.Diagnostics.Debug.WriteLine($"SendSuccess error: {ex.Message}");
        }
    }

    private void SendError(HttpContext context, string message)
    {
        try
        {
            var serializer = new JavaScriptSerializer();
            string json = serializer.Serialize(new { Success = false, Message = message });
            System.Diagnostics.Debug.WriteLine($"Sending error: {json}");
            
            context.Response.Clear();
            context.Response.ContentType = "application/json";
            context.Response.Charset = "utf-8";
            context.Response.Write(json);
            context.Response.Flush();
        }
        catch (Exception ex)
        {
            System.Diagnostics.Debug.WriteLine($"SendError error: {ex.Message}");
        }
    }

    public bool IsReusable
    {
        get { return false; }
    }

    private class InventoryItem
    {
        public int Id { get; set; }
        public string Name { get; set; }
        public decimal Quantity { get; set; }
        public string Unit { get; set; }
        public string Category { get; set; }
        public DateTime ExpiryDate { get; set; }
    }
}