//+------------------------------------------------------------------+
//|                                     https://github.com/aeitroc/  |
//+------------------------------------------------------------------+
//+------------------------------------------------------------------+
//|                                        OpenRouterConnectionLogger.mqh |
//|                  Enhanced Connection Logging for OpenRouter API        |
//+------------------------------------------------------------------+
#property copyright "AI Trading Engine"
#property version   "1.00"
#property strict

//+------------------------------------------------------------------+
//| Enhanced OpenRouter Connection Logger Class                     |
//+------------------------------------------------------------------+
class OpenRouterConnectionLogger
{
private:
    bool m_loggingEnabled;
    string m_logPrefix;
    
public:
    OpenRouterConnectionLogger() 
    { 
        m_loggingEnabled = true; 
        m_logPrefix = "🔍 [OPENROUTER DEBUG] ";
    }
    
    //+------------------------------------------------------------------+
    //| Test OpenRouter connection with detailed logging                |
    //+------------------------------------------------------------------+
    bool TestOpenRouterConnection(string apiKey, bool verboseLogging = true)
    {
        if(!m_loggingEnabled) return false;
        
        Print(m_logPrefix, "====================================");
        Print(m_logPrefix, "🤖 OPENROUTER CONNECTION TEST STARTED");
        Print(m_logPrefix, "====================================");
        
        // Step 1: Validate API Key Format
        if(!ValidateOpenRouterAPIKeyFormat(apiKey))
        {
            Print(m_logPrefix, "❌ STEP 1 FAILED: Invalid API key format");
            Print(m_logPrefix, "Expected format: sk-or-[40+ characters]");
            Print(m_logPrefix, "Received length: ", StringLen(apiKey));
            Print(m_logPrefix, "First 10 chars: ", StringSubstr(apiKey, 0, 10));
            return false;
        }
        Print(m_logPrefix, "✅ STEP 1 PASSED: API key format validation");
        
        // Step 2: Check URL Whitelist
        string testUrl = "https://openrouter.ai";
        if(!CheckUrlWhitelist(testUrl))
        {
            Print(m_logPrefix, "❌ STEP 2 FAILED: URL not in MetaTrader whitelist");
            Print(m_logPrefix, "Add this URL to Tools->Options->Expert Advisors:");
            Print(m_logPrefix, testUrl);
            return false;
        }
        Print(m_logPrefix, "✅ STEP 2 PASSED: URL whitelist check");
        
        // Step 3: Test Basic Connection to Models List
        string basicTestUrl = testUrl + "/api/v1/models";
        Print(m_logPrefix, "🌐 STEP 3: Testing basic connection to: ", basicTestUrl);
        
        string headers = "Content-Type: application/json\r\n";
        headers += "Authorization: Bearer " + apiKey + "\r\n";
        
        char result[];
        string resultHeaders;
        char postData[];
        
        uint startTime = GetTickCount();
        int httpResult = WebRequest(
            "GET",
            basicTestUrl,
            headers,
            10000, // 10 second timeout
            postData,
            result,
            resultHeaders
        );
        double responseTime = (GetTickCount() - startTime) / 1000.0;
        
        Print(m_logPrefix, "Response time: ", DoubleToString(responseTime, 2), " seconds");
        Print(m_logPrefix, "HTTP Result Code: ", httpResult);
        
        if(verboseLogging)
        {
            Print(m_logPrefix, "Response Headers: ", resultHeaders);
            if(ArraySize(result) > 0)
            {
                string response = CharArrayToString(result);
                int responseLength = StringLen(response);
                Print(m_logPrefix, "Response length: ", responseLength, " characters");
                if(responseLength > 0)
                {
                    // Show first 500 characters of response
                    string preview = StringSubstr(response, 0, MathMin(500, responseLength));
                    Print(m_logPrefix, "Response preview: ", preview);
                }
            }
        }
        
        // Analyze the response
        return AnalyzeOpenRouterResponse(httpResult, result, resultHeaders, verboseLogging);
    }
    
