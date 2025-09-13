//+------------------------------------------------------------------+
//|                                     https://github.com/aeitroc/  |
//+------------------------------------------------------------------+
//+------------------------------------------------------------------+
//|                                              ErrorHandler.mqh |
//|                     Comprehensive Error Handling System         |
//+------------------------------------------------------------------+

#ifndef ERROR_HANDLER_MQH
#define ERROR_HANDLER_MQH

//--- Error severity levels
enum ErrorSeverity
{
    ERROR_SEVERITY_INFO,
    ERROR_SEVERITY_WARNING,
    ERROR_SEVERITY_RECOVERABLE,
    ERROR_SEVERITY_CRITICAL
};

//--- Error categories
enum ErrorCategory
{
    ERROR_CATEGORY_API,
    ERROR_CATEGORY_PARSING,
    ERROR_CATEGORY_TRADING,
    ERROR_CATEGORY_NETWORK,
    ERROR_CATEGORY_SYSTEM,
    ERROR_CATEGORY_VALIDATION
};

//--- Error information structure
struct ErrorInfo
{
    datetime timestamp;
    ErrorCategory category;
    ErrorSeverity severity;
    int errorCode;
    string message;
    string details;
    string suggestedAction;
    int retryCount;
    bool resolved;
};

//+------------------------------------------------------------------+
//| Comprehensive Error Handler Class                               |
//+------------------------------------------------------------------+
class ErrorHandler
{
private:
    ErrorInfo m_errorHistory[100]; // Store last 100 errors
    int m_errorCount;
    int m_maxRetries;
    bool m_initialized;
    
    // Error statistics
    int m_totalErrors;
    int m_criticalErrors;
    int m_recoverableErrors;
    int m_resolvedErrors;
    
    // Retry configuration
    int m_baseRetryDelay; // milliseconds
    double m_retryMultiplier;
    int m_maxRetryDelay; // milliseconds
    
public:
    ErrorHandler();
    ~ErrorHandler();
    
    // Initialization
    bool Initialize(int maxRetries = 3, int baseRetryDelay = 1000);
    void Shutdown();
    
    // Main error handling methods
    void HandleAPIError(int httpCode, string response, string context = "", string modelName = "");
    void HandleParsingError(string rawResponse, string context = "");
    void HandleTradeError(int errorCode, string context = "");
    void HandleNetworkError(int errorCode, string context = "");
    void HandleSystemError(string message, string context = "");
    void HandleValidationError(string message, string context = "");
    
    // Retry logic
    bool ShouldRetry(ErrorCategory category, int errorCode, int attemptCount);
    int GetRetryDelay(int attemptCount);
    void WaitForRetry(int attemptCount);
    
    // Error logging and reporting
    void LogError(ErrorCategory category, string message, ErrorSeverity severity, 
                  int errorCode = 0, string details = "", string suggestedAction = "");
    string GetLastError();
    string GetErrorSummary();
    void ClearErrorHistory();
    
    // Statistics and monitoring
    int GetTotalErrors();
    int GetCriticalErrors();
    double GetErrorRate();
    bool HasCriticalErrors();
    string GetErrorStatistics();
    
    // User notifications
    void ShowUserMessage(string message, bool isAlert = false);
    void ShowCriticalAlert(string message);
    
    // Utility methods
    bool IsInitialized();
    void ResetStatistics();
    
private:
    void AddErrorToHistory(ErrorInfo &error);
    string FormatErrorMessage(ErrorInfo &error);
    string GetErrorCategoryString(ErrorCategory category);
    string GetErrorSeverityString(ErrorSeverity severity);
    string GetHTTPErrorDescription(int httpCode);
    string GetTradeErrorDescription(int errorCode);
    string GetNetworkErrorDescription(int errorCode);
    bool IsCriticalError(ErrorCategory category, int errorCode);
    bool IsRetryableError(ErrorCategory category, int errorCode);
};

