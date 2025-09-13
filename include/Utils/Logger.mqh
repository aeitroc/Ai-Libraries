//+------------------------------------------------------------------+
//|                                     https://github.com/aeitroc/  |
//+------------------------------------------------------------------+
//+------------------------------------------------------------------+
//|                                                       Logger.mqh|
//|                                    AI Trading Engine v1.0       |
//+------------------------------------------------------------------+
#ifndef __AI_LOGGER_MQH__
#define __AI_LOGGER_MQH__

#property strict

//+------------------------------------------------------------------+
//| Log Levels                                                       |
//+------------------------------------------------------------------+
enum ENUM_LOG_LEVEL
{
   LOG_LEVEL_DEBUG = 0,
   LOG_LEVEL_INFO = 1,
   LOG_LEVEL_WARNING = 2,
   LOG_LEVEL_ERROR = 3,
   LOG_LEVEL_CRITICAL = 4
};

//+------------------------------------------------------------------+
//| Log Categories                                                   |
//+------------------------------------------------------------------+
enum ENUM_LOG_CATEGORY
{
   LOG_CATEGORY_API = 0,
   LOG_CATEGORY_TRADE = 1,
   LOG_CATEGORY_ERROR = 2,
   LOG_CATEGORY_SYSTEM = 3,
   LOG_CATEGORY_AI = 4,
   LOG_CATEGORY_NEWS = 5,
   LOG_CATEGORY_RISK = 6
};

//+------------------------------------------------------------------+
//| AI Trading Engine Logger Class                                  |
//+------------------------------------------------------------------+
class AILogger
{
private:
   static ENUM_LOG_LEVEL s_logLevel;
   static bool           s_logToFile;
   static bool           s_logToConsole;
   static string         s_logFileName;
   static int            s_fileHandle;
   static bool           s_categoryEnabled[7];
   static string         s_eaName;

public:
   // Configuration
   static void           Initialize(string eaName = "AITradingEngine");
   static void           SetLogLevel(ENUM_LOG_LEVEL level) { s_logLevel = level; }
   static void           EnableFileLogging(string fileName = "");
   static void           DisableFileLogging();
   static void           EnableConsoleLogging(bool enable = true) { s_logToConsole = enable; }
   static void           EnableCategory(ENUM_LOG_CATEGORY category, bool enable = true);
   static void           DisableCategory(ENUM_LOG_CATEGORY category) { EnableCategory(category, false); }
   
   // General logging methods
   static void           Debug(string message, ENUM_LOG_CATEGORY category = LOG_CATEGORY_SYSTEM);
   static void           Info(string message, ENUM_LOG_CATEGORY category = LOG_CATEGORY_SYSTEM);
   static void           Warning(string message, ENUM_LOG_CATEGORY category = LOG_CATEGORY_SYSTEM);
   static void           Error(string message, ENUM_LOG_CATEGORY category = LOG_CATEGORY_ERROR);
   static void           Critical(string message, ENUM_LOG_CATEGORY category = LOG_CATEGORY_ERROR);
   
   // AI-specific logging methods (Requirement 10.1)
   static void           LogAIQuery(string model, string prompt, int promptLength);
   static void           LogAIResponse(string model, string response, int responseLength, double responseTime);
   static void           LogAIDecision(string model, string action, double lotSize, int stopLoss, int takeProfit, string reasoning);
   static void           LogAIError(string model, int httpCode, string errorMessage);
   static void           LogModelFallback(string fromModel, string toModel, string reason);
   
   // Trade-specific logging methods (Requirement 10.2)
   static void           LogTradeExecution(string action, string symbol, double lotSize, double price, int stopLoss, int takeProfit, string reasoning);
   static void           LogTradeResult(ulong ticket, string result, double profit, string details);
   static void           LogTradeValidation(string symbol, string validation, string originalParams, string correctedParams);
   static void           LogRiskCheck(string checkType, bool passed, string details);
   
   // Error logging with timestamps and severity (Requirement 10.3)
   static void           LogAPIError(int httpCode, string url, string response, double requestTime);
   static void           LogParsingError(string rawResponse, string expectedFormat, string fallbackAction);
   static void           LogConnectionError(string service, string errorDetails, int retryCount);
   static void           LogSystemError(string component, string errorMessage, string recoveryAction);
   