    //+------------------------------------------------------------------+
    //| Validate OpenRouter API Key Format                             |
    //+------------------------------------------------------------------+
    bool ValidateOpenRouterAPIKeyFormat(string apiKey)
    {
        if(StringLen(apiKey) < 45) // OpenRouter keys are typically 45+ characters
        {
            Print(m_logPrefix, "⚠️ API key too short: ", StringLen(apiKey), " chars (expected 45+)");
            return false;
        }
        
        if(StringSubstr(apiKey, 0, 6) != "sk-or-")
        {
            Print(m_logPrefix, "⚠️ API key doesn't start with 'sk-or-'");
            Print(m_logPrefix, "Actual prefix: ", StringSubstr(apiKey, 0, 6));
            return false;
        }
        
        return true;
    }
    
    //+------------------------------------------------------------------+
    //| Check if URL is whitelisted in MetaTrader                       |
    //+------------------------------------------------------------------+
    bool CheckUrlWhitelist(string url)
    {
        // Test with a simple request to see if it's blocked
        char testResult[];
        string testHeaders;
        char testPostData[];
        
        int result = WebRequest(
            "GET",
            url + "/api/v1/models", // Will fail auth but test whitelist
            "Content-Type: application/json\r\n",
            5000,
            testPostData,
            testResult,
            testHeaders
        );
        
        if(result == -1)
        {
            int error = GetLastError();
            Print(m_logPrefix, "WebRequest error: ", error);
            
            switch(error)
            {
                case 4060: // ERR_FUNCTION_NOT_ALLOWED
                    Print(m_logPrefix, "❌ WebRequest not allowed - Enable in Expert Advisors settings");
                    return false;
                case 5203: // ERR_WEBREQUEST_INVALID_URL
                    Print(m_logPrefix, "❌ URL not whitelisted - Add to allowed URLs list");
                    return false;
                default:
                    Print(m_logPrefix, "⚠️ Network error: ", error);
                    return false;
            }
        }
        
        return true; // If we got any HTTP response, URL is whitelisted
    }
    
    //+------------------------------------------------------------------+
    //| Analyze OpenRouter API Response                                 |
    //+------------------------------------------------------------------+
    bool AnalyzeOpenRouterResponse(int httpCode, char &response[], string headers, bool verbose = true)
    {
        string responseStr = CharArrayToString(response);
        
        switch(httpCode)
        {
            case 200:
                Print(m_logPrefix, "✅ STEP 3 PASSED: Successfully connected to OpenRouter");
                if(verbose && StringLen(responseStr) > 0)
                {
                    // Try to parse models from response
                    if(StringFind(responseStr, "data") >= 0)
                    {
                        Print(m_logPrefix, "✅ Models list received successfully");
                        ExtractOpenRouterModels(responseStr);
                    }
                }
                return true;
                
            case 400:
                Print(m_logPrefix, "❌ STEP 3 FAILED: Bad Request (400)");
                Print(m_logPrefix, "Possible causes:");
                Print(m_logPrefix, "- Invalid API key format");
                Print(m_logPrefix, "- Malformed request");
                if(verbose) Print(m_logPrefix, "Response: ", responseStr);
                return false;
                
            case 401:
                Print(m_logPrefix, "❌ STEP 3 FAILED: Unauthorized (401)");
                Print(m_logPrefix, "Possible causes:");
                Print(m_logPrefix, "- Invalid or expired API key");
                Print(m_logPrefix, "- API key not enabled");
                Print(m_logPrefix, "- Billing not set up");
                Print(m_logPrefix, "🔧 Solutions:");
                Print(m_logPrefix, "1. Check API key in OpenRouter dashboard");
                Print(m_logPrefix, "2. Verify billing account is set up");
                Print(m_logPrefix, "3. Check API key permissions");
                if(verbose) Print(m_logPrefix, "Response: ", responseStr);
                return false;
                
            case 403:
                Print(m_logPrefix, "❌ STEP 3 FAILED: Forbidden (403)");
                Print(m_logPrefix, "Possible causes:");
                Print(m_logPrefix, "- API key restrictions");
                Print(m_logPrefix, "- Service not enabled");
                Print(m_logPrefix, "- Quota exceeded");
                Print(m_logPrefix, "🔧 Solutions:");
                Print(m_logPrefix, "1. Check API key restrictions");
                Print(m_logPrefix, "2. Verify service access");
                Print(m_logPrefix, "3. Check usage quotas");
                if(verbose) Print(m_logPrefix, "Response: ", responseStr);
                return false;
                
            case 429:
                Print(m_logPrefix, "❌ STEP 3 FAILED: Rate Limited (429)");
                Print(m_logPrefix, "You're sending too many requests");
                Print(m_logPrefix, "🔧 Solution: Wait and retry with delays");
                if(verbose) Print(m_logPrefix, "Response: ", responseStr);
                return false;
                
            case 500:
            case 502:
            case 503:
                Print(m_logPrefix, "❌ STEP 3 FAILED: Server Error (", httpCode, ")");
                Print(m_logPrefix, "OpenRouter service is temporarily unavailable");
                Print(m_logPrefix, "🔧 Solution: Retry later");
                if(verbose) Print(m_logPrefix, "Response: ", responseStr);
                return false;
                
            default:
                Print(m_logPrefix, "❌ STEP 3 FAILED: Unexpected HTTP code: ", httpCode);
                if(verbose) 
                {
                    Print(m_logPrefix, "Headers: ", headers);
                    Print(m_logPrefix, "Response: ", responseStr);
                }
                return false;
        }
    }
    