//+------------------------------------------------------------------+
//| Constructor                                                      |
//+------------------------------------------------------------------+
ErrorHandler::ErrorHandler()
{
    m_errorCount = 0;
    m_maxRetries = 3;
    m_initialized = false;
    
    m_totalErrors = 0;
    m_criticalErrors = 0;
    m_recoverableErrors = 0;
    m_resolvedErrors = 0;
    
    m_baseRetryDelay = 1000;
    m_retryMultiplier = 2.0;
    m_maxRetryDelay = 30000;
    
    // Initialize error history array
    for(int i = 0; i < ArraySize(m_errorHistory); i++)
    {
        m_errorHistory[i].timestamp = 0;
        m_errorHistory[i].category = ERROR_CATEGORY_SYSTEM;
        m_errorHistory[i].severity = ERROR_SEVERITY_INFO;
        m_errorHistory[i].errorCode = 0;
        m_errorHistory[i].message = "";
        m_errorHistory[i].details = "";
        m_errorHistory[i].suggestedAction = "";
        m_errorHistory[i].retryCount = 0;
        m_errorHistory[i].resolved = false;
    }
}

//+------------------------------------------------------------------+
//| Destructor                                                       |
//+------------------------------------------------------------------+
ErrorHandler::~ErrorHandler()
{
    Shutdown();
}

//+------------------------------------------------------------------+
//| Initialize error handler                                         |
//+------------------------------------------------------------------+
bool ErrorHandler::Initialize(int maxRetries = 3, int baseRetryDelay = 1000)
{
    m_maxRetries = maxRetries;
    m_baseRetryDelay = baseRetryDelay;
    m_initialized = true;
    
    Print("✓ ErrorHandler initialized - Max Retries: ", m_maxRetries, 
          ", Base Delay: ", m_baseRetryDelay, "ms");
    
    return true;
}

//+------------------------------------------------------------------+
//| Shutdown error handler                                           |
//+------------------------------------------------------------------+
void ErrorHandler::Shutdown()
{
    if(!m_initialized) return;
    
    Print("ErrorHandler shutting down...");
    Print("Final Error Statistics:");
    Print("  - Total Errors: ", m_totalErrors);
    Print("  - Critical Errors: ", m_criticalErrors);
    Print("  - Recoverable Errors: ", m_recoverableErrors);
    Print("  - Resolved Errors: ", m_resolvedErrors);
    
    m_initialized = false;
}

//+------------------------------------------------------------------+
//| Handle API errors with specific HTTP codes                      |
//+------------------------------------------------------------------+
void ErrorHandler::HandleAPIError(int httpCode, string response, string context = "", string modelName = "")
{
    string message = "API Error - HTTP " + IntegerToString(httpCode);
    string details = "Response: " + StringSubstr(response, 0, 200);
    string suggestedAction = "";
    ErrorSeverity severity = ERROR_SEVERITY_RECOVERABLE;
    
    switch(httpCode)
    {
        case 401:
            message = "Invalid API Key";
            suggestedAction = "Check OpenRouter API key in EA settings";
            severity = ERROR_SEVERITY_CRITICAL;
            ShowCriticalAlert("❌ Invalid API Key - Check OpenRouter settings");
            break;
            
        case 429:
            message = "Rate limit exceeded";
            suggestedAction = "Switch to next AI model and wait";
            severity = ERROR_SEVERITY_WARNING;
            ShowUserMessage("⚠️ Rate limit exceeded - switching AI model");
            break;
            
        case -1:
        {
            message = "WebRequest failed";
            suggestedAction = "Add openrouter.ai to MT5 WebRequest allowed URLs";
            severity = ERROR_SEVERITY_CRITICAL;
            
            // Include model name in error message if provided
            string alertMessage = "❌ WebRequest failed - Check MT5 WebRequest settings";
            if(StringLen(modelName) > 0)
                alertMessage += " (Model: " + modelName + ")";
            
            ShowCriticalAlert(alertMessage);
            break;
        }
            
        case 400:
            message = "Bad Request";
            suggestedAction = "Check API request format";
            severity = ERROR_SEVERITY_RECOVERABLE;
            break;
            
        case 500:
        case 502:
        case 503:
            message = "Server Error";
            suggestedAction = "Retry with exponential backoff";
            severity = ERROR_SEVERITY_RECOVERABLE;
            break;
            
        default:
            message = "Unknown API Error";
            suggestedAction = "Check API documentation";
            severity = ERROR_SEVERITY_RECOVERABLE;
    }
    
    if(StringLen(context) > 0)
        details += " | Context: " + context;
    
    LogError(ERROR_CATEGORY_API, message, severity, httpCode, details, suggestedAction);
}