   // Model fallback and system events (Requirement 10.4)
   static void           LogModelSwitch(string previousModel, string newModel, string trigger);
   static void           LogModelStatus(string model, bool isAvailable, string statusDetails);
   static void           LogSystemEvent(string eventType, string description, string impact);
   static void           LogNewsEvent(string eventName, datetime eventTime, string impact, bool tradingBlocked);
   
   // Initialization and shutdown events (Requirement 10.5)
   static void           LogStartup(string version, string configuration);
   static void           LogShutdown(string reason, string finalStatus);
   static void           LogConfigurationChange(string parameter, string oldValue, string newValue);
   static void           LogPerformanceMetrics(string metrics);
   
   // Cleanup
   static void           Shutdown();

private:
   static void           WriteLog(ENUM_LOG_LEVEL level, ENUM_LOG_CATEGORY category, string message);
   static string         GetLevelString(ENUM_LOG_LEVEL level);
   static string         GetCategoryString(ENUM_LOG_CATEGORY category);
   static string         GetTimestamp();
   static string         FormatLogEntry(ENUM_LOG_LEVEL level, ENUM_LOG_CATEGORY category, string message);
   static bool           ShouldLog(ENUM_LOG_LEVEL level, ENUM_LOG_CATEGORY category);
};

// Static member initialization
ENUM_LOG_LEVEL AILogger::s_logLevel = LOG_LEVEL_INFO;
bool           AILogger::s_logToFile = false;
bool           AILogger::s_logToConsole = true;
string         AILogger::s_logFileName = "";
int            AILogger::s_fileHandle = INVALID_HANDLE;
bool           AILogger::s_categoryEnabled[7];
string         AILogger::s_eaName = "AITradingEngine";

//+------------------------------------------------------------------+
//| Initialize Logger                                                |
//+------------------------------------------------------------------+
void AILogger::Initialize(string eaName = "AITradingEngine")
{
   s_eaName = eaName;
   
   // Initialize category array - all categories enabled by default
   for(int i = 0; i < 7; i++)
   {
      s_categoryEnabled[i] = true;
   }
   
   // Enable file logging by default with timestamped filename
   MqlDateTime dt;
   TimeCurrent(dt);
   string fileName = StringFormat("%s_%04d%02d%02d_%02d%02d.log", 
                                  s_eaName, dt.year, dt.mon, dt.day, dt.hour, dt.min);
   EnableFileLogging(fileName);
   
   LogStartup("1.0", "Default configuration loaded");
}

//+------------------------------------------------------------------+
//| Enable File Logging                                             |
//+------------------------------------------------------------------+
void AILogger::EnableFileLogging(string fileName = "")
{
   if(fileName == "")
   {
      MqlDateTime dt;
      TimeCurrent(dt);
      fileName = StringFormat("%s_%04d%02d%02d.log", s_eaName, dt.year, dt.mon, dt.day);
   }
   
   s_logFileName = fileName;
   s_fileHandle = FileOpen(s_logFileName, FILE_WRITE | FILE_TXT | FILE_ANSI);
   
   if(s_fileHandle != INVALID_HANDLE)
   {
      s_logToFile = true;
      WriteLog(LOG_LEVEL_INFO, LOG_CATEGORY_SYSTEM, "File logging enabled: " + s_logFileName);
   }
   else
   {
      Print("Error: Failed to open log file: ", s_logFileName);
   }
}

//+------------------------------------------------------------------+
//| Disable File Logging                                            |
//+------------------------------------------------------------------+
void AILogger::DisableFileLogging()
{
   if(s_fileHandle != INVALID_HANDLE)
   {
      WriteLog(LOG_LEVEL_INFO, LOG_CATEGORY_SYSTEM, "File logging disabled");
      FileClose(s_fileHandle);
      s_fileHandle = INVALID_HANDLE;
   }
   s_logToFile = false;
}

//+------------------------------------------------------------------+
//| Enable/Disable Category                                         |
//+------------------------------------------------------------------+
void AILogger::EnableCategory(ENUM_LOG_CATEGORY category, bool enable = true)
{
   if(category >= 0 && category < 7)
   {
      s_categoryEnabled[category] = enable;
      string status = enable ? "enabled" : "disabled";
      WriteLog(LOG_LEVEL_INFO, LOG_CATEGORY_SYSTEM, 
               "Category " + GetCategoryString(category) + " " + status);
   }
}

