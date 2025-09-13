//+------------------------------------------------------------------+
//|                                     https://github.com/aeitroc/  |
//+------------------------------------------------------------------+
//+------------------------------------------------------------------+
//|                                      EnhancedConnectionLogger.mqh |
//|                  Enhanced Connection Logging for AI Providers     |
//+------------------------------------------------------------------+
#property copyright "AI Trading Engine"
#property version   "1.00"
#property strict

#include "AIProviderManager.mqh"

//+------------------------------------------------------------------+
//| Enhanced Connection Logger Class                                 |
//+------------------------------------------------------------------+
class EnhancedConnectionLogger
{
private:
    bool m_loggingEnabled;
    string m_logPrefix;
    
public:
    EnhancedConnectionLogger() 
    { 
        m_loggingEnabled = true; 
        m_logPrefix = "🔍 [CONNECTION DEBUG] ";
    }
    
    //+------------------------------------------------------------------+
    //| Test Google AI connection with detailed logging                 |
    //+------------------------------------------------------------------+
    bool TestGoogleAIConnection(string apiKey, bool verboseLogging = true)
    {
        if(!m_loggingEnabled) return false;
        
        Print(m_logPrefix, "=====================================");
        Print(m_logPrefix, "🤖 GOOGLE AI CONNECTION TEST STARTED");
        Print(m_logPrefix, "=====================================");
        
        // Step 1: Validate API Key Format
        if(!ValidateGoogleAPIKeyFormat(apiKey))
        {
            Print(m_logPrefix, "❌ STEP 1 FAILED: Invalid API key format");
            Print(m_logPrefix, "Expected format: AIza[35+ characters]");
            Print(m_logPrefix, "Received length: ", StringLen(apiKey));
            Print(m_logPrefix, "First 10 chars: ", StringSubstr(apiKey, 0, 10));
            return false;
        }
        Print(m_logPrefix, "✅ STEP 1 PASSED: API key format validation");
        
        // Step 2: Check URL Whitelist
        string testUrl = "https://generativelanguage.googleapis.com";
        if(!CheckUrlWhitelist(testUrl))
        {
            Print(m_logPrefix, "❌ STEP 2 FAILED: URL not in MetaTrader whitelist");
            Print(m_logPrefix, "Add this URL to Tools->Options->Expert Advisors:");
            Print(m_logPrefix, testUrl);
            return false;
        }
        Print(m_logPrefix, "✅ STEP 2 PASSED: URL whitelist check");
        
        // Step 3: Test Basic Connection
        string basicTestUrl = testUrl + "/v1beta/models";
        Print(m_logPrefix, "🌐 STEP 3: Testing basic connection to: ", basicTestUrl);
        
        string headers = "Content-Type: application/json\r\n";
        headers += "x-goog-api-key: " + apiKey + "\r\n";
        
        char result[];
        string resultHeaders;
        char postData[];
        
        uint startTime = GetTickCount();
        int httpResult = WebRequest(
            "GET",
            basicTestUrl + "?key=" + apiKey,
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
        return AnalyzeGoogleAIResponse(httpResult, result, resultHeaders, verboseLogging);
    }
    
    //+------------------------------------------------------------------+
    //| Validate Google AI API Key Format                               |
    //+------------------------------------------------------------------+
    bool ValidateGoogleAPIKeyFormat(string apiKey)
    {
        if(StringLen(apiKey) < 39) // Google AI keys are typically 39+ characters
        {
            Print(m_logPrefix, "⚠️ API key too short: ", StringLen(apiKey), " chars (expected 39+)");
            return false;
        }
        
        if(StringSubstr(apiKey, 0, 4) != "AIza")
        {
            Print(m_logPrefix, "⚠️ API key doesn't start with 'AIza'");
            Print(m_logPrefix, "Actual prefix: ", StringSubstr(apiKey, 0, 4));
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
            url + "/v1beta/models?key=test", // Will fail auth but test whitelist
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
    //| Analyze Google AI API Response                                  |
    //+------------------------------------------------------------------+
    bool AnalyzeGoogleAIResponse(int httpCode, char &response[], string headers, bool verbose = true)
    {
        string responseStr = CharArrayToString(response);
        
        switch(httpCode)
        {
            case 200:
                Print(m_logPrefix, "✅ STEP 3 PASSED: Successfully connected to Google AI");
                if(verbose && StringLen(responseStr) > 0)
                {
                    // Try to parse models from response
                    if(StringFind(responseStr, "models") >= 0)
                    {
                        Print(m_logPrefix, "✅ Models list received successfully");
                        ExtractGoogleAIModels(responseStr);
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
                Print(m_logPrefix, "- API key not enabled for Generative AI");
                Print(m_logPrefix, "- Billing not set up");
                Print(m_logPrefix, "🔧 Solutions:");
                Print(m_logPrefix, "1. Check API key in Google AI Studio");
                Print(m_logPrefix, "2. Enable Generative Language API");
                Print(m_logPrefix, "3. Set up billing account");
                if(verbose) Print(m_logPrefix, "Response: ", responseStr);
                return false;
                
            case 403:
                Print(m_logPrefix, "❌ STEP 3 FAILED: Forbidden (403)");
                Print(m_logPrefix, "Possible causes:");
                Print(m_logPrefix, "- API key restrictions (IP, referrer, etc.)");
                Print(m_logPrefix, "- Service not enabled");
                Print(m_logPrefix, "- Quota exceeded");
                Print(m_logPrefix, "🔧 Solutions:");
                Print(m_logPrefix, "1. Check API key restrictions in Google Cloud Console");
                Print(m_logPrefix, "2. Enable Generative Language API");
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
                Print(m_logPrefix, "Google AI service is temporarily unavailable");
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
    //| Extract available models from Google AI response                |
    //+------------------------------------------------------------------+
    void ExtractGoogleAIModels(string response)
    {
        Print(m_logPrefix, "📋 Available Google AI Models:");
        
        // Simple parsing for model names (could be enhanced with proper JSON parsing)
        int modelPos = 0;
        int modelCount = 0;
        
        while((modelPos = StringFind(response, "\"name\":", modelPos)) >= 0)
        {
            int startQuote = StringFind(response, "\"", modelPos + 7);
            int endQuote = StringFind(response, "\"", startQuote + 1);
            
            if(startQuote >= 0 && endQuote > startQuote)
            {
                string modelName = StringSubstr(response, startQuote + 1, endQuote - startQuote - 1);
                if(StringFind(modelName, "models/") == 0) // Valid model name format
                {
                    modelCount++;
                    Print(m_logPrefix, "  ", modelCount, ". ", modelName);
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
    //| Test specific model with Google AI                              |
    //+------------------------------------------------------------------+
    bool TestGoogleAIModel(string apiKey, string modelName = "gemini-2.5-flash")
    {
        Print(m_logPrefix, "🧪 Testing Google AI model: ", modelName);
        
        string url = "https://generativelanguage.googleapis.com/v1beta/models/" + modelName + ":generateContent";
        string headers = "Content-Type: application/json\r\n";
        headers += "x-goog-api-key: " + apiKey + "\r\n";
        
        // Simple test prompt
        string jsonPayload = "{\"contents\":[{\"parts\":[{\"text\":\"Say 'Hello from Google AI'\"}]}]}";
        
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
        Print(m_logPrefix, "📥 Response: ", response);
        
        if(httpResult == 200 && StringFind(response, "Hello from Google AI") >= 0)
        {
            Print(m_logPrefix, "✅ Google AI model test SUCCESSFUL!");
            return true;
        }
        else
        {
            Print(m_logPrefix, "❌ Google AI model test FAILED");
            AnalyzeGoogleAIResponse(httpResult, result, resultHeaders, true);
            return false;
        }
    }
    
    //+------------------------------------------------------------------+
    //| Generate comprehensive connection report                         |
    //+------------------------------------------------------------------+
    void GenerateConnectionReport(string apiKey)
    {
        Print(m_logPrefix, "📊 COMPREHENSIVE GOOGLE AI CONNECTION REPORT");
        Print(m_logPrefix, "============================================");
        
        // System info
        Print(m_logPrefix, "🖥️ System Information:");
        Print(m_logPrefix, "  MT5 Build: ", TerminalInfoInteger(TERMINAL_BUILD));
        Print(m_logPrefix, "  Is DLL allowed: ", MQLInfoInteger(MQL_DLLS_ALLOWED));
        Print(m_logPrefix, "  Is WebRequest allowed: ", MQLInfoInteger(MQL_TRADE_ALLOWED));
        
        // API Key info (safely)
        Print(m_logPrefix, "🔑 API Key Information:");
        Print(m_logPrefix, "  Length: ", StringLen(apiKey));
        Print(m_logPrefix, "  Prefix: ", StringSubstr(apiKey, 0, 8), "...");
        Print(m_logPrefix, "  Format valid: ", ValidateGoogleAPIKeyFormat(apiKey) ? "YES" : "NO");
        
        // Connection tests
        Print(m_logPrefix, "🌐 Running connection tests...");
        
        bool basicConnection = TestGoogleAIConnection(apiKey, false);
        Print(m_logPrefix, "  Basic connection: ", basicConnection ? "✅ SUCCESS" : "❌ FAILED");
        
        if(basicConnection)
        {
            bool modelTest = TestGoogleAIModel(apiKey);
            Print(m_logPrefix, "  Model test: ", modelTest ? "✅ SUCCESS" : "❌ FAILED");
        }
        
        Print(m_logPrefix, "============================================");
        Print(m_logPrefix, "📊 REPORT COMPLETE");
    }
    
    void SetLogging(bool enabled) { m_loggingEnabled = enabled; }
    bool IsLoggingEnabled() { return m_loggingEnabled; }
};