//+------------------------------------------------------------------+
//| Handle parsing errors                                            |
//+------------------------------------------------------------------+
void ErrorHandler::HandleParsingError(string rawResponse, string context = "")
{
    string message = "Failed to parse AI response";
    string details = "Raw response: " + StringSubstr(rawResponse, 0, 300);
    string suggestedAction = "Use fallback parsing method or default decision";
    
    if(StringLen(context) > 0)
        details += " | Context: " + context;
    
    LogError(ERROR_CATEGORY_PARSING, message, ERROR_SEVERITY_RECOVERABLE, 0, details, suggestedAction);
    
    ShowUserMessage("⚠️ AI response parsing failed - using safe defaults");
}

//+------------------------------------------------------------------+
//| Handle trading errors                                            |
//+------------------------------------------------------------------+
void ErrorHandler::HandleTradeError(int errorCode, string context = "")
{
    string message = "Trading Error - " + GetTradeErrorDescription(errorCode);
    string details = "Error Code: " + IntegerToString(errorCode);
    string suggestedAction = "";
    ErrorSeverity severity = ERROR_SEVERITY_RECOVERABLE;
    
    switch(errorCode)
    {
        case 10004: // Requote
            suggestedAction = "Retry with current prices";
            break;
            
        case 10006: // Rejected
            suggestedAction = "Check trade parameters and account status";
            severity = ERROR_SEVERITY_WARNING;
            break;
            
        case 10007: // Cancelled by client
            suggestedAction = "Normal cancellation - no action needed";
            severity = ERROR_SEVERITY_INFO;
            break;
            
        case 10013: // Invalid request
            suggestedAction = "Validate trade parameters";
            severity = ERROR_SEVERITY_WARNING;
            break;
            
        case 10014: // Invalid volume
            suggestedAction = "Adjust lot size within broker limits";
            break;
            
        case 10015: // Invalid price
            suggestedAction = "Use current market prices";
            break;
            
        case 10016: // Invalid stops
            suggestedAction = "Adjust stop loss and take profit levels";
            break;
            
        case 10018: // Market closed
            suggestedAction = "Wait for market to open";
            severity = ERROR_SEVERITY_WARNING;
            break;
            
        case 10019: // No money
            suggestedAction = "Reduce position size or add funds";
            severity = ERROR_SEVERITY_CRITICAL;
            ShowCriticalAlert("❌ Insufficient funds for trading");
            break;
            
        default:
            suggestedAction = "Check MT5 documentation for error code";
    }
    
    if(StringLen(context) > 0)
        details += " | Context: " + context;
    
    LogError(ERROR_CATEGORY_TRADING, message, severity, errorCode, details, suggestedAction);
}

//+------------------------------------------------------------------+
//| Handle network errors                                            |
//+------------------------------------------------------------------+
void ErrorHandler::HandleNetworkError(int errorCode, string context = "")
{
    string message = "Network Error - " + GetNetworkErrorDescription(errorCode);
    string details = "Error Code: " + IntegerToString(errorCode);
    string suggestedAction = "Check internet connection and retry";
    
    if(StringLen(context) > 0)
        details += " | Context: " + context;
    
    LogError(ERROR_CATEGORY_NETWORK, message, ERROR_SEVERITY_RECOVERABLE, errorCode, details, suggestedAction);
    
    ShowUserMessage("⚠️ Network error - will retry automatically");
}