//+------------------------------------------------------------------+
//| General Logging Methods                                         |
//+------------------------------------------------------------------+
void AILogger::Debug(string message, ENUM_LOG_CATEGORY category = LOG_CATEGORY_SYSTEM)
{
   WriteLog(LOG_LEVEL_DEBUG, category, message);
}

void AILogger::Info(string message, ENUM_LOG_CATEGORY category = LOG_CATEGORY_SYSTEM)
{
   WriteLog(LOG_LEVEL_INFO, category, message);
}

void AILogger::Warning(string message, ENUM_LOG_CATEGORY category = LOG_CATEGORY_SYSTEM)
{
   WriteLog(LOG_LEVEL_WARNING, category, message);
}

void AILogger::Error(string message, ENUM_LOG_CATEGORY category = LOG_CATEGORY_ERROR)
{
   WriteLog(LOG_LEVEL_ERROR, category, message);
}

void AILogger::Critical(string message, ENUM_LOG_CATEGORY category = LOG_CATEGORY_ERROR)
{
   WriteLog(LOG_LEVEL_CRITICAL, category, message);
}

//+------------------------------------------------------------------+
//| AI-Specific Logging Methods (Requirement 10.1)                 |
//+------------------------------------------------------------------+
void AILogger::LogAIQuery(string model, string prompt, int promptLength)
{
   string message = StringFormat("AI_QUERY: Model=%s | Length=%d chars | Prompt=[%s...]", 
                                 model, promptLength, StringSubstr(prompt, 0, 100));
   WriteLog(LOG_LEVEL_INFO, LOG_CATEGORY_AI, message);
}

void AILogger::LogAIResponse(string model, string response, int responseLength, double responseTime)
{
   string message = StringFormat("AI_RESPONSE: Model=%s | Length=%d chars | Time=%.2fs | Response=[%s...]", 
                                 model, responseLength, responseTime, StringSubstr(response, 0, 100));
   WriteLog(LOG_LEVEL_INFO, LOG_CATEGORY_AI, message);
}

void AILogger::LogAIDecision(string model, string action, double lotSize, int stopLoss, int takeProfit, string reasoning)
{
   string message = StringFormat("AI_DECISION: Model=%s | Action=%s | Lot=%.2f | SL=%d | TP=%d | Reason=%s", 
                                 model, action, lotSize, stopLoss, takeProfit, reasoning);
   WriteLog(LOG_LEVEL_INFO, LOG_CATEGORY_AI, message);
}

void AILogger::LogAIError(string model, int httpCode, string errorMessage)
{
   string message = StringFormat("AI_ERROR: Model=%s | HTTP=%d | Error=%s", 
                                 model, httpCode, errorMessage);
   WriteLog(LOG_LEVEL_ERROR, LOG_CATEGORY_AI, message);
}

void AILogger::LogModelFallback(string fromModel, string toModel, string reason)
{
   string message = StringFormat("MODEL_FALLBACK: From=%s To=%s | Reason=%s", 
                                 fromModel, toModel, reason);
   WriteLog(LOG_LEVEL_WARNING, LOG_CATEGORY_AI, message);
}

//+------------------------------------------------------------------+
//| Trade-Specific Logging Methods (Requirement 10.2)              |
//+------------------------------------------------------------------+
void AILogger::LogTradeExecution(string action, string symbol, double lotSize, double price, int stopLoss, int takeProfit, string reasoning)
{
   string message = StringFormat("TRADE_EXEC: %s %s %.2f lots @ %.5f | SL=%d TP=%d | Reason=%s", 
                                 action, symbol, lotSize, price, stopLoss, takeProfit, reasoning);
   WriteLog(LOG_LEVEL_INFO, LOG_CATEGORY_TRADE, message);
}

void AILogger::LogTradeResult(ulong ticket, string result, double profit, string details)
{
   string message = StringFormat("TRADE_RESULT: Ticket=%d | Result=%s | P&L=%.2f | Details=%s", 
                                 ticket, result, profit, details);
   WriteLog(LOG_LEVEL_INFO, LOG_CATEGORY_TRADE, message);
}