    //+------------------------------------------------------------------+
    //| Extract available models from OpenRouter response              |
    //+------------------------------------------------------------------+
    void ExtractOpenRouterModels(string response)
    {
        Print(m_logPrefix, "📋 Available OpenRouter Models:");
        
        // Simple parsing for model IDs (could be enhanced with proper JSON parsing)
        int modelPos = 0;
        int modelCount = 0;
        
        while((modelPos = StringFind(response, "\"id\":", modelPos)) >= 0)
        {
            int startQuote = StringFind(response, "\"", modelPos + 5);
            int endQuote = StringFind(response, "\"", startQuote + 1);
            
            if(startQuote >= 0 && endQuote > startQuote)
            {
                string modelId = StringSubstr(response, startQuote + 1, endQuote - startQuote - 1);
                if(StringLen(modelId) > 0 && StringFind(modelId, "/") > 0) // Valid model ID format
                {
                    modelCount++;
                    Print(m_logPrefix, "  ", modelCount, ". ", modelId);
                    
                    // Highlight the Qwen model
                    if(StringFind(modelId, "qwen") >= 0)
                    {
                        Print(m_logPrefix, "    ⭐ This is the Qwen model used by the EA");
                    }
                }
            }
            
            modelPos = endQuote + 1;
        }
        
        if(modelCount == 0)
        {
            Print(m_logPrefix, "⚠️ No models found in response");
        }
        else
        {
            Print(m_logPrefix, "✅ Found ", modelCount, " available models");
        }
    }
    