//+------------------------------------------------------------------+
//| Handle system errors                                             |
//+------------------------------------------------------------------+
void ErrorHandler::HandleSystemError(string message, string context = "")
{
    string details = StringLen(context) > 0 ? "Context: " + context : "";
    string suggestedAction = "Check system logs and EA configuration";
    
    LogError(ERROR_CATEGORY_SYSTEM, message, ERROR_SEVERITY_CRITICAL, 0, details, suggestedAction);
    
    ShowCriticalAlert("❌ System Error: " + message);
}

//+------------------------------------------------------------------+
//| Handle validation errors                                         |
//+------------------------------------------------------------------+
void ErrorHandler::HandleValidationError(string message, string context = "")
{
    string details = StringLen(context) > 0 ? "Context: " + context : "";
    string suggestedAction = "Check input parameters and data validity";
    
    LogError(ERROR_CATEGORY_VALIDATION, message, ERROR_SEVERITY_WARNING, 0, details, suggestedAction);
}

//+------------------------------------------------------------------+
//| Check if error should be retried                                |
//+------------------------------------------------------------------+
bool ErrorHandler::ShouldRetry(ErrorCategory category, int errorCode, int attemptCount)
{
    if(attemptCount >= m_maxRetries)
        return false;
    
    if(!IsRetryableError(category, errorCode))
        return false;
    
    // Don't retry critical errors
    if(IsCriticalError(category, errorCode))
        return false;
    
    return true;
}

//+------------------------------------------------------------------+
//| Get retry delay with exponential backoff                        |
//+------------------------------------------------------------------+
int ErrorHandler::GetRetryDelay(int attemptCount)
{
    if(attemptCount <= 0) return 0;
    
    double delay = m_baseRetryDelay * MathPow(m_retryMultiplier, attemptCount - 1);
    return (int)MathMin(delay, m_maxRetryDelay);
}

//+------------------------------------------------------------------+
//| Wait for retry with exponential backoff                         |
//+------------------------------------------------------------------+
void ErrorHandler::WaitForRetry(int attemptCount)
{
    int delay = GetRetryDelay(attemptCount);
    if(delay > 0)
    {
        Print("Waiting ", delay, "ms before retry attempt ", attemptCount + 1);
        Sleep(delay);
    }
}

//+------------------------------------------------------------------+
//| Log error with full details                                     |
//+------------------------------------------------------------------+
void ErrorHandler::LogError(ErrorCategory category, string message, ErrorSeverity severity, 
                           int errorCode = 0, string details = "", string suggestedAction = "")
{
    ErrorInfo error;
    error.timestamp = TimeCurrent();
    error.category = category;
    error.severity = severity;
    error.errorCode = errorCode;
    error.message = message;
    error.details = details;
    error.suggestedAction = suggestedAction;
    error.retryCount = 0;
    error.resolved = false;
    
    AddErrorToHistory(error);
    
    // Update statistics
    m_totalErrors++;
    if(severity == ERROR_SEVERITY_CRITICAL)
        m_criticalErrors++;
    else if(severity == ERROR_SEVERITY_RECOVERABLE)
        m_recoverableErrors++;
    
    // Print formatted error message
    string logMessage = FormatErrorMessage(error);
    Print(logMessage);
}

//+------------------------------------------------------------------+
//| Get last error message                                           |
//+------------------------------------------------------------------+
string ErrorHandler::GetLastError()
{
    if(m_errorCount == 0) return "No errors recorded";
    
    int lastIndex = (m_errorCount - 1) % ArraySize(m_errorHistory);
    return FormatErrorMessage(m_errorHistory[lastIndex]);
}