void AILogger::LogTradeValidation(string symbol, string validation, string originalParams, string correctedParams)
{
   string message = StringFormat("TRADE_VALIDATION: %s | Check=%s | Original=[%s] Corrected=[%s]", 
                                 symbol, validation, originalParams, correctedParams);
   WriteLog(LOG_LEVEL_WARNING, LOG_CATEGORY_TRADE, message);
}

void AILogger::LogRiskCheck(string checkType, bool passed, string details)
{
   string status = passed ? "PASSED" : "FAILED";
   string message = StringFormat("RISK_CHECK: %s=%s | Details=%s", 
                                 checkType, status, details);
   WriteLog(passed ? LOG_LEVEL_INFO : LOG_LEVEL_WARNING, LOG_CATEGORY_RISK, message);
}

//+------------------------------------------------------------------+
//| Error Logging with Timestamps and Severity (Requirement 10.3)  |
//+------------------------------------------------------------------+
void AILogger::LogAPIError(int httpCode, string url, string response, double requestTime)
{
   string message = StringFormat("API_ERROR: HTTP=%d | URL=%s | Time=%.2fs | Response=[%s...]", 
                                 httpCode, url, requestTime, StringSubstr(response, 0, 200));
   WriteLog(LOG_LEVEL_ERROR, LOG_CATEGORY_API, message);
}

void AILogger::LogParsingError(string rawResponse, string expectedFormat, string fallbackAction)
{
   string message = StringFormat("PARSING_ERROR: Expected=%s | Fallback=%s | Raw=[%s...]", 
                                 expectedFormat, fallbackAction, StringSubstr(rawResponse, 0, 150));
   WriteLog(LOG_LEVEL_ERROR, LOG_CATEGORY_API, message);
}

void AILogger::LogConnectionError(string service, string errorDetails, int retryCount)
{
   string message = StringFormat("CONNECTION_ERROR: Service=%s | Retry=%d | Error=%s", 
                                 service, retryCount, errorDetails);
   WriteLog(LOG_LEVEL_ERROR, LOG_CATEGORY_API, message);
}

void AILogger::LogSystemError(string component, string errorMessage, string recoveryAction)
{
   string message = StringFormat("SYSTEM_ERROR: Component=%s | Error=%s | Recovery=%s", 
                                 component, errorMessage, recoveryAction);
   WriteLog(LOG_LEVEL_ERROR, LOG_CATEGORY_SYSTEM, message);
}

//+------------------------------------------------------------------+
//| Model Fallback and System Events (Requirement 10.4)            |
//+------------------------------------------------------------------+
void AILogger::LogModelSwitch(string previousModel, string newModel, string trigger)
{
   string message = StringFormat("MODEL_SWITCH: From=%s To=%s | Trigger=%s", 
                                 previousModel, newModel, trigger);
   WriteLog(LOG_LEVEL_WARNING, LOG_CATEGORY_AI, message);
}

void AILogger::LogModelStatus(string model, bool isAvailable, string statusDetails)
{
   string status = isAvailable ? "AVAILABLE" : "UNAVAILABLE";
   string message = StringFormat("MODEL_STATUS: %s=%s | Details=%s", 
                                 model, status, statusDetails);
   WriteLog(isAvailable ? LOG_LEVEL_INFO : LOG_LEVEL_WARNING, LOG_CATEGORY_AI, message);
}

void AILogger::LogSystemEvent(string eventType, string description, string impact)
{
   string message = StringFormat("SYSTEM_EVENT: Type=%s | Description=%s | Impact=%s", 
                                 eventType, description, impact);
   WriteLog(LOG_LEVEL_INFO, LOG_CATEGORY_SYSTEM, message);
}

void AILogger::LogNewsEvent(string eventName, datetime eventTime, string impact, bool tradingBlocked)
{
   string blockStatus = tradingBlocked ? "BLOCKED" : "ALLOWED";
   string message = StringFormat("NEWS_EVENT: %s @ %s | Impact=%s | Trading=%s", 
                                 eventName, TimeToString(eventTime), impact, blockStatus);
   WriteLog(LOG_LEVEL_INFO, LOG_CATEGORY_NEWS, message);
}