    //+------------------------------------------------------------------+
    //| Test specific model with OpenRouter                            |
    //+------------------------------------------------------------------+
    bool TestOpenRouterModel(string apiKey, string modelName = "qwen/qwen-2.5-coder-32b-instruct:free")
    {
        Print(m_logPrefix, "🧪 Testing OpenRouter model: ", modelName);
        
        string url = "https://openrouter.ai/api/v1/chat/completions";
        string headers = "Content-Type: application/json\r\n";
        headers += "Authorization: Bearer " + apiKey + "\r\n";
        
        // Simple test prompt
        string jsonPayload = "{\"model\":\"" + modelName + "\",";
        jsonPayload += "\"messages\":[{\"role\":\"user\",\"content\":\"Say 'Hello from OpenRouter'\"}],";
        jsonPayload += "\"max_tokens\":50}";
        
        char postData[];
        int dataSize = StringToCharArray(jsonPayload, postData, 0, StringLen(jsonPayload));
        
        // Convert to uchar array for WebRequest compatibility
        uchar upostData[];
        ArrayResize(upostData, dataSize);
        for(int i = 0; i < dataSize; i++)
        {
            upostData[i] = (uchar)postData[i];
        }
        
        char result[];
        string resultHeaders;
        
        Print(m_logPrefix, "📤 Sending request to: ", url);
        Print(m_logPrefix, "📤 Payload: ", jsonPayload);
        
        uint startTime = GetTickCount();
        int httpResult = WebRequest(
            "POST",
            url,
            headers,
            10000,
            upostData,
            result,
            resultHeaders
        );
        double responseTime = (GetTickCount() - startTime) / 1000.0;
        
        Print(m_logPrefix, "📥 Response time: ", DoubleToString(responseTime, 2), " seconds");
        Print(m_logPrefix, "📥 HTTP Result: ", httpResult);
        
        string response = CharArrayToString(result);
        Print(m_logPrefix, "📥 Response length: ", StringLen(response), " characters");
        
        if(StringLen(response) > 0)
        {
            // Show first 300 characters for analysis
            string preview = StringSubstr(response, 0, MathMin(300, StringLen(response)));
            Print(m_logPrefix, "📥 Response preview: ", preview);
        }
        
        if(httpResult == 200 && StringLen(response) > 0)
        {
            if(StringFind(response, "Hello from OpenRouter") >= 0 || 
               StringFind(response, "choices") >= 0)
            {
                Print(m_logPrefix, "✅ OpenRouter model test SUCCESSFUL!");
                return true;
            }
            else if(StringLen(response) == 0)
            {
                Print(m_logPrefix, "❌ OpenRouter returned empty response (this is the problem!)");
                return false;
            }
        }
        
        Print(m_logPrefix, "❌ OpenRouter model test FAILED");
        AnalyzeOpenRouterResponse(httpResult, result, resultHeaders, true);
        return false;
    }
    
    //+------------------------------------------------------------------+
    //| Generate comprehensive connection report                        |
    //+------------------------------------------------------------------+
    void GenerateConnectionReport(string apiKey)
    {
        Print(m_logPrefix, "📊 COMPREHENSIVE OPENROUTER CONNECTION REPORT");
        Print(m_logPrefix, "============================================");
        
        // System info
        Print(m_logPrefix, "🖥️ System Information:");
        Print(m_logPrefix, "  MT5 Build: ", TerminalInfoInteger(TERMINAL_BUILD));
        Print(m_logPrefix, "  Is WebRequest allowed: ", MQLInfoInteger(MQL_TRADE_ALLOWED));
        
        // API Key info (safely)
        Print(m_logPrefix, "🔑 API Key Information:");
        Print(m_logPrefix, "  Length: ", StringLen(apiKey));
        Print(m_logPrefix, "  Prefix: ", StringSubstr(apiKey, 0, 10), "...");
        Print(m_logPrefix, "  Format valid: ", ValidateOpenRouterAPIKeyFormat(apiKey) ? "YES" : "NO");
        
        // Connection tests
        Print(m_logPrefix, "🌐 Running connection tests...");
        
        bool basicConnection = TestOpenRouterConnection(apiKey, false);
        Print(m_logPrefix, "  Basic connection: ", basicConnection ? "✅ SUCCESS" : "❌ FAILED");
        
        if(basicConnection)
        {
            bool modelTest = TestOpenRouterModel(apiKey);
            Print(m_logPrefix, "  Model test: ", modelTest ? "✅ SUCCESS" : "❌ FAILED");
        }
        
        Print(m_logPrefix, "============================================");
        Print(m_logPrefix, "📊 REPORT COMPLETE");
    }
    
    void SetLogging(bool enabled) { m_loggingEnabled = enabled; }
    bool IsLoggingEnabled() { return m_loggingEnabled; }
};