//+------------------------------------------------------------------+
//| Get error summary                                                |
//+------------------------------------------------------------------+
string ErrorHandler::GetErrorSummary()
{
    string summary = "Error Summary:\n";
    summary += "Total Errors: " + IntegerToString(m_totalErrors) + "\n";
    summary += "Critical Errors: " + IntegerToString(m_criticalErrors) + "\n";
    summary += "Recoverable Errors: " + IntegerToString(m_recoverableErrors) + "\n";
    summary += "Resolved Errors: " + IntegerToString(m_resolvedErrors) + "\n";
    
    if(m_totalErrors > 0)
    {
        summary += "Error Rate: " + DoubleToString(GetErrorRate(), 2) + "%\n";
    }
    
    return summary;
}

//+------------------------------------------------------------------+
//| Show user message                                                |
//+------------------------------------------------------------------+
void ErrorHandler::ShowUserMessage(string message, bool isAlert = false)
{
    Print("USER_MESSAGE: ", message);
    
    if(isAlert)
    {
        Alert(message);
    }
}

//+------------------------------------------------------------------+
//| Show critical alert                                              |
//+------------------------------------------------------------------+
void ErrorHandler::ShowCriticalAlert(string message)
{
    Print("CRITICAL_ALERT: ", message);
    Alert("AI Trading Engine - CRITICAL: " + message);
}

//+------------------------------------------------------------------+
//| Add error to history                                             |
//+------------------------------------------------------------------+
void ErrorHandler::AddErrorToHistory(ErrorInfo &error)
{
    int index = m_errorCount % ArraySize(m_errorHistory);
    m_errorHistory[index] = error;
    m_errorCount++;
}

//+------------------------------------------------------------------+
//| Format error message for logging                                 |
//+------------------------------------------------------------------+
string ErrorHandler::FormatErrorMessage(ErrorInfo &error)
{
    string message = "[" + GetErrorSeverityString(error.severity) + "][" + 
                    GetErrorCategoryString(error.category) + "] " + error.message;
    
    if(error.errorCode != 0)
        message += " (Code: " + IntegerToString(error.errorCode) + ")";
    
    if(StringLen(error.details) > 0)
        message += " | " + error.details;
    
    if(StringLen(error.suggestedAction) > 0)
        message += " | Action: " + error.suggestedAction;
    
    return message;
}

//+------------------------------------------------------------------+
//| Get error category string                                        |
//+------------------------------------------------------------------+
string ErrorHandler::GetErrorCategoryString(ErrorCategory category)
{
    switch(category)
    {
        case ERROR_CATEGORY_API: return "API";
        case ERROR_CATEGORY_PARSING: return "PARSING";
        case ERROR_CATEGORY_TRADING: return "TRADING";
        case ERROR_CATEGORY_NETWORK: return "NETWORK";
        case ERROR_CATEGORY_SYSTEM: return "SYSTEM";
        case ERROR_CATEGORY_VALIDATION: return "VALIDATION";
        default: return "UNKNOWN";
    }
}

//+------------------------------------------------------------------+
//| Get error severity string                                        |
//+------------------------------------------------------------------+
string ErrorHandler::GetErrorSeverityString(ErrorSeverity severity)
{
    switch(severity)
    {
        case ERROR_SEVERITY_INFO: return "INFO";
        case ERROR_SEVERITY_WARNING: return "WARNING";
        case ERROR_SEVERITY_RECOVERABLE: return "RECOVERABLE";
        case ERROR_SEVERITY_CRITICAL: return "CRITICAL";
        default: return "UNKNOWN";
    }
}

//+------------------------------------------------------------------+
//| Get HTTP error description                                       |
//+------------------------------------------------------------------+
string ErrorHandler::GetHTTPErrorDescription(int httpCode)
{
    switch(httpCode)
    {
        case 200: return "OK";
        case 400: return "Bad Request";
        case 401: return "Unauthorized";
        case 403: return "Forbidden";
        case 404: return "Not Found";
        case 429: return "Too Many Requests";
        case 500: return "Internal Server Error";
        case 502: return "Bad Gateway";
        case 503: return "Service Unavailable";
        case -1: return "WebRequest Failed";
        default: return "Unknown HTTP Error";
    }
}