//+------------------------------------------------------------------+
//| Initialization and Shutdown Events (Requirement 10.5)          |
//+------------------------------------------------------------------+
void AILogger::LogStartup(string version, string configuration)
{
   string message = StringFormat("STARTUP: %s v%s | Config=%s | Time=%s", 
                                 s_eaName, version, configuration, GetTimestamp());
   WriteLog(LOG_LEVEL_INFO, LOG_CATEGORY_SYSTEM, message);
}

void AILogger::LogShutdown(string reason, string finalStatus)
{
   string message = StringFormat("SHUTDOWN: Reason=%s | Status=%s | Time=%s", 
                                 reason, finalStatus, GetTimestamp());
   WriteLog(LOG_LEVEL_INFO, LOG_CATEGORY_SYSTEM, message);
}

void AILogger::LogConfigurationChange(string parameter, string oldValue, string newValue)
{
   string message = StringFormat("CONFIG_CHANGE: %s: %s -> %s", 
                                 parameter, oldValue, newValue);
   WriteLog(LOG_LEVEL_INFO, LOG_CATEGORY_SYSTEM, message);
}

void AILogger::LogPerformanceMetrics(string metrics)
{
   string message = StringFormat("PERFORMANCE: %s", metrics);
   WriteLog(LOG_LEVEL_INFO, LOG_CATEGORY_SYSTEM, message);
}

//+------------------------------------------------------------------+
//| Shutdown Logger                                                  |
//+------------------------------------------------------------------+
void AILogger::Shutdown()
{
   LogShutdown("Normal shutdown", "All systems stopped");
   DisableFileLogging();
}

//+------------------------------------------------------------------+
//| Core Logging Infrastructure                                      |
//+------------------------------------------------------------------+
void AILogger::WriteLog(ENUM_LOG_LEVEL level, ENUM_LOG_CATEGORY category, string message)
{
   if(!ShouldLog(level, category))
      return;
   
   string logEntry = FormatLogEntry(level, category, message);
   
   // Console logging
   if(s_logToConsole)
   {
      Print(logEntry);
   }
   
   // File logging
   if(s_logToFile && s_fileHandle != INVALID_HANDLE)
   {
      FileWrite(s_fileHandle, logEntry);
      FileFlush(s_fileHandle);
   }
}

bool AILogger::ShouldLog(ENUM_LOG_LEVEL level, ENUM_LOG_CATEGORY category)
{
   // Check log level
   if(level < s_logLevel)
      return false;
   
   // Check category enabled
   if(category >= 0 && category < 7 && !s_categoryEnabled[category])
      return false;
   
   return true;
}

string AILogger::FormatLogEntry(ENUM_LOG_LEVEL level, ENUM_LOG_CATEGORY category, string message)
{
   return StringFormat("[%s] [%s] [%s] %s", 
                       GetTimestamp(), 
                       GetLevelString(level), 
                       GetCategoryString(category), 
                       message);
}

string AILogger::GetLevelString(ENUM_LOG_LEVEL level)
{
   switch(level)
   {
      case LOG_LEVEL_DEBUG:    return "DEBUG";
      case LOG_LEVEL_INFO:     return "INFO ";
      case LOG_LEVEL_WARNING:  return "WARN ";
      case LOG_LEVEL_ERROR:    return "ERROR";
      case LOG_LEVEL_CRITICAL: return "CRIT ";
      default:                 return "UNKN ";
   }
}

string AILogger::GetCategoryString(ENUM_LOG_CATEGORY category)
{
   switch(category)
   {
      case LOG_CATEGORY_API:    return "API  ";
      case LOG_CATEGORY_TRADE:  return "TRADE";
      case LOG_CATEGORY_ERROR:  return "ERROR";
      case LOG_CATEGORY_SYSTEM: return "SYS  ";
      case LOG_CATEGORY_AI:     return "AI   ";
      case LOG_CATEGORY_NEWS:   return "NEWS ";
      case LOG_CATEGORY_RISK:   return "RISK ";
      default:                  return "UNKN ";
   }
}

string AILogger::GetTimestamp()
{
   return TimeToString(TimeCurrent(), TIME_DATE | TIME_MINUTES | TIME_SECONDS);
}

#endif // __AI_LOGGER_MQH__