//+------------------------------------------------------------------+
//| Get trade error description                                      |
//+------------------------------------------------------------------+
string ErrorHandler::GetTradeErrorDescription(int errorCode)
{
    switch(errorCode)
    {
        case 10004: return "Requote";
        case 10006: return "Request Rejected";
        case 10007: return "Request Cancelled";
        case 10013: return "Invalid Request";
        case 10014: return "Invalid Volume";
        case 10015: return "Invalid Price";
        case 10016: return "Invalid Stops";
        case 10018: return "Market Closed";
        case 10019: return "No Money";
        case 10020: return "Price Changed";
        case 10021: return "Off Quotes";
        default: return "Unknown Trade Error";
    }
}

//+------------------------------------------------------------------+
//| Get network error description                                    |
//+------------------------------------------------------------------+
string ErrorHandler::GetNetworkErrorDescription(int errorCode)
{
    switch(errorCode)
    {
        case 4060: return "Function not allowed";
        case 5203: return "Object already exists";
        case 4014: return "Unknown symbol";
        default: return "Network/System Error";
    }
}

//+------------------------------------------------------------------+
//| Check if error is critical                                       |
//+------------------------------------------------------------------+
bool ErrorHandler::IsCriticalError(ErrorCategory category, int errorCode)
{
    if(category == ERROR_CATEGORY_API && (errorCode == 401 || errorCode == -1))
        return true;
    
    if(category == ERROR_CATEGORY_TRADING && errorCode == 10019) // No money
        return true;
    
    if(category == ERROR_CATEGORY_SYSTEM)
        return true;
    
    return false;
}

//+------------------------------------------------------------------+
//| Check if error is retryable                                      |
//+------------------------------------------------------------------+
bool ErrorHandler::IsRetryableError(ErrorCategory category, int errorCode)
{
    // Critical errors are not retryable
    if(IsCriticalError(category, errorCode))
        return false;
    
    // API errors that are retryable
    if(category == ERROR_CATEGORY_API)
    {
        return (errorCode == 429 || errorCode == 500 || errorCode == 502 || errorCode == 503);
    }
    
    // Trading errors that are retryable
    if(category == ERROR_CATEGORY_TRADING)
    {
        return (errorCode == 10004 || errorCode == 10014 || errorCode == 10015 || errorCode == 10016);
    }
    
    // Network and parsing errors are generally retryable
    if(category == ERROR_CATEGORY_NETWORK || category == ERROR_CATEGORY_PARSING)
        return true;
    
    return false;
}

//+------------------------------------------------------------------+
//| Get total errors count                                           |
//+------------------------------------------------------------------+
int ErrorHandler::GetTotalErrors()
{
    return m_totalErrors;
}

//+------------------------------------------------------------------+
//| Get critical errors count                                        |
//+------------------------------------------------------------------+
int ErrorHandler::GetCriticalErrors()
{
    return m_criticalErrors;
}

//+------------------------------------------------------------------+
//| Check if there are critical errors                               |
//+------------------------------------------------------------------+
bool ErrorHandler::HasCriticalErrors()
{
    return m_criticalErrors > 0;
}

//+------------------------------------------------------------------+
//| Get error rate                                                   |
//+------------------------------------------------------------------+
double ErrorHandler::GetErrorRate()
{
    if(m_totalErrors == 0) return 0.0;
    return (double)m_totalErrors / (m_totalErrors + m_resolvedErrors) * 100.0;
}

//+------------------------------------------------------------------+
//| Check if initialized                                             |
//+------------------------------------------------------------------+
bool ErrorHandler::IsInitialized()
{
    return m_initialized;
}

//+------------------------------------------------------------------+
//| Reset statistics                                                 |
//+------------------------------------------------------------------+
void ErrorHandler::ResetStatistics()
{
    m_totalErrors = 0;
    m_criticalErrors = 0;
    m_recoverableErrors = 0;
    m_resolvedErrors = 0;
    m_errorCount = 0;
    
    Print("Error statistics reset");
}

#endif // ERROR_HANDLER_MQH